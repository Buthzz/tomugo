import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/auth/widgets/google_account_picker_sheet.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/owner_header.dart';

class _CountingMockAuthRepository extends MockAuthRepository {
  int switchDemoRoleCalls = 0;

  @override
  Future<AuthResult> switchDemoRole(UserRole targetRole) async {
    switchDemoRoleCalls++;
    return super.switchDemoRole(targetRole);
  }
}

void main() {
  late AuthController authController;
  late _CountingMockAuthRepository countingRepo;

  const buyerUser = AuthUser(
    id: 'usr-buyer-001',
    email: 'buyer@tomugo.com',
    name: 'Rina Pembeli',
    role: UserRole.buyer,
    isProfileComplete: true,
  );

  const cashierUser = AuthUser(
    id: 'usr-cashier-001',
    email: 'kasir@tomugo.com',
    name: 'Dewi (Kasir Toko)',
    role: UserRole.cashier,
    isProfileComplete: true,
  );

  const ownerUser = AuthUser(
    id: 'usr-owner-001',
    email: 'owner@tomugo.com',
    name: 'Muttayah (Pemilik Toko)',
    role: UserRole.owner,
    isProfileComplete: true,
  );

  setUp(() {
    authController = AuthController();
    countingRepo = _CountingMockAuthRepository();
    authController.setRepository(countingRepo);
    authController.setCurrentUser(null);
    authController.clearMessages();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
  });

  tearDown(() {
    authController.setCurrentUser(null);
    authController.clearMessages();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
  });

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('TMG-18 Authorized Role Switcher in Header Dropdown', () {
    testWidgets(
      '1. Dropdown Pembeli menampilkan akun, peran aktif, Ganti Peran (Mode Uji), dan membuka bottom sheet dengan Pembeli Sedang Aktif',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(buyerUser);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const Scaffold(
              body: OwnerHeader(
                title: 'Profil Pengguna',
                subtitle: 'Informasi akun dan aktivitas belanja',
                showSettingsButton: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('owner_header_role_dropdown')));
        await tester.pumpAndSettle();

        expect(find.text('Akun: Rina Pembeli'), findsOneWidget);
        expect(find.text('Peran aktif: Pembeli'), findsOneWidget);
        expect(find.text('Ganti Peran (Mode Uji)'), findsOneWidget);
        expect(find.text('Pengaturan Kasir'), findsNothing);
        expect(find.text('Keluar'), findsOneWidget);

        await tester.tap(find.text('Ganti Peran (Mode Uji)'));
        await tester.pumpAndSettle();

        expect(find.text('Mode Pengujian'), findsOneWidget);
        expect(find.text('Uji sebagai Pembeli'), findsOneWidget);
        expect(find.text('Uji sebagai Kasir'), findsOneWidget);
        expect(find.text('Uji sebagai Pemilik Toko'), findsOneWidget);
        expect(find.text('Sedang Aktif'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

        // Mengetuk peran yang sudah aktif tidak mengirim request baru
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_buyer')));
        await tester.pumpAndSettle();
        expect(countingRepo.switchDemoRoleCalls, 0);
        expect(find.text('Mode Pengujian'), findsOneWidget);

        // Tutup bottom sheet
        await tester.tap(find.byKey(const ValueKey('debug_close_button')));
        await tester.pumpAndSettle();
        expect(find.text('Mode Pengujian'), findsNothing);
      },
    );

    testWidgets(
      '2. Dropdown Kasir menampilkan Ganti Peran (Mode Uji) tanpa Pengaturan Kasir dan menandai Kasir Sedang Aktif',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(cashierUser);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const Scaffold(
              body: OwnerHeader(
                title: 'Kasir Toko (POS)',
                subtitle: 'Transaksi kasir operasional',
                showSettingsButton: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('owner_header_role_dropdown')));
        await tester.pumpAndSettle();

        expect(find.text('Akun: Dewi (Kasir Toko)'), findsOneWidget);
        expect(find.text('Peran aktif: Kasir'), findsOneWidget);
        expect(find.text('Ganti Peran (Mode Uji)'), findsOneWidget);
        expect(find.text('Pengaturan Kasir'), findsNothing);
        expect(find.text('Keluar'), findsOneWidget);

        await tester.tap(find.text('Ganti Peran (Mode Uji)'));
        await tester.pumpAndSettle();

        final cashierTile =
            find.byKey(const ValueKey('debug_switch_to_cashier'));
        expect(
          find.descendant(
            of: cashierTile,
            matching: find.text('Sedang Aktif'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: cashierTile,
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsOneWidget,
        );

        // Mengetuk peran aktif Kasir tidak memicu request baru
        await tester.tap(cashierTile);
        await tester.pumpAndSettle();
        expect(countingRepo.switchDemoRoleCalls, 0);

        // Tutup sheet
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(find.text('Mode Pengujian'), findsNothing);
      },
    );

    testWidgets(
      '3. Dropdown Owner menampilkan Ganti Peran (Mode Uji) dan Pengaturan Kasir serta dapat beralih Owner -> Kasir -> Pembeli tanpa logout',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const Scaffold(
              body: OwnerHeader(
                title: 'Selamat pagi, Ibu Muttayah',
                subtitle: 'Ringkasan toko hari ini',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('owner_header_role_dropdown')));
        await tester.pumpAndSettle();

        expect(find.text('Akun: Muttayah (Pemilik Toko)'), findsOneWidget);
        expect(find.text('Peran aktif: Pemilik Toko'), findsOneWidget);
        expect(find.text('Ganti Peran (Mode Uji)'), findsOneWidget);
        expect(find.text('Pengaturan Kasir'), findsOneWidget);
        expect(find.text('Keluar'), findsOneWidget);

        await tester.tap(find.text('Ganti Peran (Mode Uji)'));
        await tester.pumpAndSettle();

        final ownerTile = find.byKey(const ValueKey('debug_switch_to_owner'));
        expect(
          find.descendant(
            of: ownerTile,
            matching: find.text('Sedang Aktif'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: ownerTile,
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsOneWidget,
        );

        // Ganti ke Kasir lewat bottom sheet
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(countingRepo.switchDemoRoleCalls, 1);
        expect(authController.userRole, UserRole.cashier);
        expect(find.byType(OwnerMainScreen), findsOneWidget);

        // Dari Kasir, buka dropdown header Kasir -> Ganti Peran -> Pembeli
        await tester
            .tap(find.byKey(const ValueKey('owner_header_role_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ganti Peran (Mode Uji)'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('debug_switch_to_buyer')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(countingRepo.switchDemoRoleCalls, 2);
        expect(authController.userRole, UserRole.buyer);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      '4. Security boundary: Production release menyembunyikan Ganti Peran di dropdown & menolak pemanggilan langsung maupun host produksi',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: OwnerHeader(
                title: 'Selamat pagi, Ibu Muttayah',
                subtitle: 'Ringkasan toko hari ini',
                debugModeOverride: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ikon flask Mode Uji tidak dirender
        expect(find.byTooltip('Mode Uji'), findsNothing);

        // Buka dropdown Owner dalam simulasi production release
        await tester
            .tap(find.byKey(const ValueKey('owner_header_role_dropdown')));
        await tester.pumpAndSettle();

        expect(find.text('Peran aktif: Pemilik Toko'), findsOneWidget);
        expect(find.text('Ganti Peran (Mode Uji)'), findsNothing);
        expect(find.text('Pengaturan Kasir'), findsOneWidget);
        expect(find.text('Keluar'), findsOneWidget);

        // Pemanggilan langsung debugSwitchToRole pada release ditolak
        final releaseResult = await authController.debugSwitchToRole(
          UserRole.cashier,
          overrideDebugMode: false,
        );
        expect(releaseResult.status, AuthStatus.authFailed);
        expect(countingRepo.switchDemoRoleCalls, 0);

        // Host produksi menolak pengiriman mock-google-* meskipun flag true
        final prodHostRepo = AuthRepositoryImpl(
          baseUrl: 'https://api-tomugo.zenx.my.id',
          enableDebugRoleSwitch: true,
        );
        expect(prodHostRepo.canDebugRoleSwitch, isFalse);
      },
    );

    testWidgets(
      '5. Halaman Google Login tidak menampilkan popup skema demo saat gagal OAuth',
      (WidgetTester tester) async {
        configureViewport(tester);
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.configurationError,
                  errorMessage:
                      'Layanan masuk Google tidak dapat memverifikasi aplikasi ini (kesalahan konfigurasi OAuth/SHA-1).',
                );

        await tester.pumpWidget(const MaterialApp(home: LoginPage()));
        await tester.pumpAndSettle();

        expect(find.byType(GoogleAccountPickerSheet), findsNothing);
        expect(find.text('Ganti Peran (Mode Uji)'), findsNothing);

        await tester.tap(find.byKey(const Key('login_with_google_button')));
        await tester.pumpAndSettle();

        expect(find.byType(GoogleAccountPickerSheet), findsNothing);
        expect(find.text('Mode Pengujian'), findsNothing);
        expect(find.textContaining('konfigurasi OAuth/SHA-1'), findsOneWidget);
      },
    );
  });
}
