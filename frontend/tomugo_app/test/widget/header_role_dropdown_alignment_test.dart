import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_summary_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/owner_header.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';
import 'package:tomugo_app/presentation/widgets/tomugo_logo.dart';

void main() {
  const testWidths = <double>[320, 360, 393, 412];
  late AuthController authController;

  const buyerUser = AuthUser(
    id: 'usr-buyer-align',
    email: 'pembeli@tomugo.com',
    name: 'Siti Pembeli',
    role: UserRole.buyer,
    isProfileComplete: true,
  );

  const cashierUser = AuthUser(
    id: 'usr-cashier-align',
    email: 'kasir@tomugo.com',
    name: 'Zakaria Kasir',
    role: UserRole.cashier,
    isProfileComplete: true,
  );

  const ownerUser = AuthUser(
    id: 'usr-owner-align',
    email: 'owner@tomugo.com',
    name: 'Ibu Muttayah',
    role: UserRole.owner,
    isProfileComplete: true,
  );

  setUp(() {
    authController = AuthController();
    authController.setRepository(MockAuthRepository());
    authController.setCurrentUser(null);
    authController.clearMessages();
  });

  tearDown(() {
    authController.setCurrentUser(null);
    authController.clearMessages();
  });

  Future<void> setViewport(
    WidgetTester tester,
    double width, {
    double height = 844,
    double topPadding = 24,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = FakeViewPadding(top: topPadding);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  group('TMG-88 Header & Role Dropdown Alignment Responsive Tests', () {
    for (final width in testWidths) {
      testWidgets(
        'Owner, Kasir, Pembeli & Guest header align flush-right pada lebar ${width.toInt()}px',
        (WidgetTester tester) async {
          await setViewport(tester, width, topPadding: 36);

          // 1. Pembeli: logo kiri, dropdown Pembeli pojok kanan, tanpa ikon pengaturan
          authController.setCurrentUser(buyerUser);
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: OwnerHeader(
                  title: 'Profil Pengguna',
                  subtitle: 'Informasi akun dan aktivitas belanja',
                  showSettingsButton: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final buyerLogoRect = tester.getRect(find.byType(TomugoLogo));
          final buyerBadgeRect = tester.getRect(
            find.byKey(const ValueKey('owner_header_role_badge')),
          );
          expect(buyerLogoRect.left, closeTo(20.0, 0.5));
          expect(buyerLogoRect.top, greaterThanOrEqualTo(36.0));
          expect(width - buyerBadgeRect.right, closeTo(20.0, 0.5));
          expect(buyerLogoRect.right, lessThan(buyerBadgeRect.left));
          expect(
            (buyerLogoRect.center.dy - buyerBadgeRect.center.dy).abs(),
            lessThanOrEqualTo(4.0),
          );
          expect(find.text('Pembeli'), findsOneWidget);
          expect(find.byTooltip('Pengaturan'), findsNothing);

          // 2. Kasir: logo kiri, dropdown Kasir pojok kanan, tanpa ikon pengaturan
          authController.setCurrentUser(cashierUser);
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: OwnerHeader(
                  title: 'Kasir Toko (POS)',
                  subtitle: 'Transaksi kasir operasional',
                  showSettingsButton: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final cashierLogoRect = tester.getRect(find.byType(TomugoLogo));
          final cashierBadgeRect = tester.getRect(
            find.byKey(const ValueKey('owner_header_role_badge')),
          );
          expect(cashierLogoRect.left, closeTo(20.0, 0.5));
          expect(width - cashierBadgeRect.right, closeTo(20.0, 0.5));
          expect(find.text('Kasir'), findsOneWidget);
          expect(find.byTooltip('Pengaturan'), findsNothing);

          // 3. Owner: logo kiri, ikon pengaturan sebelah dropdown Pemilik Toko pojok kanan
          authController.setCurrentUser(ownerUser);
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: OwnerHeader(
                  title: 'Selamat pagi, Ibu Muttayah',
                  subtitle: 'Ringkasan toko hari ini',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final ownerLogoRect = tester.getRect(find.byType(TomugoLogo));
          final ownerSettingsRect =
              tester.getRect(find.byTooltip('Pengaturan'));
          final ownerBadgeRect = tester.getRect(
            find.byKey(const ValueKey('owner_header_role_badge')),
          );
          expect(ownerLogoRect.left, closeTo(20.0, 0.5));
          expect(width - ownerBadgeRect.right, closeTo(20.0, 0.5));
          expect(ownerLogoRect.right, lessThan(ownerSettingsRect.left));
          expect(ownerSettingsRect.right, lessThan(ownerBadgeRect.left));
          expect(
            ownerBadgeRect.left - ownerSettingsRect.right,
            closeTo(8.0, 1.0),
          );
          expect(
            (ownerSettingsRect.center.dy - ownerBadgeRect.center.dy).abs(),
            lessThanOrEqualTo(4.0),
          );
          expect(find.text('Pemilik Toko'), findsOneWidget);

          // 4. Owner dengan tombol kembali (Pengaturan): tidak overflow dan tetap rata kanan
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: OwnerHeader(
                  title: 'Pengaturan',
                  subtitle: 'Kelola akun kasir toko Anda',
                  showBackButton: true,
                  showSettingsButton: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final backRect = tester.getRect(find.byIcon(Icons.arrow_back));
          final settingsLogoRect = tester.getRect(find.byType(TomugoLogo));
          final settingsBadgeRect = tester.getRect(
            find.byKey(const ValueKey('owner_header_role_badge')),
          );
          expect(backRect.left, greaterThanOrEqualTo(20.0));
          expect(backRect.right, lessThan(settingsLogoRect.left));
          expect(width - settingsBadgeRect.right, closeTo(20.0, 0.5));
          expect(find.byTooltip('Pengaturan'), findsNothing);
          expect(find.text('Pemilik Toko'), findsOneWidget);

          // 5. Guest: badge Tamu tetap rata kanan
          authController.setCurrentUser(null);
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: OwnerHeader(
                  title: 'Profil Pengguna',
                  subtitle: 'Mode Tamu',
                  showSettingsButton: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final guestBadgeRect = tester.getRect(
            find.byKey(const ValueKey('owner_header_guest_badge')),
          );
          expect(width - guestBadgeRect.right, closeTo(20.0, 0.5));
        },
      );
    }

    testWidgets(
      'Lebar 320px dengan textScale 1.3x dan back button tetap bebas overflow',
      (WidgetTester tester) async {
        await setViewport(tester, 320, topPadding: 44, textScale: 1.3);
        authController.setCurrentUser(ownerUser);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: OwnerHeader(
                title: 'Tambah Barang',
                subtitle: 'Lengkapi detail produk toko',
                showBackButton: true,
                showSettingsButton: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final badgeRect = tester.getRect(
          find.byKey(const ValueKey('owner_header_role_badge')),
        );
        expect(320 - badgeRect.right, closeTo(20.0, 0.5));
        expect(badgeRect.top, greaterThanOrEqualTo(44.0));
      },
    );

    testWidgets(
      'Posisi kanan dropdown peran konsisten lintas halaman (Profil Pembeli, POS Kasir, Beranda & Pengaturan Owner)',
      (WidgetTester tester) async {
        const width = 393.0;
        await setViewport(tester, width, topPadding: 32);

        // Profil Pembeli
        authController.setCurrentUser(buyerUser);
        await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
        await tester.pumpAndSettle();
        final buyerProfileRight = tester
            .getRect(find.byKey(const ValueKey('owner_header_role_badge')))
            .right;

        // POS Kasir
        authController.setCurrentUser(cashierUser);
        await tester.pumpWidget(const MaterialApp(home: PosCashierPage()));
        await tester.pumpAndSettle();
        final cashierPosRight = tester
            .getRect(find.byKey(const ValueKey('owner_header_role_badge')))
            .right;

        // Beranda Owner
        authController.setCurrentUser(ownerUser);
        await tester.pumpWidget(
          MaterialApp(home: OwnerSummaryPage(onNavigateToTab: (_) {})),
        );
        await tester.pumpAndSettle();
        final ownerSummaryRight = tester
            .getRect(find.byKey(const ValueKey('owner_header_role_badge')))
            .right;

        // Pengaturan Owner
        await tester.pumpWidget(
          const MaterialApp(
            home: OwnerCashierSettingsPage(showBackButton: true),
          ),
        );
        await tester.pumpAndSettle();
        final ownerSettingsRight = tester
            .getRect(find.byKey(const ValueKey('owner_header_role_badge')))
            .right;

        expect(width - buyerProfileRight, closeTo(20.0, 0.5));
        expect(cashierPosRight, closeTo(buyerProfileRight, 0.5));
        expect(ownerSummaryRight, closeTo(buyerProfileRight, 0.5));
        expect(ownerSettingsRight, closeTo(buyerProfileRight, 0.5));
      },
    );

    testWidgets(
      'Beranda Pembeli (HomePage AppBar) bebas overflow pada lebar 320px hingga 412px',
      (WidgetTester tester) async {
        authController.setCurrentUser(buyerUser);
        for (final width in testWidths) {
          await setViewport(tester, width, topPadding: 28);
          await tester.pumpWidget(const MaterialApp(home: HomePage()));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.byType(TomugoLogo), findsOneWidget);
        }
      },
    );
  });
}
