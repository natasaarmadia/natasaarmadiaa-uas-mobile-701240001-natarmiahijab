import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/product_image.dart';

/// Halaman keranjang belanja: daftar item, pilih warna, catatan,
/// ubah jumlah, ringkasan harga, dan checkout via WhatsApp.
class CartScreen extends StatelessWidget {
  final CartModel cart;

  const CartScreen({super.key, required this.cart});

  Future<void> _checkoutWhatsApp(BuildContext context) async {
    // Wajib memilih warna untuk setiap produk sebelum checkout.
    if (!cart.allColorsChosen) {
      showAppSnack(
        context,
        'Pilih warna untuk setiap produk sebelum checkout.',
        icon: Icons.palette_outlined,
      );
      return;
    }

    final opened = await WhatsAppService.open(WhatsAppService.cartOrder(cart));
    if (!context.mounted) return;
    if (!opened) {
      showAppSnack(context, 'WhatsApp tidak dapat dibuka pada perangkat ini.');
      return;
    }

    // Tawarkan mengosongkan keranjang setelah pesanan dikirim.
    final clear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pesanan sudah dikirim?'),
        content: const Text(
          'Kosongkan keranjang bila pesanan sudah kamu kirim ke penjual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (clear == true) cart.clear();
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua produk di keranjang akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (confirmed == true) cart.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Keranjang'),
            actions: [
              if (!cart.isEmpty)
                IconButton(
                  tooltip: 'Kosongkan keranjang',
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
            ],
          ),
          body: cart.isEmpty
              ? _buildEmpty(context)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
                  children: [
                    for (final line in cart.lines)
                      _CartLineTile(
                        // Key agar state tiap baris (catatan) tetap menempel
                        // pada barisnya walau ada baris lain yang dihapus.
                        key: ObjectKey(line),
                        line: line,
                        cart: cart,
                      ),
                    _buildSummary(),
                  ],
                ),
          bottomNavigationBar: cart.isEmpty ? null : _buildCheckout(context),
        );
      },
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: AppColors.roseLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 52,
                color: AppColors.roseDark,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Keranjang masih kosong',
              style: AppText.brand(size: 20, color: AppColors.ink),
            ),
            const SizedBox(height: 4),
            Text(
              'Yuk pilih hijab favoritmu dulu 🌸',
              style: GoogleFonts.poppins(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Mulai Belanja'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final savings = cart.totalSavings;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal produk', Product.formatRupiah(cart.totalPrice)),
          if (savings > 0) ...[
            const SizedBox(height: 6),
            _summaryRow(
              'Kamu hemat',
              '- ${Product.formatRupiah(savings)}',
              valueColor: AppColors.whatsapp,
            ),
          ],
          const SizedBox(height: 6),
          _summaryRow(
            'Ongkir',
            cart.totalPrice >= 150000 ? 'Gratis' : 'Dikonfirmasi penjual',
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.poppins(fontSize: 13, color: AppColors.muted),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckout(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: softShadow(0.08),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total (${cart.itemCount} item)',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Product.formatRupiah(cart.totalPrice),
                        style: GoogleFonts.poppins(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.roseDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _checkoutWhatsApp(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.whatsapp,
                ),
                icon: const Icon(Icons.chat, size: 18),
                label: const Text('Checkout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu item di keranjang: gambar, nama, harga, pengatur jumlah,
/// pilihan warna, catatan, dan tombol hapus.
class _CartLineTile extends StatefulWidget {
  final CartLine line;
  final CartModel cart;

  const _CartLineTile({super.key, required this.line, required this.cart});

  @override
  State<_CartLineTile> createState() => _CartLineTileState();
}

class _CartLineTileState extends State<_CartLineTile> {
  late final TextEditingController _noteController = TextEditingController(
    text: widget.line.note,
  );

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _remove() {
    final cart = widget.cart;
    final line = widget.line;
    cart.remove(line);
    showAppSnack(
      context,
      '${line.product.name} dihapus dari keranjang',
      action: SnackBarAction(
        label: 'URUNGKAN',
        textColor: AppColors.roseLight,
        onPressed: () =>
            cart.add(line.product, color: line.color, quantity: line.quantity),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final cart = widget.cart;
    final product = line.product;
    final missingColor = line.color == null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: missingColor
              ? AppColors.rose.withValues(alpha: 0.7)
              : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ProductImage(
                  imageUrl: product.imageUrl,
                  productName: product.name,
                  width: 76,
                  height: 88,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.formatPrice(product.price),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.roseDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _QtyButton(
                          icon: line.quantity > 1
                              ? Icons.remove
                              : Icons.delete_outline,
                          tooltip: line.quantity > 1 ? 'Kurangi' : 'Hapus',
                          onTap: line.quantity > 1
                              ? () => cart.decrement(line)
                              : _remove,
                        ),
                        SizedBox(
                          width: 32,
                          child: Text(
                            '${line.quantity}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        _QtyButton(
                          icon: Icons.add,
                          tooltip: 'Tambah',
                          onTap: () => cart.increment(line),
                        ),
                        const Spacer(),
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              Product.formatRupiah(line.subtotal),
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _remove,
                tooltip: 'Hapus',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, color: AppColors.muted, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Pilihan warna (wajib sebelum checkout)
          Text(
            missingColor ? 'Warna (wajib dipilih)' : 'Warna',
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: missingColor ? AppColors.roseDark : AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: product.colorOptions.map((name) {
              final selected = line.color == name;
              return InkWell(
                onTap: () => cart.setColor(line, name),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.roseDark : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? AppColors.roseDark : AppColors.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: HijabColors.of(name),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? Colors.white : Colors.black12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        name,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Catatan untuk penjual
          TextField(
            controller: _noteController,
            onChanged: (value) => cart.setNote(line, value),
            minLines: 1,
            maxLines: 2,
            maxLength: 120,
            style: GoogleFonts.poppins(fontSize: 12.5),
            decoration: InputDecoration(
              hintText: 'Catatan untuk penjual (opsional)',
              hintStyle: GoogleFonts.poppins(
                fontSize: 12.5,
                color: AppColors.muted,
              ),
              counterText: '',
              fillColor: AppColors.cream,
              prefixIcon: const Icon(Icons.edit_note, size: 20),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _QtyButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.roseLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppColors.roseDark),
        ),
      ),
    );
  }
}
