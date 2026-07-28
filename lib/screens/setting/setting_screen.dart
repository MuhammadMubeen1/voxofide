import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:voxofide/screens/setting/edit_setting.dart';
import 'package:voxofide/screens/auth_screen/login_screen.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/language_service.dart';
import 'package:voxofide/services/subscription_service.dart';
import 'package:voxofide/localization/app_localizations.dart';
// import 'package:voxofide/screens/setting/subscription/subscription_screen.dart';
import 'package:voxofide/screens/setting/terms_of_services_screen/term_of_services.dart';
import '../../widgets/round_button.dart';
// import 'auto_import/auto_import.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  final AuthService _authService = AuthService();
  final SubscriptionService _subscriptionService = SubscriptionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  String _userName = 'Loading...';
  String _userEmail = 'Loading...';
  bool _isLoadingUser = true;
  bool _isDeletingAccount = false;
  Map<String, dynamic> _subscriptionInfo = {};

  Future<void> _loadUserData() async {
    final user = _authService.currentUser;
    if (user != null) {
      // Try to get name from Firestore first
      try {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          final data = userDoc.data()!;
          setState(() {
            _userName = data['name'] as String? ?? user.displayName ?? 'User';
            _userEmail = user.email ?? '';
            _isLoadingUser = false;
          });
        }
      } catch (e) {
        debugPrint('Error loading user data from Firestore: $e');
      }

      // Fallback to Firebase Auth data
      if (_isLoadingUser) {
        setState(() {
          _userName = user.displayName ?? 'User';
          _userEmail = user.email ?? '';
          _isLoadingUser = false;
        });
      }

      // Load subscription info
      try {
        final subscription = await _subscriptionService.getUserSubscription(user.uid);
        setState(() {
          _subscriptionInfo = subscription;
        });
      } catch (e) {
        debugPrint('Error loading subscription info: $e');
      }
    } else {
      setState(() {
        _userName = 'Guest';
        _userEmail = 'No email';
        _isLoadingUser = false;
      });
    }
  }

  Widget _buildProfileAvatar() {
    final user = _authService.currentUser;
    
    // If user has a photo URL, display it
    if (user?.photoURL != null && user!.photoURL!.isNotEmpty) {
      return CircleAvatar(
        radius: 24,
        backgroundImage: NetworkImage(user.photoURL!),
        backgroundColor: const Color(0xffDBEAFE),
      );
    }
    
    // Otherwise, show initials or default icon
    if (_userName.isNotEmpty && _userName != 'Loading...' && _userName != 'Guest') {
      final initials = _getInitials(_userName);
      return CircleAvatar(
        radius: 24,
        backgroundColor: const Color(0xffDBEAFE),
        child: Text(
          initials,
          style: const TextStyle(
            color: Color(0xFF3B82F6),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    
    // Default avatar with person icon
    return CircleAvatar(
      radius: 24,
      backgroundColor: const Color(0xffDBEAFE),
      child: const Icon(
        Icons.person,
        size: 24,
        color: Color(0xFF3B82F6),
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'U';
    
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      // Return first letter of first and last name
      return '${words.first[0].toUpperCase()}${words.last[0].toUpperCase()}';
    } else if (words.length == 1) {
      // Return first two letters of single name
      return name.length >= 2 
          ? name.substring(0, 2).toUpperCase() 
          : name[0].toUpperCase();
    }
    return 'U';
  }

  Color _getSubscriptionColor(String status) {
    switch (status.toLowerCase()) {
      case 'premium':
        return Colors.orange;
      case 'pro':
        return Colors.blue;
      case 'trial':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getSubscriptionLabel(String status) {
    switch (status.toLowerCase()) {
      case 'premium':
        return 'Premium';
      case 'pro':
        return 'Pro';
      case 'trial':
        return 'Trial';
      default:
        return 'Free';
    }
  }

  Future<void> _logout() async {
    // Show confirmation dialog
    final localizations = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.logout ?? 'Logout'),
          content: Text(localizations?.areYouSureLogout ?? 'Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(localizations?.cancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(localizations?.logout ?? 'Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await _authService.signOut();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false, // Remove all previous routes
          );
        }
      } catch (e) {
        debugPrint('Error logging out: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error logging out: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteAccount() async {
    // Show confirmation dialog
    final localizations = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            localizations?.deleteAccount ?? 'Delete Account',
            style: const TextStyle(
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            localizations?.deleteAccountConfirmation ?? 'Are you sure you want to permanently delete your account? This action cannot be undone.\n\nAll your data including:\n• Recordings\n• Analysis results\n• Notes\n• Profile information\n\nwill be permanently deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(localizations?.cancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
              ),
              child: Text(localizations?.deleteAccount ?? 'Delete Account'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    // Show second confirmation (double confirmation for safety)
    final doubleConfirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            localizations?.finalConfirmation ?? 'Final Confirmation',
            style: const TextStyle(
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            localizations?.lastChance ?? 'This is your last chance to cancel. Your account and all data will be permanently deleted. Are you absolutely sure?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(localizations?.cancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
              ),
              child: Text(localizations?.yesDeleteForever ?? 'Yes, Delete Forever'),
            ),
          ],
        );
      },
    );

    if (doubleConfirmed != true) {
      return;
    }

    setState(() {
      _isDeletingAccount = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userId = user.uid;

      // 1. Delete all audio files from Firebase Storage
      try {
        final audioFilesRef = _storage.ref().child('audiofiles/$userId');
        final listResult = await audioFilesRef.listAll();
        
        for (var item in listResult.items) {
          try {
            await item.delete();
          } catch (e) {
            debugPrint('Error deleting audio file ${item.name}: $e');
            // Continue deleting other files even if one fails
          }
        }
      } catch (e) {
        debugPrint('Error deleting audio files from Storage: $e');
        // Continue with other deletions
      }

      // 2. Delete profile images from Firebase Storage
      try {
        final profileImagesRef = _storage.ref().child('profile_images/$userId');
        final listResult = await profileImagesRef.listAll();
        
        for (var item in listResult.items) {
          try {
            await item.delete();
          } catch (e) {
            debugPrint('Error deleting profile image ${item.name}: $e');
            // Continue deleting other files even if one fails
          }
        }
      } catch (e) {
        debugPrint('Error deleting profile images from Storage: $e');
        // Continue with other deletions
      }

      // 3. Delete Firestore documents
      try {
        // Delete users collection document
        await _firestore.collection('users').doc(userId).delete();
      } catch (e) {
        debugPrint('Error deleting users document: $e');
        // Continue with other deletions
      }

      try {
        // Delete audiofiles collection document
        await _firestore.collection('audiofiles').doc(userId).delete();
      } catch (e) {
        debugPrint('Error deleting audiofiles document: $e');
        // Continue with other deletions
      }

      try {
        // Delete notes collection document
        await _firestore.collection('notes').doc(userId).delete();
      } catch (e) {
        debugPrint('Error deleting notes document: $e');
        // Continue with other deletions
      }

      // 4. Delete Firebase Auth account
      await user.delete();

      // 5. Navigate to login screen
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false, // Remove all previous routes
        );
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)?.accountDeletedSuccessfully ?? 'Account deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error deleting account: $e');
      if (mounted) {
        setState(() {
          _isDeletingAccount = false;
        });
        
        String errorMessage = 'Error deleting account';
        if (e.toString().contains('requires-recent-login')) {
          errorMessage = 'For security reasons, please sign in again before deleting your account.';
        } else {
          errorMessage = e.toString().replaceAll('Exception: ', '');
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  final List<SettingModel> settingData = [
    SettingModel(
      logo: "assets/setting/audio.png",
      title: "Default Analysis Settings",
      subTitle: "Auto-deepfake check, voice focus",
    ),
    SettingModel(
      logo: "assets/setting/notification.png",
      title: "Notification",
      subTitle: "Enable/disable result alerts",
    ),
    SettingModel(
      logo: "assets/setting/folder.png",
      title: "Auto Import Recordings",
      subTitle: "Detect files in folder (Android)",
    ),
    SettingModel(
      logo: "assets/setting/light.png",
      title: "Light/Dark Mode",
      subTitle: "App appearance toggle",
    ),
    
  ];

  final List<SettingModel> accountData = [
    SettingModel(
      logo: "assets/setting/sub.png",
      title: "Subscription Plan",
      subTitle: "Upgrade to Pro",
    ),
    SettingModel(
      logo: "assets/setting/email.png",
      title: "Contact Support",
      subTitle: "Help / Feedback",
    ),
  ];
  final List<SettingModel> privacyData = [
    SettingModel(
      logo: "assets/setting/trems.png",
      title: "Terms of Service",
      subTitle: "Legal",
    ),
    SettingModel(
      logo: "assets/setting/privacy black.png",
      title: "Privacy Policy",
      subTitle: "Data use",
    ),
  ];

  late List<bool> switchValues;

  @override
  void initState() {
    super.initState();
    switchValues = List.generate(settingData.length, (index) => false);
    _loadUserData();
  }

  void _showLanguageDialog(BuildContext context, LanguageService languageService) {
    final localizations = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            localizations?.selectLanguage ?? 'Select Language',
            style: const TextStyle(
              fontSize: 18,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.language, color: Color(0xFF3B82F6)),
                title: const Text(
                  'English',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: languageService.currentLocale.languageCode == 'en'
                    ? const Icon(Icons.check, color: Color(0xFF3B82F6))
                    : null,
                onTap: () {
                  languageService.setLanguage(const Locale('en', 'US'));
                  Navigator.of(context).pop();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.language, color: Color(0xFF3B82F6)),
                title: const Text(
                  'Español',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: languageService.currentLocale.languageCode == 'es'
                    ? const Icon(Icons.check, color: Color(0xFF3B82F6))
                    : null,
                onTap: () {
                  languageService.setLanguage(const Locale('es', 'ES'));
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          AppLocalizations.of(context)?.setting ?? 'Setting',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        children: [
          SizedBox(height: 10),
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => EditSetting()),
              );
              // Refresh user data when returning from edit screen
              _loadUserData();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 17),
              decoration: ShapeDecoration(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: BorderSide(width: 1, color: const Color(0xFFE5E7EB)),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                spacing: 10,
                children: [
                  _buildProfileAvatar(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          _isLoadingUser ? 'Loading...' : _userName,
                          style: TextStyle(
                            color: const Color(0xFF4B5563),
                            fontSize: 16,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _isLoadingUser ? 'Loading...' : _userEmail,
                          style: TextStyle(
                            color: const Color(0xFF6B7280),
                            fontSize: 14,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (_subscriptionInfo.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getSubscriptionColor(_subscriptionInfo['status'] as String? ?? 'Free'),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  _getSubscriptionLabel(_subscriptionInfo['status'] as String? ?? 'Free'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if ((_subscriptionInfo['status'] as String? ?? 'Free') == 'Free' ||
                                  ((_subscriptionInfo['isTrial'] as bool? ?? false) && 
                                   (_subscriptionInfo['trialExpired'] as bool? ?? false))) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '${_subscriptionInfo['recordingsLeft'] ?? 0} recordings left',
                                  style: TextStyle(
                                    color: const Color(0xFF6B7280),
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context)?.edit ?? 'Edit',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF3B82F6),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // SizedBox(height: 20),
          // Text(
          //   'APP SETTINGS',
          //   style: TextStyle(
          //     color: const Color(0xFF6B7280),
          //     fontSize: 15,
          //     fontFamily: 'Inter',
          //     fontWeight: FontWeight.w600,
          //     letterSpacing: 0.60,
          //   ),
          // ),
          // SizedBox(height: 9),
          // Container(
          //   decoration: ShapeDecoration(
          //     color: Colors.white,
          //     shape: RoundedRectangleBorder(
          //       side: const BorderSide(width: 1, color: Color(0xFFE5E7EB)),
          //       borderRadius: BorderRadius.circular(12),
          //     ),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: List.generate(settingData.length, (index) {
          //       return Padding(
          //         padding: const EdgeInsets.symmetric(vertical: 6),
          //         child: Column(
          //           children: [
          //             Padding(
          //               padding: const EdgeInsets.only(
          //                 top: 8,
          //                 bottom: 15,
          //                 left: 8,
          //                 right: 8,
          //               ),
          //               child: Row(
          //                 crossAxisAlignment: CrossAxisAlignment.center,
          //                 children: [
          //                   CircleAvatar(
          //                     radius: 24,
          //                     backgroundColor: const Color(0xffDBEAFE),
          //                     child: Image.asset(settingData[index].logo),
          //                   ),
          //                   const SizedBox(width: 15),
          //                   Expanded(
          //                     child: Column(
          //                       crossAxisAlignment: CrossAxisAlignment.start,
          //                       children: [
          //                         Text(
          //                           settingData[index].title,
          //                           style: const TextStyle(
          //                             color: Color(0xFF111827),
          //                             fontSize: 14,
          //                             fontFamily: 'Inter',
          //                             fontWeight: FontWeight.w500,
          //                           ),
          //                         ),
          //                         const SizedBox(height: 4),
          //                         Text(
          //                           settingData[index].subTitle,
          //                           style: const TextStyle(
          //                             color: Color(0xFF6B7280),
          //                             fontSize: 12,
          //                             fontFamily: 'Inter',
          //                             fontWeight: FontWeight.w400,
          //                           ),
          //                         ),
          //                       ],
          //                     ),
          //                   ),
          //                   index == 0 || index == settingData.length - 1
          //                       ? const Icon(
          //                           Icons.arrow_forward_ios_rounded,
          //                           size: 16,
          //                           color: Color(0xff9CA3AF),
          //                         )
          //                       : GestureDetector(
          //                           onTap: () {
          //                             setState(() {
          //                               switchValues[index] =
          //                                   !switchValues[index];
          //                             });
          //                            // if this is the 3rd switch AND it's turned ON
          //                             if (index == 2 && switchValues[index]) {
          //                               Timer( Duration(seconds: 1),
          //                                     () {
          //                                   if (!mounted) return;
          //                                   Navigator.push(
          //                                     context,
          //                                     MaterialPageRoute(builder: (_) => const AutoImport()),
          //                                   );
          //                                 },
          //                               );
          //                             }
          //                           },
          //                           child:
          //                           AnimatedContainer(
          //                             duration: const Duration(
          //                               milliseconds: 200,
          //                             ),
          //                             width: 56,
          //                             height: 32,
          //                             padding: const EdgeInsets.all(4),
          //                             decoration: BoxDecoration(
          //                               borderRadius: BorderRadius.circular(20),
          //                               color: switchValues[index]
          //                                   ? const Color(0xFF3B82F6)
          //                                   : const Color(0xFFE5E7EB),
          //                             ),
          //                             child: AnimatedAlign(
          //                               duration: const Duration(
          //                                 milliseconds: 200,
          //                               ),
          //                               alignment: switchValues[index]
          //                                   ? Alignment.centerRight
          //                                   : Alignment.centerLeft,
          //                               child: Container(
          //                                 width: 24,
          //                                 height: 24,
          //                                 decoration: const BoxDecoration(
          //                                   shape: BoxShape.circle,
          //                                   color: Colors.white,
          //                                 ),
          //                               ),
          //                             ),
          //                           ),
          //                         ),
          //                 ],
          //               ),
          //             ),
          //             index == settingData.length - 1
          //                 ? SizedBox()
          //                 : Divider(
          //                     thickness: 1,
          //                     height: 1,
          //                     color: Color(0xffE5E7EB),
          //                   ),
          //           ],
          //         ),
          //       );
          //     }),
          //   ),
          // ),
          // SizedBox(height: 20),
          // Text(
          //   'ACCOUNT',
          //   style: TextStyle(
          //     color: const Color(0xFF6B7280),
          //     fontSize: 14,
          //     fontFamily: 'Inter',
          //     fontWeight: FontWeight.w600,
          //     letterSpacing: 0.60,
          //   ),
          // ),
          // SizedBox(height: 9),
          // Container(
          //   decoration: ShapeDecoration(
          //     color: Colors.white,
          //     shape: RoundedRectangleBorder(
          //       side: const BorderSide(width: 1, color: Color(0xFFE5E7EB)),
          //       borderRadius: BorderRadius.circular(12),
          //     ),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: List.generate(accountData.length, (index) {
          //       return Padding(
          //         padding: const EdgeInsets.symmetric(vertical: 6),
          //         child: Column(
          //           children: [
          //             GestureDetector(
          //               onTap:(){
          //                 index==0?Navigator.push(context, MaterialPageRoute(builder: (context)=> SubscriptionScreen())):SizedBox();
          //               },
          //               child: Padding(
          //                 padding: const EdgeInsets.only(
          //                   top: 8,
          //                   bottom: 15,
          //                   left: 8,
          //                   right: 8,
          //                 ),
          //                 child: Row(
          //                   crossAxisAlignment: CrossAxisAlignment.center,
          //                   children: [
          //                     CircleAvatar(
          //                       radius: 24,
          //                       backgroundColor: const Color(0xffDBEAFE),
          //                       child: Image.asset(accountData[index].logo),
          //                     ),
          //                     const SizedBox(width: 15),
          //                     Expanded(
          //                       child: Column(
          //                         crossAxisAlignment: CrossAxisAlignment.start,
          //                         children: [
          //                           Text(
          //                           accountData[index].title,
          //                             style: const TextStyle(
          //                               color: Color(0xFF111827),
          //                               fontSize: 14,
          //                               fontFamily: 'Inter',
          //                               fontWeight: FontWeight.w500,
          //                             ),
          //                           ),
          //                           const SizedBox(height: 4),
          //                           Text(
          //                            accountData[index].subTitle,
          //                             style: const TextStyle(
          //                               color: Color(0xFF6B7280),
          //                               fontSize: 12,
          //                               fontFamily: 'Inter',
          //                               fontWeight: FontWeight.w400,
          //                             ),
          //                           ),
          //                         ],
          //                       ),
          //                     ),
          //                     Icon(
          //                       Icons.arrow_forward_ios_rounded,
          //                       size: 16,
          //                       color: Color(0xff9CA3AF),
          //                     ),
          //                   ],
          //                 ),
          //               ),
          //             ),
          //             index == accountData.length - 1
          //                 ? SizedBox()
          //                 : Divider(
          //               thickness: 1,
          //               height: 1,
          //               color: Color(0xffE5E7EB),
          //             ),
          //           ],
          //         ),
          //       );
          //     }),
          //   ),
          // ),

          SizedBox(height: 20),
          Text(
            AppLocalizations.of(context)?.language ?? 'Language',
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              letterSpacing: 0.60,
            ),
          ),
          SizedBox(height: 9),
          Container(
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 1, color: Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Consumer<LanguageService>(
              builder: (context, languageService, _) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: GestureDetector(
                    onTap: () {
                      _showLanguageDialog(context, languageService);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: 8,
                        bottom: 15,
                        left: 8,
                        right: 8,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xffF3F4F6),
                            child: const Icon(
                              Icons.language,
                              color: Color(0xFF3B82F6),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppLocalizations.of(context)?.language ?? 'Language',
                                  style: const TextStyle(
                                    color: Color(0xFF111827),
                                    fontSize: 14,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  languageService.getLanguageName(languageService.currentLocale.languageCode),
                                  style: const TextStyle(
                                    color: Color(0xFF6B7280),
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: Color(0xff9CA3AF),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 20),
          Text(
            AppLocalizations.of(context)?.legal ?? 'LEGAL',
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              letterSpacing: 0.60,
            ),
          ),
          SizedBox(height: 9),
          Container(
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 1, color: Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(privacyData.length, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: GestureDetector(
                    onTap: (){
                      if(index==0){
                        Navigator.push(context, MaterialPageRoute(builder: (context)=>TermOfServices(tabndex: 0,),),);
                      }else{
                        Navigator.push(context, MaterialPageRoute(builder: (context)=>TermOfServices(tabndex: 1,),),);
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 8,
                            bottom: 15,
                            left: 8,
                            right: 8,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: const Color(0xffF3F4F6),
                                child: Image.asset(privacyData[index].logo),
                              ),
                              const SizedBox(width: 15),

                              /// TEXT
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      index == 0
                                          ? (AppLocalizations.of(context)?.termsOfService ?? privacyData[index].title)
                                          : (AppLocalizations.of(context)?.privacyPolicy ?? privacyData[index].title),
                                      style: const TextStyle(
                                        color: Color(0xFF111827),
                                        fontSize: 14,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      privacyData[index].subTitle,
                                      style: const TextStyle(
                                        color: Color(0xFF6B7280),
                                        fontSize: 12,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: Color(0xff9CA3AF),
                              ),
                            ],
                          ),
                        ),
                        index == privacyData.length - 1
                            ? SizedBox()
                            : Divider(
                                thickness: 1,
                                height: 1,
                                color: Color(0xffE5E7EB),
                              ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(height: 20),
          RoundButton(
            title: AppLocalizations.of(context)?.logout ?? "Logout",
            onTap: _logout,
          ),
          SizedBox(height: 16),
          GestureDetector(
            onTap: _isDeletingAccount ? null : _deleteAccount,
            child: _isDeletingAccount
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEF4444)),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context)?.deletingAccount ?? 'Deleting Account...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : Text(
                    AppLocalizations.of(context)?.deleteAccountPermanently ?? 'Delete Account Permanently',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
          SizedBox(height: 32),
        ],
      ),
    );
  }
}

class SettingModel {
  final String logo;
  final String title;
  final String subTitle;

  SettingModel({
    required this.logo,
    required this.title,
    required this.subTitle,
  });
}
