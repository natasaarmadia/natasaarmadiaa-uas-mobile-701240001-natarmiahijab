import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Konfigurasi Firebase untuk aplikasi Natarmia Hijab.
///
/// File ini masih berupa template. Cara mengisinya:
/// 1. Buat proyek di https://console.firebase.google.com
/// 2. Jalankan `flutterfire configure` di folder proyek (butuh Firebase CLI),
///    lalu file ini akan dibuat ulang otomatis dengan konfigurasi asli.
///
/// Atau isi manual nilai di bawah dari Firebase Console →
/// Project settings → Your apps. Selama nilai masih berawalan `GANTI_`,
/// aplikasi otomatis memakai penyimpanan lokal cadangan.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      default:
        throw UnsupportedError('Firebase belum didukung di platform ini.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDki_JH9itTHL87xTnrC_qoibAcGJyIXXE',
    appId: '1:621992515797:android:f35661dbe405a99bbe6a5c',
    messagingSenderId: '621992515797',
    projectId: 'natarmia-hijab',
    storageBucket: 'natarmia-hijab.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'GANTI_API_KEY_IOS',
    appId: 'GANTI_APP_ID_IOS',
    messagingSenderId: 'GANTI_MESSAGING_SENDER_ID',
    projectId: 'GANTI_PROJECT_ID',
    storageBucket: 'GANTI_STORAGE_BUCKET',
    iosBundleId: 'com.example.natarmiaHijab',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'GANTI_API_KEY_MACOS',
    appId: 'GANTI_APP_ID_MACOS',
    messagingSenderId: 'GANTI_MESSAGING_SENDER_ID',
    projectId: 'GANTI_PROJECT_ID',
    storageBucket: 'GANTI_STORAGE_BUCKET',
    iosBundleId: 'com.example.natarmiaHijab',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'GANTI_API_KEY_WEB',
    appId: 'GANTI_APP_ID_WEB',
    messagingSenderId: 'GANTI_MESSAGING_SENDER_ID',
    projectId: 'GANTI_PROJECT_ID',
    authDomain: 'GANTI_PROJECT_ID.firebaseapp.com',
    storageBucket: 'GANTI_STORAGE_BUCKET',
  );
}
