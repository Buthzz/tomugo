import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/duitku_invoice_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/payment_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/payment_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/widgets/debug_role_switcher_sheet.dart';
import 'package:tomugo_app/presentation/widgets/tomugo_logo.dart';

class _ControllableRoleSwitchRepository extends MockAuthRepository {
  int switchCallCount = 0;
  final List<UserRole> requestedRoles = [];
  Completer<AuthResult>? pendingCompleter;
  Future<AuthResult> Function(UserRole targetRole)? customHandler;

  @override
  Future<AuthResult> switchDemoRole(UserRole targetRole) async {
    switchCallCount++;
    requestedRoles.add(targetRole);
    if (customHandler != null) {
      return customHandler!(targetRole);
    }
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    return super.switchDemoRole(targetRole);
  }
}

class _StubPaymentRepository implements PaymentRepository {
  @override
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  }) async {
    return DuitkuInvoiceModel(
      merchantCode: 'DS-TEST',
      reference: 'REF-ISOLATION-001',
      paymentUrl: 'https://sandbox.duitku.com/pay/ref-isolation-001',
      qrString: '000201010212',
      amount: amount,
      statusCode: '00',
      statusMessage: 'SUCCESS',
    );
  }

  @override
  Future<bool> checkTransactionStatus(String reference,
          {String? token}) async =>
      false;
}

