import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/few_things_screen.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/widgets/reusable_textformfield.dart';
import 'package:voxofide/widgets/round_button.dart';
import 'package:voxofide/screens/auth_screen/signup_screen.dart';
import 'package:voxofide/screens/auth_screen/forgot_password_screen.dart';
import 'package:voxofide/localization/app_localizations.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _authService.signInWithEmailPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      // Navigate to audio import screen after successful login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const FewThingsScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 100),
                // Title
                Text(
                  AppLocalizations.of(context)?.welcomeBack ?? 'Welcome Back',
                  style: const TextStyle(
                    color: Color(0xFF1F1F1F),
                    fontSize: 28,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)?.signInToContinue ?? 'Sign in to continue',
                  style: const TextStyle(
                    color: Color(0xFF666666),
                    fontSize: 16,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 48),
                // Email field
                ReusableTextForm(
                  controller: _emailController,
                  hintText: AppLocalizations.of(context)?.email ?? 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return AppLocalizations.of(context)?.pleaseEnterEmail ?? 'Please enter your email';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return AppLocalizations.of(context)?.pleaseEnterValidEmail ?? 'Please enter a valid email';
                    }
                    return null;
                  },
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: Color(0xFF666666),
                  ),
                ),
                const SizedBox(height: 20),
                // Password field
                ReusableTextForm(
                  controller: _passwordController,
                  hintText: AppLocalizations.of(context)?.password ?? 'Password',
                  obscureText: _obscurePassword,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return AppLocalizations.of(context)?.pleaseEnterPassword ?? 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return AppLocalizations.of(context)?.passwordMinLength ?? 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                  prefixIcon: const Icon(
                    Icons.lock_outlined,
                    color: Color(0xFF666666),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFF666666),
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // Forgot password (optional)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordScreen(),
                        ),
                      );
                    },
                    child: Text(
                      AppLocalizations.of(context)?.forgotPassword ?? 'Forgot Password?',
                      style: const TextStyle(
                        color: Color(0xFF007AFF),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Login button
                _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF007AFF),
                        ),
                      )
                    : RoundButton(
                        title: AppLocalizations.of(context)?.signIn ?? 'Sign In',
                        onTap: _handleLogin,
                      ),
                const SizedBox(height: 24),
                // Sign up link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppLocalizations.of(context)?.dontHaveAccount ?? "Don't have an account? ",
                      style: const TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignUpScreen(),
                          ),
                        );
                      },
                      child: Text(
                        AppLocalizations.of(context)?.signUp ?? 'Sign Up',
                        style: const TextStyle(
                          color: Color(0xFF007AFF),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

