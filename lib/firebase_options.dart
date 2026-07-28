// File generated using FlutterFire CLI.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBwP196uFQVlMNE-CrVO1E6FBmV0VC2vEs',
    appId: '1:327594664716:web:794cdc2aaddbd3497b1f29',
    messagingSenderId: '327594664716',
    projectId: 'voxofied-be8ca',
    authDomain: 'voxofied-be8ca.firebaseapp.com',
    storageBucket: 'voxofied-be8ca.firebasestorage.app',
    measurementId: 'G-NYXT8QP4HR',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBVRSh7IdAXXCNPIbuniX4KDrAOKJYRITw',
    appId: '1:327594664716:android:4e42f36dfe1fdef27b1f29',
    messagingSenderId: '327594664716',
    projectId: 'voxofied-be8ca',
    storageBucket: 'voxofied-be8ca.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCG5OaD3C_GgZf_sRqpbPXwzOokpq6teVg',
    appId: '1:327594664716:ios:f4d9282a8e77a8957b1f29',
    messagingSenderId: '327594664716',
    projectId: 'voxofied-be8ca',
    storageBucket: 'voxofied-be8ca.firebasestorage.app',
    iosBundleId: 'com.example.voxofide',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCG5OaD3C_GgZf_sRqpbPXwzOokpq6teVg',
    appId: '1:327594664716:ios:f4d9282a8e77a8957b1f29',
    messagingSenderId: '327594664716',
    projectId: 'voxofied-be8ca',
    storageBucket: 'voxofied-be8ca.firebasestorage.app',
    iosBundleId: 'com.example.voxofide',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBwP196uFQVlMNE-CrVO1E6FBmV0VC2vEs',
    appId: '1:327594664716:web:cb595bedcd763a1b7b1f29',
    messagingSenderId: '327594664716',
    projectId: 'voxofied-be8ca',
    authDomain: 'voxofied-be8ca.firebaseapp.com',
    storageBucket: 'voxofied-be8ca.firebasestorage.app',
    measurementId: 'G-VN4CR8Y3BR',
  );

}
