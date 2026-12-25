import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart.dart';
import 'firebase_service.dart';

/// Menyimpan isi keranjang belanja.
///
/// - Pengguna yang login ke Firebase: Cloud Firestore (`carts/{uid}`).
/// - Tamu atau tanpa Firebase: penyimpanan lokal (SharedPreferences),
///   sehingga keranjang tidak hilang saat aplikasi ditutup.
class CartService {
  static const _localKey = 'cart_lines';

  DocumentReference<Map<String, dynamic>>? get _doc {
    if (!FirebaseService.isAvailable) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('carts').doc(uid);
  }

  /// Muat keranjang tersimpan (kosong bila belum ada data).
  Future<List<CartLine>> load() async {
    final doc = _doc;
    if (doc == null) return _loadLocal();
    try {
      final snapshot = await doc.get();
      return _parse(snapshot.data()?['lines']);
    } catch (error) {
      debugPrint('Gagal memuat keranjang: $error');
      return const [];
    }
  }

  /// Simpan keranjang; dipanggil setiap ada perubahan.
  Future<void> save(List<CartLine> lines) async {
    final encoded = lines.map((line) => line.toJson()).toList();
    final doc = _doc;
    if (doc == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localKey, jsonEncode(encoded));
      return;
    }
    try {
      await doc.set({
        'lines': encoded,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      // Offline / tanpa izin: perubahan tetap ada di memori aplikasi.
      debugPrint('Gagal menyimpan keranjang: $error');
    }
  }

  Future<List<CartLine>> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localKey);
      if (raw == null) return const [];
      return _parse(jsonDecode(raw));
    } catch (error) {
      debugPrint('Keranjang lokal rusak, diabaikan: $error');
      return const [];
    }
  }

  List<CartLine> _parse(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => CartLine.fromJson(Map<String, dynamic>.from(item)))
        .where((line) => line.product.name.isNotEmpty)
        .toList();
  }
}
