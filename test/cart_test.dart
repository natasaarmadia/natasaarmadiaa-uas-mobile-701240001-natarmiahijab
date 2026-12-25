import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:natarmia_hijab/models/cart.dart';
import 'package:natarmia_hijab/models/product.dart';
import 'package:natarmia_hijab/screens/cart_screen.dart';
import 'package:natarmia_hijab/widgets/cart_icon.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('CartModel', () {
    test('menambah produk yang sama menaikkan jumlah, bukan baris baru', () {
      final cart = CartModel();
      final product = dummyProducts.first;
      cart.add(product);
      cart.add(product);
      expect(cart.lines.length, 1);
      expect(cart.itemCount, 2);
      expect(cart.totalPrice, product.price * 2);
    });

    test('decrement menghapus baris saat jumlah tinggal 1', () {
      final cart = CartModel();
      cart.add(dummyProducts.first);
      cart.decrement(cart.lines.first);
      expect(cart.isEmpty, isTrue);
      expect(cart.itemCount, 0);
    });

    test('produk berbeda ikut dijumlahkan', () {
      final cart = CartModel();
      cart.add(dummyProducts[0]);
      cart.add(dummyProducts[1]);
      expect(cart.itemCount, 2);
      expect(cart.totalPrice, dummyProducts[0].price + dummyProducts[1].price);
    });

    test('warna dan catatan tersimpan di baris keranjang', () {
      final cart = CartModel()..add(dummyProducts.first);
      final line = cart.lines.first;

      cart.setColor(line, 'Maroon');
      cart.setNote(line, 'packing rapi');

      expect(line.color, 'Maroon');
      expect(line.note, 'packing rapi');
    });
  });

  group('CartIcon', () {
    testWidgets('menampilkan badge angka saat ada item', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CartIcon(itemCount: 3, onTap: () {})),
        ),
      );
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('badge tersembunyi saat keranjang kosong', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CartIcon(itemCount: 0, onTap: () {})),
        ),
      );
      expect(find.byType(Text), findsNothing);
    });
  });

  group('CartScreen', () {
    testWidgets('menampilkan item, jumlah, dan total', (tester) async {
      final cart = CartModel()..add(dummyProducts.first);
      await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));
      expect(find.text(dummyProducts.first.name), findsOneWidget);
      expect(find.textContaining('1 item'), findsOneWidget);
      expect(
        find.text(Product.formatRupiah(dummyProducts.first.price)),
        findsWidgets,
      );
    });

    testWidgets('menampilkan keadaan kosong', (tester) async {
      await tester.pumpWidget(MaterialApp(home: CartScreen(cart: CartModel())));
      expect(find.text('Keranjang masih kosong'), findsOneWidget);
    });

    testWidgets('bisa memilih warna dan menulis catatan', (tester) async {
      final cart = CartModel()..add(dummyProducts.first);
      await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));

      await tester.tap(find.text('Maroon'));
      await tester.pump();
      expect(cart.lines.first.color, 'Maroon');

      await tester.enterText(find.byType(TextField), 'packing rapi');
      expect(cart.lines.first.note, 'packing rapi');
    });

    testWidgets('checkout diblokir jika warna belum dipilih', (tester) async {
      final cart = CartModel()..add(dummyProducts.first);
      await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));

      // Label menandai bahwa warna wajib dipilih
      expect(find.text('Warna (wajib dipilih)'), findsOneWidget);

      await tester.tap(find.text('Checkout'));
      await tester.pump();

      // Muncul peringatan dan warna tetap kosong
      expect(
        find.text('Pilih warna untuk setiap produk sebelum checkout.'),
        findsOneWidget,
      );
      expect(cart.lines.first.color, isNull);

      // Setelah memilih warna, penanda wajib hilang
      await tester.tap(find.text('Maroon'));
      await tester.pump();
      expect(find.text('Warna (wajib dipilih)'), findsNothing);
    });
  });
}
