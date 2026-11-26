import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/complete_profile_page.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/auth/widgets/google_sign_in_button.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';

void main() {
  setUp(() {
    AuthController(repository: MockAuthRepository()).reset();
  });

  void configureMobileScreen(WidgetTester tester,
      {Size size = const Size(412, 915)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
  }

  // --- Alur Onboarding ke Katalog Publik (Guest) dan Login ---
  testWidgets(
      'Memuat OnboardingPage: Lewati & Lihat Katalog ke Katalog Publik, link Masuk ke LoginPage',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Belanja harian, dekat dari rumah'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    // Navigasi ke slide 2
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjut'), findsOneWidget);

    // Navigasi ke slide 3 (terakhir)
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Di slide terakhir CTA utama mengarah ke Katalog Publik ('Lihat Katalog')
    // dan tautan 'Sudah punya akun? Masuk' tetap tersedia untuk ke LoginPage
    expect(find.text('Dari toko sekitar, sesuai caramu'), findsOneWidget);
    expect(
        find.widgetWithText(ElevatedButton, 'Lihat Katalog'), findsOneWidget);

    // Tap link Masuk membuka LoginPage
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);

    // Kembali ke Onboarding dan tap Lihat Katalog masuk ke katalog publik sebagai Guest
    Navigator.of(tester.element(find.byType(LoginPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Lihat Katalog'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(BuyerMainScreen), findsOneWidget);
    expect(AuthController().isGuest, isTrue);
  });

  // --- 8 Skenario Wajib Pengujian Widget Auth (TMG-18) ---

  // 1. Skenario 1: Tombol tunggal 'Masuk dengan Google' terlihat (form email dinonaktifkan)
  testWidgets(
      'Skenario 1: Tampilan awal menyajikan tombol tunggal Masuk dengan Google',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang!'), findsOneWidget);
    expect(find.text('Silakan masuk ke akun TOMUGO Anda dengan Google.'),
        findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.byKey(const Key('login_with_google_button')), findsOneWidget);

    // Memastikan tombol masuk email dinonaktifkan
    expect(find.byKey(const Key('login_with_email_button')), findsNothing);
  });

  // 2. Skenario 2: Tombol 'Masuk dengan Google' terlihat
  testWidgets(
      'Skenario 2: Tombol Masuk dengan Google terlihat dengan logo multicolor resmi',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsOneWidget);
    expect(find.byType(GoogleLogoIcon), findsOneWidget);

    // Verifikasi spesifikasi ukuran logo Google (20-24 dp)
    final logoSize = tester.getSize(find.byType(GoogleLogoIcon));
    expect(logoSize.width, inInclusiveRange(20.0, 24.0));
    expect(logoSize.height, inInclusiveRange(20.0, 24.0));
  });

  // 3. Skenario 3: Tombol Daftar manual TIDAK terlihat
  testWidgets(
      'Skenario 3: Tombol Daftar manual dan elemen pendaftaran lama TIDAK terlihat',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    expect(find.text('Daftar'), findsNothing);
    expect(find.text('Daftar Akun Baru'), findsNothing);
    expect(find.text('Belum punya akun?'), findsNothing);
    expect(find.text('Belum punya akun? Daftar'), findsNothing);
    expect(find.text('Nomor HP'), findsNothing);
    expect(find.text('Kirim OTP'), findsNothing);
  });

  // 4. Skenario 4: Form email tidak ditampilkan pada mode tombol tunggal Google
  testWidgets(
      'Skenario 4: Form email tidak ditampilkan pada mode tombol tunggal Google',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    // Memastikan form input email, password, dan submit email tidak muncul
    expect(find.widgetWithText(TextField, 'nama@email.com'), findsNothing);
    expect(find.text('Alamat Email'), findsNothing);
    expect(find.text('Kata Sandi'), findsNothing);
    expect(find.byKey(const Key('submit_email_login_button')), findsNothing);
    expect(find.text('Lupa kata sandi?'), findsNothing);
  });

  // 5. Skenario 5: Google memanggil auth handler
  testWidgets(
      'Skenario 5: Google memanggil auth handler dan berhasil login Case A',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    // Tap tombol Masuk dengan Google
    final googleBtn = find.byKey(const Key('login_with_google_button'));
    await tester.ensureVisible(googleBtn);
    await tester.tap(googleBtn);
    await tester.pumpAndSettle();

    // Auth handler dieksekusi: pengguna terautentikasi Muttayah dan navigasi ke OwnerMainScreen
    expect(AuthController().isAuthenticated, isTrue);
    expect(AuthController().currentUser?.email, 'muttayah@gmail.com');
    expect(find.byType(OwnerMainScreen), findsOneWidget);
  });

  // 6. Skenario 6: Error Google ditangani (cancelled, network error, session expired)
  testWidgets(
      'Skenario 6a: Error Google Sign-In user cancelled ditangani dengan anggun',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseCancelled)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    // Tetap di LoginPage tanpa crash dan banner batal muncul
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.textContaining('dibatalkan'), findsOneWidget);
  });

  testWidgets(
      'Skenario 6b: Error Google Sign-In network error ditangani dengan umpan balik',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseNetworkError)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.textContaining('koneksi internet'), findsOneWidget);
  });

  testWidgets(
      'Skenario 6c: Error Google Sign-In session expired meminta pengguna masuk ulang',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseSessionExpired)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(
        find.textContaining('Sesi Google Anda telah berakhir'), findsOneWidget);
  });

  // 7. Skenario 7: Navigasi role (Owner Muttayah -> OwnerMainScreen, Buyer -> HomePage)
  testWidgets(
      'Skenario 7a: Navigasi role Owner (Muttayah) menuju ke OwnerMainScreen via Google Sign-In',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    expect(find.byType(OwnerMainScreen), findsOneWidget);
  });

  testWidgets(
      'Skenario 7c: Google Sign-In Case A Buyer langsung navigasi ke HomePage',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseABuyerComplete)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets(
      'Skenario 7d: Google Sign-In Case Akun Kasir — Kasir Demo langsung navigasi ke OwnerMainScreen tab Kasir (POS)',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseCashierComplete)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_with_google_button')));
    await tester.pumpAndSettle();

    expect(find.byType(OwnerMainScreen), findsOneWidget);
    expect(AuthController().userRole, UserRole.cashier);
    expect(find.text('Kasir Toko (POS)'), findsOneWidget);
  });

  // 8. Skenario 8: Responsif tanpa overflow pada mobile screen
  testWidgets(
      'Skenario 8: Responsif dan tidak ada overflow saat keyboard muncul pada mobile screen compact',
      (WidgetTester tester) async {
    // Layar compact 360 x 640 dp
    configureMobileScreen(tester, size: const Size(360, 640));

    await tester.pumpWidget(const MaterialApp(
        home:
            LoginPage(initialMockCase: GoogleMockCase.caseAExistingComplete)));
    await tester.pumpAndSettle();

    // Simulasikan keyboard virtual muncul setinggi 300 dp
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    // Scroll ke bagian bawah untuk memastikan scrollview bekerja lancar tanpa render overflow
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();

    // Pastikan tombol Google tetap dapat diakses tanpa overflow
    expect(find.byKey(const Key('login_with_google_button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Tombol Masuk dengan Google Case B mengarahkan ke halaman Lengkapi Profil',
      (WidgetTester tester) async {
    configureMobileScreen(tester);

    await tester.pumpWidget(const MaterialApp(
        home: LoginPage(initialMockCase: GoogleMockCase.caseBNewUser)));
    await tester.pumpAndSettle();

    final googleBtn = find.byKey(const Key('login_with_google_button'));
    await tester.ensureVisible(googleBtn);
    await tester.tap(googleBtn);
    await tester.pumpAndSettle();

    expect(find.byType(CompleteProfilePage), findsOneWidget);
    expect(find.text('siti.khadijah@gmail.com'), findsOneWidget);
  });
}
