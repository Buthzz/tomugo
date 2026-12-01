import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/owner_header.dart';
import 'package:tomugo_app/presentation/widgets/debug_role_switcher_sheet.dart';

/// Dummy repository non-mock untuk simulasi lingkungan produksi/REST API
class _FakeProdAuthRepository implements AuthRepository {
  @override
  Future<AuthResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    return const AuthResult(status: AuthStatus.authFailed);
  }

  @override
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  }) async {
    return const AuthResult(status: AuthStatus.authFailed);
  }

  @override
  Future<AuthResult> completeProfile({
    required String name,
    required String email,
    required String phoneNumber,
    required UserRole role,
    required bool agreedToTerms,
    String? onboardingToken,
  }) async {
    return const AuthResult(status: AuthStatus.authFailed);
  }

  @override
  Future<AuthResult> linkAccount({
    required String email,
    required String password,
    required String googleIdToken,
  }) async {
    return const AuthResult(status: AuthStatus.authFailed);
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthUser?> getCurrentUser() async => null;

  @override
  Future<AuthUser?> fetchProfile() async => null;

  @override
  Future<AuthUser?> updateProfile(
          {String? name, String? phoneNumber, String? avatarUrl}) async =>
      null;

  @override
  Future<AuthUser?> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  }) async =>
      null;

  @override
  Future<List<AuthUser>> getCashiers() async => [];

  @override
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async =>
      null;

  @override
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async =>
      null;

  @override
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  }) async =>
      true;

  @override
  Future<bool> deleteCashier({
    required String id,
    required String email,
  }) async =>
      true;
}

