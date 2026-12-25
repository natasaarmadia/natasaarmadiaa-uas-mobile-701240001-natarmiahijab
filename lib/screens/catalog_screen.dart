import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'home_screen.dart';
import 'login_screen.dart';
import 'products_screen.dart';
import 'cart_screen.dart';
import 'product_manage_screen.dart';
import '../models/cart.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/cart_icon.dart';
import '../widgets/store_header.dart';

/// Layar utama dengan Navigation Bar 3 tab:
/// 1. Beranda — banner, kategori, dan produk unggulan Natarmia Hijab
/// 2. Produk — daftar produk dengan pencarian dan filter kategori
/// 3. WhatsApp — pemesanan ke nomor 089692091046
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  int _selectedIndex = 0;

  /// Keranjang yang dipakai bersama oleh Beranda, Produk, dan halaman Keranjang.
  /// Setiap perubahan disimpan permanen (Firestore atau lokal).
  final CartService _cartService = CartService();
  late final CartModel _cart = CartModel(onChanged: _cartService.save);

  /// Kategori yang dipilih untuk tab Produk (null = semua).
  final ValueNotifier<String?> _category = ValueNotifier<String?>(null);

  bool _isLoggedIn = false;
  String? _userName;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    // Muat katalog produk dari penyimpanan permanen (sekali saja).
    ProductRepository.instance.load();
    _restoreCart();
    _loadUser();
  }

  /// Pulihkan keranjang tersimpan tanpa membuang barang yang sudah
  /// ditambahkan selama data dimuat.
  Future<void> _restoreCart() async {
    final lines = await _cartService.load();
    if (!mounted || lines.isEmpty) return;
    _cart.restore(lines);
  }

  Future<void> _loadUser() async {
    final loggedIn = await AuthService.isLoggedIn();
    final name = loggedIn ? await AuthService.getName() : null;
    final email = loggedIn ? await AuthService.getEmail() : null;
    if (!mounted) return;
    setState(() {
      _isLoggedIn = loggedIn;
      _userName = name;
      _userEmail = email;
    });
  }

  @override
  void dispose() {
    _cart.dispose();
    _category.dispose();
    super.dispose();
  }

  void _openCart() {
    // Snackbar "masuk keranjang" tidak perlu ikut ke halaman keranjang.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CartScreen(cart: _cart)));
  }

  /// Pindah ke tab Produk, opsional dengan filter kategori.
  void _openProducts([String? category]) {
    _category.value = category;
    setState(() => _selectedIndex = 1);
  }

  void _openManageProducts() {
    // Dengan Firebase, hanya akun yang login yang boleh mengubah katalog.
    if (AuthService.usesFirebase && !_isLoggedIn) {
      showAppSnack(
        context,
        'Masuk dengan akun terlebih dahulu untuk mengelola produk.',
        icon: Icons.lock_outline,
      );
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ProductManageScreen()));
  }

  Future<void> _openWhatsApp() async {
    final opened = await WhatsAppService.open(WhatsAppService.greeting());
    if (!opened && mounted) {
      showAppSnack(context, 'WhatsApp tidak dapat dibuka pada perangkat ini.');
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk berbelanja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AuthService.logout();
    if (!mounted) return;
    _goToLogin();
  }

  void _goToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  List<Widget> _actions() {
    return [
      ListenableBuilder(
        listenable: _cart,
        builder: (context, _) =>
            CartIcon(itemCount: _cart.itemCount, onTap: _openCart),
      ),
      PopupMenuButton<String>(
        tooltip: 'Menu',
        icon: const Icon(Icons.more_vert, color: AppColors.mocha),
        onSelected: (value) {
          switch (value) {
            case 'manage':
              _openManageProducts();
            case 'whatsapp':
              _openWhatsApp();
            case 'logout':
              _logout();
            case 'login':
              _goToLogin();
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            enabled: false,
            child: _AccountSummary(
              name: _isLoggedIn ? _userName : null,
              email: _isLoggedIn ? _userEmail : null,
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'manage',
            child: _MenuRow(Icons.inventory_2_outlined, 'Kelola Produk'),
          ),
          const PopupMenuItem(
            value: 'whatsapp',
            child: _MenuRow(Icons.chat_outlined, 'Hubungi Penjual'),
          ),
          if (_isLoggedIn)
            const PopupMenuItem(
              value: 'logout',
              child: _MenuRow(Icons.logout, 'Logout'),
            )
          else
            const PopupMenuItem(
              value: 'login',
              child: _MenuRow(Icons.login, 'Masuk / Daftar'),
            ),
        ],
      ),
      const SizedBox(width: 4),
    ];
  }

  PreferredSizeWidget _buildAppBar() {
    if (_selectedIndex == 0) {
      return AppBar(
        toolbarHeight: 76,
        titleSpacing: 20,
        title: StoreHeader(userName: _isLoggedIn ? _userName : null),
        actions: _actions(),
      );
    }
    return AppBar(
      titleSpacing: 20,
      title: const Text('Produk'),
      actions: _actions(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            cart: _cart,
            onShopNow: _openProducts,
            onOpenCategory: _openProducts,
          ),
          ProductsScreen(cart: _cart, category: _category),
          // WhatsApp dibuka eksternal, tidak ada layar dalam aplikasi
          const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (index == 2) {
            _openWhatsApp();
            return; // jangan ganti tab, WhatsApp dibuka di luar aplikasi
          }
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Produk',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat),
            label: 'WhatsApp',
          ),
        ],
      ),
    );
  }
}

class _AccountSummary extends StatelessWidget {
  final String? name;
  final String? email;

  const _AccountSummary({this.name, this.email});

  @override
  Widget build(BuildContext context) {
    final isGuest = name == null && email == null;
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.roseLight,
          child: Icon(
            isGuest ? Icons.person_outline : Icons.person,
            color: AppColors.roseDark,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isGuest ? 'Tamu' : (name?.isNotEmpty == true ? name! : 'Akun'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Text(
                isGuest ? 'Belum masuk' : (email ?? ''),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MenuRow(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.mocha),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}
