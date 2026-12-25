import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/cart.dart';
import 'package:natarmia_hijab/screens/home_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Beranda tidak overflow di ukuran layar HP', (tester) async {
    // Ukuran layar HP umum (390 x 844 logical pixels)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(cart: CartModel(), onShopNow: () {}),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Kategori Populer'), findsOneWidget);
    expect(find.text('Produk Unggulan'), findsOneWidget);
  });
}
