import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';

void main() {
  late AuthController authController;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
  });

  Widget buildTestApp({Key? key, Widget? home, String? initialRoute}) {
    return MaterialApp(
      key: key,
      initialRoute: initialRoute,
      onGenerateRoute: AppRouter.generateRoute,
      home: home,
    );
  }

  group('Buyer Navigation & Shell (TMG-19)', () {
    testWidgets(
      'BuyerMainScreen menampilkan tepat 2 tab di bottom navbar (Beranda & Profil)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestApp(home: const BuyerMainScreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Verifikasi keberadaan bottom navigation bar pembeli
        expect(find.byKey(const ValueKey('buyer_bottom_navigation_bar')),
            findsOneWidget);

        // Verifikasi tepat 2 item navigasi
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);

        // Verifikasi tidak ada tab admin atau kasir
        expect(find.text('Kasir'), findsNothing);
        expect(find.text('Kasir (POS)'), findsNothing);
        expect(find.text('Ringkasan'), findsNothing);
        expect(find.text('Laporan'), findsNothing);
        expect(find.text('Barang'), findsNothing);
        expect(find.text('Pesanan'), findsNothing);
        expect(find.text('Pengaturan'), findsNothing);
      },
    );

    testWidgets(
      'HomePage untuk Pembeli tidak menampilkan shortcut Mode Pemilik dan ikon toko membuka dialog info',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestApp(home: const BuyerMainScreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Pembeli TIDAK boleh melihat tooltip 'Mode Pemilik (TMG-23)' di header
        expect(find.byTooltip('Mode Pemilik (TMG-23)'), findsNothing);

        // Header harus menampilkan ikon 'Informasi Toko'
        final storeInfoBtn = find.byTooltip('Informasi Toko');
        expect(storeInfoBtn, findsOneWidget);

        // Ketuk ikon Informasi Toko membuka AlertDialog informasi Toko Muttoyah
        await tester.tap(storeInfoBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('home_store_info_dialog')),
            findsOneWidget);
        expect(find.text('Informasi Toko'), findsWidgets);
        expect(find.text('Toko Muttoyah'), findsOneWidget);
        expect(find.byKey(const ValueKey('store_info_dialog_address')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('store_info_dialog_hours')),
            findsOneWidget);

        // Tutup dialog
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('home_store_info_dialog')), findsNothing);
      },
    );

    testWidgets(
      'Perpindahan tab dari Beranda ke Profil dan tombol Profil Saya di header berfungsi',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          phoneNumber: '+62 812-9876-5432',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestApp(home: const BuyerMainScreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Ketuk tombol Profil Saya di AppBar HomePage
        final profileHeaderBtn = find.byTooltip('Profil Saya');
        expect(profileHeaderBtn, findsOneWidget);
        await tester.tap(profileHeaderBtn);
        await tester.pumpAndSettle();

        // Harus beralih ke halaman Profil
        expect(find.text('Profil Pengguna'), findsOneWidget);
        expect(
            find.text('Informasi akun dan aktivitas belanja'), findsOneWidget);
        expect(find.text('Rina Pembeli'), findsOneWidget);
        expect(find.text('Pembeli'), findsWidgets);
        expect(find.text('buyer@tomugo.com'), findsOneWidget);
        expect(find.text('+62 812-9876-5432'), findsOneWidget);

        // Verifikasi menu khusus Pembeli di Section 2
        expect(find.text('Bantuan & Informasi Toko'), findsOneWidget);
        expect(find.text('Informasi Toko Muttoyah'), findsOneWidget);
        expect(find.text('Bantuan & Layanan Pelanggan'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Ketentuan Layanan & Privasi'),
          100,
        );
        expect(find.text('Ketentuan Layanan & Privasi'), findsOneWidget);
        expect(find.textContaining('TMG-'), findsNothing);

        // Pembeli tidak boleh melihat menu Owner atau Kasir di Profil
        expect(find.text('Manajemen Akun Kasir'), findsNothing);
        expect(find.text('Reset Data Demo'), findsNothing);
        expect(find.text('Hak Akses Kasir'), findsNothing);
        expect(find.text('Panduan Operasional POS'), findsNothing);

        // Beralih kembali ke Beranda melalui navbar
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();

        expect(find.text('Toko Muttayah'), findsOneWidget);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      'Dialog Bantuan dan Kebijakan Privasi (TMG-19) pada Profil Pembeli dapat dibuka',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(
          buildTestApp(home: const BuyerMainScreen(initialIndex: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Buka dialog Bantuan & Layanan
        await tester.scrollUntilVisible(
          find.text('Bantuan & Layanan Pelanggan'),
          100,
        );
        await tester.tap(find.text('Bantuan & Layanan Pelanggan'));
        await tester.pumpAndSettle();

        expect(find.text('Bantuan & Layanan'), findsOneWidget);
        expect(find.text('bantuan@tomugo.com'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Buka dialog Ketentuan Layanan & Privasi (tanpa kode Jira)
        await tester.scrollUntilVisible(
          find.text('Ketentuan Layanan & Privasi'),
          100,
        );
        await tester.tap(find.text('Ketentuan Layanan & Privasi'));
        await tester.pumpAndSettle();

        expect(find.text('Ketentuan Layanan & Privasi'), findsWidgets);
        expect(find.textContaining('TMG-'), findsNothing);
        expect(
          find.textContaining(
              'Data akun, email, dan nomor HP Anda tersimpan aman'),
          findsOneWidget,
        );
        await tester.tap(find.text('Mengerti'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Logout dari Profil Pembeli memunculkan konfirmasi dialog dan kembali ke LoginPage',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));
        expect(authController.isAuthenticated, isTrue);

        await tester.pumpWidget(
          buildTestApp(home: const BuyerMainScreen(initialIndex: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Scroll hingga tombol 'Keluar dari Akun' terlihat
        await tester.scrollUntilVisible(find.text('Keluar dari Akun'), 150);

        // Ketuk 'Keluar dari Akun'
        await tester.tap(find.text('Keluar dari Akun'));
        await tester.pumpAndSettle();

        // Dialog konfirmasi harus muncul
        expect(find.text('Keluar dari Akun?'), findsOneWidget);
        expect(
          find.text(
              'Apakah Anda yakin ingin keluar dari sesi akun "Rina Pembeli"?'),
          findsOneWidget,
        );

        // Uji tombol Batal
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(find.text('Keluar dari Akun?'), findsNothing);
        expect(authController.isAuthenticated, isTrue);

        // Ketuk Keluar lagi dan konfirmasi
        await tester.tap(find.text('Keluar dari Akun'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();

        // Status auth harus null dan diarahkan ke LoginPage
        expect(authController.isAuthenticated, isFalse);
        expect(authController.currentUser, isNull);
        expect(find.byType(LoginPage), findsOneWidget);
      },
    );

    testWidgets(
      'Pembeli yang mencoba mengakses rute Owner/POS dialihkan ke AccessDeniedPage (TMG-18 / TMG-19)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        // 1. Coba rute /owner/dashboard
        await tester.pumpWidget(
          buildTestApp(
            key: const ValueKey('test_owner_dashboard'),
            initialRoute: AppRouter.ownerDashboard,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Akses Ditolak'), findsOneWidget);
        expect(find.textContaining('Dashboard Pemilik Toko'), findsOneWidget);
        expect(find.textContaining('Pemilik Toko'), findsWidgets);

        // 2. Coba rute /owner/report
        await tester.pumpWidget(
          buildTestApp(
            key: const ValueKey('test_owner_report'),
            initialRoute: AppRouter.ownerReport,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Akses Ditolak'), findsOneWidget);
        expect(find.textContaining('Laporan Usaha & Laba'), findsOneWidget);

        // 3. Coba rute /pos
        await tester.pumpWidget(
          buildTestApp(
            key: const ValueKey('test_pos'),
            initialRoute: AppRouter.cashierPos,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Akses Ditolak'), findsOneWidget);
        expect(find.textContaining('Kasir Toko (POS)'), findsOneWidget);
      },
    );
  });
}
