import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cart.dart';
import '../models/product.dart';

/// Pemesanan lewat WhatsApp ke nomor toko Natarmia Hijab.
class WhatsAppService {
  WhatsAppService._();

  /// Nomor 089692091046 dalam format internasional.
  static const phoneNumber = '6289692091046';

  /// Nomor yang ditampilkan ke pengguna.
  static const displayNumber = '0896-9209-1046';

  /// Buka WhatsApp dengan [message]. Mengembalikan false bila gagal.
  static Future<bool> open(String message) async {
    final uri = Uri.parse(
      'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('WhatsApp tidak dapat dibuka: $error');
      return false;
    }
  }

  /// Pesan sapaan umum.
  static String greeting() =>
      'Halo Natarmia Hijab, saya ingin bertanya tentang produk hijab.';

  /// Pesan pemesanan satu produk dari halaman detail.
  static String productOrder(
    Product product, {
    String? color,
    int quantity = 1,
  }) {
    final buffer = StringBuffer('Halo Natarmia Hijab, saya ingin memesan:\n')
      ..write('${quantity}x ${product.name}');
    if (color != null) buffer.write(' (Warna: $color)');
    buffer
      ..write(' - ${Product.formatRupiah(product.price * quantity)}')
      ..write('\n\nApakah stoknya tersedia?');
    return buffer.toString();
  }

  /// Pesan checkout seluruh isi keranjang.
  static String cartOrder(CartModel cart) {
    final items = <String>[];
    for (var i = 0; i < cart.lines.length; i++) {
      final line = cart.lines[i];
      final buffer = StringBuffer('${i + 1}. ${line.quantity}x ')
        ..write(line.product.name);
      if (line.color != null) buffer.write(' (Warna: ${line.color})');
      buffer.write(' - ${Product.formatRupiah(line.subtotal)}');
      if (line.note.trim().isNotEmpty) {
        buffer.write('\n   Catatan: ${line.note.trim()}');
      }
      items.add(buffer.toString());
    }
    return 'Halo Natarmia Hijab, saya ingin memesan:\n'
        '${items.join('\n')}\n\n'
        'Total: ${Product.formatRupiah(cart.totalPrice)}';
  }
}
