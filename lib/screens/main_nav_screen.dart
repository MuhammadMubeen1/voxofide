import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/mood_screen/view_recording_screen.dart';
import 'package:voxofide/screens/setting/setting_screen.dart';
import 'package:voxofide/localization/app_localizations.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;


  final List<Widget> _screens = [
    const AudioImportScreen(),
    const ViewRecordingScreen(),
    const SettingScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF007AFF),
        unselectedItemColor: const Color(0xFF666666),
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: 'Inter',
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          fontFamily: 'Inter',
        ),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.upload_file_outlined),
            activeIcon: const Icon(Icons.upload_file),
            label: AppLocalizations.of(context)?.importAudio ?? 'Import Audio',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.library_music_outlined),
            activeIcon: const Icon(Icons.library_music),
            label: AppLocalizations.of(context)?.recordings ?? 'Recordings',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings_outlined),
            activeIcon: const Icon(Icons.settings),
            label: AppLocalizations.of(context)?.settings ?? 'Settings',
          ),
        ],
      ),
    );
  }
}

