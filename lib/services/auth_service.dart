import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_service.dart';

/// Hasil operasi login/pendaftaran.
class AuthResult {
  final bool success;
  final String? error;

  const AuthResult.success() : success = true, error = null;

  const AuthResult.failure(this.error) : success = false;
}

/// Layanan akun pengguna.
///
/// - Bila Firebase aktif: memakai Firebase Authentication (email/password)
///   dan menyimpan profil ke Cloud Firestore (`users/{uid}`).
/// - Bila Firebase belum dikonfigurasi (desktop/pengujian): memakai
///   penyimpanan lokal SharedPreferences seperti sebelumnya.
class AuthService {
  static const _keyIsRegistered = 'is_registered';
  static const _keyIsLoggedIn = 'is_logged_in';
  static const _keyName = 'user_name';
  static const _keyEmail = 'user_email';
  static const _keyPhone = 'user_phone';
  static const _keyPassword = 'user_password';

  static FirebaseAuth? get _auth =>
      FirebaseService.isAvailable ? FirebaseAuth.instance : null;

  static FirebaseFirestore? get _db =>
      FirebaseService.isAvailable ? FirebaseFirestore.instance : null;

  /// True bila akun dikelola oleh Firebase.
  static bool get usesFirebase => _auth != null;

  /// Daftar akun baru. Saat berhasil pengguna otomatis dalam keadaan login.
  static Future<AuthResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final auth = _auth;
    if (auth != null) {
      try {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = credential.user;
        if (user != null) {
          // Akun sudah dibuat. Kegagalan menyimpan profil tidak boleh
          // membatalkan pendaftaran.
          try {
            await user.updateDisplayName(name);
          } catch (error) {
            debugPrint('Gagal menyimpan nama pengguna: $error');
          }
          final db = _db;
          if (db != null) {
            try {
              await db.collection('users').doc(user.uid).set({
                'name': name,
                'email': email.trim(),
                'phone': phone,
                'createdAt': FieldValue.serverTimestamp(),
              });
            } catch (error) {
              debugPrint('Gagal menyimpan profil pengguna: $error');
            }
          }
        }
        return const AuthResult.success();
      } on FirebaseAuthException catch (error) {
        return AuthResult.failure(_firebaseMessage(error));
      } catch (error) {
        return AuthResult.failure('Pendaftaran gagal: $error');
      }
    }

    // Cadangan lokal (tanpa Firebase). Satu perangkat hanya menyimpan satu
    // akun, jadi email lain tidak boleh diam-diam menimpa akun yang ada.
    final prefs = await SharedPreferences.getInstance();
    final existingEmail = prefs.getString(_keyEmail);
    if (existingEmail != null &&
        existingEmail.toLowerCase() == email.trim().toLowerCase()) {
      return const AuthResult.failure('Email sudah terdaftar. Silakan masuk.');
    }
    await saveRegisterData(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );
    return const AuthResult.success();
  }

  /// Masuk dengan email dan password.
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth != null) {
      try {
        await auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return const AuthResult.success();
      } on FirebaseAuthException catch (error) {
        return AuthResult.failure(_firebaseMessage(error));
      } catch (error) {
        return AuthResult.failure('Login gagal: $error');
      }
    }

    // Cadangan lokal: cocokkan dengan data pendaftaran tersimpan.
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString(_keyEmail);
    final savedPassword = prefs.getString(_keyPassword);
    if (savedEmail != null &&
        email.trim().toLowerCase() == savedEmail.toLowerCase() &&
        password == savedPassword) {
      await prefs.setBool(_keyIsLoggedIn, true);
      return const AuthResult.success();
    }
    return const AuthResult.failure('Email atau password salah');
  }

  /// Simpan data pendaftaran ke perangkat (hanya dipakai tanpa Firebase).
  static Future<void> saveRegisterData({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsRegistered, true);
    await prefs.setBool(_keyIsLoggedIn, true); // Auto-login setelah daftar
    await prefs.setString(_keyName, name);
    await prefs.setString(_keyEmail, email.trim());
    await prefs.setString(_keyPhone, phone);
    await prefs.setString(_keyPassword, password);
  }

  /// Periksa apakah pengguna sudah pernah mendaftar di perangkat ini.
  /// Dengan Firebase, akun bisa ada di perangkat lain, jadi layar login
  /// yang ditampilkan.
  static Future<bool> isRegistered() async {
    if (_auth != null) return true;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsRegistered) ?? false;
  }

  /// Periksa apakah pengguna sedang login (sesi aktif).
  static Future<bool> isLoggedIn() async {
    final auth = _auth;
    if (auth != null) return await _restoredUser(auth) != null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  /// Tunggu sesi Firebase tersimpan selesai dipulihkan. Di beberapa
  /// platform `currentUser` masih null sesaat setelah aplikasi dibuka.
  static Future<User?> _restoredUser(FirebaseAuth auth) async {
    final current = auth.currentUser;
    if (current != null) return current;
    try {
      return await auth.authStateChanges().first.timeout(
        const Duration(seconds: 3),
      );
    } catch (_) {
      return auth.currentUser;
    }
  }

  /// Ambil email pengguna yang tersimpan.
  static Future<String?> getEmail() async {
    final auth = _auth;
    if (auth != null) return auth.currentUser?.email;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail);
  }

  /// Password tidak pernah disimpan saat memakai Firebase.
  static Future<String?> getPassword() async {
    if (_auth != null) return null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPassword);
  }

  /// Ambil nama pengguna yang tersimpan.
  static Future<String?> getName() async {
    final auth = _auth;
    if (auth != null) {
      final user = auth.currentUser;
      if (user == null) return null;
      final displayName = user.displayName;
      if (displayName != null && displayName.trim().isNotEmpty) {
        return displayName;
      }
      // Nama belum tersimpan di Auth: ambil dari profil Firestore.
      try {
        final profile = await _db?.collection('users').doc(user.uid).get();
        return profile?.data()?['name'] as String?;
      } catch (_) {
        return null;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyName);
  }

  /// Tandai pengguna sebagai sudah login (hanya cadangan lokal).
  static Future<void> setLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
  }

  /// Logout — akhiri sesi Firebase dan hapus sesi lokal.
  static Future<void> logout() async {
    await _auth?.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
  }

  /// Hapus semua data pendaftaran dan sesi (reset total).
  static Future<void> clearAllData() async {
    await _auth?.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsRegistered);
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyName);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyPhone);
    await prefs.remove(_keyPassword);
  }

  /// Kirim email untuk mengatur ulang password (hanya dengan Firebase).
  static Future<AuthResult> sendPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) {
      return const AuthResult.failure(
        'Reset password hanya tersedia saat Firebase aktif.',
      );
    }
    if (email.trim().isEmpty) {
      return const AuthResult.failure('Isi email terlebih dahulu');
    }
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult.success();
    } on FirebaseAuthException catch (error) {
      return AuthResult.failure(_firebaseMessage(error));
    } catch (error) {
      return AuthResult.failure('Gagal mengirim email reset: $error');
    }
  }

  /// Ubah pesan error Firebase menjadi kalimat yang mudah dipahami.
  static String _firebaseMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
        return 'Akun belum terdaftar. Silakan daftar dulu.';
      case 'invalid-credential':
      case 'wrong-password':
        return 'Email atau password salah';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Password minimal 6 karakter';
      case 'invalid-email':
        return 'Format email tidak valid';
      case 'operation-not-allowed':
        return 'Login email/password belum diaktifkan di Firebase';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return error.message ?? 'Terjadi kesalahan (${error.code})';
    }
  }
}
