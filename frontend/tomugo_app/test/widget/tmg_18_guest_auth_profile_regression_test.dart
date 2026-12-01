// Regression Test Suite Revisi PR TMG-18:
// Guest Catalog, Login Gate, Google Sign-In Security, Real Profile Data,
// Empty Address, Clean Privacy Label, dan Release-Safe Debug Switcher.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/auth/complete_profile_page.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/payment_instruction_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/widgets/address_form_sheet.dart';
import 'package:tomugo_app/presentation/pages/checkout/widgets/delivery_address_sheet.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';
import 'package:tomugo_app/presentation/pages/orders/order_detail_page.dart';
import 'package:tomugo_app/presentation/pages/owner/add_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/edit_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_summary_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/owner/product_list_page.dart';
import 'package:tomugo_app/presentation/pages/owner/store_orders_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/product_card.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';
import 'package:tomugo_app/presentation/widgets/login_gate_bottom_sheet.dart';

class _CustomAuthPayloadApiClient extends _MockBackendApiClient {
  String customAccessToken = 'real-jwt-access-token';
  int? customGetStatusCode;
  bool customGetInactive = false;

  _CustomAuthPayloadApiClient({super.initialProfile});

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final base = await super.post(
      endpoint,
      body: body,
      headers: headers,
      timeout: timeout,
    );
    final data = Map<String, dynamic>.from(base['data'] as Map);
    data['access_token'] = customAccessToken;
    base['data'] = data;
    return base;
  }

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    if (customGetStatusCode != null) {
      throw ClientException(
        message: 'Sesi atau otorisasi tidak valid',
        statusCode: customGetStatusCode,
      );
    }
    final res = await super.get(
      endpoint,
      queryParameters: queryParameters,
      headers: headers,
      timeout: timeout,
    );
    if (customGetInactive) {
      final data = Map<String, dynamic>.from(res['data'] as Map);
      data['is_active'] = false;
      res['data'] = data;
    }
    return res;
  }
}

class _MockBackendApiClient implements ApiClient {
  Map<String, dynamic> profileData;
  bool simulateExpiredSession = false;
  bool simulateAuth401 = false;
  bool simulateNetworkError = false;
  int patchProfileCalls = 0;
  int getProfileCalls = 0;

  _MockBackendApiClient({Map<String, dynamic>? initialProfile})
      : profileData = initialProfile ??
            {
              'id': 'usr-google-real-001',
              'email': 'aslih.po@gmail.com',
              'name': 'Aslih Maulana',
              'phone': '',
              'avatar_url': '',
              'role': 'pembeli',
              'is_active': true,
            };

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    if (simulateNetworkError) {
      throw const NetworkException(message: 'Koneksi jaringan terputus.');
    }
    if (simulateAuth401 || simulateExpiredSession) {
      throw const ClientException(
        message: 'Google ID token tidak sah atau telah kadaluarsa',
        statusCode: 401,
      );
    }
    return {
      'success': true,
      'data': {
        'access_token': 'real-jwt-access-token',
        'refresh_token': 'real-jwt-refresh-token',
        'user': Map<String, dynamic>.from(profileData),
      },
    };
  }

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    getProfileCalls++;
    if (simulateExpiredSession) {
      throw const ClientException(message: 'sesi tidak sah', statusCode: 401);
    }
    return {
      'success': true,
      'data': Map<String, dynamic>.from(profileData),
    };
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    patchProfileCalls++;
    if (simulateNetworkError) {
      throw const NetworkException(message: 'Koneksi jaringan terputus.');
    }
    if (simulateExpiredSession) {
      throw const ClientException(message: 'sesi tidak sah', statusCode: 401);
    }
    final map = body as Map<String, dynamic>? ?? {};
    if (map['name'] != null) profileData['name'] = map['name'];
    if (map['phone'] != null) profileData['phone'] = map['phone'];
    if (map['avatar_url'] != null) {
      profileData['avatar_url'] = map['avatar_url'];
    }
    return {
      'success': true,
      'data': Map<String, dynamic>.from(profileData),
    };
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true, 'data': {}};
}

