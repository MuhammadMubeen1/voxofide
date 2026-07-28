import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/audio_access_screen.dart';

import '../../widgets/round_button.dart';

class FewThingsScreen extends StatefulWidget {
  const FewThingsScreen({super.key});

  @override
  State<FewThingsScreen> createState() => _FewThingsScreenState();
}

class _FewThingsScreenState extends State<FewThingsScreen> {
  bool _value = false;
  String? _errorMessage;

  void _handleContinue() {
    if (_value) {
      // Checkbox is checked - proceed to next screen
      setState(() {
        _errorMessage = null;
      });
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AudioAccessScreen()),
      );
    } else {
      // Checkbox is not checked - show note
      setState(() {
        _errorMessage = 'Please read and agree to the terms to continue';
      });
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
            Center(
              child: Text(
                'A few things before we start',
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
                  'Voxofied analyzes voice to detect mood, tension and reliability patterns. Please use this app only with recordings you have the right to use',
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
            SizedBox(height: 160),
            Opacity(
              opacity: 0.66,
              child: Text(
                '1 . Not a lie detector',
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 8),
            Opacity(
              opacity: 0.66,
              child: Text(
                '2 . Only analyze recordings you’re allowed to use',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 8),
            Opacity(
              opacity: 0.66,
              child: Text(
                '3 . Analysis is not 100% accurate',
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _value = !_value;
                      // Clear error message when checkbox is checked
                      if (_value) {
                        _errorMessage = null;
                      }
                    });
                  },
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: const Color(0xFF007AFF),
                        width: 1.5,
                      ),
                    ),
                    child: _value
                        ? const Icon(
                            Icons.check,
                            size: 14,
                            color: Color(0xFF007AFF),
                          )
                        : null,
                  ),
                ),
                SizedBox(width: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'I’ve read and ',
                        style: TextStyle(
                          color: const Color(0xFF666666),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(
                        text: 'agree',
                        style: TextStyle(
                          color: const Color(0xFF007AFF),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(
                        text: ' to these terms.',
                        style: TextStyle(
                          color: const Color(0xFF666666),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(height: _errorMessage != null ? 110 : 130),
            RoundButton(
              title: "Continue",
              onTap: _handleContinue,
            ),
            SizedBox(height: 32),
            Center(
              child: Text(
                'View full terms',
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
        ),
      ),
    );
  }
}
