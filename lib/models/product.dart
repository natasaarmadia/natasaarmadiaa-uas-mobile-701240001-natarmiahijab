import 'package:flutter/painting.dart';

class Product {
  final int id;
  final String name;

  /// Path asset lokal (mis. 'assets/images/pashmina_basic.jpg')
  /// atau URL gambar (https://...).
  final String imageUrl;
  final int price;

  /// Harga sebelum diskon (nullable).
  final int? originalPrice;
  final String category;

  /// Deskripsi singkat produk.
  final String description;

  /// Pilihan warna yang tersedia. Kosong berarti memakai [defaultColors].
  final List<String> colors;

  /// Tandai produk sebagai koleksi terbaru (menampilkan label "Baru").
  final bool isNew;

  const Product({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.price,
    this.originalPrice,
    required this.category,
    this.description = '',
    this.colors = const [],
    this.isNew = false,
  });

  /// Pilihan warna umum bila produk belum punya daftar warna sendiri.
  static const List<String> defaultColors = [
    'Dusty Pink',
    'Cream',
    'Maroon',
    'Hitam',
    'Sage',
  ];

  /// Warna yang bisa dipilih pembeli untuk produk ini.
  List<String> get colorOptions => colors.isNotEmpty ? colors : defaultColors;

  /// True bila ada harga coret yang lebih mahal dari harga jual.
  bool get hasDiscount => originalPrice != null && originalPrice! > price;

  /// Persentase diskon (dibulatkan), 0 bila tidak ada diskon.
  int get discountPercent => hasDiscount
      ? (((originalPrice! - price) / originalPrice!) * 100).round()
      : 0;

  /// Deskripsi yang ditampilkan; memakai teks umum bila kosong.
  String get displayDescription => description.trim().isNotEmpty
      ? description.trim()
      : 'Hijab berkualitas dari Natarmia, dibuat dari bahan pilihan yang '
            'nyaman dipakai untuk sehari-hari maupun acara spesial.';

  Product copyWith({
    int? id,
    String? name,
    String? imageUrl,
    int? price,
    int? originalPrice,
    bool clearOriginalPrice = false,
    String? category,
    String? description,
    List<String>? colors,
    bool? isNew,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      originalPrice: clearOriginalPrice
          ? null
          : (originalPrice ?? this.originalPrice),
      category: category ?? this.category,
      description: description ?? this.description,
      colors: colors ?? this.colors,
      isNew: isNew ?? this.isNew,
    );
  }

  /// Konversi ke JSON untuk disimpan di Firebase / penyimpanan lokal.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'price': price,
    'originalPrice': originalPrice,
    'category': category,
    'description': description,
    'colors': colors,
    'isNew': isNew,
  };

  /// Buat produk dari JSON tersimpan. Field baru diberi nilai bawaan
  /// agar data lama (tanpa deskripsi/warna) tetap bisa dibaca.
  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: json['name'] as String? ?? '',
    imageUrl: json['imageUrl'] as String? ?? '',
    price: (json['price'] as num?)?.toInt() ?? 0,
    originalPrice: (json['originalPrice'] as num?)?.toInt(),
    category: json['category'] as String? ?? '',
    description: json['description'] as String? ?? '',
    colors: (json['colors'] as List?)?.whereType<String>().toList() ?? const [],
    isNew: json['isNew'] as bool? ?? false,
  );

  /// Format harga ke Rupiah, contoh: Rp 30.000
  String formatPrice(int amount) => formatRupiah(amount);

  /// Helper statis agar format harga bisa dipakai tanpa instance produk
  /// (misalnya untuk total keranjang).
  static String formatRupiah(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }
}

/// Warna tampilan (swatch) untuk nama-nama warna hijab.
class HijabColors {
  HijabColors._();

  static const Map<String, Color> _swatches = {
    'dusty pink': Color(0xFFD7A3A3),
    'dusty rose': Color(0xFFC48E8B),
    'mauve': Color(0xFF8E6E72),
    'taupe': Color(0xFF9A8B80),
    'cream': Color(0xFFF0E1C4),
    'nude': Color(0xFFD9B9A5),
    'peach': Color(0xFFE8B49A),
    'mocca': Color(0xFF8B6B5C),
    'milo': Color(0xFFA0887E),
    'coklat': Color(0xFF6E4E3E),
    'abu muda': Color(0xFFB5AFAA),
    'abu': Color(0xFF8F8A86),
    'army': Color(0xFF6F6A55),
    'olive': Color(0xFF7A7652),
    'sage': Color(0xFFA3B18A),
    'maroon': Color(0xFF7B1F3A),
    'hitam': Color(0xFF212121),
    'putih': Color(0xFFFAFAFA),
    'navy': Color(0xFF243B55),
  };

  /// Swatch untuk [name]; abu-abu netral bila nama tidak dikenal.
  static Color of(String name) =>
      _swatches[name.trim().toLowerCase()] ?? const Color(0xFFBDB3AE);
}

/// Produk bawaan katalog Natarmia.
///
/// Saat menambah produk bawaan baru, beri id baru dan naikkan
/// `ProductRepository.catalogVersion` agar produk itu juga masuk ke katalog
/// yang sudah tersimpan (Firestore / penyimpanan lokal).
List<Product> dummyProducts = const [
  Product(
    id: 1,
    name: 'Hijab Segi Empat',
    imageUrl: 'assets/images/hijab_segi_empat.jpg',
    price: 30000,
    originalPrice: 45000,
    category: 'Segi Empat',
    description:
        'Hijab segi empat polos yang ringan dan adem. '
        'Mudah dibentuk untuk gaya simpel sehari-hari ke kampus atau kantor.',
    colors: ['Dusty Pink', 'Maroon', 'Mocca', 'Cream', 'Hitam'],
  ),
  Product(
    id: 2,
    name: 'Pashmina Basic',
    imageUrl: 'assets/images/pashmina_basic.jpg',
    price: 40000,
    originalPrice: 55000,
    category: 'Pashmina',
    description:
        'Pashmina basic berbahan lembut dengan panjang yang pas '
        'untuk dililit. Nyaman dipakai seharian.',
    colors: ['Peach', 'Nude', 'Mocca', 'Hitam'],
  ),
  Product(
    id: 3,
    name: 'Pashmina Viscose',
    imageUrl: 'assets/images/pashmina_ceruty.jpg',
    price: 55000,
    originalPrice: 75000,
    category: 'Pashmina',
    description:
        'Pashmina Viscose yang jatuh lembut dan tidak '
        'menerawang. Tampil anggun untuk acara formal maupun hangout.',
    colors: ['Mauve', 'Taupe', 'Dusty Rose'],
    isNew: true,
  ),
  Product(
    id: 4,
    name: 'Segi Empat Voal Premium',
    imageUrl: 'assets/images/segi_empat_voal.jpg',
    price: 45000,
    originalPrice: 65000,
    category: 'Segi Empat',
    description:
        'Segi empat voal premium yang tegak di dahi dan tidak licin. '
        'Tersedia dalam pilihan warna netral yang mudah dipadukan.',
    colors: ['Abu Muda', 'Milo', 'Nude', 'Mocca', 'Hitam', 'Army'],
    isNew: true,
  ),
];
