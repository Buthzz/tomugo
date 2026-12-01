import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';

void main() {
  late AuthController authController;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
  });

  Widget buildTestApp(Widget home) {
    return MaterialApp(
      home: home,
    );
  }

  group('TOMUGO Navbar V2 & Profile Suite (TMG-20, TMG-22)', () {
    testWidgets(
        'Skenario 1: Owner melihat tepat 5 tab navigasi utama dan dapat berpindah tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester
          .pumpWidget(buildTestApp(const OwnerMainScreen(initialIndex: 0)));
      await tester.pumpAndSettle();

      // Memastikan tepat 5 tab navigasi Owner tersedia di BottomNavigationBar
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Barang'), findsOneWidget);
      expect(find.text('Pesanan'), findsOneWidget);
      expect(find.text('Laporan'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // Tab Kasir & Pengaturan tidak lagi menjadi tab di navbar bawah Owner
      expect(find.byIcon(Icons.calculate_outlined), findsNothing);

      // Default berada di Tab 0 (Ringkasan)
      expect(find.textContaining('Ibu Muttayah'), findsOneWidget);

      // Pindah ke Tab 1 (Barang)
      await tester.tap(find.text('Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Barang & Stok'), findsOneWidget);

      // Pindah ke Tab 2 (Pesanan)
      await tester.tap(find.text('Pesanan'));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan Masuk'), findsOneWidget);

      // Pindah ke Tab 3 (Laporan)
      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      expect(find.text('Laporan penjualan'), findsOneWidget);

      // Pindah ke Tab 4 (Profil)
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Pengguna'), findsOneWidget);
      expect(find.text('Informasi Akun'), findsOneWidget);
    });

    testWidgets(
        'Skenario 2: Icon Pengaturan di header kanan atas membuka OwnerCashierSettingsPage',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester
          .pumpWidget(buildTestApp(const OwnerMainScreen(initialIndex: 0)));
      await tester.pumpAndSettle();

      // Temukan icon button Pengaturan di header kanan atas
      final settingsBtn = find.byTooltip('Pengaturan');
      expect(settingsBtn, findsOneWidget);

      await tester.tap(settingsBtn);
      await tester.pumpAndSettle();

      // Halaman Pengaturan terbuka
      expect(find.byType(OwnerCashierSettingsPage), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Kelola akun kasir toko Anda'), findsOneWidget);

      // Tombol kembali di header berfungsi menutup halaman Pengaturan
      final backBtn = find.byIcon(Icons.arrow_back);
      expect(backBtn, findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      // Kembali ke halaman Ringkasan
      expect(find.byType(OwnerCashierSettingsPage), findsNothing);
      expect(find.textContaining('Ibu Muttayah'), findsOneWidget);
    });

    testWidgets(
        'Skenario 3: Tombol "Buka Kasir" di Ringkasan membuka POS dengan navigasi kembali',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester
          .pumpWidget(buildTestApp(const OwnerMainScreen(initialIndex: 0)));
      await tester.pumpAndSettle();

      // Klik tombol Buka Kasir
      final bukaKasirBtn = find.text('Buka Kasir');
      expect(bukaKasirBtn, findsOneWidget);
      await tester.tap(bukaKasirBtn);
      await tester.pumpAndSettle();

      // Layar POS Kasir terbuka
      expect(find.byType(PosCashierPage), findsOneWidget);
      expect(find.text('Kasir Toko (POS)'), findsOneWidget);

      // Memiliki tombol kembali ke Ringkasan
      final backBtn = find.byIcon(Icons.arrow_back);
      expect(backBtn, findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      // Kembali ke Ringkasan
      expect(find.byType(PosCashierPage), findsNothing);
      expect(find.textContaining('Ibu Muttayah'), findsOneWidget);
    });

    testWidgets(
        'Skenario 4: Kasir hanya melihat tepat 3 tab (Beranda, Kasir POS, Profil)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(const AuthUser(
        id: 'usr-cashier-001',
        email: 'kasir@tomugo.com',
        name: 'Dewi Kasir',
        role: UserRole.cashier,
        isProfileComplete: true,
      ));

      await tester
          .pumpWidget(buildTestApp(const OwnerMainScreen(initialIndex: 1)));
      await tester.pumpAndSettle();

      // Kasir hanya memiliki tepat 3 tab di navbar
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Kasir (POS)'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // Fitur Owner tidak tampil pada navigasi Kasir
      expect(find.text('Ringkasan'), findsNothing);
      expect(find.text('Laporan'), findsNothing);
      expect(find.text('Pengaturan'), findsNothing);

      // Default aktif di Kasir (POS)
      expect(find.text('Kasir Toko (POS)'), findsOneWidget);

      // Pindah ke Beranda (Katalog)
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Katalog Toko'), findsOneWidget);
      // Tombol Tambah Barang disembunyikan untuk Kasir
      expect(find.text('Tambah'), findsNothing);

      // Pindah ke Profil Kasir
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Profil Pengguna'), findsOneWidget);
      expect(find.text('Dewi Kasir'), findsOneWidget);
      expect(find.text('Kasir'), findsWidgets);
      expect(find.text('Operasional Kasir'), findsOneWidget);
      // Manajemen Akun Kasir tidak tersedia untuk kasir
      expect(find.text('Manajemen Akun Kasir'), findsNothing);
    });

    testWidgets(
        'Skenario 5: Halaman Profil Owner menampilkan manajemen akun kasir & logout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester
          .pumpWidget(buildTestApp(const ProfilePage(showBackButton: false)));
      await tester.pumpAndSettle();

      expect(find.text('Profil Pengguna'), findsOneWidget);
      expect(find.text('Ibu Muttayah'), findsOneWidget);
      expect(find.text('Pemilik Toko'), findsWidgets);
      expect(find.text('Toko Muttoyah'), findsOneWidget);
      expect(find.text('owner@tomugo.com'), findsOneWidget);

      // Opsi manajemen toko tersedia untuk owner, tanpa alat demo/mode uji (TMG-88)
      expect(find.text('Manajemen Akun Kasir'), findsOneWidget);
      expect(find.text('Informasi Toko'), findsOneWidget);
      expect(find.text('Reset Data Demo'), findsNothing);
      expect(find.text('Ganti Peran Akun (Mode Uji)'), findsNothing);

      // Uji alur dialog logout
      final logoutTile = find.text('Keluar dari Akun');
      expect(logoutTile, findsOneWidget);
      await tester.scrollUntilVisible(logoutTile, 100);
      await tester.tap(logoutTile);
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);

      // Ketuk Batal menutup dialog
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari Akun?'), findsNothing);

      // Ketuk Keluar melakukan logout
      await tester.tap(logoutTile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(authController.isAuthenticated, isFalse);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
