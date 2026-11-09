import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';

void main() {
  late AuthController authController;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
  });

  testWidgets(
      'AccessDeniedPage menampilkan pesan pembatasan akses dan tombol navigasi kembali',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: AccessDeniedPage(
          featureName: 'Laporan Laba Usaha',
          requiredRole: 'Pemilik Toko',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.textContaining('Laporan Laba Usaha'), findsOneWidget);
    expect(find.textContaining('Pemilik Toko'), findsWidgets);
    expect(find.text('Kembali ke Beranda Resmi'), findsOneWidget);
    expect(find.text('Ganti Akun / Masuk Ulang'), findsOneWidget);
  });

  testWidgets(
      'Pembeli mencoba membuka Mode Pemilik dari HomePage diarahkan ke AccessDeniedPage (PPL-03 / Scenario 12)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Set role langsung sebagai Pembeli
    authController.setCurrentUser(const AuthUser(
      id: 'usr-buyer-001',
      email: 'buyer@tomugo.com',
      name: 'Rina Pembeli',
      role: UserRole.buyer,
      isProfileComplete: true,
    ));
    expect(authController.userRole, UserRole.buyer);

    await tester.pumpWidget(
      const MaterialApp(
        home: HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Klik tombol Mode Pemilik di AppBar
    final ownerBtn = find.byTooltip('Mode Pemilik (PPL-05)');
    expect(ownerBtn, findsOneWidget);
    await tester.tap(ownerBtn);
    await tester.pumpAndSettle();

    // Harus dialihkan ke halaman Akses Ditolak
    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.textContaining('Dashboard Pemilik Toko'), findsOneWidget);
  });

  testWidgets(
      'Kasir membuka OwnerMainScreen hanya melihat 3 tab dan tidak dapat mengakses Laporan (PPL-02 / Scenario 11)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Set role langsung sebagai Kasir
    authController.setCurrentUser(const AuthUser(
      id: 'usr-cashier-001',
      email: 'kasir@tomugo.com',
      name: 'Dewi Kasir',
      role: UserRole.cashier,
      isProfileComplete: true,
    ));
    expect(authController.userRole, UserRole.cashier);

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.generateRoute,
        home: const OwnerMainScreen(initialIndex: 1),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Kasir berada di Tab 1: Kasir (POS)
    expect(find.text('Kasir Toko (POS)'), findsOneWidget);

    // Kasir hanya memiliki tepat 3 tab di navbar: Beranda, Kasir (POS), Profil
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Kasir (POS)'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Menu khusus Owner tidak ada di navbar Kasir
    expect(find.text('Ringkasan'), findsNothing);
    expect(find.text('Laporan'), findsNothing);
    expect(find.text('Pengaturan'), findsNothing);

    // Verifikasi bahwa jika rute Laporan dicoba diakses langsung, RouteGuard menolak
    final context = tester.element(find.byType(OwnerMainScreen));
    RouteGuard.checkAccessOrDeny(
      context,
      routeKey: '/owner/report',
      destination: const SizedBox(),
      featureName: 'Laporan Penjualan & Laba Usaha',
      requiredRoleName: 'Pemilik Toko',
    );
    await tester.pumpAndSettle();

    // Harus dialihkan ke halaman Akses Ditolak
    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(
        find.textContaining('Laporan Penjualan & Laba Usaha'), findsOneWidget);
  });
}
