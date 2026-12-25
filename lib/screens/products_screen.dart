import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Urutan daftar produk.
enum _SortMode { recommended, cheapest, priciest, biggestDiscount }

/// Layar Produk: pencarian, filter kategori, urutan, dan grid produk.
class ProductsScreen extends StatefulWidget {
  final CartModel cart;

  /// Kategori terpilih yang bisa diubah dari Beranda (null = semua).
  final ValueNotifier<String?>? category;

  const ProductsScreen({super.key, required this.cart, this.category});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _SortMode _sort = _SortMode.recommended;

  /// Dipakai bila layar tidak diberi [ProductsScreen.category].
  String? _localCategory;

  String? get _category {
    final notifier = widget.category;
    return notifier != null ? notifier.value : _localCategory;
  }

  @override
  void initState() {
    super.initState();
    widget.category?.addListener(_onCategoryChanged);
  }

  @override
  void didUpdateWidget(covariant ProductsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category) {
      oldWidget.category?.removeListener(_onCategoryChanged);
      widget.category?.addListener(_onCategoryChanged);
    }
  }

  @override
  void dispose() {
    widget.category?.removeListener(_onCategoryChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onCategoryChanged() {
    if (mounted) setState(() {});
  }

  void _selectCategory(String? category) {
    final notifier = widget.category;
    if (notifier != null) {
      notifier.value = category;
    } else {
      setState(() => _localCategory = category);
    }
  }

  void _addToCart(Product product) {
    widget.cart.add(product);
    showAppSnack(
      context,
      '${product.name} masuk keranjang. Pilih warnanya di keranjang ya.',
      icon: Icons.check_circle_outline,
    );
  }

  List<Product> _visible(List<Product> products) {
    final query = _query.trim().toLowerCase();
    final result = products.where((product) {
      if (_category != null && product.category != _category) return false;
      if (query.isEmpty) return true;
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.colorOptions.any((c) => c.toLowerCase().contains(query));
    }).toList();

    switch (_sort) {
      case _SortMode.recommended:
        result.sort((a, b) {
          if (a.isNew != b.isNew) return a.isNew ? -1 : 1;
          return a.id.compareTo(b.id);
        });
      case _SortMode.cheapest:
        result.sort((a, b) => a.price.compareTo(b.price));
      case _SortMode.priciest:
        result.sort((a, b) => b.price.compareTo(a.price));
      case _SortMode.biggestDiscount:
        result.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListenableBuilder(
        listenable: ProductRepository.instance,
        builder: (context, _) {
          final repository = ProductRepository.instance;
          final products = _visible(repository.products);
          final categories = repository.categories;

          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(child: _buildSearch()),
              SliverToBoxAdapter(child: _buildFilters(categories)),
              SliverToBoxAdapter(child: _buildResultBar(products.length)),
              if (!repository.isLoaded)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (products.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmpty(repository.products.isEmpty),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.66,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final product = products[index];
                      return ProductCard(
                        product: product,
                        isGrid: true,
                        onAdd: () => _addToCart(product),
                        heroTagPrefix: 'list',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProductDetailScreen(
                                product: product,
                                heroTag: 'list-${product.id}',
                                cart: widget.cart,
                              ),
                            ),
                          );
                        },
                      );
                    }, childCount: products.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) => setState(() => _query = value),
        style: GoogleFonts.poppins(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Cari pashmina, segi empat, warna...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildFilters(List<String> categories) {
    final options = <String?>[null, ...categories];
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = options[index];
          final selected = option == _category;
          // Pil buatan sendiri: ChoiceChip dengan showCheckmark: false
          // salah mengukur lebar label sehingga teksnya terpotong.
          return _CategoryPill(
            label: option ?? 'Semua',
            selected: selected,
            onTap: () => _selectCategory(option),
          );
        },
      ),
    );
  }

  Widget _buildResultBar(int count) {
    const labels = {
      _SortMode.recommended: 'Rekomendasi',
      _SortMode.cheapest: 'Harga terendah',
      _SortMode.priciest: 'Harga tertinggi',
      _SortMode.biggestDiscount: 'Diskon terbesar',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count produk',
              style: GoogleFonts.poppins(fontSize: 12, color: AppColors.muted),
            ),
          ),
          PopupMenuButton<_SortMode>(
            tooltip: 'Urutkan',
            initialValue: _sort,
            onSelected: (mode) => setState(() => _sort = mode),
            itemBuilder: (context) => [
              for (final entry in labels.entries)
                PopupMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.swap_vert, size: 18, color: AppColors.mocha),
                  const SizedBox(width: 4),
                  Text(
                    labels[_sort]!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mocha,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(bool catalogEmpty) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 56, color: AppColors.rose),
          const SizedBox(height: 10),
          Text(
            catalogEmpty ? 'Belum ada produk' : 'Produk tidak ditemukan',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            catalogEmpty
                ? 'Tambahkan produk lewat menu Kelola Produk.'
                : 'Coba kata kunci atau kategori lain.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 12, color: AppColors.muted),
          ),
          if (!catalogEmpty) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
                _selectCategory(null);
              },
              child: const Text('Reset filter'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pil kategori: rose saat dipilih, putih bergaris saat tidak.
class _CategoryPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.roseDark : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? AppColors.roseDark : AppColors.line,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
