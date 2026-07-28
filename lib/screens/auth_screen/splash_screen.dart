import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voxofide/screens/main_nav_screen.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/screens/auth_screen/welcome_screen.dart';
import 'package:voxofide/screens/auth_screen/login_screen.dart';
import 'package:voxofide/screens/auth_screen/audio_access_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _goNext();
  }

  Future<void> _goNext() async {
    // show logo for 4s
    Timer(const Duration(seconds: 4), () async {
      if (!mounted) return;

      // Check if user is first time
      final prefs = await SharedPreferences.getInstance();
      final isFirstTime = prefs.getBool('is_first_time') ?? true;

      if (isFirstTime) {
        // First time user - route to welcome screen
        prefs.setBool('is_first_time', false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        );
      } else {
        // Not first time - check if user is logged in
        final user = _authService.currentUser;

        if (user == null) {
          // User not logged in - route to login screen directly
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        } else {
          // User is logged in - check permissions and audio files
          await _routeReturningUser();
        }
      }
    });
  }

  Future<void> _routeReturningUser() async {
    if (!mounted) return;

    // Check permission status
    PermissionStatus permissionStatus;
    try {
      permissionStatus = await Permission.audio.status;
      if (!permissionStatus.isGranted && !permissionStatus.isLimited) {
        permissionStatus = await Permission.storage.status;
      }
    } catch (e) {
      permissionStatus = await Permission.storage.status;
    }

    // Check if permission is granted
    final hasPermission =
        permissionStatus.isGranted || permissionStatus.isLimited;

    if (!hasPermission) {
      // Permission not granted - route to audio access screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AudioAccessScreen()),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Image.asset("assets/Voxofied 1.png")));
  }
}
