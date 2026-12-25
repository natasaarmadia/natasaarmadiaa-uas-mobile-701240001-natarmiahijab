import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Layar Beranda: banner koleksi, keunggulan toko, kategori,
/// koleksi terbaru, dan grid produk unggulan Natarmia Hijab.
class HomeScreen extends StatefulWidget {
  /// Dipanggil saat tombol "Belanja Sekarang" / "Lihat Semua" ditekan,
  /// biasanya untuk pindah ke tab Produk.
  final VoidCallback? onShopNow;

  /// Dipanggil saat kartu kategori ditekan.
  final ValueChanged<String>? onOpenCategory;

  /// Keranjang bersama dari layar katalog.
  final CartModel cart;

  const HomeScreen({
    super.key,
    this.onShopNow,
    this.onOpenCategory,
    required this.cart,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _addToCart(Product product) {
    widget.cart.add(product);
    showAppSnack(
      context,
      '${product.name} masuk keranjang. Pilih warnanya di keranjang ya.',
      icon: Icons.check_circle_outline,
    );
  }

  void _openDetail(Product product, String heroPrefix) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          heroTag: '$heroPrefix-${product.id}',
          cart: widget.cart,
        ),
      ),
    );
  }

  void _openCategory(String category) {
    final callback = widget.onOpenCategory;
    if (callback != null) {
      callback(category);
    } else {
      widget.onShopNow?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListenableBuilder(
        listenable: ProductRepository.instance,
        builder: (context, _) {
          final repository = ProductRepository.instance;
          final products = repository.products;
          final newest = products.where((product) => product.isNew).toList();
          return CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              SliverToBoxAdapter(
                child: _PromoCarousel(
                  onShopNow: widget.onShopNow,
                  onOpenCategory: _openCategory,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              const SliverToBoxAdapter(child: _BenefitRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Kategori populer
              SliverToBoxAdapter(
                child: _SectionHeader(
                  'Kategori Populer',
                  onSeeAll: widget.onShopNow,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: _CategoryRow(products: products, onTap: _openCategory),
              ),

              // Koleksi terbaru (horizontal)
              if (newest.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(
                  child: _SectionHeader(
                    'Koleksi Terbaru',
                    subtitle: 'Baru masuk di Natarmia',
                    onSeeAll: widget.onShopNow,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 268,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: newest.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final product = newest[index];
                        return SizedBox(
                          width: 176,
                          child: ProductCard(
                            product: product,
                            isGrid: true,
                            heroTagPrefix: 'new',
                            onAdd: () => _addToCart(product),
                            onTap: () => _openDetail(product, 'new'),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: _SectionHeader(
                  'Produk Unggulan',
                  onSeeAll: widget.onShopNow,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              if (!repository.isLoaded)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (products.isEmpty)
                const SliverToBoxAdapter(child: _EmptyProducts())
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.66,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final product = products[index];
                      return ProductCard(
                        product: product,
                        onAdd: () => _addToCart(product),
                        isGrid: true,
                        heroTagPrefix: 'home',
                        onTap: () => _openDetail(product, 'home'),
                      );
                    }, childCount: products.length),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              const SliverToBoxAdapter(child: _ShippingCard()),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          );
        },
      ),
    );
  }
}

/// Data satu slide banner.
class _Promo {
  final String image;
  final String eyebrow;
  final String title;
  final String subtitle;
  final String? category;

  const _Promo({
    required this.image,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.category,
  });
}

/// Banner koleksi yang bisa digeser, memakai foto produk asli.
class _PromoCarousel extends StatefulWidget {
  final VoidCallback? onShopNow;
  final ValueChanged<String> onOpenCategory;

  const _PromoCarousel({this.onShopNow, required this.onOpenCategory});

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  static const _promos = [
    _Promo(
      image: 'assets/images/pashmina_ceruty.jpg',
      eyebrow: 'KOLEKSI BARU',
      title: 'Pashmina Ceruty\nBabydoll',
      subtitle: 'Diskon hingga 27%',
      category: 'Pashmina',
    ),
    _Promo(
      image: 'assets/images/segi_empat_voal.jpg',
      eyebrow: 'BEST PICK',
      title: 'Segi Empat\nVoal Premium',
      subtitle: '6 warna netral, mulai Rp 45.000',
      category: 'Segi Empat',
    ),
  ];

  final _controller = PageController(viewportFraction: 0.9);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 196,
          child: PageView.builder(
            controller: _controller,
            itemCount: _promos.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _buildSlide(_promos[index]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _promos.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.roseDark : AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSlide(_Promo promo) {
    void open() {
      final category = promo.category;
      if (category != null) {
        widget.onOpenCategory(category);
      } else {
        widget.onShopNow?.call();
      }
    }

    return GestureDetector(
      onTap: open,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: softShadow(0.12),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              promo.image,
              fit: BoxFit.cover,
              alignment: const Alignment(0.6, -0.4),
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: AppColors.rose),
            ),
            // Gradasi agar teks putih tetap terbaca di atas foto.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xE65A3D3A),
                    Color(0x995A3D3A),
                    Color(0x005A3D3A),
                  ],
                  stops: [0, 0.5, 0.85],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      promo.eyebrow,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    promo.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.brand(
                      size: 22,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    promo.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 34,
                    child: ElevatedButton(
                      onPressed: open,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.mocha,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        textStyle: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Belanja Sekarang'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiga keunggulan toko dalam satu baris.
class _BenefitRow extends StatelessWidget {
  const _BenefitRow();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.local_shipping_outlined, 'Gratis Ongkir', 'min. Rp 150rb'),
      (Icons.palette_outlined, 'Banyak Warna', 'pilih sesukamu'),
      (Icons.chat_outlined, 'Order Mudah', 'via WhatsApp'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Container(width: 1, height: 30, color: AppColors.line),
              Expanded(
                child: Column(
                  children: [
                    Icon(items[i].$1, color: AppColors.roseDark, size: 22),
                    const SizedBox(height: 4),
                    Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      items[i].$3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  const _SectionHeader(this.title, {this.subtitle, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.brand(size: 20, color: AppColors.ink),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                textStyle: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Lihat Semua'),
            ),
        ],
      ),
    );
  }
}

/// Kartu kategori bergambar (memakai foto produk pertama di kategori itu).
class _CategoryRow extends StatelessWidget {
  final List<Product> products;
  final ValueChanged<String> onTap;

  const _CategoryRow({required this.products, required this.onTap});

  static const _fallback = {
    'Segi Empat': 'assets/images/segi_empat_voal.jpg',
    'Pashmina': 'assets/images/pashmina_ceruty.jpg',
  };

  @override
  Widget build(BuildContext context) {
    final categories = <String>['Segi Empat', 'Pashmina'];
    for (final product in products) {
      final category = product.category.trim();
      if (category.isNotEmpty && !categories.contains(category)) {
        categories.add(category);
      }
    }

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final category = categories[index];
          final inCategory = products.where(
            (product) => product.category == category,
          );
          final image =
              _fallback[category] ??
              (inCategory.isNotEmpty ? inCategory.first.imageUrl : '');
          return _CategoryTile(
            label: category,
            count: inCategory.length,
            image: image,
            onTap: () => onTap(category),
          );
        },
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final int count;
  final String image;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.label,
    required this.count,
    required this.image,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 164,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.roseLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image.isNotEmpty && !image.startsWith('http'))
              Image.asset(
                image,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.6),
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x003E2C2A), Color(0xCC3E2C2A)],
                  stops: [0.3, 1],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.brand(size: 17, color: Colors.white),
                  ),
                  Text(
                    '$count produk',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.checkroom, size: 40, color: AppColors.rose),
          const SizedBox(height: 8),
          Text(
            'Belum ada produk',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          Text(
            'Tambahkan produk lewat menu Kelola Produk.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ShippingCard extends StatelessWidget {
  const _ShippingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.roseLight, Color(0xFFEBD3CF)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_shipping_outlined,
              color: AppColors.roseDark,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Gratis Ongkir',
                  style: AppText.brand(size: 18, color: AppColors.mocha),
                ),
                const SizedBox(height: 2),
                Text(
                  'Untuk pembelian di atas Rp 150.000 ke seluruh Indonesia',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.mocha.withValues(alpha: 0.85),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
