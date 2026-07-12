import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;  // ← TAMBAHKAN TargetPlatform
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
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // ==================== ANDROID ====================
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:android:ffc9791795eb2aa759ba9e',
  );

  // ==================== WEB ====================
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:web:ffc9791795eb2aa759ba9e',
  );

  // ==================== iOS ====================
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:ios:ffc9791795eb2aa759ba9e',
  );

  // ==================== macOS ====================
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:ios:ffc9791795eb2aa759ba9e',
  );

  // ==================== WINDOWS ====================
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:web:ffc9791795eb2aa759ba9e',
  );

  // ==================== LINUX ====================
  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyBeaJyxsgF2kr0Y8p5JeUBES_nFvfhrTIw',
    authDomain: 'medsupportapp.firebaseapp.com',
    projectId: 'medsupportapp',
    storageBucket: 'medsupportapp.firebasestorage.app',
    messagingSenderId: '766608212923',
    appId: '1:766608212923:web:ffc9791795eb2aa759ba9e',
  );
}