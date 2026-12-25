import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'catalog_screen.dart';
import 'register_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/auth_layout.dart';

/// Halaman Masuk. Setelah berhasil, diarahkan ke Katalog.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _prefillEmail();
  }

  /// Isi email terakhir agar pengguna cukup mengetik password.
  Future<void> _prefillEmail() async {
    if (AuthService.usesFirebase) return;
    final email = await AuthService.getEmail();
    if (!mounted || email == null || _emailController.text.isNotEmpty) return;
    _emailController.text = email;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    // Login melalui Firebase Authentication (atau penyimpanan lokal
    // bila Firebase belum dikonfigurasi).
    final result = await AuthService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      _openCatalog();
    } else {
      showAppSnack(
        context,
        result.error ?? 'Email atau password salah',
        icon: Icons.error_outline,
      );
    }
  }

  void _openCatalog() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CatalogScreen()),
      (route) => false,
    );
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    final emailError = validateEmail(email);
    if (emailError != null) {
      showAppSnack(context, 'Isi email yang valid untuk reset password');
      return;
    }
    final result = await AuthService.sendPasswordReset(email);
    if (!mounted) return;
    showAppSnack(
      context,
      result.success
          ? 'Email reset password sudah dikirim ke $email'
          : (result.error ?? 'Gagal mengirim email reset'),
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Selamat Datang',
      subtitle: 'Masuk untuk melanjutkan belanja hijab favoritmu',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _isLoading ? null : _handleLogin(),
                decoration: InputDecoration(
                  hintText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Password wajib diisi'
                    : null,
              ),
              if (AuthService.usesFirebase)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _isLoading ? null : _handleForgotPassword,
                    child: const Text('Lupa password?'),
                  ),
                )
              else
                const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isLoading ? null : _handleLogin,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Masuk'),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Belum punya akun?',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      color: AppColors.muted,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: const Text('Daftar'),
                  ),
                ],
              ),
              const Divider(height: 20),
              TextButton.icon(
                onPressed: _openCatalog,
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                icon: const Icon(Icons.person_outline, size: 18),
                label: const Text('Masuk sebagai tamu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
