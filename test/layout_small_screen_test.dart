import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/cart.dart';
import 'package:natarmia_hijab/models/product.dart';
import 'package:natarmia_hijab/screens/cart_screen.dart';
import 'package:natarmia_hijab/screens/catalog_screen.dart';
import 'package:natarmia_hijab/screens/login_screen.dart';
import 'package:natarmia_hijab/screens/product_detail_screen.dart';
import 'package:natarmia_hijab/screens/product_form_screen.dart';
import 'package:natarmia_hijab/screens/register_screen.dart';
import 'package:natarmia_hijab/services/product_service.dart';
import 'package:natarmia_hijab/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Memastikan semua layar utama tidak overflow di HP kecil (360 x 640).
void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    ProductRepository.instance.resetForTest();
  });

  Future<void> pumpSmall(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: home));
    await tester.pumpAndSettle();
  }

  testWidgets('Beranda & tab Produk', (tester) async {
    await pumpSmall(tester, const CatalogScreen());
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Detail produk', (tester) async {
    await pumpSmall(
      tester,
      ProductDetailScreen(product: dummyProducts[2], cart: CartModel()),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Keranjang berisi', (tester) async {
    final cart = CartModel()
      ..add(dummyProducts[3])
      ..add(dummyProducts[2], color: 'Mauve', quantity: 12);
    await pumpSmall(tester, CartScreen(cart: cart));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Masuk, Daftar, dan form produk', (tester) async {
    await pumpSmall(tester, const LoginScreen());
    expect(tester.takeException(), isNull);
    await pumpSmall(tester, const RegisterScreen());
    expect(tester.takeException(), isNull);
    await pumpSmall(tester, ProductFormScreen(product: dummyProducts.first));
    expect(tester.takeException(), isNull);
  });
}
