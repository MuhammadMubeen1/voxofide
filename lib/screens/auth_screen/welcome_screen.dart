import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/login_screen.dart';
import 'package:voxofide/screens/auth_screen/signup_screen.dart';
import 'package:voxofide/widgets/round_button.dart';
import 'package:voxofide/localization/app_localizations.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Spacer(),
              Image(image: AssetImage("assets/Adobe Express - file 1.png")),
              SizedBox(height: 24),
              Text(
                AppLocalizations.of(context)?.welcomeToVoxofied ?? 'Welcome to Voxofied',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1F1F1F),
                  fontSize: 20,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)?.welcomeDescription ?? 'Analyze voice recordings for mood, tension and trust signals.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 130),
              RoundButton(
                title: AppLocalizations.of(context)?.signUp ?? "Sign Up",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SignUpScreen()),
                  );
                },
              ),
              SizedBox(height: 16),
              // Sign In button (outlined style)
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: Container(
                  height: 40,
                  width: double.infinity,
                  decoration: ShapeDecoration(
                    color: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(35),
                      side: const BorderSide(
                        color: Color(0xFF007AFF),
                        width: 1.5,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context)?.signIn ?? 'Sign In',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF007AFF),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 32),
              Text(
                AppLocalizations.of(context)?.learnHowItWorks ?? 'Learn how it works',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
