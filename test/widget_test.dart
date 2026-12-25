import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:natarmia_hijab/main.dart';
import 'package:natarmia_hijab/screens/register_screen.dart';

void main() {
  testWidgets('app smoke test: layar daftar tampil saat belum punya akun', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(const NatarmiaHijabApp());
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}
