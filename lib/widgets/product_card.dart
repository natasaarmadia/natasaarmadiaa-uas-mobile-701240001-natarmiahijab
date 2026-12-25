import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import 'product_image.dart';

/// Kartu produk: gambar, label diskon/baru, nama, harga, harga coret,
/// pilihan warna, dan tombol tambah (+).
///
/// [isGrid] menentukan tata letak:
/// - true: kartu vertikal (grid Beranda & Produk)
/// - false: kartu baris horizontal (daftar)
///
/// [onTap] dipanggil saat kartu (bukan tombol +) diklik,
/// untuk membuka halaman detail produk.
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  final bool isGrid;
  final VoidCallback? onTap;

  /// Prefix tag Hero, dibuat unik per layar agar tidak bentrok
  /// ketika kartu produk yang sama tampil di beberapa layar sekaligus.
  final String heroTagPrefix;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAdd,
    this.isGrid = false,
    this.onTap,
    this.heroTagPrefix = 'product',
  });

  Widget _buildImage({double? width, double? height, double radius = 16}) {
    return Hero(
      tag: '$heroTagPrefix-${product.id}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ProductImage(
          imageUrl: product.imageUrl,
          productName: product.name,
          width: width,
          height: height,
        ),
      ),
    );
  }

  /// Tombol tambah ke keranjang (+).
  Widget _buildAddButton({double size = 34}) {
    return Tooltip(
      message: 'Tambah ke keranjang',
      child: Material(
        color: AppColors.roseDark,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: Colors.black26,
        child: InkWell(
          onTap: onAdd,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(Icons.add, size: size * 0.58, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildBadges() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (product.isNew) _badge('BARU', AppColors.mocha),
        if (product.isNew && product.hasDiscount) const SizedBox(height: 4),
        if (product.hasDiscount)
          _badge('-${product.discountPercent}%', AppColors.roseDark),
      ],
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildPrice({double size = 14}) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            product.formatPrice(product.price),
            style: GoogleFonts.poppins(
              fontSize: size,
              fontWeight: FontWeight.w700,
              color: AppColors.roseDark,
            ),
          ),
          if (product.hasDiscount) ...[
            const SizedBox(width: 6),
            Text(
              product.formatPrice(product.originalPrice!),
              style: GoogleFonts.poppins(
                fontSize: size - 3,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.muted,
                color: AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Titik-titik warna yang tersedia.
  Widget _buildSwatches({int max = 5}) {
    final colors = product.colorOptions;
    final shown = colors.take(max).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final name in shown)
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: HijabColors.of(name),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black12),
            ),
          ),
        if (colors.length > shown.length)
          Text(
            '+${colors.length - shown.length}',
            style: GoogleFonts.poppins(fontSize: 10, color: AppColors.muted),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return isGrid ? _buildGrid() : _buildRow();
  }

  Widget _buildGrid() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar mengisi sisa tinggi kartu, jadi tidak pernah overflow.
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImage(radius: 15),
                      Positioned(left: 8, top: 8, child: _buildBadges()),
                      Positioned(right: 8, bottom: 8, child: _buildAddButton()),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.category.isEmpty
                          ? 'Hijab'
                          : product.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                        color: AppColors.muted,
                      ),
                    ),
                    // Tinggi tetap 2 baris agar kartu dalam satu baris grid
                    // sejajar walau panjang nama berbeda.
                    SizedBox(
                      height: 34,
                      child: Text(
                        product.name,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _buildPrice(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 104,
                  height: 116,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImage(width: 104, height: 116, radius: 14),
                      Positioned(left: 6, top: 6, child: _buildBadges()),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.category.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                          color: AppColors.muted,
                        ),
                      ),
                      Text(
                        product.name,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      _buildPrice(size: 15),
                      const SizedBox(height: 8),
                      _buildSwatches(),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildAddButton(size: 38),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
