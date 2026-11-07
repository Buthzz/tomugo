import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/complete_profile_page.dart';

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

  testWidgets(
      'CompleteProfilePage menampilkan email read-only dan pilihan peran tanpa password/OTP',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    const dummyGoogleUser = AuthUser(
      id: 'usr-google-case-b',
      email: 'siti.khadijah@gmail.com',
      name: 'Siti Khadijah',
      role: UserRole.buyer,
      authProvider: AuthProvider.google,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: CompleteProfilePage(
          initialUser: dummyGoogleUser,
          onboardingToken: 'token-test-123',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verifikasi Judul & Subtitle
    expect(find.text('Lengkapi Profil'), findsWidgets);
    expect(find.text('Terverifikasi via Google'), findsOneWidget);
    expect(find.text('siti.khadijah@gmail.com'), findsOneWidget);

    // Verifikasi Nama otomatis terisi dari Google
    expect(find.widgetWithText(TextFormField, 'Siti Khadijah'), findsOneWidget);

    // Verifikasi Input Nomor HP ada
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('+62'), findsOneWidget);

    // Verifikasi Pilihan Peran: Hanya Pembeli & Pemilik Toko
    expect(find.text('Pembeli'), findsOneWidget);
    expect(find.text('Pemilik Toko'), findsOneWidget);
    expect(find.text('Kasir'), findsNothing);
    expect(find.text('Admin'), findsNothing);

    // Verifikasi TIDAK ADA password dan TIDAK ADA OTP
    expect(find.text('Kata Sandi'), findsNothing);
    expect(find.text('Konfirmasi Kata Sandi'), findsNothing);
    expect(find.text('OTP'), findsNothing);
    expect(find.text('Kirim Kode'), findsNothing);

    // Verifikasi Checkbox S&K dan Tombol CTA
    expect(find.byType(Checkbox), findsOneWidget);
    expect(
        find.widgetWithText(ElevatedButton, 'Lengkapi Profil'), findsOneWidget);
  });

  testWidgets('Submit form tanpa mencentang S&K memunculkan pesan validasi',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    const dummyGoogleUser = AuthUser(
      id: 'usr-google-case-b',
      email: 'siti.khadijah@gmail.com',
      name: 'Siti Khadijah',
      role: UserRole.buyer,
      authProvider: AuthProvider.google,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: CompleteProfilePage(
          initialUser: dummyGoogleUser,
          onboardingToken: 'token-test-123',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Masukkan nomor HP valid tapi jangan centang S&K
    await tester.enterText(
        find.widgetWithText(TextFormField, '812 3456 7890'), '81234567890');
    await tester.pump();

    // Tekan tombol Lengkapi Profil
    final submitBtn = find.widgetWithText(ElevatedButton, 'Lengkapi Profil');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Verifikasi pesan error muncul
    expect(find.text('Perhatian'), findsOneWidget);
    expect(find.textContaining('wajib menyetujui Syarat & Ketentuan'),
        findsOneWidget);
  });

  testWidgets('Submit form lengkap berhasil memperbarui state pengguna',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    const dummyGoogleUser = AuthUser(
      id: 'usr-google-case-b',
      email: 'siti.khadijah@gmail.com',
      name: 'Siti Khadijah',
      role: UserRole.buyer,
      authProvider: AuthProvider.google,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: CompleteProfilePage(
          initialUser: dummyGoogleUser,
          onboardingToken: 'token-test-123',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Masukkan nomor HP valid
    await tester.enterText(
        find.widgetWithText(TextFormField, '812 3456 7890'), '81234567890');

    // Centang checkbox S&K
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    // Tekan tombol Lengkapi Profil
    final submitBtn = find.widgetWithText(ElevatedButton, 'Lengkapi Profil');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Verifikasi profil pengguna kini terautentikasi lengkap
    expect(AuthController().isAuthenticated, isTrue);
    expect(AuthController().currentUser?.phoneNumber, '081234567890');
  });
}
