import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voxofide/screens/main_nav_screen.dart';
import '../../widgets/round_button.dart';

class AudioAccessScreen extends StatefulWidget {
  const AudioAccessScreen({super.key});

  @override
  State<AudioAccessScreen> createState() => _AudioAccessScreenState();
}

class _AudioAccessScreenState extends State<AudioAccessScreen> {
  Future<void> _requestAudioPermission() async {
    // Request appropriate permission based on Android version
    // For Android 13+ (API 33+), use READ_MEDIA_AUDIO
    // For older versions, use READ_EXTERNAL_STORAGE
    PermissionStatus status;

    // Try audio permission first (Android 13+)
    // permission_handler will handle the correct permission based on Android version
    status = await Permission.audio.request();

    // If audio permission is not granted and not limited, try storage permission (for older Android)
    if (!status.isGranted && !status.isLimited) {
      status = await Permission.storage.request();
    }

    if (status.isGranted) {
      // Save permission status locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('audio_permission_granted', true);

      // Mark onboarding as completed
      await prefs.setBool('is_first_time', false);

      // Navigate to appropriate screen based on saved files
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainNavScreen()),
        );
      }
    } else if (status.isPermanentlyDenied) {
      // Show dialog to open app settings
      if (mounted) {
        _showPermissionDeniedDialog();
      }
    } else {
      // Permission denied, show message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Audio permission is required to import audio files'),
          ),
        );
      }
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Permission Required'),
          content: const Text(
            'Audio permission is required to import audio files. Please enable it in app settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _skipPermission() async {
    // Save that user skipped the permission
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('audio_permission_skipped', true);

    // Mark onboarding as completed
    await prefs.setBool('is_first_time', false);

    // Navigate to appropriate screen based on saved files
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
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
            Spacer(),
            Center(child: Image.asset("assets/sound waveform.png")),
            Center(
              child: Text(
                'Allow access to audio files',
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
            Center(
              child: Opacity(
                opacity: 0.66,
                child: Text(
                  'We only analyze audio locally or securely on our servers',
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

            SizedBox(height: 130),
            RoundButton(
              title: "Allow Access",
              onTap: () async {
                await _requestAudioPermission();
              },
            ),
            SizedBox(height: 32),
            Center(
              child: GestureDetector(
                onTap: () async {
                  await _skipPermission();
                },
                child: Text(
                  'Skip for now',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF666666),
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
