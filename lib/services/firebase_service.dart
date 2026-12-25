import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Inisialisasi Firebase sekali saat aplikasi dibuka.
///
/// Bila konfigurasi belum diisi (lihat `lib/firebase_options.dart`) atau
/// platform tidak mendukung (mis. Windows desktop), aplikasi tetap berjalan
/// memakai penyimpanan lokal cadangan (SharedPreferences).
class FirebaseService {
  FirebaseService._();

  static bool _initialized = false;
  static bool _available = false;

  /// True bila Firebase berhasil diinisialisasi dan siap dipakai.
  static bool get isAvailable => _available;

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (!_platformSupported || !_hasRealConfiguration) return;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _available = true;
    } catch (error) {
      debugPrint('Firebase tidak dapat diinisialisasi: $error');
      _available = false;
    }
  }

  static bool get _platformSupported {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  static bool get _hasRealConfiguration {
    try {
      return !DefaultFirebaseOptions.currentPlatform.projectId.startsWith(
        'GANTI_',
      );
    } catch (_) {
      return false;
    }
  }

  /// Kembalikan status awal — hanya untuk pengujian.
  @visibleForTesting
  static void resetForTest() {
    _initialized = false;
    _available = false;
  }
}