/// Stub ApiClient untuk memverifikasi alur debug role switch melalui AuthRepositoryImpl
class _StubDebugApiClient implements ApiClient {
  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final map = body as Map<String, dynamic>? ?? {};
    final token = (map['id_token'] ?? '').toString();
    final email = token.replaceFirst('mock-google-', '');
    final role = email.startsWith('owner@')
        ? 'pemilik'
        : (email.startsWith('kasir@') ? 'kasir' : 'pembeli');
    return {
      'success': true,
      'data': {
        'access_token': 'jwt-debug-$role',
        'refresh_token': 'ref-debug-$role',
        'user': {
          'id': 'usr-debug-$role',
          'email': email,
          'name': 'Akun Uji $role',
          'role': role,
          'is_active': true,
        },
      },
    };
  }

  @override
  Future<Map<String, dynamic>> get(String endpoint,
          {Map<String, String>? queryParameters,
          Map<String, String>? headers,
          Duration? timeout}) async =>
      {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> put(String endpoint,
          {dynamic body,
          Map<String, String>? headers,
          Duration? timeout}) async =>
      {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> patch(String endpoint,
          {dynamic body,
          Map<String, String>? headers,
          Duration? timeout}) async =>
      {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> delete(String endpoint,
          {Map<String, String>? headers, Duration? timeout}) async =>
      {'success': true, 'data': {}};
}

void main() {
  late AuthController authController;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
  });

  void configureViewport(WidgetTester tester,
      {Size size = const Size(360, 800)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('TMG-18 Relokasi Mode Pengujian Mock Berbasis Role', () {
    testWidgets(
        '1. Halaman Login TIDAK LAGI memuat kontrol pemilihan role mock',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pumpAndSettle();

      // Kontrol mock lama tidak boleh tampil di antarmuka login aktif
      expect(find.text('Skenario Pengujian Mock'), findsNothing);
      expect(find.text('Ubah Kasus'), findsNothing);
      expect(find.byType(Radio), findsNothing);

      // Tombol resmi tunggal Masuk dengan Google (Email dinonaktifkan per arahan)
      expect(find.text('Masuk dengan Email'), findsNothing);
      expect(find.text('Masuk dengan Google'), findsOneWidget);
    });

    testWidgets('2. Header aplikasi pada mode debug memiliki kontrol Mode Uji',
        (WidgetTester tester) async {
      configureViewport(tester);

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Muttayah (Pemilik Toko)',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      // Uji pada OwnerHeader
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko',
              subtitle: 'Ringkasan operasional',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final debugBtnInOwner = find.byTooltip('Mode Uji');
      expect(debugBtnInOwner, findsOneWidget);

      // Uji pada HomePage AppBar
      await tester.pumpWidget(
        const MaterialApp(
          home: HomePage(),
        ),
      );
      await tester.pumpAndSettle();

      final debugBtnInHome = find.byTooltip('Mode Uji');
      expect(debugBtnInHome, findsOneWidget);
    });

    testWidgets('3. Kontrol Mode Uji TIDAK TERSEDIA pada mode release',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Render DebugTestModeButton dengan overrideDebugMode: false (simulasi release)
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DebugTestModeButton(overrideDebugMode: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Mode Uji'), findsNothing);
      expect(find.byType(IconButton), findsNothing);

      // Panggilan showDebugRoleSwitcherSheet langsung pada release tidak membuka modal
      final context = tester.element(find.byType(Scaffold));
      showDebugRoleSwitcherSheet(context, overrideDebugMode: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Mode Pengujian'), findsNothing);
    });

    testWidgets(
        '4. Mengetuk Mode Uji membuka modal dan pergantian skenario mock berhasil untuk ketiga role',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Inisialisasi awal sebagai Owner
      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Muttayah (Pemilik Toko)',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko',
              subtitle: 'Ringkasan operasional',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka bottom sheet Mode Uji
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      // Verifikasi komponen bottom sheet
      expect(find.text('Mode Pengujian'), findsOneWidget);
      expect(find.text('DEBUG ONLY'), findsOneWidget);
      expect(find.text('Uji sebagai Pemilik Toko'), findsOneWidget);
      expect(find.text('Uji sebagai Kasir'), findsOneWidget);
      expect(find.text('Uji sebagai Pembeli'), findsOneWidget);

      // Uji A: Beralih ke Kasir
      await tester.tap(find.text('Uji sebagai Kasir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.cashier);
      expect(authController.currentUser?.email, 'kasir@tomugo.com');
      expect(find.byType(OwnerMainScreen), findsOneWidget);

      // Buka Mode Uji dari antarmuka Kasir dan beralih ke Pembeli
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      // Uji B: Beralih ke Pembeli
      await tester.tap(find.text('Uji sebagai Pembeli'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.buyer);
      expect(authController.currentUser?.email, 'buyer@tomugo.com');
      expect(find.byType(HomePage), findsOneWidget);

      // Buka Mode Uji dari antarmuka Pembeli dan beralih kembali ke Owner
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      // Uji C: Beralih kembali ke Pemilik Toko
      await tester.tap(find.text('Uji sebagai Pemilik Toko'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.owner);
      expect(authController.currentUser?.email, 'owner@tomugo.com');
      expect(find.byType(OwnerMainScreen), findsOneWidget);
    });

    testWidgets(
        '5. Pembeli tidak dapat mengakses route Owner secara langsung (RBAC aktif)',
        (WidgetTester tester) async {
      configureViewport(tester);

      authController.setCurrentUser(const AuthUser(
        id: 'usr-buyer-001',
        email: 'buyer@tomugo.com',
        name: 'Rina Pembeli',
        role: UserRole.buyer,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          initialRoute: AppRouter.ownerDashboard,
        ),
      );
      await tester.pumpAndSettle();

      // Harus diarahkan ke AccessDeniedPage
      expect(find.byType(AccessDeniedPage), findsOneWidget);
      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.textContaining('Dashboard Pemilik Toko'), findsOneWidget);
    });

    testWidgets(
        '6. Kasir hanya melihat 3 tab dan ditolak dari route laporan (TMG-18)',
        (WidgetTester tester) async {
      configureViewport(tester);

      authController.setCurrentUser(const AuthUser(
        id: 'usr-cashier-001',
        email: 'kasir@tomugo.com',
        name: 'Dewi Kasir',
        role: UserRole.cashier,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const OwnerMainScreen(initialIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      // Kasir tidak memiliki tab Laporan di bottom navbar
      expect(find.text('Laporan'), findsNothing);

      // Coba akses route laporan secara paksa via RouteGuard
      final context = tester.element(find.byType(OwnerMainScreen));
      RouteGuard.checkAccessOrDeny(
        context,
        routeKey: '/owner/report',
        destination: const SizedBox(),
        featureName: 'Laporan Usaha & Laba',
        requiredRoleName: 'Pemilik Toko',
      );
      await tester.pumpAndSettle();

      expect(find.byType(AccessDeniedPage), findsOneWidget);
      expect(find.text('Akses Ditolak'), findsOneWidget);
    });

    testWidgets('7. Logout menghapus seluruh sesi mock',
        (WidgetTester tester) async {
      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Muttayah (Pemilik Toko)',
        role: UserRole.owner,
        isProfileComplete: true,
      ));
      expect(authController.isAuthenticated, isTrue);

      final logoutFuture = authController.logout();
      await tester.pump(const Duration(milliseconds: 200));
      await logoutFuture;

      expect(authController.currentUser, isNull);
      expect(authController.isAuthenticated, isFalse);
    });

    testWidgets('8. Header tidak mengalami overflow pada mobile viewport 360dp',
        (WidgetTester tester) async {
      configureViewport(tester, size: const Size(360, 640));

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Muttayah (Pemilik Toko)',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko Sangat Panjang Sekali',
              subtitle: 'Ringkasan operasional harian Toko Muttoyah Bangkalan',
              showSettingsButton: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pastikan tidak ada RenderFlex overflow exception
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        '9. Mode mock dinonaktifkan dengan peringatan jika repositori bukan MockAuthRepository',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Pasang fake production repository
      authController.setRepository(_FakeProdAuthRepository());

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko',
              subtitle: 'Ringkasan operasional',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka bottom sheet
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      // Peringatan harus muncul dan tombol switch role tidak ada
      expect(find.text('Mode Pengujian'), findsOneWidget);
      expect(
        find.textContaining('Mode mock tidak tersedia pada lingkungan ini'),
        findsOneWidget,
      );
      expect(find.text('Uji sebagai Pemilik Toko'), findsNothing);
      expect(find.text('Uji sebagai Kasir'), findsNothing);
      expect(find.text('Uji sebagai Pembeli'), findsNothing);

      // Tutup sheet
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Mode Pengujian'), findsNothing);
    });

    testWidgets(
        '10. Mode Pengujian mendukung peralihan peran langsung pada AuthRepositoryImpl tanpa logout',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Pasang AuthRepositoryImpl mode non-produksi terisolasi (tanpa menyentuh host produksi)
      final prodRepo = AuthRepositoryImpl(
        apiClient: _StubDebugApiClient(),
        enableDebugRoleSwitch: true,
      );
      authController.setRepository(prodRepo);

      // Mulai sebagai Owner
      authController.setCurrentUser(const AuthUser(
        id: 'usr-google-owner-001',
        email: 'owner@tomugo.com',
        name: 'Pemilik Toko',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko',
              subtitle: 'Ringkasan operasional',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka bottom sheet Mode Uji
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      // Verifikasi komponen aktif
      expect(find.text('Mode Pengujian'), findsOneWidget);
      expect(find.text('Uji sebagai Pemilik Toko'), findsOneWidget);
      expect(find.text('Uji sebagai Kasir'), findsOneWidget);
      expect(find.text('Uji sebagai Pembeli'), findsOneWidget);

      // Beralih ke Kasir
      await tester.tap(find.text('Uji sebagai Kasir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.cashier);
      expect(authController.currentUser?.email, 'kasir@tomugo.com');
      expect(find.byType(OwnerMainScreen), findsOneWidget);

      // Beralih ke Pembeli dari tampilan kasir
      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Uji sebagai Pembeli'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.buyer);
      expect(authController.currentUser?.email, 'buyer@tomugo.com');
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets(
        '11. AuthRepositoryImpl default (konfigurasi produksi) menolak mock switch peran dan tidak mengirim token mock-*',
        (WidgetTester tester) async {
      configureViewport(tester);

      final prodDefaultRepo =
          AuthRepositoryImpl(apiClient: _StubDebugApiClient());
      authController.setRepository(prodDefaultRepo);

      authController.setCurrentUser(const AuthUser(
        id: 'usr-owner-real',
        email: 'owner@tomugo.com',
        name: 'Pemilik Toko',
        role: UserRole.owner,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OwnerHeader(
              title: 'Dashboard Toko',
              subtitle: 'Ringkasan operasional',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mode Uji'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Mode mock tidak tersedia pada lingkungan ini'),
        findsOneWidget,
      );
      expect(find.text('Uji sebagai Kasir'), findsNothing);

      final directResult =
          await authController.debugSwitchRole(email: 'owner@tomugo.com');
      expect(directResult.status, AuthStatus.authFailed);
    });

    testWidgets(
        '12. Header Beranda Pembeli (HomePage) menampilkan dropdown peran rata kanan dengan "Ganti Peran (Mode Uji)"',
        (WidgetTester tester) async {
      configureViewport(tester, size: const Size(393, 844));

      authController.setCurrentUser(const AuthUser(
        id: 'usr-buyer-home',
        email: 'buyer@tomugo.com',
        name: 'Rina Pembeli',
        role: UserRole.buyer,
        isProfileComplete: true,
      ));

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const HomePage(),
        ),
      );
      await tester.pumpAndSettle();

      final dropdown = find.byKey(const ValueKey('buyer_header_role_dropdown'));
      expect(dropdown, findsOneWidget);
      final badgeRect =
          tester.getRect(find.byKey(const ValueKey('buyer_header_role_badge')));
      expect(393.0 - badgeRect.right, lessThanOrEqualTo(16.0));

      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('header_menu_switch_role')),
          findsOneWidget);
      expect(find.text('Ganti Peran (Mode Uji)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('header_menu_switch_role')));
      await tester.pumpAndSettle();

      expect(find.text('Mode Pengujian'), findsOneWidget);
      expect(find.text('Uji sebagai Kasir'), findsOneWidget);

      await tester.tap(find.text('Uji sebagai Kasir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(authController.userRole, UserRole.cashier);
      expect(find.byType(OwnerMainScreen), findsOneWidget);
    });

    test(
        '13. Security boundary: host produksi dan mode non-debug menolak role switching secara fail-closed',
        () async {
      final prodHostRepo = AuthRepositoryImpl(
        apiClient: HttpApiClient(baseUrl: 'https://api-tomugo.zenx.my.id'),
        enableDebugRoleSwitch: true,
      );
      expect(prodHostRepo.canDebugRoleSwitch, isFalse);

      authController.setRepository(prodHostRepo);
      expect(authController.canSwitchDemoRole(), isFalse);

      authController.setRepository(MockAuthRepository());
      expect(
          authController.canSwitchDemoRole(overrideDebugMode: false), isFalse);
      final blocked = await authController.debugSwitchToRole(
        UserRole.owner,
        overrideDebugMode: false,
      );
      expect(blocked.status, AuthStatus.authFailed);
      expect(authController.userRole, isNot(UserRole.owner));
    });
  });
}
