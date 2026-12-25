import 'package:flutter/material.dart';

/// Tampilkan pesan singkat. Pesan sebelumnya ditutup dulu agar snackbar
/// tidak menumpuk saat tombol ditekan berkali-kali.
void showAppSnack(
  BuildContext context,
  String message, {
  IconData? icon,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 2),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        action: action,
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 10),
            ],
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
