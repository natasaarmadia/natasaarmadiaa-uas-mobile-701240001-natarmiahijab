import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/cart.dart';
import 'package:natarmia_hijab/models/product.dart';
import 'package:natarmia_hijab/screens/product_detail_screen.dart';
import 'package:natarmia_hijab/screens/products_screen.dart';
import 'package:natarmia_hijab/services/cart_service.dart';
import 'package:natarmia_hijab/services/product_service.dart';
import 'package:natarmia_hijab/services/whatsapp_service.dart';
import 'package:natarmia_hijab/widgets/product_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repo = ProductRepository.instance;

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    repo.resetForTest();
  });

  /// Katalog lama (versi 1) yang baru berisi 2 produk pertama.
  String oldCatalog(List<Product> products) =>
      jsonEncode(products.map((p) => p.toJson()).toList());

  group('Migrasi katalog', () {
    test('produk baru (pasmina & segi empat) masuk ke katalog lama', () async {
      SharedPreferences.setMockInitialValues({
        'products': oldCatalog(dummyProducts.take(2).toList()),
      });
      await repo.load();

      final names = repo.products.map((p) => p.name).toList();
      expect(names, contains('Pashmina Viscose'));
      expect(names, contains('Segi Empat Voal Premium'));
      expect(repo.products.length, 4);
    });

    test('produk bawaan yang sudah dihapus tidak muncul lagi', () async {
      await repo.load();
      final ceruty = repo.products.firstWhere(
        (p) => p.name.startsWith('Pashmina Ceruty'),
      );
      await repo.remove(ceruty.id);

      repo.resetForTest();
      await repo.load();
      expect(repo.products.any((p) => p.id == ceruty.id), isFalse);
    });

    test('id bentrok dengan produk buatan pengguna diberi id baru', () async {
      final custom = Product(
        id: 3,
        name: 'Bergo Instan',
        imageUrl: '',
        price: 35000,
        category: 'Bergo',
      );
      SharedPreferences.setMockInitialValues({
        'products': oldCatalog([...dummyProducts.take(2), custom]),
      });
      await repo.load();

      expect(repo.products.length, 5);
      expect(repo.byId(3)!.name, 'Bergo Instan');
      final ids = repo.products.map((p) => p.id).toSet();
      expect(ids.length, repo.products.length, reason: 'id harus unik');
    });

    test('data produk lama tanpa warna & deskripsi tetap terbaca', () {
      final product = Product.fromJson({
        'id': 9,
        'name': 'Lama',
        'imageUrl': '',
        'price': 1000,
        'category': 'X',
      });
      expect(product.colors, isEmpty);
      expect(product.colorOptions, Product.defaultColors);
      expect(product.displayDescription, isNotEmpty);
    });
  });

  group('Keranjang', () {
    test('produk sama dengan warna berbeda jadi baris terpisah', () {
      final cart = CartModel();
      final product = dummyProducts.first;
      cart.add(product, color: 'Hitam');
      cart.add(product, color: 'Maroon');
      cart.add(product, color: 'Hitam', quantity: 2);

      expect(cart.lines.length, 2);
      expect(cart.itemCount, 4);
    });

    test('memilih warna yang sama dengan baris lain menggabungkan baris', () {
      final cart = CartModel();
      final product = dummyProducts.first;
      cart.add(product, color: 'Hitam');
      cart.add(product); // belum pilih warna
      cart.setColor(cart.lines.last, 'Hitam');

      expect(cart.lines.length, 1);
      expect(cart.lines.first.quantity, 2);
    });

    test('restore tidak membuang barang yang sudah ditambahkan', () {
      final cart = CartModel()..add(dummyProducts[1], color: 'Nude');
      cart.restore([
        CartLine(product: dummyProducts.first, color: 'Hitam'),
        CartLine(product: dummyProducts[1], color: 'Nude', quantity: 2),
      ]);

      expect(cart.lines.length, 2);
      expect(cart.itemCount, 4);
    });

    test('total hemat dihitung dari harga coret', () {
      final product = dummyProducts.first; // 30.000 dari 45.000
      final cart = CartModel()..add(product, quantity: 2);
      expect(cart.totalSavings, 30000);
    });

    test('keranjang tamu tersimpan lokal dan bisa dimuat lagi', () async {
      final service = CartService();
      await service.save([
        CartLine(product: dummyProducts.first, color: 'Maroon', quantity: 3),
      ]);
      final loaded = await service.load();
      expect(loaded.single.product.name, dummyProducts.first.name);
      expect(loaded.single.quantity, 3);
      expect(loaded.single.color, 'Maroon');
    });
  });

  group('Pesan WhatsApp', () {
    test('pesan detail berisi nama produk, warna, dan jumlah', () {
      final message = WhatsAppService.productOrder(
        dummyProducts.first,
        color: 'Hitam',
        quantity: 2,
      );
      expect(message, contains('2x Hijab Segi Empat'));
      expect(message, contains('Warna: Hitam'));
      expect(message, contains('Rp 60.000'));
      expect(message, isNot(contains('Instance of')));
    });

    test('pesan checkout berisi semua item dan total', () {
      final cart = CartModel()
        ..add(dummyProducts[0], color: 'Hitam')
        ..add(dummyProducts[2], color: 'Mauve');
      cart.setNote(cart.lines.first, 'packing rapi');
      final message = WhatsAppService.cartOrder(cart);
      expect(message, contains('1. 1x Hijab Segi Empat (Warna: Hitam)'));
      expect(message, contains('Catatan: packing rapi'));
      expect(message, contains('Pashmina Viscose'));
      expect(message, contains('Total: Rp 85.000'));
    });
  });

  testWidgets('pencarian di tab Produk menyaring daftar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await repo.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductsScreen(cart: CartModel())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('4 produk'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'voal');
    await tester.pumpAndSettle();
    expect(find.text('1 produk'), findsOneWidget);
    expect(find.byType(ProductCard), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Produk tidak ditemukan'), findsOneWidget);
  });

  testWidgets('filter kategori Pashmina hanya menampilkan pashmina', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await repo.load();
    final category = ValueNotifier<String?>(null);
    addTearDown(category.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductsScreen(cart: CartModel(), category: category),
        ),
      ),
    );
    await tester.pumpAndSettle();

    category.value = 'Pashmina';
    await tester.pumpAndSettle();
    expect(find.text('2 produk'), findsOneWidget);
  });

  testWidgets('detail produk wajib pilih warna sebelum masuk keranjang', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cart = CartModel();
    final product = dummyProducts[3]; // Segi Empat Voal Premium
    await tester.pumpWidget(
      MaterialApp(
        home: ProductDetailScreen(product: product, cart: cart),
      ),
    );
    await tester.pumpAndSettle();

    final addButton = find.textContaining('Tambah •');
    await tester.tap(addButton);
    await tester.pump();
    expect(cart.isEmpty, isTrue);
    expect(
      find.text('Pilih warna dulu ya sebelum melanjutkan.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Milo'));
    await tester.tap(find.text('Milo'));
    await tester.pump();
    await tester.tap(find.byTooltip('Tambah'));
    await tester.pump();
    await tester.tap(addButton);
    await tester.pump();

    expect(cart.lines.single.color, 'Milo');
    expect(cart.lines.single.quantity, 2);
  });
}
