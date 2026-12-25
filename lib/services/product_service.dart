import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import 'firebase_service.dart';

/// Gagal menyimpan perubahan produk (mis. tidak punya izin tulis).
class ProductSaveException implements Exception {
  final String message;
  const ProductSaveException(this.message);

  @override
  String toString() => message;
}

/// Sumber data produk katalog yang dipakai bersama antar layar.
///
/// - Bila Firebase aktif: tersimpan permanen di Cloud Firestore
///   (koleksi `products`) dan diperbarui realtime antar perangkat.
/// - Bila belum dikonfigurasi (desktop/pengujian): tersimpan lokal melalui
///   SharedPreferences (JSON).
class ProductRepository extends ChangeNotifier {
  ProductRepository._();

  static final ProductRepository instance = ProductRepository._();

  /// Versi katalog bawaan. Naikkan setiap menambah produk ke [dummyProducts]
  /// lalu catat versinya di [_introducedIn], agar produk baru itu juga
  /// ditambahkan ke katalog yang sudah tersimpan sebelumnya.
  static const catalogVersion = 2;

  /// Versi katalog saat setiap produk bawaan pertama kali ditambahkan.
  static const Map<int, int> _introducedIn = {1: 1, 2: 1, 3: 2, 4: 2};

  static const _storageKey = 'products';
  static const _versionKey = 'products_catalog_version';
  static const _collection = 'products';
  static const _metaDoc = 'meta/catalog';

  /// Batas tunggu konfirmasi server Firestore. Bila lewat (mis. offline),
  /// perubahan tetap antre dan dikirim otomatis saat online.
  static const _writeTimeout = Duration(seconds: 8);

  List<Product> _products = [];

  /// Produk bawaan baru yang belum tertulis ke Firestore (mis. dibuka tamu
  /// yang tidak punya izin tulis). Hanya ditampilkan, tidak disimpan.
  List<Product> _pendingSeeds = const [];
  List<Product> _remote = const [];

  bool _loaded = false;
  bool _seeding = false;
  bool _migrationChecked = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  List<Product> get products => List.unmodifiable(_products);
  bool get isLoaded => _loaded;

  /// Daftar kategori unik sesuai urutan kemunculan.
  List<String> get categories {
    final result = <String>[];
    for (final product in _products) {
      final category = product.category.trim();
      if (category.isNotEmpty && !result.contains(category)) {
        result.add(category);
      }
    }
    return result;
  }

  Product? byId(int id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  FirebaseFirestore? get _firestore =>
      FirebaseService.isAvailable ? FirebaseFirestore.instance : null;

  /// Muat produk (sekali saja).
  /// Jika belum pernah ada data, isi dengan data awal [dummyProducts].
  Future<void> load() async {
    if (_loaded) return;

    final firestore = _firestore;
    if (firestore == null) {
      await _loadLocal();
      return;
    }

    _subscription ??= firestore
        .collection(_collection)
        .snapshots()
        .listen(
          (snapshot) => _onSnapshot(firestore, snapshot),
          onError: (Object error) {
            debugPrint('Gagal memuat produk dari Firestore: $error');
            // Firestore belum bisa diakses (mis. aturan belum dipasang):
            // tampilkan katalog contoh agar aplikasi tidak kosong.
            if (!_loaded) _useFallbackCatalog();
          },
        );
  }

  void _useFallbackCatalog() {
    _products = List.of(dummyProducts);
    _loaded = true;
    notifyListeners();
  }

  Future<void> _onSnapshot(
    FirebaseFirestore firestore,
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    if (snapshot.docs.isEmpty && !_loaded) {
      await _seedCatalog(firestore);
      return; // snapshot berikutnya memuat data hasil seed
    }

    _remote = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = int.tryParse(doc.id) ?? (data['id'] as num?)?.toInt() ?? 0;
      return Product.fromJson(data);
    }).toList();
    _rebuild();

