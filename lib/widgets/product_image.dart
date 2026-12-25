import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Gambar produk dari asset lokal atau URL, dengan fallback bergaya brand
/// ketika gambar belum tersedia atau gagal dimuat.
class ProductImage extends StatelessWidget {
  final String imageUrl;
  final String productName;
  final double? height;
  final double? width;
  final BoxFit fit;
  final Alignment alignment;

  const ProductImage({
    super.key,
    required this.imageUrl,
    required this.productName,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
  });

  bool get _isNetwork =>
      imageUrl.startsWith('http://') || imageUrl.startsWith('https://');

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) return _buildPlaceholder();

    final resolvedWidth = width ?? double.infinity;
    if (_isNetwork) {
      return Image.network(
        imageUrl,
        fit: fit,
        alignment: alignment,
        width: resolvedWidth,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : Container(
                width: resolvedWidth,
                height: height,
                color: AppColors.roseLight,
              ),
      );
    }
    return Image.asset(
      imageUrl,
      fit: fit,
      alignment: alignment,
      width: resolvedWidth,
      height: height,
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxHeight =
            height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : 160);
        final showName = boxHeight >= 90;
        return Container(
          width: width ?? double.infinity,
          height: height,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.roseLight, Color(0xFFE9CFCB)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.checkroom, color: AppColors.rose, size: 32),
              if (showName) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    productName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mocha,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
