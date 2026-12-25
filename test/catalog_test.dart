import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/screens/cart_screen.dart';
import 'package:natarmia_hijab/screens/catalog_screen.dart';
import 'package:natarmia_hijab/services/product_service.dart';
import 'package:natarmia_hijab/widgets/cart_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    ProductRepository.instance.resetForTest();
  });

  Future<void> pumpCatalog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: CatalogScreen()));
    // Pindah ke tab Produk agar daftar produk terlihat
    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();
  }

  Finder badgeText(String text) =>
      find.descendant(of: find.byType(CartIcon), matching: find.text(text));

  testWidgets('Menambah produk memperbarui badge keranjang', (tester) async {
    await pumpCatalog(tester);

    expect(find.byType(CartIcon), findsOneWidget);
    expect(badgeText('1'), findsNothing);

    // Tekan tombol + pada kartu produk pertama
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();

    // Badge keranjang sekarang menampilkan 1
    expect(badgeText('1'), findsOneWidget);
  });

  testWidgets('Ikon keranjang membuka halaman keranjang', (tester) async {
    await pumpCatalog(tester);

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();

    await tester.tap(find.byType(CartIcon));
    await tester.pumpAndSettle();

    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.textContaining('1 item'), findsOneWidget);
  });
}
