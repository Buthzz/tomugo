import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/complete_profile_page.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/auth/widgets/google_sign_in_button.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';

void main() {
  setUp(() {
    AuthController(repository: MockAuthRepository()).reset();
  });

  void configureMobileScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('Memuat OnboardingPage dan navigasi ke LoginPage',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Belanja harian, dekat dari rumah'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);

    // Navigasi ke slide 2
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjut'), findsOneWidget);

    // Navigasi ke slide 3 (terakhir)
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Di slide terakhir tombol bertuliskan 'Masuk' (bukan 'Daftar')
    expect(find.text('Dari toko sekitar, sesuai caramu'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Masuk'), findsOneWidget);

    // Tap tombol Masuk membuka LoginPage
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets(
      'LoginPage menampilkan Email, Kata Sandi, dan Tombol Google tanpa alur OTP',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    // Verifikasi Heading & Subtitle
    expect(find.text('Masuk'), findsWidgets);
    expect(
        find.text('Masuk untuk melanjutkan belanja atau mengelola toko Anda.'),
        findsOneWidget);

    // Verifikasi Input Email & Password
    expect(find.text('Alamat Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Masuk'), findsOneWidget);

    // Verifikasi Divider "atau" & Tombol Google
    expect(find.text('atau'), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsOneWidget);
    expect(find.byType(GoogleLogoIcon), findsOneWidget);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
    final logoSize = tester.getSize(find.byType(GoogleLogoIcon));
    expect(logoSize.width, inInclusiveRange(20.0, 24.0));
    expect(logoSize.height, inInclusiveRange(20.0, 24.0));

    // Verifikasi TIDAK ADA elemen OTP atau pendaftaran manual lama
    expect(find.text('Nomor HP'), findsNothing);
    expect(find.text('Kirim OTP'), findsNothing);
    expect(find.text('Belum punya akun? Daftar'), findsNothing);
  });

  testWidgets(
      'Dialog Lupa Kata Sandi menampilkan info resmi dependensi backend tanpa OTP',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    // Tap link 'Lupa kata sandi?'
    final forgotBtn = find.text('Lupa kata sandi?');
    await tester.ensureVisible(forgotBtn);
    await tester.tap(forgotBtn);
    await tester.pumpAndSettle();

    // Verifikasi dialog muncul
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Lupa Kata Sandi'), findsOneWidget);
    expect(find.textContaining('integrasi backend'), findsOneWidget);

    // Tutup dialog
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Login email/password salah menampilkan umpan balik error',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    // Isi email & password salah
    await tester.enterText(
        find.widgetWithText(TextField, 'nama@email.com'), 'salah@email.com');
    await tester.enterText(
        find.widgetWithText(TextField, '••••••••'), 'pass_salah');
    await tester.pump();

    // Tap tombol Masuk
    final submitBtn = find.widgetWithText(ElevatedButton, 'Masuk');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Verifikasi banner error muncul
    expect(find.text('Masuk Gagal'), findsOneWidget);
    expect(find.textContaining('tidak sesuai'), findsOneWidget);
  });

  testWidgets(
      'Tombol Lanjutkan dengan Google Case B mengarahkan ke halaman Lengkapi Profil',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    // Ubah kasus pengujian ke Case B (Akun Baru)
    final changeCaseBtn = find.text('Ubah Kasus');
    await tester.ensureVisible(changeCaseBtn);
    await tester.tap(changeCaseBtn);
    await tester.pumpAndSettle();

    final caseBOption = find.textContaining('Case B: Akun Google Baru');
    await tester.ensureVisible(caseBOption);
    await tester.tap(caseBOption);
    await tester.pumpAndSettle();

    // Tap tombol Google Sign-In
    final googleBtn = find.byType(GoogleSignInButton);
    await tester.ensureVisible(googleBtn);
    await tester.tap(googleBtn);
    await tester.pumpAndSettle();

    // Memverifikasi navigasi ke CompleteProfilePage
    expect(find.byType(CompleteProfilePage), findsOneWidget);
    expect(find.text('siti.khadijah@gmail.com'), findsOneWidget);
  });
}
