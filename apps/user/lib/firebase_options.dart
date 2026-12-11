import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default FirebaseOptions for your app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'This platform is not configured for Firebase yet.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD4WgyLRN-Ilzwy95_G_rkRqaEX2Yw5VEE',
    appId: '1:437272787574:web:aa5d50624444c09c637d57',
    messagingSenderId: '437272787574',
    projectId: 'voicemate-c74ef',
    authDomain: 'voicemate-c74ef.firebaseapp.com',
    storageBucket: 'voicemate-c74ef.firebasestorage.app',
    measurementId: 'G-PDCRLYZGYV',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBNVbU4d9e66ZSLNIjETtdneVX8xJuU-zc',
    appId: '1:437272787574:android:ac4bc43bc26965f4637d57',
    messagingSenderId: '437272787574',
    projectId: 'voicemate-c74ef',
    storageBucket: 'voicemate-c74ef.firebasestorage.app',
  );
}