    if (!_migrationChecked) {
      _migrationChecked = true;
      unawaited(_migrateRemote(firestore));
    }
  }

  void _rebuild() {
    final ids = _remote.map((product) => product.id).toSet();
    _products = [
      ..._remote,
      ..._pendingSeeds.where((product) => !ids.contains(product.id)),
    ]..sort((a, b) => a.id.compareTo(b.id));
    _loaded = true;
    notifyListeners();
  }

  /// Isi katalog Firestore dengan produk awal satu kali saja.
  Future<void> _seedCatalog(FirebaseFirestore firestore) async {
    if (_seeding) return;
    _seeding = true;
    try {
      final meta = await firestore.doc(_metaDoc).get();
      if (!meta.exists) {
        final batch = firestore.batch();
        for (final product in dummyProducts) {
          batch.set(
            firestore.collection(_collection).doc('${product.id}'),
            product.toJson(),
          );
        }
        batch.set(firestore.doc(_metaDoc), {
          'seededAt': FieldValue.serverTimestamp(),
          'version': catalogVersion,
        });
        await batch.commit().timeout(_writeTimeout);
        _migrationChecked = true;
        return;
      }

      // Katalog memang kosong (semua produk pernah dihapus).
      _migrationChecked = true;
      _remote = const [];
      _rebuild();
    } catch (error) {
      debugPrint('Gagal mengisi katalog awal: $error');
      // Tanpa akses tulis (mis. tamu / aturan Firestore belum dipasang):
      // tampilkan katalog contoh agar aplikasi tidak kosong.
      if (!_loaded) _useFallbackCatalog();
    } finally {
      _seeding = false;
    }
  }

  /// Produk bawaan yang diperkenalkan setelah [version] dan belum ada di
  /// [current]. Id yang sudah dipakai produk lain diberi id baru.
  List<Product> _missingSeeds(List<Product> current, int version) {
    final usedIds = current.map((product) => product.id).toSet();
    final names = current.map((product) => product.name.toLowerCase()).toSet();
    final result = <Product>[];
    for (final seed in dummyProducts) {
      if ((_introducedIn[seed.id] ?? 1) <= version) continue;
      if (names.contains(seed.name.toLowerCase())) continue;
      var product = seed;
      if (usedIds.contains(product.id)) {
        final next = usedIds.reduce((a, b) => a > b ? a : b) + 1;
        product = seed.copyWith(id: next);
      }
      usedIds.add(product.id);
      result.add(product);
    }
    return result;
  }

  /// Tambahkan produk bawaan baru ke katalog Firestore yang sudah ada.
  Future<void> _migrateRemote(FirebaseFirestore firestore) async {
    List<Product> missing = const [];
    try {
      final meta = await firestore.doc(_metaDoc).get();
      final version = (meta.data()?['version'] as num?)?.toInt() ?? 1;
      if (version >= catalogVersion) return;

      missing = _missingSeeds(_remote, version);
      if (FirebaseAuth.instance.currentUser == null) {
        // Tamu tidak boleh menulis: cukup tampilkan produk baru.
        _pendingSeeds = missing;
        _rebuild();
        return;
      }

      final batch = firestore.batch();
      for (final product in missing) {
        batch.set(
          firestore.collection(_collection).doc('${product.id}'),
          product.toJson(),
        );
      }
      batch.set(firestore.doc(_metaDoc), {
        'version': catalogVersion,
      }, SetOptions(merge: true));
      await batch.commit().timeout(_writeTimeout);
    } on TimeoutException {
      // Offline: batch tetap antre di Firestore dan terkirim saat online.
    } catch (error) {
      debugPrint('Gagal memperbarui katalog bawaan: $error');
      if (missing.isEmpty) missing = _missingSeeds(_remote, 1);
      _pendingSeeds = missing;
      _rebuild();
    }
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    List<Product>? stored;
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        stored = decoded
            .whereType<Map>()
            .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } catch (error) {
        debugPrint('Data produk lokal rusak, memakai katalog awal: $error');
      }
    }

    if (stored == null) {
      _products = List.of(dummyProducts);
      await prefs.setInt(_versionKey, catalogVersion);
    } else {
      final version = prefs.getInt(_versionKey) ?? 1;
      _products = stored;
      if (version < catalogVersion) {
        _products.addAll(_missingSeeds(stored, version));
        await prefs.setInt(_versionKey, catalogVersion);
        await _saveLocal();
      }
    }
    _products.sort((a, b) => a.id.compareTo(b.id));
    _loaded = true;
    notifyListeners();
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_products.map((product) => product.toJson()).toList()),
    );
  }

  /// Simpan satu produk ke penyimpanan yang aktif.
  /// Melempar [ProductSaveException] bila ditolak server.
  Future<void> _persist(Product product) async {
    final firestore = _firestore;
    if (firestore == null) {
      await _saveLocal();
      return;
    }
    try {
      await firestore
          .collection(_collection)
          .doc('${product.id}')
          .set(product.toJson())
          .timeout(_writeTimeout);
    } on TimeoutException {
      // Offline: tersimpan di antrean Firestore.
    } on FirebaseException catch (error) {
      throw ProductSaveException(_firestoreMessage(error));
    }
  }

  String _firestoreMessage(FirebaseException error) {
    if (error.code == 'permission-denied') {
      return 'Tidak punya izin. Masuk dengan akun terlebih dahulu.';
    }
    return error.message ?? 'Gagal menyimpan (${error.code})';
  }

  /// Id baru untuk produk berikutnya.
  int nextId() {
    if (_products.isEmpty) return 1;
    return _products
            .map((product) => product.id)
            .reduce((a, b) => a > b ? a : b) +
        1;
  }

  /// Tambah produk (Create).
  Future<void> add(Product product) async {
    _products.add(product);
    notifyListeners();
    try {
      await _persist(product);
    } on ProductSaveException {
      _products.removeWhere((item) => identical(item, product));
      notifyListeners();
      rethrow;
    }
  }

  /// Ubah produk yang sudah ada (Update).
  Future<void> update(Product product) async {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) return;
    final previous = _products[index];
    _products[index] = product;
    notifyListeners();
    try {
      await _persist(product);
    } on ProductSaveException {
      final current = _products.indexWhere((item) => item.id == product.id);
      if (current >= 0) _products[current] = previous;
      notifyListeners();
      rethrow;
    }
  }

  /// Hapus produk berdasarkan id (Delete).
  Future<void> remove(int id) async {
    final index = _products.indexWhere((product) => product.id == id);
    if (index < 0) return;
    final removed = _products.removeAt(index);
    notifyListeners();

    final firestore = _firestore;
    if (firestore == null) {
      await _saveLocal();
      return;
    }
    try {
      await firestore
          .collection(_collection)
          .doc('$id')
          .delete()
          .timeout(_writeTimeout);
    } on TimeoutException {
      // Offline: penghapusan antre di Firestore.
    } on FirebaseException catch (error) {
      _products.insert(index.clamp(0, _products.length), removed);
      notifyListeners();
      throw ProductSaveException(_firestoreMessage(error));
    }
  }

  /// Kembalikan ke kondisi awal — hanya untuk pengujian.
  @visibleForTesting
  void resetForTest() {
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    _products = [];
    _remote = const [];
    _pendingSeeds = const [];
    _loaded = false;
    _seeding = false;
    _migrationChecked = false;
  }
}
