import 'dart:async';

import 'package:flutter/foundation.dart';

import 'product.dart';

/// Satu baris keranjang: produk, jumlah, warna pilihan, dan catatan.
class CartLine {
  final Product product;
  int quantity;

  /// Warna hijab yang dipilih (wajib sebelum checkout).
  String? color;

  /// Catatan untuk penjual (opsional).
  String note;

  CartLine({
    required this.product,
    this.quantity = 1,
    this.color,
    this.note = '',
  });

  int get subtotal => product.price * quantity;

  /// Konversi ke JSON untuk disimpan di Firebase / penyimpanan lokal.
  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'quantity': quantity,
    'color': color,
    'note': note,
  };

  /// Buat baris keranjang dari JSON tersimpan.
  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    product: Product.fromJson(
      Map<String, dynamic>.from(json['product'] as Map? ?? const {}),
    ),
    quantity: ((json['quantity'] as num?)?.toInt() ?? 1).clamp(1, 999),
    color: json['color'] as String?,
    note: json['note'] as String? ?? '',
  );
}

/// Dipanggil setiap isi keranjang berubah, agar bisa disimpan permanen.
typedef CartChangedCallback = Future<void> Function(List<CartLine> lines);

/// State keranjang belanja yang dipakai bersama antar layar.
class CartModel extends ChangeNotifier {
  CartModel({this.onChanged});

  /// Batas jumlah per baris agar tidak salah ketik pesanan raksasa.
  static const maxQuantity = 99;

  /// Callback penyimpanan (mis. ke Cloud Firestore).
  final CartChangedCallback? onChanged;

  final List<CartLine> _lines = [];

  List<CartLine> get lines => List.unmodifiable(_lines);

  /// Total jumlah item (untuk badge di ikon keranjang).
  int get itemCount => _lines.fold(0, (sum, line) => sum + line.quantity);

  bool get isEmpty => _lines.isEmpty;

  /// Total harga seluruh item.
  int get totalPrice => _lines.fold(0, (sum, line) => sum + line.subtotal);

  /// Total penghematan dari harga coret.
  int get totalSavings => _lines.fold(0, (sum, line) {
    final original = line.product.originalPrice;
    if (original == null || original <= line.product.price) return sum;
    return sum + (original - line.product.price) * line.quantity;
  });

  /// True bila semua baris sudah memilih warna.
  bool get allColorsChosen => _lines.every((line) => line.color != null);

  void _changed({bool notify = true}) {
    if (notify) notifyListeners();
    final callback = onChanged;
    if (callback != null) {
      unawaited(callback(List.unmodifiable(_lines)));
    }
  }

  CartLine? _find(int productId, String? color) {
    for (final line in _lines) {
      if (line.product.id == productId && line.color == color) return line;
    }
    return null;
  }

  /// Tambah produk. Produk dengan warna yang sama digabung dalam satu baris.
  void add(Product product, {String? color, int quantity = 1}) {
    final existing = _find(product.id, color);
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity).clamp(1, maxQuantity);
    } else {
      _lines.add(
        CartLine(
          product: product,
          color: color,
          quantity: quantity.clamp(1, maxQuantity),
        ),
      );
    }
    _changed();
  }

  void increment(CartLine line) {
    if (line.quantity >= maxQuantity) return;
    line.quantity++;
    _changed();
  }

  void decrement(CartLine line) {
    if (line.quantity > 1) {
      line.quantity--;
    } else {
      _lines.remove(line);
    }
    _changed();
  }

  void remove(CartLine line) {
    _lines.remove(line);
    _changed();
  }

  /// Pilih warna untuk satu baris keranjang. Bila produk yang sama dengan
  /// warna itu sudah ada, kedua baris digabung.
  void setColor(CartLine line, String color) {
    if (line.color == color) return;
    final twin = _find(line.product.id, color);
    if (twin != null && !identical(twin, line)) {
      twin.quantity = (twin.quantity + line.quantity).clamp(1, maxQuantity);
      if (twin.note.trim().isEmpty) twin.note = line.note;
      _lines.remove(line);
    } else {
      line.color = color;
    }
    _changed();
  }

  /// Simpan catatan tanpa notifyListeners agar fokus keyboard
  /// di TextField tidak hilang saat mengetik (tetap disimpan permanen).
  void setNote(CartLine line, String note) {
    line.note = note;
    _changed(notify: false);
  }

  /// Ganti seluruh isi keranjang (mis. hasil muat dari penyimpanan).
  void replaceAll(List<CartLine> lines) {
    _lines
      ..clear()
      ..addAll(lines);
    notifyListeners();
  }

  /// Gabungkan keranjang tersimpan dengan isi saat ini, tanpa membuang
  /// barang yang sudah ditambahkan sebelum data tersimpan selesai dimuat.
  void restore(List<CartLine> saved) {
    if (saved.isEmpty) return;
    if (_lines.isEmpty) {
      replaceAll(saved);
      return;
    }
    for (final line in saved) {
      final existing = _find(line.product.id, line.color);
      if (existing == null) {
        _lines.add(line);
      } else {
        existing.quantity = (existing.quantity + line.quantity).clamp(
          1,
          maxQuantity,
        );
      }
    }
    _changed();
  }

  void clear() {
    _lines.clear();
    _changed();
  }
}
