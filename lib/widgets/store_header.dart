import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Logo Natarmia (mark "N" berhijab) dalam lingkaran krem.
class BrandMark extends StatelessWidget {
  final double size;

  const BrandMark({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.line),
        boxShadow: softShadow(0.05),
      ),
      child: Image.asset(
        'assets/images/logo_mark.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            Icon(Icons.local_florist, color: AppColors.rose, size: size * 0.5),
      ),
    );
  }
}

/// Header Beranda (dipakai sebagai judul AppBar): logo, nama toko,
/// dan sapaan untuk pengguna.
class StoreHeader extends StatelessWidget {
  /// Nama pengguna untuk sapaan; null untuk tamu.
  final String? userName;

  const StoreHeader({super.key, this.userName});

  @override
  Widget build(BuildContext context) {
    final name = userName?.trim();
    final firstName = (name == null || name.isEmpty)
        ? null
        : name.split(RegExp(r'\s+')).first;
    return Row(
      children: [
        const BrandMark(size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                firstName == null ? 'Selamat datang 👋' : 'Halo, $firstName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  color: AppColors.muted,
                ),
              ),
              Text(
                'Natarmia Hijab',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.brand(size: 24, height: 1.2),
              ),
              Text(
                'HIJAB & MODEST WEAR',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.rose,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
