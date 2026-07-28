import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:voxofide/screens/auth_screen/splash_screen.dart';
import 'package:voxofide/screens/admin/admin_login_screen.dart';
import 'package:voxofide/services/language_service.dart';
import 'package:voxofide/services/api_key_sync_service.dart';
import 'package:voxofide/localization/app_localizations.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // Sync API key from Firestore to SharedPreferences on app start
    final apiKeySync = ApiKeySyncService();
    await apiKeySync.syncApiKeyFromFirestore();
  } catch (e) {
    debugPrint('Error initializing Firebase: $e');
  }

  // Don't set orientation at startup - let DeviceTypeSelector handle it
  // This allows proper TV detection before forcing orientation

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // Transparent background
      statusBarIconBrightness: Brightness.light, // ✅ Android icons white
      statusBarBrightness: Brightness.light, // ✅ iOS icons white
    ),
  );



   try {
    Stripe.publishableKey =
        const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
    await Stripe.instance.applySettings();
    print("✅ Stripe initialized successfully");
  } catch (e) {
    print("⚠️ Stripe initialization failed: $e");
    print("⚠️ Payment features will be disabled");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LanguageService(),
      child: Consumer<LanguageService>(
        builder: (context, languageService, _) {
          return MaterialApp(
            title: 'Voxofide',
            theme: ThemeData(
              scaffoldBackgroundColor: Colors.white,
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.white),
            ),
            debugShowCheckedModeBanner: false,
            locale: languageService.currentLocale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', 'US'),
              Locale('es', 'ES'),
            ],
            home: kIsWeb ? const AdminLoginScreen() : SplashScreen(),
          );
        },
      ),
    );
  }
}
