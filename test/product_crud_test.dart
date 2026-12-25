import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/product.dart';
import 'package:natarmia_hijab/screens/product_manage_screen.dart';
import 'package:natarmia_hijab/services/product_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repo = ProductRepository.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo.resetForTest();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('load mengisi produk awal bila belum ada data', () async {
    await repo.load();
    expect(repo.isLoaded, isTrue);
    expect(repo.products.length, dummyProducts.length);
    expect(repo.products.first.name, dummyProducts.first.name);
  });

  test('tambah, ubah, dan hapus produk tersimpan permanen', () async {
    await repo.load();

    // Create
    final product = Product(
      id: repo.nextId(),
      name: 'Hijab Uji',
      imageUrl: '',
      price: 25000,
      category: 'Segi Empat',
    );
    await repo.add(product);
    expect(repo.products.any((p) => p.id == product.id), isTrue);

    // Update
    final updated = Product(
      id: product.id,
      name: 'Hijab Uji Baru',
      imageUrl: '',
      price: 30000,
      category: 'Pashmina',
    );
    await repo.update(updated);
    expect(
      repo.products.firstWhere((p) => p.id == product.id).name,
      'Hijab Uji Baru',
    );

    // Delete
    await repo.remove(product.id);
    expect(repo.products.any((p) => p.id == product.id), isFalse);

    // Simulasi aplikasi dibuka ulang: data dimuat dari penyimpanan lokal.
    repo.resetForTest();
    await repo.load();
    expect(repo.products.any((p) => p.id == product.id), isFalse);
  });

  testWidgets('tambah produk lewat form kelola produk', (tester) async {
    await repo.load();
    await tester.pumpWidget(const MaterialApp(home: ProductManageScreen()));

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    // Isi nama dan harga
    await tester.enterText(find.byType(TextFormField).at(0), 'Hijab Test');
    await tester.enterText(find.byType(TextFormField).at(2), '15000');

    final saveButton = find.widgetWithText(ElevatedButton, 'Tambah Produk');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(repo.products.any((p) => p.name == 'Hijab Test'), isTrue);
    expect(find.text('Hijab Test'), findsOneWidget);
  });

  testWidgets('hapus produk lewat dialog konfirmasi', (tester) async {
    await repo.load();
    await tester.pumpWidget(const MaterialApp(home: ProductManageScreen()));

    final first = repo.products.first;
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(repo.products.any((p) => p.id == first.id), isFalse);
  });
}
