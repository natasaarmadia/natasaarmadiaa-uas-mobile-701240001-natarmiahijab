import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/product.dart';
import 'package:natarmia_hijab/widgets/product_card.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('ProductCard horizontal layout renders without errors', (
    tester,
  ) async {
    final product = dummyProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              ProductCard(product: product, onAdd: () {}, isGrid: false),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProductCard grid layout renders without errors', (tester) async {
    final product = dummyProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 0.85,
            children: [
              ProductCard(product: product, onAdd: () {}, isGrid: true),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProductCard grid tidak overflow di ukuran layar HP', (
    tester,
  ) async {
    // Ukuran layar HP umum (390 x 844 logical pixels)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final product = dummyProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.85,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              ProductCard(product: product, onAdd: () {}, isGrid: true),
              ProductCard(product: product, onAdd: () {}, isGrid: true),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
