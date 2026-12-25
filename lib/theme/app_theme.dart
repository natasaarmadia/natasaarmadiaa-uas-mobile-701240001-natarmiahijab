import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna Natarmia, diambil dari logo (dusty rose, mocha, krem).
class AppColors {
  AppColors._();

  /// Latar utama aplikasi (krem logo).
  static const cream = Color(0xFFF9F1E6);

  /// Permukaan kartu yang sedikit lebih terang dari latar.
  static const surface = Color(0xFFFFFCF8);

  /// Warna mark "N" pada logo.
  static const rose = Color(0xFFC48E8B);

  /// Rose gelap untuk tombol dan teks aksen (kontras cukup dengan putih).
  static const roseDark = Color(0xFF9E6461);

  /// Rose sangat muda untuk latar chip dan sorotan.
  static const roseLight = Color(0xFFF3E2DF);

  /// Cokelat tulisan "NATARMIA" pada logo.
  static const mocha = Color(0xFF7A5450);

  /// Warna teks utama.
  static const ink = Color(0xFF3E2C2A);

  /// Warna teks sekunder.
  static const muted = Color(0xFF8C7B78);

  /// Garis tepi tipis.
  static const line = Color(0xFFEADBD3);

  /// Hijau WhatsApp untuk tombol pemesanan.
  static const whatsapp = Color(0xFF1FA855);
}

/// Gaya teks khusus brand.
class AppText {
  AppText._();

  /// Huruf serif untuk judul (mirip huruf pada logo).
  static TextStyle brand({
    double size = 22,
    Color color = AppColors.mocha,
    FontWeight weight = FontWeight.w400,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.marcellus(
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

/// Tema Material 3 aplikasi Natarmia Hijab.
ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.rose,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.roseDark,
        onPrimary: Colors.white,
        secondary: AppColors.mocha,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final textTheme = GoogleFonts.poppinsTextTheme(base.textTheme)
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  final roundedField = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.line),
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.cream,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.mocha,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: AppText.brand(size: 22),
      iconTheme: const IconThemeData(color: AppColors.mocha),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.roseDark,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.rose.withValues(alpha: 0.5),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.roseDark,
        minimumSize: const Size(0, 50),
        side: const BorderSide(color: AppColors.rose),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.roseDark,
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: GoogleFonts.poppins(fontSize: 14, color: AppColors.muted),
      labelStyle: GoogleFonts.poppins(fontSize: 14, color: AppColors.muted),
      floatingLabelStyle: GoogleFonts.poppins(color: AppColors.roseDark),
      prefixIconColor: AppColors.rose,
      suffixIconColor: AppColors.muted,
      border: roundedField,
      enabledBorder: roundedField,
      focusedBorder: roundedField.copyWith(
        borderSide: const BorderSide(color: AppColors.roseDark, width: 1.4),
      ),
      errorBorder: roundedField.copyWith(
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: roundedField.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.roseLight,
      height: 68,
      elevation: 3,
      shadowColor: Colors.black26,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.roseDark
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.roseDark
              : AppColors.muted,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      selectedColor: AppColors.roseDark,
      side: const BorderSide(color: AppColors.line),
      labelStyle: GoogleFonts.poppins(fontSize: 13, color: AppColors.ink),
      secondaryLabelStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: AppText.brand(size: 20),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(fontSize: 14, color: AppColors.ink),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.roseDark,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
  );
}

/// Bayangan lembut yang dipakai kartu-kartu.
List<BoxShadow> softShadow([double opacity = 0.06]) => [
  BoxShadow(
    color: AppColors.mocha.withValues(alpha: opacity),
    blurRadius: 16,
    offset: const Offset(0, 6),
  ),
];