void main() {
  late AuthController authController;
  late _ControllableRoleSwitchRepository repo;

  const buyerUser = AuthUser(
    id: 'usr-buyer-001',
    email: 'buyer@tomugo.com',
    name: 'Rina Pembeli',
    role: UserRole.buyer,
    isProfileComplete: true,
    token: 'mock-token-buyer',
  );

  const cashierUser = AuthUser(
    id: 'usr-cashier-001',
    email: 'kasir@tomugo.com',
    name: 'Dewi (Kasir Toko)',
    role: UserRole.cashier,
    isProfileComplete: true,
    token: 'mock-token-cashier',
  );

  const ownerUser = AuthUser(
    id: 'usr-owner-001',
    email: 'owner@tomugo.com',
    name: 'Muttayah (Pemilik Toko)',
    role: UserRole.owner,
    isProfileComplete: true,
    token: 'mock-token-owner',
  );

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  setUp(() {
    AuthLocalDataSource().disableAndResetForTesting();
    authController = AuthController();
    repo = _ControllableRoleSwitchRepository();
    authController.setRepository(repo);
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    PosController().clearCart();
    PaymentController().reset();
    ProductController().resetDefaultProducts();
    CartController().clearTransientState();
  });

  tearDown(() {
    AuthLocalDataSource().disableAndResetForTesting();
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    PosController().clearCart();
    PaymentController().reset();
    ProductController().resetDefaultProducts();
    CartController().clearTransientState();
  });

  Future<void> openRoleSwitcherFromHeaderDropdown(WidgetTester tester) async {
    // Pastikan menu "Ganti Peran (Mode Uji)" tidak ditampilkan di UI publik/header (TMG-88),
    // lalu buka sheet secara terisolasi untuk menguji lifecycle & isolasi sesi.
    expect(find.text('Ganti Peran (Mode Uji)'), findsNothing);
    showDebugRoleSwitcherSheet(tester.element(find.byType(Scaffold).first));
    await tester.pumpAndSettle();
  }

  Key tileKeyFor(UserRole role) {
    switch (role) {
      case UserRole.buyer:
        return const ValueKey('debug_switch_to_buyer');
      case UserRole.cashier:
        return const ValueKey('debug_switch_to_cashier');
      case UserRole.owner:
      case UserRole.admin:
        return const ValueKey('debug_switch_to_owner');
      case UserRole.unknown:
        throw ArgumentError('Unsupported role');
    }
  }

  AuthUser userFor(UserRole role) {
    switch (role) {
      case UserRole.buyer:
        return buyerUser;
      case UserRole.cashier:
        return cashierUser;
      case UserRole.owner:
      case UserRole.admin:
        return ownerUser;
      case UserRole.unknown:
        throw ArgumentError('Unsupported role');
    }
  }

  Widget initialScreenFor(UserRole role) {
    switch (role) {
      case UserRole.buyer:
        return const BuyerMainScreen(initialIndex: 1);
      case UserRole.cashier:
        return const OwnerMainScreen(initialIndex: 1);
      case UserRole.owner:
      case UserRole.admin:
        return const OwnerMainScreen(initialIndex: 0);
      case UserRole.unknown:
        throw ArgumentError('Unsupported role');
    }
  }

  group('TMG-18 Prompt 03: Role Switching Loading & 6 Combinations', () {
    final scenarios = <({
      String name,
      UserRole from,
      UserRole to,
      String expectedSubtitle,
      String expectedDropdownLabel,
    })>[
      (
        name: '1. Pembeli -> Kasir',
        from: UserRole.buyer,
        to: UserRole.cashier,
        expectedSubtitle: 'Mempersiapkan halaman Kasir...',
        expectedDropdownLabel: 'Kasir',
      ),
      (
        name: '2. Pembeli -> Pemilik Toko',
        from: UserRole.buyer,
        to: UserRole.owner,
        expectedSubtitle: 'Mempersiapkan dashboard Pemilik Toko...',
        expectedDropdownLabel: 'Pemilik Toko',
      ),
      (
        name: '3. Kasir -> Pembeli',
        from: UserRole.cashier,
        to: UserRole.buyer,
        expectedSubtitle: 'Mempersiapkan katalog Pembeli...',
        expectedDropdownLabel: 'Pembeli',
      ),
      (
        name: '4. Kasir -> Pemilik Toko',
        from: UserRole.cashier,
        to: UserRole.owner,
        expectedSubtitle: 'Mempersiapkan dashboard Pemilik Toko...',
        expectedDropdownLabel: 'Pemilik Toko',
      ),
      (
        name: '5. Pemilik Toko -> Pembeli',
        from: UserRole.owner,
        to: UserRole.buyer,
        expectedSubtitle: 'Mempersiapkan katalog Pembeli...',
        expectedDropdownLabel: 'Pembeli',
      ),
      (
        name: '6. Pemilik Toko -> Kasir',
        from: UserRole.owner,
        to: UserRole.cashier,
        expectedSubtitle: 'Mempersiapkan halaman Kasir...',
        expectedDropdownLabel: 'Kasir',
      ),
    ];

    for (final s in scenarios) {
      testWidgets(
        '${s.name}: menampilkan loading TOMUGO, memuat sesi tujuan, & memperbarui halaman serta dropdown',
        (WidgetTester tester) async {
          configureViewport(tester);
          authController.setCurrentUser(userFor(s.from));

          final completer = Completer<AuthResult>();
          repo.pendingCompleter = completer;

          await tester.pumpWidget(
            MaterialApp(
              onGenerateRoute: AppRouter.generateRoute,
              home: initialScreenFor(s.from),
            ),
          );
          await tester.pumpAndSettle();

          await openRoleSwitcherFromHeaderDropdown(tester);
          await tester.tap(find.byKey(tileKeyFor(s.to)));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          // Selama proses async: loading overlay TOMUGO tampil & role lama belum terganti
          expect(
            find.byKey(const ValueKey('role_switching_loading_dialog')),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('role_switching_loading_dialog')),
              matching: find.byType(TomugoLogo),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('role_switching_loading_dialog')),
              matching: find.byType(CircularProgressIndicator),
            ),
            findsOneWidget,
          );
          expect(find.text('Mengganti peran'), findsOneWidget);
          expect(find.text(s.expectedSubtitle), findsOneWidget);
          expect(authController.isSwitchingRole, isTrue);
          expect(authController.userRole, s.from);

          // Selesaikan proses async yang sah
          completer.complete(
            AuthResult(
              status: AuthStatus.authenticated,
              user: userFor(s.to),
            ),
          );
          await tester.pumpAndSettle();

          // Loading tertutup & sesi baru ditetapkan
          expect(
            find.byKey(const ValueKey('role_switching_loading_dialog')),
            findsNothing,
          );
          expect(authController.isSwitchingRole, isFalse);
          expect(authController.userRole, s.to);
          expect(repo.switchCallCount, 1);

          // Verifikasi halaman tujuan & dropdown header baru
          if (s.to == UserRole.buyer) {
            expect(find.byType(BuyerMainScreen), findsOneWidget);
            expect(find.byType(HomePage), findsOneWidget);
            // Cek dropdown pada tab Profil Pembeli menampilkan label peran baru
            await tester.tap(find.text('Profil').last);
            await tester.pumpAndSettle();
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('owner_header_role_dropdown')),
                matching: find.text(s.expectedDropdownLabel),
              ),
              findsOneWidget,
            );
          } else {
            expect(find.byType(OwnerMainScreen), findsOneWidget);
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('owner_header_role_dropdown')),
                matching: find.text(s.expectedDropdownLabel),
              ),
              findsOneWidget,
            );
          }
        },
      );
    }
  });

  group('TMG-18 Prompt 03: Edge Cases, Error Handling & Lifecycle Safety', () {
    testWidgets(
      '7. Double tap & duplicate request dicegah (hanya 1 request dan 1 navigasi)',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        final completer = Completer<AuthResult>();
        repo.pendingCompleter = completer;

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);

        // Tap dua kali berturut-turut secepat mungkin pada peran tujuan
        final cashierTile =
            find.byKey(const ValueKey('debug_switch_to_cashier'));
        await tester.tap(cashierTile);
        await tester.tap(cashierTile, warnIfMissed: false);
        await tester.pump();

        // Panggilan ganda langsung ke AuthController saat proses sedang berjalan juga ditolak
        final duplicateResult = await authController.debugSwitchToRole(
          UserRole.buyer,
        );
        expect(duplicateResult.status, AuthStatus.authFailed);
        expect(repo.switchCallCount, 1);
        expect(repo.requestedRoles, [UserRole.cashier]);

        // Selesaikan request tunggal
        completer.complete(
          const AuthResult(
            status: AuthStatus.authenticated,
            user: cashierUser,
          ),
        );
        await tester.pumpAndSettle();

        expect(authController.userRole, UserRole.cashier);
        expect(repo.switchCallCount, 1);
        expect(find.byType(OwnerMainScreen), findsOneWidget);
        final navState = Navigator.of(
          tester.element(find.byType(OwnerMainScreen)),
        );
        expect(navState.canPop(), isFalse);
      },
    );

    testWidgets(
      '8. Back button saat loading diblokir (PopScope) hingga proses selesai',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        final completer = Completer<AuthResult>();
        repo.pendingCompleter = completer;

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsOneWidget,
        );

        // Simulasi tombol Back Android saat overlay loading aktif
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Overlay loading tetap aktif dan tidak rusak
        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsOneWidget,
        );
        expect(authController.isSwitchingRole, isTrue);

        completer.complete(
          const AuthResult(
            status: AuthStatus.authenticated,
            user: cashierUser,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsNothing,
        );
        expect(authController.userRole, UserRole.cashier);
        expect(find.byType(OwnerMainScreen), findsOneWidget);
      },
    );

    testWidgets(
      '9. Session failure (sessionExpired): loading berhenti, tidak assign role tujuan, & arahkan ke LoginPage',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        repo.customHandler = (_) async => const AuthResult(
              status: AuthStatus.sessionExpired,
              errorMessage: 'Sesi uji Anda sudah kedaluwarsa.',
            );

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsNothing,
        );
        expect(authController.isSwitchingRole, isFalse);
        expect(authController.isAuthenticated, isFalse);
        expect(authController.userRole, isNull);
        expect(authController.successMessage, isNull);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.textContaining('kedaluwarsa'), findsWidgets);
      },
    );

    testWidgets(
      '10. Timeout: loading berhenti, sesi sebelumnya dipertahankan, tidak ada pesan sukses palsu, & tombol Coba Lagi berhasil',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        var attempts = 0;
        repo.customHandler = (targetRole) async {
          attempts++;
          if (attempts == 1) {
            throw TimeoutException('Request role switch timeout');
          }
          return const AuthResult(
            status: AuthStatus.authenticated,
            user: cashierUser,
          );
        };

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pumpAndSettle();

        // Verifikasi kegagalan timeout ditangani jujur
        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsNothing,
        );
        expect(authController.isSwitchingRole, isFalse);
        expect(authController.userRole, UserRole.owner);
        expect(authController.currentUser?.email, 'owner@tomugo.com');
        expect(authController.successMessage, isNull);
        expect(find.textContaining('timeout'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        // Tekan Coba Lagi -> berhasil beralih ke Kasir
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(attempts, 2);
        expect(authController.userRole, UserRole.cashier);
        expect(find.byType(OwnerMainScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('owner_header_role_dropdown')),
            matching: find.text('Kasir'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '11. Network interruption (SocketException): sesi valid sebelumnya aman, loading tutup, tampil error + Coba Lagi',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(cashierUser);

        repo.customHandler = (_) async {
          throw const SocketException('Network unreachable');
        };

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 1),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_buyer')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('role_switching_loading_dialog')),
          findsNothing,
        );
        expect(authController.isSwitchingRole, isFalse);
        expect(authController.userRole, UserRole.cashier);
        expect(authController.currentUser?.email, 'kasir@tomugo.com');
        expect(authController.successMessage, isNull);
        expect(
            find.textContaining('Koneksi jaringan terputus'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
      },
    );

    testWidgets(
      '12. App restart memulihkan sesi peran hasil pergantian secara konsisten',
      (WidgetTester tester) async {
        configureViewport(tester);
        SharedPreferences.setMockInitialValues({});
        AuthLocalDataSource().enable();
        authController.setCurrentUser(ownerUser);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pumpAndSettle();
        expect(authController.userRole, UserRole.cashier);

        // Simulasikan restart aplikasi dengan mengosongkan state memori lalu restoreSession()
        authController.setRepository(repo);
        await authController.restoreSession();

        expect(authController.isAuthenticated, isTrue);
        expect(authController.userRole, UserRole.cashier);
        expect(authController.currentUser?.email, 'kasir@tomugo.com');
      },
    );

    testWidgets(
      '13. Repeated role switching (Owner -> Kasir -> Pembeli -> Owner -> Kasir) menjaga stack rute bersih',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        // Owner -> Kasir
        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pumpAndSettle();
        expect(authController.userRole, UserRole.cashier);
        expect(
          Navigator.of(tester.element(find.byType(OwnerMainScreen))).canPop(),
          isFalse,
        );

        // Kasir -> Pembeli
        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_buyer')));
        await tester.pumpAndSettle();
        expect(authController.userRole, UserRole.buyer);
        expect(
          Navigator.of(tester.element(find.byType(BuyerMainScreen))).canPop(),
          isFalse,
        );

        // Buka tab Profil Pembeli -> Pembeli -> Owner
        await tester.tap(find.text('Profil').last);
        await tester.pumpAndSettle();
        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_owner')));
        await tester.pumpAndSettle();
        expect(authController.userRole, UserRole.owner);
        expect(
          Navigator.of(tester.element(find.byType(OwnerMainScreen))).canPop(),
          isFalse,
        );

        // Owner -> Kasir lagi
        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_cashier')));
        await tester.pumpAndSettle();
        expect(authController.userRole, UserRole.cashier);
        expect(repo.switchCallCount, 4);
      },
    );

    testWidgets(
      '14. Cross-role data isolation: cache privat Owner/Kasir dibersihkan saat berpindah ke Pembeli',
      (WidgetTester tester) async {
        configureViewport(tester);
        authController.setCurrentUser(ownerUser);

        // Isi cache privat Owner/Kasir sebelum ganti peran
        await authController.loadCashiers();
        expect(authController.cachedCashiers, isNotEmpty);

        const sampleProduct = ProductModel(
          id: 'prod-iso-1',
          name: 'Beras Isolasi 5kg',
          unit: '5 kg',
          category: 'Sembako',
          sellingPrice: 68500,
          costPrice: 61000,
          stock: 15,
        );
        PosController().addToCart(sampleProduct);
        expect(PosController().cartItems, isNotEmpty);

        final paymentController = PaymentController(
          repository: _StubPaymentRepository(),
        );
        await paymentController.generateQris(
          orderId: 'ORD-ISO-001',
          amount: 68500,
          customerName: 'Kasir Demo',
          email: 'owner@tomugo.com',
          productDetails: 'Beras Isolasi',
        );
        expect(paymentController.currentInvoice, isNotNull);

        ProductController().setSearchQuery('Beras');
        ProductController().setSelectedCategory('Sembako');
        expect(ProductController().searchQuery, 'Beras');

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OwnerMainScreen(initialIndex: 0),
          ),
        );
        await tester.pumpAndSettle();

        // Pindah dari Owner ke Pembeli
        await openRoleSwitcherFromHeaderDropdown(tester);
        await tester.tap(find.byKey(const ValueKey('debug_switch_to_buyer')));
        await tester.pumpAndSettle();

        expect(authController.userRole, UserRole.buyer);
        expect(PosController().cartItems, isEmpty);
        expect(paymentController.currentInvoice, isNull);
        expect(paymentController.currentOrderId, isNull);
        expect(ProductController().searchQuery, isEmpty);
        expect(ProductController().selectedCategory, 'Semua');
        expect(authController.cachedCashiers, isEmpty);
        expect(RouteGuard.canViewFinancialReports(authController.userRole),
            isFalse);
      },
    );
  });
}
