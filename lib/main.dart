import 'package:flutter/material.dart';

import 'services/auth_service.dart';
import 'services/firebase_service.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/catalog_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Siapkan Firebase (Cloud Firestore + Authentication).
  // Bila belum dikonfigurasi, aplikasi memakai penyimpanan lokal cadangan.
  await FirebaseService.initialize();
  runApp(const NatarmiaHijabApp());
}

class NatarmiaHijabApp extends StatelessWidget {
  const NatarmiaHijabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Natarmia Hijab',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const _AuthCheckWrapper(),
    );
  }
}

/// Wrapper yang memeriksa status login dan pendaftaran.
/// - Sudah login   → CatalogScreen (tidak perlu login lagi)
/// - Sudah daftar  → LoginScreen
/// - Belum daftar  → RegisterScreen
class _AuthCheckWrapper extends StatefulWidget {
  const _AuthCheckWrapper();

  @override
  State<_AuthCheckWrapper> createState() => _AuthCheckWrapperState();
}

class _AuthCheckWrapperState extends State<_AuthCheckWrapper> {
  bool _isLoggedIn = false;
  bool _isRegistered = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final loggedIn = await AuthService.isLoggedIn();
    final registered = await AuthService.isRegistered();
    if (!mounted) return;
    setState(() {
      _isLoggedIn = loggedIn;
      _isRegistered = registered;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 220,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox(height: 220),
              ),
              const SizedBox(height: 8),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoggedIn) return const CatalogScreen();
    if (_isRegistered) return const LoginScreen();
    return const RegisterScreen();
  }
}
