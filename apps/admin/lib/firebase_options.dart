import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default FirebaseOptions for CleftTune Admin Dashboard
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;

      case TargetPlatform.iOS:
        throw UnsupportedError(
          'iOS is not configured yet.',
        );

      case TargetPlatform.macOS:
        throw UnsupportedError(
          'macOS is not configured yet.',
        );

      case TargetPlatform.windows:
        throw UnsupportedError(
          'Windows is not configured yet.',
        );

      case TargetPlatform.linux:
        throw UnsupportedError(
          'Linux is not configured yet.',
        );

      default:
        throw UnsupportedError(
          'This platform is not supported.',
        );
    }
  }

  /// WEB FIREBASE CONFIG
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD4WgyLRN-Ilzwy95_G_rkRqaEX2Yw5VEE',
    appId: '1:437272787574:web:25dbdd8a74587315637d57',
    messagingSenderId: '437272787574',
    projectId: 'voicemate-c74ef',
    authDomain: 'voicemate-c74ef.firebaseapp.com',
    storageBucket: 'voicemate-c74ef.firebasestorage.app',
    measurementId: 'G-PPBQ2WJM3G',
  );

  /// ANDROID FIREBASE CONFIG
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD9lgM6F2qU5oMBytqy_H-I0tXn1nIE8SY',
    appId: '1:756813986418:android:c008f4b3a17fd5e67620eb',
    messagingSenderId: '756813986418',
    projectId: 'appcleft2026-55337',
    storageBucket: 'appcleft2026-55337.firebasestorage.app',
  );
}