import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/cart_icon.dart';
import '../widgets/product_image.dart';
import '../widgets/store_header.dart';
import 'cart_screen.dart';

/// Halaman detail produk: foto besar, harga, pilihan warna, jumlah,
/// deskripsi, tambah ke keranjang, dan pesan langsung via WhatsApp.
class ProductDetailScreen extends StatefulWidget {
  final Product product;

  /// Tag Hero sumber, harus sama dengan tag pada kartu produk
  /// yang diklik agar animasi transisi gambar berjalan.
  final String? heroTag;

  /// Keranjang bersama; jika diisi, produk yang ditambahkan ikut masuk.
  final CartModel? cart;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.heroTag,
    this.cart,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  String? _color;
  int _quantity = 1;

  Product get _product => widget.product;

  bool _requireColor() {
    if (_color != null) return true;
    showAppSnack(
      context,
      'Pilih warna dulu ya sebelum melanjutkan.',
      icon: Icons.palette_outlined,
    );
    return false;
  }

  Future<void> _orderViaWhatsApp() async {
    if (!_requireColor()) return;
    final opened = await WhatsAppService.open(
      WhatsAppService.productOrder(
        _product,
        color: _color,
        quantity: _quantity,
      ),
    );
    if (!opened && mounted) {
      showAppSnack(context, 'WhatsApp tidak dapat dibuka pada perangkat ini.');
    }
  }

  void _addToCart() {
    final cart = widget.cart;
    if (cart == null || !_requireColor()) return;
    cart.add(_product, color: _color, quantity: _quantity);
    showAppSnack(
      context,
      '$_quantity ${_product.name} ($_color) masuk keranjang',
      icon: Icons.check_circle_outline,
      action: SnackBarAction(
        label: 'LIHAT',
        textColor: AppColors.roseLight,
        onPressed: _openCart,
      ),
    );
  }

  void _openCart() {
    final cart = widget.cart;
    if (cart == null || !mounted) return;
    // Snackbar "masuk keranjang" tidak perlu ikut ke halaman keranjang.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CartScreen(cart: cart)));
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: (screenHeight * 0.52).clamp(300.0, 480.0),
            pinned: true,
            stretch: true,
            backgroundColor: AppColors.cream,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _CircleButton(
                icon: Icons.arrow_back,
                tooltip: 'Kembali',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            actions: [
              if (cart != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: ListenableBuilder(
                      listenable: cart,
                      builder: (context, _) =>
                          CartIcon(itemCount: cart.itemCount, onTap: _openCart),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: Hero(
                tag: widget.heroTag ?? 'product-${_product.id}',
                child: ProductImage(
                  imageUrl: _product.imageUrl,
                  productName: _product.name,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              transform: Matrix4.translationValues(0, -24, 0),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTitle(),
                  const SizedBox(height: 20),
                  _buildColorPicker(),
                  const SizedBox(height: 20),
                  _buildQuantity(),
                  const SizedBox(height: 24),
                  Text(
                    'Deskripsi',
                    style: AppText.brand(size: 18, color: AppColors.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _product.displayDescription,
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      color: AppColors.ink.withValues(alpha: 0.8),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildStoreCard(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (_product.category.isNotEmpty)
              _Tag(
                _product.category.toUpperCase(),
                AppColors.roseLight,
                AppColors.roseDark,
              ),
            if (_product.isNew) ...[
              const SizedBox(width: 6),
              const _Tag('BARU', AppColors.mocha, Colors.white),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          _product.name,
          style: AppText.brand(size: 26, color: AppColors.ink, height: 1.2),
        ),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 4,
          children: [
            Text(
              _product.formatPrice(_product.price),
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.roseDark,
              ),
            ),
            if (_product.hasDiscount) ...[
              Text(
                _product.formatPrice(_product.originalPrice!),
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: AppColors.muted,
                  color: AppColors.muted,
                ),
              ),
              _Tag(
                'Hemat ${_product.discountPercent}%',
                AppColors.roseDark,
                Colors.white,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildColorPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Pilih Warna',
              style: AppText.brand(size: 18, color: AppColors.ink),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _color ?? 'belum dipilih',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _color == null ? AppColors.roseDark : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in _product.colorOptions)
              ChoiceChip(
                selected: _color == name,
                onSelected: (_) => setState(() => _color = name),
                avatar: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: HijabColors.of(name),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _color == name ? Colors.white : Colors.black12,
                      width: 1.5,
                    ),
                  ),
                ),
                label: Text(name),
                labelStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: _color == name
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: _color == name ? Colors.white : AppColors.ink,
                ),
                side: BorderSide(
                  color: _color == name ? AppColors.roseDark : AppColors.line,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuantity() {
    return Row(
      children: [
        Text('Jumlah', style: AppText.brand(size: 18, color: AppColors.ink)),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Kurangi',
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
                icon: const Icon(Icons.remove, size: 18),
                color: AppColors.roseDark,
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '$_quantity',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tambah',
                onPressed: _quantity < CartModel.maxQuantity
                    ? () => setState(() => _quantity++)
                    : null,
                icon: const Icon(Icons.add, size: 18),
                color: AppColors.roseDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStoreCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const BrandMark(size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Natarmia Hijab & Modest Wear',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'WhatsApp ${WhatsAppService.displayNumber}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: softShadow(0.08),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 52,
                child: OutlinedButton(
                  onPressed: _orderViaWhatsApp,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppColors.whatsapp,
                    side: const BorderSide(color: AppColors.whatsapp),
                  ),
                  child: const Tooltip(
                    message: 'Pesan via WhatsApp',
                    child: Icon(Icons.chat),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: widget.cart == null ? null : _addToCart,
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: Text(
                      'Tambah • ${Product.formatRupiah(_product.price * _quantity)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Tag(this.text, this.background, this.foreground);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: foreground,
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.mocha, size: 22),
      ),
    );
  }
}
