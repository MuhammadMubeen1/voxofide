import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/admin_settings_service.dart';
import 'package:voxofide/services/subscription_service.dart';
import 'package:voxofide/screens/auth_screen/recording_details.dart';
import 'package:voxofide/screens/setting/subscription/subscription_screen.dart';
import 'package:voxofide/localization/app_localizations.dart';
import '../../widgets/round_button.dart';

class AudioImportScreen extends StatefulWidget {
  const AudioImportScreen({super.key});

  @override
  State<AudioImportScreen> createState() => _AudioImportScreenState();
}

class _AudioImportScreenState extends State<AudioImportScreen> {
  List<MusicModel> musicData = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isImporting = false;
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AdminSettingsService _adminSettings = AdminSettingsService();
  final SubscriptionService _subscriptionService = SubscriptionService();
  StreamSubscription<DocumentSnapshot>? _filesStreamSubscription;
  DateTime? _lastDialogShown;
  bool _showPermanentPopup = false;

  @override
  void initState() {
    super.initState();
    _setupAudioFilesStream();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check subscription status every time screen becomes visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowSubscriptionDialog();
    });
  }

  @override
  void dispose() {
    _filesStreamSubscription?.cancel();
    super.dispose();
  }

  void _setupAudioFilesStream() {
    final user = _authService.currentUser;
    if (user == null) {
      setState(() {
        musicData = [];
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // Listen to Firestore document changes in real-time
    _filesStreamSubscription = _firestore
        .collection('audiofiles')
        .doc(user.uid)
        .snapshots()
        .listen(
          (DocumentSnapshot snapshot) async {
            await _processFilesFromSnapshot(snapshot);
          },
          onError: (error) {
            debugPrint('Error listening to audio files stream: $error');
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
        );
  }

  Future<void> _processFilesFromSnapshot(DocumentSnapshot snapshot) async {
    if (!mounted) return;

    try {
      List<MusicModel> loadedFiles = [];

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data() as Map<String, dynamic>;
        final files = data['files'] as List<dynamic>? ?? [];

        // Log audio files data
        print('=== AUDIO FILES DATA ===');
        print('Total files: ${files.length}');
        print('Snapshot ID: ${snapshot.id}');
        print('Snapshot exists: ${snapshot.exists}');
        print('Data keys: ${data.keys.toList()}');

        for (var i = 0; i < files.length; i++) {
          final fileData = files[i] as Map<String, dynamic>;
          final downloadUrl = fileData['downloadUrl'] as String? ?? '';
          final fileName = fileData['fileName'] as String? ?? '';
          final fileSizeMB = fileData['fileSizeMB'] as String? ?? '0 MB';
          final duration = fileData['duration'] as String? ?? '';
          final date = fileData['importedAt'] as String? ?? '';
          final storagePath = fileData['storagePath'] as String? ?? '';

          // Log individual file data
          print('\nFile $i:');
          print('  Name: $fileName');
          print('  Size: $fileSizeMB');
          print('  Duration: $duration');
          print('  Date: $date');
          print('  Download URL length: ${downloadUrl.length}');
          print('  Storage Path: $storagePath');

          // Use download URL from Firebase Storage
          if (downloadUrl.isNotEmpty) {
            loadedFiles.add(
              MusicModel(
                title: fileName,
                time: fileSizeMB,
                filePath: downloadUrl, // Store download URL in filePath field
                duration: duration,
                date: date,
              ),
            );
          }
        }
        print('=====================\n');
      }

      // Sort by filename
      loadedFiles.sort((a, b) => a.title.compareTo(b.title));

      if (mounted) {
        setState(() {
          musicData = loadedFiles;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error processing audio files from snapshot: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveFileToFirestore(
    String localFilePath,
    String fileName,
    String fileSizeMB,
    String duration,
  ) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      // Log user info
      print('=== SAVING FILE TO FIRESTORE ===');
      print('User ID: ${user.uid}');
      print('File Name: $fileName');
      print('File Size: $fileSizeMB');
      print('Duration: $duration');
      print('Local Path: $localFilePath');

      // Check maintenance mode
      final isMaintenanceMode = await _adminSettings.isMaintenanceMode();
      print('Maintenance Mode: $isMaintenanceMode');

      if (isMaintenanceMode) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'The app is currently under maintenance. Please try again later.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Get user subscription status and check if expired/unpaid
      String subscriptionStatus = 'Free';
      String subscriptionPlan = 'Free';
      bool isSubscriptionUnpaid = false;
      bool isTrialExpired = false;

      try {
        final userDoc = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();
        if (userDoc.exists && userDoc.data() != null) {
          final userData = userDoc.data()!;
          subscriptionStatus =
              userData['subscriptionStatus'] as String? ?? 'Free';
          subscriptionPlan = userData['subscriptionPlan'] as String? ?? 'Free';

          print('\n=== INITIAL USER DATA ===');
          print('Subscription Plan: $subscriptionPlan');
          print('Subscription Status: $subscriptionStatus');

          // Check if trial has expired and needs to be updated to "complete"
          if (subscriptionPlan == 'Trial' && subscriptionStatus == 'Trial') {
            final trialStartDateStr = userData['trialStartDate'] as String?;
            if (trialStartDateStr != null) {
              final trialStartDate = DateTime.parse(trialStartDateStr);
              final now = DateTime.now();
              final daysSinceTrialStart = now.difference(trialStartDate).inDays;

              // Trial lasts for 7 days
              isTrialExpired = daysSinceTrialStart >= 7;

              print('=== TRIAL CHECK ===');
              print('Trial Start Date: $trialStartDate');
              print('Current Date: $now');
              print('Days since trial start: $daysSinceTrialStart');
              print('Trial expired: $isTrialExpired');

              // If trial has expired, update status to "complete"
              if (isTrialExpired) {
                print('Updating trial status to "complete"');

                // Update subscription status to "complete"
                await _firestore.collection('users').doc(user.uid).update({
                  'subscriptionStatus': 'complete',
                  'trialEndDate': now.toIso8601String(),
                  'subscriptionPlan': 'Trial Complete',
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                // Update local variables
                subscriptionStatus = 'complete';
                subscriptionPlan = 'Trial Complete';
                print('Updated subscription status to: $subscriptionStatus');
                print('Updated subscription plan to: $subscriptionPlan');
              }
            }
          }

          // Check if subscription is unpaid
          isSubscriptionUnpaid =
              subscriptionStatus.toLowerCase() == 'unpaid' ||
              subscriptionStatus.toLowerCase() == 'complete';

          // Log all user data
          print('\n=== FINAL USER DATA ===');
          print('All user data:');
          userData.forEach((key, value) {
            print('  $key: $value');
          });
          print('Final Subscription Status: $subscriptionStatus');
          print('Final Subscription Plan: $subscriptionPlan');
          print('Is Subscription Unpaid: $isSubscriptionUnpaid');
          print('Is Trial Expired: $isTrialExpired');

          // Check if user needs to upgrade (permanent popup for unpaid)
          if (isSubscriptionUnpaid) {
            print('User has unpaid subscription - showing permanent popup');
            if (mounted) {
              setState(() {
                _isImporting = false;
                _showPermanentPopup = true;
              });

              // Show permanent popup
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showUnpaidSubscriptionPermanentDialog();
              });

              return;
            }
          }
        }
      } catch (e) {
        debugPrint('Error getting/updating user subscription: $e');
      }

      // Parse file size
      final fileSizeMBDouble = double.tryParse(fileSizeMB) ?? 0.0;
      final fileSizeMBInt = fileSizeMBDouble.toInt();
      print('File Size (int): ${fileSizeMBInt}MB');

      // Check upload limits
      final limitCheck = await _adminSettings.checkUploadLimits(
        userId: user.uid,
        subscriptionStatus: subscriptionStatus,
        fileSizeMB: fileSizeMBInt,
      );

      print('\n=== UPLOAD LIMIT CHECK ===');
      print('Limit Check Result: $limitCheck');
      print('Allowed: ${limitCheck['allowed']}');
      print('Reason: ${limitCheck['reason']}');

      if (!limitCheck['allowed'] as bool) {
        if (mounted) {
          setState(() {
            _isImporting = false;
          });
          // Show upgrade dialog instead of just snackbar
          _showUpgradeDialog(
            limitCheck['reason'] as String? ?? 'Upload limit exceeded',
          );
        }
        return;
      }

      // Upload file to Firebase Storage
      final file = File(localFilePath);
      if (!await file.exists()) {
        debugPrint('Local file does not exist: $localFilePath');
        return;
      }

      // Create unique file name with timestamp to avoid conflicts
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storageFileName = '${timestamp}_$fileName';
      final storageRef = _storage.ref().child(
        'audiofiles/${user.uid}/$storageFileName',
      );

      print('\n=== STORAGE INFO ===');
      print('Storage File Name: $storageFileName');
      print('Storage Reference Path: ${storageRef.fullPath}');

      // Show upload progress
      setState(() {
        _isImporting = true;
      });

      // Upload file
      final uploadTask = storageRef.putFile(file);

      // Wait for upload to complete
      final snapshot = await uploadTask;

      // Get download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      print(
        'Download URL obtained: ${downloadUrl.length > 50 ? '${downloadUrl.substring(0, 50)}...' : downloadUrl}',
      );

      final userDocRef = _firestore.collection('audiofiles').doc(user.uid);

      // Get existing files
      final userDoc = await userDocRef.get();
      List<Map<String, dynamic>> files = [];

      print('\n=== EXISTING FILES ===');
      print('AudioFiles Document exists: ${userDoc.exists}');

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        files = List<Map<String, dynamic>>.from(data['files'] ?? []);
        print('Existing files count: ${files.length}');
        for (var i = 0; i < files.length; i++) {
          print(
            '  File $i: ${files[i]['fileName']} - ${files[i]['downloadUrl']?.toString().substring(0, 30)}...',
          );
        }
      } else {
        print('No existing files document found, creating new one');
      }

      // Check if file already exists (by download URL or fileName)
      bool fileExists = files.any(
        (f) =>
            f['downloadUrl'] == downloadUrl ||
            (f['fileName'] == fileName && f['downloadUrl'] != null),
      );

      print('File exists check: $fileExists');

      if (!fileExists) {
        final newFileData = {
          'fileName': fileName,
          'downloadUrl': downloadUrl,
          'storagePath':
              storageRef.fullPath, // Store storage path for potential deletion
          'fileSizeMB': fileSizeMB,
          'duration': duration,
          'importedAt': DateTime.now().toIso8601String(),
        };

        files.add(newFileData);

        // Update Firestore document
        await userDocRef.set({
          'files': files,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        print('\n=== FILE SAVED SUCCESSFULLY ===');
        print('Added file: $fileName');
        print('Total files now: ${files.length}');

        if (mounted) {
          setState(() {
            _isImporting = false;
          });
        }
      } else {
        // File already exists, delete the uploaded file
        await storageRef.delete();
        print('\n=== FILE ALREADY EXISTS ===');
        print('Deleted duplicate upload from storage');
        debugPrint(
          'File already exists in Firestore, deleted duplicate upload',
        );
        if (mounted) {
          setState(() {
            _isImporting = false;
          });
        }
      }

      print('=====================\n');
    } catch (e) {
      print('\n=== ERROR SAVING FILE ===');
      print('Error: $e');
      debugPrint('Error saving file to Firestore: $e');
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${AppLocalizations.of(context)?.errorUploadingFile ?? 'Error uploading file'}: $e',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    } else {
      return '${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
  }

  Future<bool> _checkAndRequestPermission() async {
    // Check if permission was already granted
    final prefs = await SharedPreferences.getInstance();
    final permissionGranted =
        prefs.getBool('audio_permission_granted') ?? false;

    if (permissionGranted) {
      // Check current permission status - try audio first (Android 13+)
      PermissionStatus audioStatus = await Permission.audio.status;
      if (audioStatus.isGranted || audioStatus.isLimited) {
        return true;
      }

      // If audio permission not granted, check storage permission (older Android)
      PermissionStatus storageStatus = await Permission.storage.status;
      if (storageStatus.isGranted || storageStatus.isLimited) {
        return true;
      }
    }

    // Request permission - try audio first (Android 13+), fallback to storage
    PermissionStatus status = await Permission.audio.request();

    // If audio permission is not granted and not limited, try storage permission
    if (!status.isGranted && !status.isLimited) {
      status = await Permission.storage.request();
    }

    if (!status.isGranted && !status.isLimited) {
      if (status.isPermanentlyDenied) {
        if (mounted) {
          _showPermissionDeniedDialog();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)?.audioPermissionRequired ??
                    'Audio permission is required to import audio files',
              ),
            ),
          );
        }
      }
      return false;
    }

    // Save permission status
    await prefs.setBool('audio_permission_granted', true);
    return true;
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            AppLocalizations.of(context)?.permissionRequired ??
                'Permission Required',
          ),
          content: Text(
            AppLocalizations.of(context)?.audioPermissionMessage ??
                'Audio permission is required to import audio files. Please enable it in app settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)?.cancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              child: Text(
                AppLocalizations.of(context)?.openSettings ?? 'Open Settings',
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _checkAndShowSubscriptionDialog() async {
    final user = _authService.currentUser;
    if (user == null) return;

    print('\n=== CHECKING SUBSCRIPTION STATUS ===');
    print('User ID: ${user.uid}');
    print('User Email: ${user.email}');

    // Wait a bit for the screen to be fully built
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // Check user data from Firestore for subscriptionPlan and subscriptionStatus
    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        String subscriptionPlan =
            userData['subscriptionPlan'] as String? ?? 'Free';
        String subscriptionStatus =
            userData['subscriptionStatus'] as String? ?? 'Free';
        final trialStartDateStr = userData['trialStartDate'] as String?;

        print('\n=== INITIAL FIRESTORE USER DATA ===');
        print('Document ID: ${userDoc.id}');
        userData.forEach((key, value) {
          print('  $key: $value');
        });
        print('Initial Subscription Plan: $subscriptionPlan');
        print('Initial Subscription Status: $subscriptionStatus');
        print('Trial Start Date: $trialStartDateStr');

        // Check if trial has expired and needs to be updated to "complete"
        if (subscriptionPlan == 'Trial' && subscriptionStatus == 'Trial') {
          print('User is on Trial plan');

          // Check if 7 days have passed since trial start
          if (trialStartDateStr != null) {
            final trialStartDate = DateTime.parse(trialStartDateStr);
            final now = DateTime.now();
            final daysSinceTrialStart = now.difference(trialStartDate).inDays;

            print('Trial Start Date: $trialStartDate');
            print('Current Date: $now');
            print('Days since trial start: $daysSinceTrialStart');

            if (daysSinceTrialStart >= 7) {
              print(
                'Trial has expired (7 days passed) - updating to "complete"',
              );

              // Update subscription status to "complete"
              await _firestore.collection('users').doc(user.uid).update({
                'subscriptionStatus': 'complete',
                'trialEndDate': now.toIso8601String(),
                'subscriptionPlan': 'Trial Complete',
                'updatedAt': FieldValue.serverTimestamp(),
              });

              // Update local variables
              subscriptionStatus = 'complete';
              subscriptionPlan = 'Trial Complete';
              print('Updated subscription status to: $subscriptionStatus');
              print('Updated subscription plan to: $subscriptionPlan');
            } else {
              print('Trial is still active ($daysSinceTrialStart days passed)');
            }
          }
        }

        // Check if subscription is unpaid
        final isUnpaid =
            subscriptionStatus.toLowerCase() == 'unpaid' ||
            subscriptionStatus.toLowerCase() == 'complete';

        print('\n=== FINAL SUBSCRIPTION STATUS ===');
        print('Subscription Plan: $subscriptionPlan');
        print('Subscription Status: $subscriptionStatus');
        print('Is Unpaid: $isUnpaid');

        if (isUnpaid) {
          print('Subscription is unpaid - showing permanent popup');
          if (mounted) {
            setState(() {
              _showPermanentPopup = true;
            });

            // Show permanent popup
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showUnpaidSubscriptionPermanentDialog();
            });
          }
        } else if (subscriptionPlan == 'Trial' &&
            subscriptionStatus == 'Trial') {
          print('User is on active Trial - showing trial dialog');
          if (mounted) {
            _showTrialDialog();
          }
        } else if (subscriptionStatus == 'Free') {
          print('User is on Free plan');
          // Get recordings left from subscription service
          final subscription = await _subscriptionService.getUserSubscription(
            user.uid,
          );
          final recordingsLeft = subscription['recordingsLeft'] as int? ?? 0;

          if (mounted) {
            _showFreeUserDialog(recordingsLeft);
          }
        } else if (subscriptionStatus == 'Pro' ||
            subscriptionStatus == 'paid') {
          print('User is on Pro/Paid subscription');
          // User can continue normally
        }
      } else {
        print('User document not found in Firestore');
      }
    } catch (e) {
      print('Error fetching/updating user document: $e');
    }
  }

  void _showFreeUserDialog(int recordingsLeft) {
    _lastDialogShown = DateTime.now();
    print('Showing Free User Dialog with $recordingsLeft recordings left');

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Upgrade to Pro'),
        content: Text(
          'You are on the Free plan with $recordingsLeft recordings left this month. Upgrade to Pro for unlimited recordings and all premium features!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              print('User chose "Later"');
              Navigator.pop(context);
            },
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              print('User chose "Upgrade Now"');
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }

  void _showTrialDialog() {
    _lastDialogShown = DateTime.now();
    print('Showing Trial Dialog');

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Free Trial Active'),
        content: const Text(
          'You are currently on a 7-day free trial. Upgrade to Pro to unlock all features and continue using the app after your trial ends.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              print('User chose "Later"');
              Navigator.pop(context);
            },
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              print('User chose "Upgrade Now"');
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }

  void _showUnpaidSubscriptionPermanentDialog() {
    print('Showing Unpaid Subscription Permanent Dialog');

    showDialog(
      context: context,
      barrierDismissible: false, // User cannot dismiss this dialog
      builder: (context) {
        return WillPopScope(
          onWillPop: () async {
            // Prevent back button from closing the dialog
            return false;
          },
          child: AlertDialog(
            title: const Text('Subscription Required'),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your trial has ended.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text(
                  'To continue using the app, please upgrade to a paid subscription.',
                ),
                SizedBox(height: 10),
                Text('Premium features include:'),
                SizedBox(height: 5),
                Text('• Unlimited recordings'),
                Text('• Advanced analytics'), 
                Text('• Priority support'),
                Text('• No ads'),
               
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () async {
                  print('User clicked "Upgrade Now" from permanent popup');
                  // Navigate to subscription screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('Upgrade Now'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUpgradeRequiredDialog() {
    _lastDialogShown = DateTime.now();
    print('Showing Upgrade Required Dialog');

    showDialog(
      context: context,
      barrierDismissible: false, // User cannot dismiss this dialog
      builder: (context) => AlertDialog(
        title: const Text('Upgrade Required'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You need to upgrade your subscription.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text('Your trial has ended and your subscription is unpaid.'),
            SizedBox(height: 10),
            Text('Please upgrade to Pro to continue:'),
            SizedBox(height: 5),
            Text('• Upload audio files'),
            Text('• Get unlimited recordings'),
            Text('• Access all features'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              print('User chose "Upgrade Now" from upgrade required dialog');
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }

  void _showUpgradeDialog(String reason) {
    print('Showing Upgrade Dialog with reason: $reason');

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Upgrade Required'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(reason),
            const SizedBox(height: 16),
            const Text(
              'Upgrade to Pro to get unlimited recordings and continue using all features!',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              print('User cancelled upgrade');
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              print('User chose to upgrade');
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _importAudioFile() async {
    // Check if permanent popup is showing - if yes, don't allow imports
    if (_showPermanentPopup) {
      print('Cannot import files - permanent popup is showing');
      return;
    }

    // Check permissions first
    final hasPermission = await _checkAndRequestPermission();
    if (!hasPermission) {
      return;
    }

    setState(() {
      _isImporting = true;
    });

    try {
      // Pick audio file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'wma'],
        withData: false,
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.single;
        final fileName = pickedFile.name;

        print('\n=== FILE PICKER RESULT ===');
        print('File Name: $fileName');
        print('File Size: ${pickedFile.size} bytes');
        print('File Path: ${pickedFile.path}');
        print('Extension: ${pickedFile.extension}');

        // Get local app directory
        final appDir = await getApplicationDocumentsDirectory();
        final recordingsDir = Directory(path.join(appDir.path, 'recordings'));

        // Create recordings directory if it doesn't exist
        if (!await recordingsDir.exists()) {
          await recordingsDir.create(recursive: true);
        }

        String destinationPath;
        int fileSize = 0;

        // Handle file based on available data
        if (pickedFile.path != null) {
          // Android/iOS - use file path
          final sourceFile = File(pickedFile.path!);
          fileSize = await sourceFile.length();
          destinationPath = path.join(recordingsDir.path, fileName);
          await sourceFile.copy(destinationPath);
          print('Using file path method');
        } else if (pickedFile.bytes != null) {
          // Web/Desktop - use bytes
          fileSize = pickedFile.bytes!.length;
          destinationPath = path.join(recordingsDir.path, fileName);
          final destinationFile = File(destinationPath);
          await destinationFile.writeAsBytes(pickedFile.bytes!);
          print('Using bytes method');
        } else {
          throw Exception('Unable to access file data');
        }

        final fileSizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(2);
        print('File Size MB: $fileSizeMB');
        print('Destination Path: $destinationPath');

        // Get audio duration
        String duration = '';
        try {
          final audioPlayer = AudioPlayer();
          await audioPlayer.setSourceDeviceFile(destinationPath);
          final durationObj = await audioPlayer.getDuration();
          if (durationObj != null) {
            duration = _formatDuration(durationObj);
          }
          await audioPlayer.dispose();
          print('Duration: $duration');
        } catch (e) {
          debugPrint('Error getting audio duration: $e');
          print('Error getting duration: $e');
        }

        // Save file info to Firestore
        await _saveFileToFirestore(
          destinationPath,
          fileName,
          "$fileSizeMB MB",
          duration,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${AppLocalizations.of(context)?.audioFileImportedSuccessfully ?? 'Audio file imported successfully'}: $fileName',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // User canceled the picker
        print('User cancelled file picker');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)?.noFileSelected ??
                    'No file selected',
              ),
            ),
          );
        }
      }
    } on MissingPluginException catch (e) {
      if (mounted) {
        print('FilePicker plugin missing: $e');
        debugPrint('FilePicker plugin not registered: ${e.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'File picker not available. Please rebuild the app after running "flutter pub get"',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        print('Error importing file: $e');
        debugPrint('Error importing file: ${e.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${AppLocalizations.of(context)?.errorImportingFile ?? 'Error importing file'}: ${e.toString()}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Log current state when building
    print('\n=== BUILDING AUDIO IMPORT SCREEN ===');
    print('Is Loading: $_isLoading');
    print('Is Importing: $_isImporting');
    print('Music Data Count: ${musicData.length}');
    print('Current Index: $_currentIndex');
    print('Show Permanent Popup: $_showPermanentPopup');
    print('User: ${_authService.currentUser?.uid ?? "Not logged in"}');

    return Scaffold(
      body: _showPermanentPopup ? _buildBlockedScreen() : _buildNormalScreen(),
    );
  }

  Widget _buildBlockedScreen() {
    return Stack(
      children: [
        _buildNormalScreen(),
        // Semi-transparent overlay
        Container(
          color: Colors.black.withOpacity(0.5),
          width: double.infinity,
          height: double.infinity,
        ),
      ],
    );
  }

  Widget _buildNormalScreen() {
    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top,
        left: 15,
        right: 15,
        bottom: 15,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(height: 10),
          Center(child: Image.asset("assets/Voxofied 1 (1).png")),
          SizedBox(height: 10),
          if (musicData.isEmpty) ...[
            Spacer(),
            Center(child: Image.asset("assets/sound waveform.png")),
            Center(
              child: Text(
                AppLocalizations.of(context)?.noRecordingsAnalyzedYet ??
                    'No recordings analyzed yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF1F1F1F),
                  fontSize: 20,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset("assets/Vector.png"),
                Expanded(
                  child: Opacity(
                    opacity: 0.66,
                    child: Text(
                      AppLocalizations.of(
                            context,
                          )?.importVoiceNoteDescription ??
                          'Import a voice note, call recording or audio file to begin analysis',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF666666),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 130),
            RoundButton(
              title: _isLoading
                  ? (AppLocalizations.of(context)?.importing ?? "Importing...")
                  : (AppLocalizations.of(context)?.importARecording ??
                        "Import a recording"),
              onTap: _isLoading
                  ? () {}
                  : () async {
                      print('Import button tapped');
                      await _importAudioFile();
                    },
            ),
            SizedBox(height: 32),
            Center(
              child: Text(
                AppLocalizations.of(context)?.importFromWhatsapp ??
                    'Import from WhatsApp',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 32),
          ] else ...[
            GestureDetector(
              onTap: _isImporting
                  ? null
                  : () async {
                      print('Import container tapped');
                      await _importAudioFile();
                    },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                decoration: ShapeDecoration(
                  color: _isImporting
                      ? const Color(0xFFE5E5E5)
                      : const Color(0xFFF5F5F5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _isImporting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xff007AFF),
                              ),
                            ),
                          )
                        : Image.asset(
                            "assets/Vector.png",
                            color: Color(0xff007AFF),
                          ),
                    SizedBox(height: 16),
                    Center(
                      child: Text(
                        _isImporting
                            ? (AppLocalizations.of(context)?.importing ??
                                  'Importing...')
                            : (AppLocalizations.of(
                                    context,
                                  )?.importAudioRecording ??
                                  'Import Audio Recording'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF1F1F1F),
                          fontSize: 20,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Opacity(
                      opacity: 0.66,
                      child: Text(
                        _isImporting
                            ? (AppLocalizations.of(
                                    context,
                                  )?.pleaseWaitImporting ??
                                  'Please wait while we import your file...')
                            : (AppLocalizations.of(
                                    context,
                                  )?.selectVoiceRecording ??
                                  'Select a voice recording to analyze mood, tension and reliability'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF666666),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : musicData.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Text(
                          AppLocalizations.of(context)?.noAudioFilesFound ??
                              'No audio files found. Import files from the previous screen.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: const Color(0xFF666666),
                            fontSize: 14,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: List.generate(
                          musicData.length,
                          (index) => GestureDetector(
                            onTap: () {
                              print('Selected file index: $index');
                              print('File: ${musicData[index].title}');
                              setState(() {
                                _currentIndex = index;
                              });
                            },
                            child: Container(
                              height: 59,
                              margin: EdgeInsets.only(bottom: 15),
                              padding: EdgeInsets.symmetric(horizontal: 15),
                              decoration: ShapeDecoration(
                                color: _currentIndex == index
                                    ? Color(0xFFBEDCFC)
                                    : Color(0xFFF5F5F5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Image.asset("assets/Group 1.png"),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Opacity(
                                      opacity: 0.66,
                                      child: Text(
                                        musicData[index].title,
                                        style: TextStyle(
                                          color: const Color(0xFF1F1F1F),
                                          fontSize: 14,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: 0.66,
                                    child: Text(
                                      musicData[index].time,
                                      style: TextStyle(
                                        color: const Color(0xFF666666),
                                        fontSize: 14,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            SizedBox(height: 16),
            RoundButton(
              title:
                  AppLocalizations.of(context)?.useSelectedRecording ??
                  "Use Selected Recording",
              onTap: musicData.isEmpty || _currentIndex >= musicData.length
                  ? () {
                      print('Use Selected Recording button disabled');
                    }
                  : () {
                      print('Use Selected Recording button tapped');
                      print('Selected file: ${musicData[_currentIndex].title}');
                      // Save selected file info
                      if (_currentIndex < musicData.length) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecordingDetailsScreen(
                              recording: musicData[_currentIndex],
                            ),
                          ),
                        );
                      }
                    },
            ),
            SizedBox(height: 32),
            Center(
              child: Text(
                AppLocalizations.of(context)?.supportedFormats ??
                    'Supported formats: .mp3 .m4a .wav',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 32),
          ],
        ],
      ),
    );
  }
}

class MusicModel {
  final String title;
  final String time;
  final String filePath;
  final String duration;
  final String date;

  MusicModel({
    required this.title,
    required this.time,
    required this.filePath,
    this.duration = '',
    this.date = '',
  });
}