void main() {
  late AuthController authController;
  late AddressController addressController;
  late CartController cartController;
  late ProductController productController;
  late FakeOrderRepository fakeOrderRepo;

  const sampleProduct = ProductModel(
    id: 'PRD-REG-001',
    name: 'Minyak Goreng Bimoli 1L',
    unit: '1 liter',
    sellingPrice: 19000,
    costPrice: 16000,
    stock: 15,
    category: 'Sembako',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
    ShippingCheckoutController.testDefaultRepository =
        ShippingRepositoryImpl(useRemoteShippingApi: false);
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();

    productController = ProductController();
    productController.resetDefaultProducts();
    productController.addProduct(sampleProduct);

    addressController = AddressController(authController: authController);
    addressController.clearAll();

    fakeOrderRepo = FakeOrderRepository();
    cartController = CartController(
      orderRepository: fakeOrderRepo,
      productController: productController,
      authController: authController,
    );
    cartController.clearAll();
  });

  tearDown(() {
    ShippingCheckoutController.testDefaultRepository = null;
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
    authController.reset();
    addressController.clearAll();
    cartController.clearAll();
  });

  void configurePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('Phase 1 & 2: Guest Catalog & Checkout Login Gate', () {
    testWidgets(
      '1-4. Lewati onboarding langsung membuka katalog publik tanpa login; search & filter bekerja sebagai Guest',
      (tester) async {
        configurePhoneViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const OnboardingPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Tombol Lewati terlihat langsung di Slide 1
        final skipBtn = find.byKey(const ValueKey('onboarding_skip_button'));
        expect(skipBtn, findsOneWidget);

        await tester.tap(skipBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Masuk ke Katalog Publik sebagai Guest tanpa popup Google Login
        expect(find.byType(BuyerMainScreen), findsOneWidget);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(LoginPage), findsNothing);
        expect(find.byType(LoginGateBottomSheet), findsNothing);
        expect(authController.isGuest, isTrue);
        expect(authController.currentUser, isNull);

        // Search sebagai Guest berfungsi
        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);
        await tester.enterText(searchField, 'Minyak Goreng Bimoli');
        await tester.pump();
        expect(find.text('Minyak Goreng Bimoli 1L'), findsWidgets);

        // Filter kategori sebagai Guest berfungsi
        final sembakoChip = find.widgetWithText(FilterChip, 'Sembako');
        if (sembakoChip.evaluate().isNotEmpty) {
          await tester.tap(sembakoChip.first);
          await tester.pump();
          expect(find.text('Minyak Goreng Bimoli 1L'), findsWidgets);
        }
      },
    );

    testWidgets(
      '5, 7, 14. Guest menekan Checkout memunculkan Login Gate, batal kembali belanja, login lanjut ke Checkout',
      (tester) async {
        configurePhoneViewport(tester);
        final mockApi = _MockBackendApiClient();
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));

        // Simulasi batal Google Sign-In terlebih dahulu
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.cancelled,
                  errorMessage: 'Proses masuk dengan Google dibatalkan.',
                );

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey('go_checkout_btn'),
                    onPressed: () =>
                        Navigator.of(ctx).pushNamed(AppRouter.checkout),
                    child: const Text('Checkout'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Guest membuka rute /checkout -> Login Gate muncul dengan teks resmi
        await tester.tap(find.byKey(const ValueKey('go_checkout_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Masuk untuk Melanjutkan'), findsOneWidget);
        expect(
          find.text(
              'Masuk menggunakan akun Google agar pesanan dan informasi pengiriman dapat tersimpan dengan aman.'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('login_gate_google_button')),
            findsOneWidget);
        expect(find.text('Kembali Belanja'), findsOneWidget);

        // Login Google dibatalkan -> tetap Guest, tidak crash
        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();
        expect(authController.isGuest, isTrue);
        expect(find.textContaining('dibatalkan'), findsOneWidget);

        // Tekan Kembali Belanja -> kembali ke halaman sebelumnya
        await tester.tap(find.byKey(const ValueKey('login_gate_back_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('go_checkout_btn')), findsOneWidget);
        expect(authController.isGuest, isTrue);

        // Sekarang login Google berhasil -> otomatis masuk ke CheckoutPage (bukan Home)
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-google-id-token-xyz-1234567890',
                  email: 'aslih.po@gmail.com',
                  displayName: 'Aslih Maulana',
                );

        await tester.tap(find.byKey(const ValueKey('go_checkout_btn')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();

        expect(authController.isAuthenticated, isTrue);
        expect(authController.currentUser?.email, 'aslih.po@gmail.com');
        expect(find.byType(CheckoutPage), findsOneWidget);
        // Login Gate tidak tampil dua kali
        expect(find.byType(LoginGateBottomSheet), findsNothing);
      },
    );

    testWidgets(
      '14b. Login Gate dengan status profileIncomplete melewati CompleteProfilePage lalu kembali ke tujuan',
      (tester) async {
        configurePhoneViewport(tester);
        bool? gateResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  key: const ValueKey('open_gate'),
                  onPressed: () async {
                    gateResult = await LoginGateBottomSheet.show(
                      ctx,
                      mockCase: GoogleMockCase.caseBNewUser,
                    );
                  },
                  child: const Text('Buka Gate'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('open_gate')));
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();

        // Diarahkan ke CompleteProfilePage
        expect(find.byType(CompleteProfilePage), findsOneWidget);

        // Lengkapi profil
        await tester.enterText(
          find.widgetWithText(TextFormField, '812 3456 7890'),
          '81234567890',
        );
        final checkbox = find.byType(Checkbox);
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await tester.pumpAndSettle();

        final submit = find.widgetWithText(ElevatedButton, 'Lengkapi Profil');
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();

        // Kembali ke caller dengan gateResult == true (tidak dilempar ke HomePage)
        expect(gateResult, isTrue);
        expect(authController.isAuthenticated, isTrue);
        expect(find.byKey(const ValueKey('open_gate')), findsOneWidget);
      },
    );

    testWidgets(
      '15. Akses langsung ke /payment-instruction sebagai Guest dijaga Login Gate yang sama',
      (tester) async {
        configurePhoneViewport(tester);
        final mockApi = _MockBackendApiClient();
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));

        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-google-token-payment-test',
                  email: 'aslih.po@gmail.com',
                );

        final dummyOrder = OrderModel(
          id: 'ord-pay-1',
          orderNumber: 'ORD-20261126-000001',
          buyerId: 'usr-google-real-001',
          buyerName: 'Aslih Maulana',
          buyerPhone: '081234567890',
          deliveryType: 'pickup',
          shippingAddress: 'Ambil di Toko',
          items: const [CartItemModel(product: sampleProduct, quantity: 1)],
          subtotal: 19000,
          shippingCost: 0,
          totalAmount: 19000,
          status: OrderStatus.pendingPayment,
          paymentMethod: 'qris',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          isSimulated: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  key: const ValueKey('open_pay_direct'),
                  onPressed: () => Navigator.of(ctx).pushNamed(
                    AppRouter.paymentInstruction,
                    arguments: dummyOrder,
                  ),
                  child: const Text('Buka Pembayaran'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('open_pay_direct')));
        await tester.pumpAndSettle();

        // Login Gate muncul
        expect(find.text('Masuk untuk Melanjutkan'), findsOneWidget);

        // Login berhasil -> langsung masuk ke PaymentInstructionPage
        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentInstructionPage), findsOneWidget);
        expect(authController.isAuthenticated, isTrue);
      },
    );
  });

  group('Phase 3: Keamanan Google Sign-In (Tanpa Bypass/Dummy)', () {
    testWidgets(
      '8. ApiException 10 / error konfigurasi OAuth TIDAK menganggap login berhasil & menampilkan Coba Lagi',
      (tester) async {
        configurePhoneViewport(tester);
        final mockApi = _MockBackendApiClient();
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));

        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.configurationError,
                  errorMessage:
                      'Layanan masuk Google tidak dapat memverifikasi aplikasi ini (kesalahan konfigurasi OAuth/SHA-1).',
                );

        await tester.pumpWidget(const MaterialApp(home: LoginPage()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('login_with_google_button')));
        await tester.pumpAndSettle();

        // WAJIB tetap Guest — tidak ada dummy account atau bypass
        expect(authController.isAuthenticated, isFalse);
        expect(authController.isGuest, isTrue);
        expect(authController.currentUser, isNull);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.textContaining('konfigurasi OAuth/SHA-1'), findsOneWidget);
        expect(find.byKey(const Key('login_retry_button')), findsOneWidget);
      },
    );

    test(
      '8b. AuthRepositoryImpl menolak token kosong & 401 backend tanpa fallback user palsu',
      () async {
        final mockApi = _MockBackendApiClient()..simulateAuth401 = true;
        final repo = AuthRepositoryImpl(apiClient: mockApi);

        final emptyRes = await repo.signInWithGoogle(emailOrToken: '');
        expect(emptyRes.status, AuthStatus.authFailed);
        expect(emptyRes.user, isNull);
        expect(await repo.getCurrentUser(), isNull);

        final rejectedRes =
            await repo.signInWithGoogle(emailOrToken: 'invalid-google-token');
        expect(rejectedRes.status, AuthStatus.authFailed);
        expect(rejectedRes.user, isNull);
        expect(await repo.getCurrentUser(), isNull);
      },
    );

    test(
      '9. Sesi kedaluwarsa (401 pada refreshProfile) membersihkan sesi pengguna ke Guest',
      () async {
        final mockApi = _MockBackendApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(repo);

        final loginRes = await authController.signInWithGoogle(
          emailOrToken: 'valid-google-token-session-test',
        );
        expect(loginRes.status, AuthStatus.authenticated);
        expect(authController.isAuthenticated, isTrue);

        // Backend mengembalikan 401 (sesi kedaluwarsa)
        mockApi.simulateExpiredSession = true;
        await authController.refreshProfile();

        expect(authController.isAuthenticated, isFalse);
        expect(authController.currentUser, isNull);
        expect(authController.errorMessage, contains('kedaluwarsa'));
      },
    );
  });

  group(
      'Phase 4, 5, 6 & 7: Profil Nyata, Alamat Kosong, Privasi & Release Safe',
      () {
    testWidgets(
      '10, 11, 13, 18. Profil mengikuti email Google asli, nomor HP kosong tidak jadi dummy, simpan ke backend, dan mode uji hilang di release',
      (tester) async {
        configurePhoneViewport(tester);
        final mockApi = _MockBackendApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(repo);

        await authController.signInWithGoogle(
          emailOrToken: 'valid-google-token-profile-test',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: ProfilePage(
              showBackButton: false,
              debugModeOverride: false, // Simulasi release build
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Email sesuai akun Google asli (bukan buyer@tomugo.com)
        expect(find.text('aslih.po@gmail.com'), findsOneWidget);
        expect(find.text('buyer@tomugo.com'), findsNothing);

        // Nomor HP belum diisi -> kosong & ada tombol Tambahkan Nomor HP (bukan 0812 9876 5432)
        expect(find.text('Nomor HP belum ditambahkan'), findsOneWidget);
        expect(find.text('Tambahkan Nomor HP'), findsOneWidget);
        expect(find.text('0812 9876 5432'), findsNothing);

        // Status akun tidak mengarang "Terverifikasi"
        expect(find.text('Aktif & Terverifikasi'), findsNothing);

        // Tidak ada kode Jira di label UI
        expect(find.text('Ketentuan Layanan & Privasi'), findsOneWidget);
        expect(find.textContaining('TMG-'), findsNothing);

        // Release mode: Debug Role Switcher TIDAK tampil
        expect(find.byKey(const ValueKey('profile_debug_role_switcher')),
            findsNothing);
        expect(find.text('Ganti Peran Akun (Mode Uji)'), findsNothing);

        // Tambahkan Nomor HP dan verifikasi tersimpan ke backend (PATCH /api/v1/users/me)
        await tester
            .tap(find.byKey(const ValueKey('profile_add_phone_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('edit_phone_text_field')),
          '085612349876',
        );
        await tester.tap(find.byKey(const ValueKey('save_phone_button')));
        await tester.pumpAndSettle();

        expect(mockApi.patchProfileCalls, greaterThanOrEqualTo(1));
        expect(authController.currentUser?.phoneNumber, '085612349876');
        expect(find.text('085612349876'), findsOneWidget);
        expect(find.text('Nomor HP belum ditambahkan'), findsNothing);

        // Muat ulang profil dari backend (GET /api/v1/users/me) -> tetap tersimpan
        await authController.refreshProfile();
        expect(mockApi.getProfileCalls, greaterThanOrEqualTo(1));
        expect(authController.currentUser?.phoneNumber, '085612349876');
      },
    );

    testWidgets(
      '12. Alamat kosong pada pengguna baru menampilkan empty state & Ambil di Toko tidak memaksa alamat',
      (tester) async {
        configurePhoneViewport(tester);

        authController.setCurrentUser(const AuthUser(
          id: 'usr-fresh-001',
          email: 'fresh.buyer@gmail.com',
          name: 'Pembeli Baru',
          phoneNumber: '085699887766',
          role: UserRole.buyer,
          isProfileComplete: true,
          authProvider: AuthProvider.google,
        ));

        expect(addressController.addresses, isEmpty);
        expect(addressController.selectedAddress, isNull);

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  key: const ValueKey('open_addr'),
                  onPressed: () => DeliveryAddressSheet.show(ctx),
                  child: const Text('Buka Alamat'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('open_addr')));
        await tester.pumpAndSettle();

        // Empty state tampil, TIDAK ada alamat Rumah/Kost palsu
        expect(find.text('Belum Ada Alamat Tersimpan'), findsOneWidget);
        expect(find.text('Jl. Raya Telang No. 45 RT 02 / RW 01'), findsNothing);
        expect(find.text('Gang Mawar No. 12 RT 01 / RW 03'), findsNothing);
        expect(find.byKey(const ValueKey('add_first_address_btn')),
            findsOneWidget);

        // Tutup sheet, uji Checkout Ambil di Toko berhasil tanpa alamat pengantaran
        await tester.tap(find.byKey(const ValueKey('delivery_tab_pickup')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey('confirm_delivery_selection_btn')));
        await tester.pumpAndSettle();
        expect(addressController.isPickup, isTrue);

        cartController.addToCart(sampleProduct, quantity: 1);
        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const CheckoutPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Field alamat pengantaran tidak ditampilkan untuk Ambil di Toko
        expect(
            find.byKey(const ValueKey('checkout_address_field')), findsNothing);

        final submitBtn = find.byKey(const ValueKey('submit_order_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
      },
    );

    testWidgets(
      '12b. Checkout pengantaran ditolak bila nomor HP atau alamat belum diisi',
      (tester) async {
        configurePhoneViewport(tester);

        authController.setCurrentUser(const AuthUser(
          id: 'usr-nophone-001',
          email: 'nophone@gmail.com',
          name: 'User Tanpa HP',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: true,
          authProvider: AuthProvider.google,
        ));
        cartController.addToCart(sampleProduct, quantity: 1);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const CheckoutPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Tidak ada prefill alamat atau nomor HP dummy
        expect(find.text('Desa Muttoyah RT 02 / RW 01'), findsNothing);
        expect(find.text('0812 9876 5432'), findsNothing);

        final submitBtn = find.byKey(const ValueKey('submit_order_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Validasi menolak checkout pengantaran tanpa nomor HP & alamat
        expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
        expect(find.text('Alamat pengantaran wajib diisi'), findsOneWidget);
        expect(find.text('Pesanan Berhasil Dibuat!'), findsNothing);
      },
    );

    test(
      '16. Isolasi akun penuh: profil, alamat, dan keranjang tidak bocor antar akun',
      () {
        const userA = AuthUser(
          id: 'usr-iso-a',
          email: 'user.a@gmail.com',
          name: 'User A',
          phoneNumber: '081111111111',
          role: UserRole.buyer,
          isProfileComplete: true,
        );
        const userB = AuthUser(
          id: 'usr-iso-b',
          email: 'user.b@gmail.com',
          name: 'User B',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: true,
        );

        authController.setCurrentUser(userA);
        cartController.addToCart(sampleProduct, quantity: 2);
        addressController.addAddress(const AddressModel(
          id: 'addr-iso-a',
          userId: 'usr-iso-a',
          label: 'Rumah',
          recipientName: 'User A',
          phoneNumber: '081111111111',
          fullAddress: 'Jl. Khusus User A No. 1',
        ));

        expect(cartController.itemCount, 2);
        expect(addressController.addresses.length, 1);

        // Beralih ke User B -> seluruh data User B bersih (kosong)
        authController.setCurrentUser(userB);
        expect(authController.currentUser?.email, 'user.b@gmail.com');
        expect(authController.currentUser?.phoneNumber, isNull);
        expect(cartController.isEmpty, isTrue);
        expect(addressController.addresses, isEmpty);
      },
    );
  });

  group('Phase 2 & 4 Hardening: RBAC Fail-Closed, Anti-Stub & Persistency', () {
    testWidgets(
      '17. RBAC fail-closed: userRole == null (Guest) tidak pernah dianggap Owner di ProductListPage/OwnerMainScreen',
      (tester) async {
        configurePhoneViewport(tester);
        expect(authController.userRole, isNull);

        await tester.pumpWidget(const MaterialApp(home: OwnerMainScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        await tester.pumpWidget(const MaterialApp(home: ProductListPage()));
        await tester.pumpAndSettle();
        expect(find.text('Barang & Stok'), findsNothing);
        expect(find.text('Tambah'), findsNothing);
        expect(find.textContaining('Harga beli'), findsNothing);
        expect(find.text('Ubah'), findsNothing);
        expect(find.text('Hapus'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProductCard(
                product: sampleProduct,
                onTap: () {},
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Harga beli (pemilik)'), findsNothing);
        expect(find.text('Ubah'), findsNothing);
        expect(find.text('Hapus'), findsNothing);
      },
    );

    test(
      '18. AuthRepositoryImpl menolak mock-google-* di signInWithGoogle, completeProfile tanpa stub usr-completed-001, dan uploadAvatar tanpa URL palsu',
      () async {
        final mockApi = _MockBackendApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);

        // Tolak mock-google-* di jalur login resmi
        final spoofRes =
            await repo.signInWithGoogle(emailOrToken: 'mock-google-owner');
        expect(spoofRes.status, AuthStatus.authFailed);
        expect(spoofRes.user, isNull);

        // completeProfile gagal jika tidak ada sesi valid (tanpa stub usr-completed-001)
        final noTokenComplete = await repo.completeProfile(
          name: 'Aslih Maulana',
          email: 'aslih.po@gmail.com',
          phoneNumber: '081234567890',
          role: UserRole.buyer,
          agreedToTerms: true,
        );
        expect(noTokenComplete.status, AuthStatus.authFailed);
        expect(noTokenComplete.user, isNull);

        // Login valid lalu completeProfile menyinkronkan ke backend (PATCH /api/v1/users/me)
        final loginRes =
            await repo.signInWithGoogle(emailOrToken: 'valid-google-token');
        expect(loginRes.status, AuthStatus.authenticated);
        final completedRes = await repo.completeProfile(
          name: 'Aslih Maulana',
          email: 'aslih.po@gmail.com',
          phoneNumber: '081234567890',
          role: UserRole.buyer,
          agreedToTerms: true,
        );
        expect(completedRes.status, AuthStatus.authenticated);
        expect(completedRes.user?.id, 'usr-google-real-001');
        expect(completedRes.user?.id, isNot('usr-completed-001'));
        expect(mockApi.patchProfileCalls, greaterThanOrEqualTo(1));

        // uploadAvatar gagal pada server/jaringan TIDAK pernah memalsukan URL R2
        repo.restoreSession(completedRes.user);
        await expectLater(
          repo.uploadAvatar(fileBytes: const [], filename: 'empty.webp'),
          throwsA(isA<AppException>()),
        );
      },
    );

    test(
      '19. Persistensi lokal: sesi login, keranjang, dan alamat tersimpan & dipulihkan setelah restart',
      () async {
        SharedPreferences.setMockInitialValues({});
        AuthLocalDataSource().disableAndResetForTesting();
        AuthLocalDataSource().enable();
        final mockApi = _MockBackendApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(repo);

        final loginRes = await authController.signInWithGoogle(
          emailOrToken: 'valid-google-persist-token',
        );
        expect(loginRes.status, AuthStatus.authenticated);

        cartController.addToCart(sampleProduct, quantity: 2);
        addressController.addAddress(const AddressModel(
          id: 'addr-persist-1',
          userId: 'usr-google-real-001',
          label: 'Rumah',
          recipientName: 'Aslih Maulana',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Merdeka No. 9',
        ));
        addressController.setDeliveryMethod(DeliveryMethod.pickup);

        // Biarkan microtask penyimpanan async selesai
        await Future.delayed(const Duration(milliseconds: 50));

        // Ambil snapshot SharedPreferences, lalu kosongkan seluruh RAM controller seperti process kill
        final rawPrefs = await SharedPreferences.getInstance();
        final snapshot = <String, Object>{};
        for (final key in rawPrefs.getKeys()) {
          final val = rawPrefs.get(key);
          if (val != null) snapshot[key] = val;
        }
        expect(snapshot['tomugo_auth_user_v1'], isNotNull);

        AuthLocalDataSource().disableAndResetForTesting();
        authController.reset();
        cartController.clearAll();
        addressController.clearAll();
        await Future.delayed(const Duration(milliseconds: 20));
        expect(authController.isAuthenticated, isFalse);
        expect(cartController.itemCount, 0);
        expect(addressController.addresses, isEmpty);

        // Pulihkan dari disk snapshot (simulasi app restart dingin)
        SharedPreferences.setMockInitialValues(snapshot);
        final freshRepo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(freshRepo);
        await authController.restoreSession();
        await cartController.restoreFromStorage();
        await addressController.restoreFromStorage();

        expect(authController.isAuthenticated, isTrue);
        expect(authController.currentUser?.email, 'aslih.po@gmail.com');
        expect(authController.accessToken, 'real-jwt-access-token');
        expect(cartController.itemCount, 2);
        expect(addressController.addresses.length, 1);
        expect(
            addressController.addresses.first.fullAddress, 'Jl. Merdeka No. 9');
        expect(addressController.isPickup, isTrue);
      },
    );
  });

  group('TMG-18 Security & Fail-Closed RBAC Remediation Suite', () {
    test(
      '20. Native Google Sign-In sukses membuat sesi valid & batal (cancel) mempertahankan Guest',
      () async {
        final mockApi = _CustomAuthPayloadApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(repo);

        // Sukses native Google Sign-In
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-native-id-token',
                  email: 'aslih.po@gmail.com',
                  displayName: 'Aslih Maulana',
                );

        final successRes = await authController.signInWithNativeGoogle();
        expect(successRes.status, AuthStatus.authenticated);
        expect(authController.isAuthenticated, isTrue);
        expect(authController.accessToken, 'real-jwt-access-token');
        expect(authController.currentUser?.email, 'aslih.po@gmail.com');
        expect(authController.currentUser?.role, UserRole.buyer);

        // Reset ke Guest lalu simulasi batal di Account Picker
        authController.reset();
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.cancelled,
                );

        final cancelRes = await authController.signInWithNativeGoogle();
        expect(cancelRes.status, AuthStatus.cancelled);
        expect(authController.isAuthenticated, isFalse);
        expect(authController.isGuest, isTrue);
        expect(authController.currentUser, isNull);
        expect(authController.userRole, isNull);
        expect(authController.errorMessage, contains('dibatalkan'));
      },
    );

    test(
      '21. Google Sign-In gagal, server access_token kosong, atau user nonaktif selalu fail-closed',
      () async {
        // 1. Google Sign-In failed
        authController.setRepository(
          AuthRepositoryImpl(apiClient: _CustomAuthPayloadApiClient()),
        );
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.failed,
                  errorMessage: 'Kegagalan otentikasi OAuth.',
                );
        final failedRes = await authController.signInWithNativeGoogle();
        expect(failedRes.status, AuthStatus.authFailed);
        expect(authController.isAuthenticated, isFalse);
        expect(authController.currentUser, isNull);

        // 2. Backend mengembalikan access_token kosong
        final emptyTokenApi = _CustomAuthPayloadApiClient()
          ..customAccessToken = '';
        final emptyRepo = AuthRepositoryImpl(apiClient: emptyTokenApi);
        final emptyRes =
            await emptyRepo.signInWithGoogle(emailOrToken: 'valid-id-token');
        expect(emptyRes.status, AuthStatus.authFailed);
        expect(emptyRes.user, isNull);
        expect(await emptyRepo.getCurrentUser(), isNull);

        // 3. Backend mengembalikan akun nonaktif
        final inactiveApi = _CustomAuthPayloadApiClient(
          initialProfile: {
            'id': 'usr-inactive-1',
            'email': 'nonaktif@gmail.com',
            'name': 'User Nonaktif',
            'role': 'pembeli',
            'is_active': false,
          },
        );
        final inactiveRepo = AuthRepositoryImpl(apiClient: inactiveApi);
        final inactiveRes =
            await inactiveRepo.signInWithGoogle(emailOrToken: 'valid-id-token');
        expect(inactiveRes.status, AuthStatus.accountDisabled);
        expect(inactiveRes.user, isNull);
      },
    );

    test(
      '22. Role null atau unknown dari backend/storage/mock ditolak & tidak menebak Owner/Kasir',
      () async {
        // Role null dari backend
        final nullRoleRepo = AuthRepositoryImpl(
          apiClient: _CustomAuthPayloadApiClient(
            initialProfile: {
              'id': 'usr-null-role',
              'email': 'nullrole@gmail.com',
              'name': 'Null Role',
              'role': null,
              'is_active': true,
            },
          ),
        );
        final nullRes =
            await nullRoleRepo.signInWithGoogle(emailOrToken: 'valid-token');
        expect(nullRes.status, AuthStatus.authFailed);
        expect(nullRes.user, isNull);

        // Role unknown dari backend
        final unknownRoleRepo = AuthRepositoryImpl(
          apiClient: _CustomAuthPayloadApiClient(
            initialProfile: {
              'id': 'usr-unknown-role',
              'email': 'unknown@gmail.com',
              'name': 'Unknown Role',
              'role': 'superuser',
              'is_active': true,
            },
          ),
        );
        final unknownRes =
            await unknownRoleRepo.signInWithGoogle(emailOrToken: 'valid-token');
        expect(unknownRes.status, AuthStatus.authFailed);
        expect(unknownRes.user, isNull);

        // Local storage terkorupsi (role unknown atau inactive) tidak dipulihkan
        SharedPreferences.setMockInitialValues({});
        AuthLocalDataSource().disableAndResetForTesting();
        AuthLocalDataSource().enable();
        final ds = AuthLocalDataSource();
        await ds.saveSession(
          user: const AuthUser(
            id: 'usr-tampered',
            email: 'tampered@tomugo.com',
            name: 'Tampered',
            role: UserRole.unknown,
            isActive: true,
          ),
          refreshToken: 'fake-token',
        );
        expect(await ds.loadSession(), isNull);

        // MockAuthRepository tidak boleh menaikkan role dari substring email
        final mockRepo = MockAuthRepository();
        final evilOwnerGuess =
            await mockRepo.signInWithGoogle(emailOrToken: 'owner@evil.com');
        expect(evilOwnerGuess.status, AuthStatus.authenticated);
        expect(evilOwnerGuess.user?.role, UserRole.buyer);
      },
    );

    test(
      '23. Sesi 403 atau akun dinonaktifkan saat refreshProfile memaksa kembali ke Guest',
      () async {
        final api = _CustomAuthPayloadApiClient();
        final repo = AuthRepositoryImpl(apiClient: api);
        authController.setRepository(repo);

        final loginRes =
            await authController.signInWithGoogle(emailOrToken: 'valid-token');
        expect(loginRes.status, AuthStatus.authenticated);

        api.customGetStatusCode = 403;
        await authController.refreshProfile();
        expect(authController.isAuthenticated, isFalse);
        expect(authController.currentUser, isNull);

        // Login ulang, lalu akun dinonaktifkan di server
        api.customGetStatusCode = null;
        await authController.signInWithGoogle(emailOrToken: 'valid-token');
        expect(authController.isAuthenticated, isTrue);

        api.customGetInactive = true;
        await authController.refreshProfile();
        expect(authController.isAuthenticated, isFalse);
        expect(authController.currentUser, isNull);
      },
    );

    test(
      '24. AuthRepositoryImpl dengan host produksi menolak debug role switch & mock-google-*',
      () async {
        final prodClient =
            HttpApiClient(baseUrl: 'https://api.tomugo.com/api/v1');
        final prodRepo = AuthRepositoryImpl(apiClient: prodClient);
        expect(prodRepo.canDebugRoleSwitch, isFalse);

        final mockAttempt =
            await prodRepo.signInWithGoogle(emailOrToken: 'mock-google-owner');
        expect(mockAttempt.status, AuthStatus.authFailed);
        expect(mockAttempt.user, isNull);
      },
    );

    testWidgets(
      '25. Enforsemen RBAC fail-closed langsung pada halaman Owner, Kasir, Pembeli & Guest',
      (tester) async {
        configurePhoneViewport(tester);
        final sampleOrder = OrderModel(
          id: 'ord-rbac-1',
          orderNumber: 'TMG-RBAC-001',
          buyerId: 'usr-buyer-001',
          buyerName: 'Pembeli Terdaftar',
          buyerPhone: '08123456789',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: [
            CartItemModel(product: sampleProduct, quantity: 1),
          ],
          subtotal: sampleProduct.sellingPrice,
          shippingCost: 0,
          totalAmount: sampleProduct.sellingPrice,
          createdAt: DateTime(2026, 11, 27),
          updatedAt: DateTime(2026, 11, 27),
        );

        Future<void> pumpAndExpectDenied(Widget page) async {
          await tester.pumpWidget(MaterialApp(home: page));
          await tester.pumpAndSettle();
          expect(find.byType(AccessDeniedPage), findsOneWidget);
        }

        // 1. Guest (currentUser == null) ditolak di seluruh modul Owner, Kasir, OrderDetail
        authController.reset();
        await pumpAndExpectDenied(const OwnerMainScreen());
        await pumpAndExpectDenied(OwnerSummaryPage(onNavigateToTab: (_) {}));
        await pumpAndExpectDenied(const ProductListPage());
        await pumpAndExpectDenied(const PosCashierPage());
        await pumpAndExpectDenied(const StoreOrdersPage());
        await pumpAndExpectDenied(const OwnerCashierSettingsPage());
        await pumpAndExpectDenied(const OwnerReportPage());
        await pumpAndExpectDenied(const AddProductPage());
        await pumpAndExpectDenied(EditProductPage(product: sampleProduct));
        await pumpAndExpectDenied(OrderDetailPage(order: sampleOrder));

        // 2. Role unknown atau inactive ditolak di modul terproteksi
        authController.setCurrentUser(const AuthUser(
          id: 'usr-unknown',
          email: 'unknown@tomugo.com',
          name: 'Unknown',
          role: UserRole.unknown,
          isProfileComplete: true,
        ));
        await pumpAndExpectDenied(const OwnerMainScreen());
        await pumpAndExpectDenied(OrderDetailPage(order: sampleOrder));

        // 3. Pembeli ditolak di seluruh modul Owner/Kasir, namun boleh melihat OrderDetailPage miliknya
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));
        await pumpAndExpectDenied(OwnerSummaryPage(onNavigateToTab: (_) {}));
        await pumpAndExpectDenied(const ProductListPage());
        await pumpAndExpectDenied(const PosCashierPage());
        await pumpAndExpectDenied(const StoreOrdersPage());
        await pumpAndExpectDenied(const OwnerCashierSettingsPage());
        await pumpAndExpectDenied(const OwnerReportPage());
        await pumpAndExpectDenied(const AddProductPage());
        await pumpAndExpectDenied(EditProductPage(product: sampleProduct));

        await tester.pumpWidget(
          MaterialApp(home: OrderDetailPage(order: sampleOrder)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsNothing);
        expect(find.textContaining('TMG-RBAC-001'), findsOneWidget);

        // 4. Kasir boleh POS & Produk List & Pesanan Toko, namun ditolak di modul khusus Owner
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-001',
          email: 'kasir@tomugo.com',
          name: 'Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));
        await pumpAndExpectDenied(OwnerSummaryPage(onNavigateToTab: (_) {}));
        await pumpAndExpectDenied(const OwnerReportPage());
        await pumpAndExpectDenied(const OwnerCashierSettingsPage());
        await pumpAndExpectDenied(const AddProductPage());
        await pumpAndExpectDenied(EditProductPage(product: sampleProduct));

        for (final allowedCashierPage in [
          const PosCashierPage(),
          const ProductListPage(),
          const StoreOrdersPage(),
        ]) {
          await tester.pumpWidget(MaterialApp(home: allowedCashierPage));
          await tester.pumpAndSettle();
          expect(find.byType(AccessDeniedPage), findsNothing);
        }

        // 5. Owner diizinkan masuk ke halaman Owner
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-001',
          email: 'owner@tomugo.com',
          name: 'Owner',
          role: UserRole.owner,
          isProfileComplete: true,
        ));
        for (final allowedOwnerPage in [
          OwnerSummaryPage(onNavigateToTab: (_) {}),
          const OwnerCashierSettingsPage(),
          const AddProductPage(),
          EditProductPage(product: sampleProduct),
        ]) {
          await tester.pumpWidget(MaterialApp(home: allowedOwnerPage));
          await tester.pumpAndSettle();
          expect(find.byType(AccessDeniedPage), findsNothing);
        }
      },
    );
  });

  group('TMG-88 Prompt 02A: Guest Flow, Profile Error & Address Isolation', () {
    testWidgets(
      '26. Alur Guest -> Katalog -> Keranjang -> Checkout -> Login Gate -> Batal/Login -> Checkout tanpa API privat saat Guest',
      (tester) async {
        configurePhoneViewport(tester);
        final mockApi = _CustomAuthPayloadApiClient();
        final repo = AuthRepositoryImpl(apiClient: mockApi);
        authController.setRepository(repo);

        await tester.pumpWidget(
          MaterialApp(
            onGenerateRoute: AppRouter.generateRoute,
            home: const BuyerMainScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(authController.isGuest, isTrue);

        final addBtn =
            find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        // Guest dapat mengisi keranjang lokal & tidak mengirim request privat ke backend
        expect(cartController.itemCount, 1);
        expect(find.byType(LoginGateBottomSheet), findsNothing);
        expect(mockApi.getProfileCalls, 0);
        expect(mockApi.patchProfileCalls, 0);

        // Buka CartPage -> tekan Checkout -> Login Gate muncul
        await tester.tap(find.text('Lihat Keranjang'));
        await tester.pumpAndSettle();
        expect(find.byType(CartPage), findsOneWidget);

        // Batal Login -> tetap Guest & keranjang lokal tetap ada
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.cancelled,
                  errorMessage: 'Proses masuk dengan Google dibatalkan.',
                );
        await tester
            .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginGateBottomSheet), findsOneWidget);

        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();
        expect(find.textContaining('dibatalkan'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('login_gate_back_button')));
        await tester.pumpAndSettle();
        expect(authController.isGuest, isTrue);
        expect(cartController.itemCount, 1);

        // Login sukses -> keranjang Guest dipindahkan bersih ke Pembeli -> CheckoutPage
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-tmg88-guest-to-buyer-token',
                  email: 'aslih.po@gmail.com',
                  displayName: 'Aslih Maulana',
                );
        await tester
            .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();

        expect(authController.isAuthenticated, isTrue);
        expect(cartController.itemCount, 1);
        expect(find.byType(CheckoutPage), findsOneWidget);
      },
    );

    test(
      '27. Kegagalan server saat updateProfile / updatePhone tidak mengklaim tersimpan & mempertahankan data lama',
      () async {
        final badPayloadApi = _CustomAuthPayloadApiClient();
        final repo = AuthRepositoryImpl(apiClient: badPayloadApi);
        authController.setRepository(repo);

        await authController.signInWithGoogle(emailOrToken: 'valid-token');
        expect(authController.currentUser?.phoneNumber, anyOf(isNull, isEmpty));

        // Simulasi server error pada updatePhoneNumber
        badPayloadApi.simulateNetworkError = true;
        final phoneOk = await authController.updatePhoneNumber('081234567890');
        expect(phoneOk, isFalse);
        expect(authController.errorMessage, isNotNull);
        expect(authController.currentUser?.phoneNumber, anyOf(isNull, isEmpty));

        final avatarOk = await authController
            .updateAvatar('https://example.com/should-not-save.webp');
        expect(avatarOk, isFalse);
        expect(authController.currentUser?.avatarUrl, anyOf(isNull, isEmpty));
      },
    );

    testWidgets(
      '28. Form alamat baru kosong untuk pengguna tanpa HP/alamat & terisolasi lintas akun',
      (tester) async {
        configurePhoneViewport(tester);

        const userA = AuthUser(
          id: 'usr-addr-a',
          email: 'usera@gmail.com',
          name: 'User A',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: true,
        );
        const userB = AuthUser(
          id: 'usr-addr-b',
          email: 'userb@gmail.com',
          name: 'User B',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: true,
        );

        authController.setCurrentUser(userA);
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: AddressFormSheet()),
          ),
        );
        await tester.pumpAndSettle();

        // Alamat lengkap, kelurahan/kecamatan, dan nomor HP awalnya kosong tanpa dummy
        expect(find.text('Desa Kamal, Bangkalan'), findsNothing);
        expect(find.text('Jl. Raya Telang No. 45 RT 02 / RW 01'), findsNothing);
        expect(find.text('0812 9876 5432'), findsNothing);
        expect(find.text('TMG-15'), findsNothing);
        expect(find.text('TMG-18'), findsNothing);

        final fields = tester
            .widgetList<TextFormField>(find.byType(TextFormField))
            .toList();
        expect(fields.length, greaterThanOrEqualTo(4));
        // Nomor HP, Alamat Lengkap, Kelurahan/Kecamatan kosong
        expect(fields[1].controller?.text, isEmpty);
        expect(fields[2].controller?.text, isEmpty);
        expect(fields[3].controller?.text, isEmpty);

        // User A menyimpan alamat
        addressController.addAddress(const AddressModel(
          id: 'addr-user-a-1',
          userId: 'usr-addr-a',
          label: 'Rumah',
          recipientName: 'User A',
          phoneNumber: '085611112222',
          fullAddress: 'Jl. Melati No. 1',
          district: 'Kamal, Bangkalan',
        ));
        expect(addressController.addresses.length, 1);

        // User B login -> alamat User A tidak terbaca pada User B
        authController.setCurrentUser(userB);
        expect(addressController.addresses, isEmpty);
      },
    );
  });
}
