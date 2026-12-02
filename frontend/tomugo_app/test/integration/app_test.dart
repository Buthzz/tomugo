import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/sales_report_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/product_repository.dart';
import 'package:tomugo_app/domain/repositories/sales_report_repository.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';
import 'package:tomugo_app/presentation/pages/owner/add_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';
import 'package:tomugo_app/presentation/pages/splash/splash_page.dart';
import 'package:tomugo_app/presentation/widgets/cart_feedback_snackbar.dart';
import 'package:tomugo_app/presentation/widgets/login_gate_bottom_sheet.dart';

class _InMemoryBackendApiClient implements ApiClient {
  Map<String, dynamic> profileData = {
    'id': 'usr-int-buyer-001',
    'email': 'pembeli.integrasi@gmail.com',
    'name': 'Rina Integrasi',
    'phone': '085611112222',
    'avatar_url': '',
    'role': 'pembeli',
    'is_active': true,
  };

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    if (endpoint.contains(ApiConstants.me)) {
      return {'success': true, 'data': Map<String, dynamic>.from(profileData)};
    }
    return {'success': true, 'data': []};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    return {
      'success': true,
      'data': {
        'access_token': 'int-jwt-access-token',
        'refresh_token': 'int-jwt-refresh-token',
        'user': Map<String, dynamic>.from(profileData),
      },
    };
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true, 'data': Map<String, dynamic>.from(profileData)};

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

class _InMemoryProductRepository implements ProductRepository {
  final List<ProductModel> items;

  _InMemoryProductRepository(this.items);

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
  }) async =>
      List.of(items);

  @override
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    String? status,
    int page = 1,
    int limit = 150,
    String? token,
  }) async =>
      List.of(items);

  @override
  Future<ProductModel> getProductById(String id, {String? token}) async =>
      items.firstWhere((e) => e.id == id);

  @override
  Future<ProductModel> createProduct(
    ProductModel product, {
    String? token,
  }) async =>
      product;

  @override
  Future<ProductModel> updateProduct(
    ProductModel product, {
    String? token,
  }) async =>
      product;

  @override
  Future<bool> deleteProduct(String id, {String? token}) async => true;

  @override
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(1.0);
    return 'https://r2-tomugo.zenx.my.id/products/$filename';
  }

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async => [];

  @override
  Future<bool> addStock({
    required String productId,
    required int quantity,
    String? notes,
    String? token,
  }) async =>
      true;

  @override
  Future<bool> adjustStock({
    required String productId,
    required int newStock,
    String? reason,
    String? token,
  }) async =>
      true;
}

class _StaticSalesReportRepository implements SalesReportRepository {
  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    return SalesReportSummary(
      startDate: startDate,
      endDate: endDate,
      totalRevenue: 150000,
      totalCost: 110000,
      totalTransactions: 3,
      posTransactionCount: 2,
      onlineOrderCount: 1,
      dailyPoints: [
        DailySalesPoint(
          date: startDate,
          revenue: 150000,
          transactionCount: 3,
          costOfGoods: 110000,
        ),
      ],
      topProducts: const [
        TopSellingProduct(
          productId: 'PRD-INT-001',
          productName: 'Minyak Goreng Bimoli',
          unit: '1 liter',
          quantitySold: 4,
          revenue: 76000,
        ),
      ],
    );
  }
}

void main() {
  const sampleProduct = ProductModel(
    id: 'PRD-INT-001',
    name: 'Minyak Goreng Bimoli',
    unit: '1 liter',
    sellingPrice: 19000,
    costPrice: 15000,
    stock: 20,
    category: 'Sembako',
  );

  late AuthController authController;
  late ProductController productController;
  late AddressController addressController;
  late CartController cartController;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
    ShippingCheckoutController.testDefaultRepository =
        ShippingRepositoryImpl(useRemoteShippingApi: false);

    authController = AuthController(repository: MockAuthRepository());
    authController.reset();

    productController = ProductController();
    productController.setRepository(
      _InMemoryProductRepository(const [sampleProduct]),
    );
    productController.resetDefaultProducts();
    productController.addProduct(sampleProduct);

    addressController = AddressController(authController: authController);
    addressController.clearAll();

    cartController = CartController(
      orderRepository: FakeOrderRepository(),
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
    ProductController().setRepository(ProductRepositoryImpl());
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

  Widget buildApp(Widget home) {
    return MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.lightTheme,
      scaffoldMessengerKey: CartFeedbackSnackBar.messengerKey,
      navigatorObservers: [SnackBarRouteDismissObserver()],
      onGenerateRoute: AppRouter.generateRoute,
      home: home,
    );
  }

  group('End-to-End Consolidated Integration Flows', () {
    testWidgets(
      '1. Guest Katalog -> + Keranjang -> CartFeedbackSnackBar -> CartPage -> Checkout -> Login Gate -> Google Login Pembeli -> Lanjut Checkout',
      (WidgetTester tester) async {
        configurePhoneViewport(tester);
        final mockApi = _InMemoryBackendApiClient();
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));

        await tester.pumpWidget(buildApp(const OnboardingPage()));
        await tester.pumpAndSettle();

        // Lewati Onboarding -> masuk langsung ke katalog publik (Guest)
        await tester.tap(find.byKey(const ValueKey('onboarding_skip_button')));
        await tester.pumpAndSettle();

        expect(find.byType(BuyerMainScreen), findsOneWidget);
        expect(find.byType(HomePage), findsOneWidget);
        expect(authController.isGuest, isTrue);

        // Cari produk uji agar muncul di urutan pertama
        await tester.enterText(find.byType(TextField), 'Minyak Goreng Bimoli');
        await tester.pumpAndSettle();

        final addBtn =
            find.byKey(const ValueKey('add_to_cart_btn_PRD-INT-001'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        // Guest dapat menambah ke keranjang lokal dan melihat CartFeedbackSnackBar
        expect(find.byType(LoginGateBottomSheet), findsNothing);
        expect(cartController.itemCount, equals(1));
        expect(authController.isGuest, isTrue);
        expect(
          find.byKey(const ValueKey('buyer_cart_added_snackbar')),
          findsOneWidget,
        );

        // Ketuk "Lihat Keranjang" -> buka CartPage & snackbar tidak tertinggal
        await tester.tap(find.text('Lihat Keranjang'));
        await tester.pumpAndSettle();

        expect(find.byType(CartPage), findsOneWidget);
        expect(
          find.byKey(const ValueKey('buyer_cart_added_snackbar')),
          findsNothing,
        );

        // Tekan Checkout saat Guest -> memunculkan LoginGateBottomSheet
        await tester
            .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginGateBottomSheet), findsOneWidget);

        // Batal -> tetap di CartPage sebagai Guest dan keranjang lokal tetap aman
        await tester.tap(find.byKey(const ValueKey('login_gate_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(CartPage), findsOneWidget);
        expect(cartController.itemCount, equals(1));
        expect(authController.isGuest, isTrue);

        // Login melalui Google Sign-In dari Checkout Gate -> otomatis lanjut CheckoutPage
        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-google-id-token-integration-123456',
                  email: 'pembeli.integrasi@gmail.com',
                  displayName: 'Rina Integrasi',
                );

        await tester
            .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey('login_gate_google_button')));
        await tester.pumpAndSettle();

        expect(authController.isAuthenticated, isTrue);
        expect(authController.userRole, UserRole.buyer);
        expect(cartController.itemCount, equals(1));
        expect(find.byType(CheckoutPage), findsOneWidget);
      },
    );

    testWidgets(
      '2. Checkout Pembeli (Alamat/Ambil di Toko -> Pesanan Berhasil) dan Persistensi Lintas Restart',
      (WidgetTester tester) async {
        configurePhoneViewport(tester);
        AuthLocalDataSource().enable();

        final mockApi = _InMemoryBackendApiClient();
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));

        GoogleSignInHelper.testSignInOverride =
            () async => const GoogleSignInOutcome(
                  status: GoogleSignInOutcomeStatus.success,
                  idToken: 'valid-google-id-token-persistence-987654',
                  email: 'pembeli.integrasi@gmail.com',
                  displayName: 'Rina Integrasi',
                );

        final loginRes = await authController.signInWithGoogle(
          emailOrToken: 'valid-google-id-token-persistence-987654',
        );
        expect(loginRes.status, AuthStatus.authenticated);

        // Pastikan awal pengguna baru tidak membawa alamat dummy
        expect(addressController.addresses, isEmpty);

        // Tambah alamat nyata & simpan item di keranjang
        addressController.addAddress(
          const AddressModel(
            id: 'ADDR-INT-1',
            userId: 'usr-int-buyer-001',
            label: 'Rumah',
            recipientName: 'Rina Integrasi',
            phoneNumber: '085611112222',
            fullAddress: 'Jl. Raya Kamal No. 99',
            isDefault: true,
          ),
        );
        cartController.addToCart(sampleProduct, quantity: 2);

        await tester.pumpWidget(buildApp(const CheckoutPage()));
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const ValueKey('submit_order_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
        expect(cartController.itemCount, equals(0));

        // Simulasikan item keranjang baru tersimpan ke disk lalu aplikasi restart via SplashPage
        cartController.addToCart(sampleProduct, quantity: 1);
        final snapshot = <String, Object>{};
        await tester.runAsync(() async {
          await Future.delayed(const Duration(milliseconds: 50));
          final rawPrefs = await SharedPreferences.getInstance();
          for (final key in rawPrefs.getKeys()) {
            final val = rawPrefs.get(key);
            if (val != null) snapshot[key] = val;
          }
        });

        // Reset state in-memory layaknya cold start proses baru lalu pulihkan snapshot
        AuthLocalDataSource().disableAndResetForTesting();
        authController.reset();
        cartController.clearAll();
        addressController.clearAll();
        expect(authController.isAuthenticated, isFalse);

        SharedPreferences.setMockInitialValues(snapshot);
        authController.setRepository(AuthRepositoryImpl(apiClient: mockApi));
        AuthLocalDataSource().enable();

        await tester.pumpWidget(buildApp(const SplashPage()));
        await tester.runAsync(() async {
          await Future.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump(const Duration(milliseconds: 2200));
        await tester.pumpAndSettle();

        expect(find.byType(BuyerMainScreen), findsOneWidget);
        expect(authController.isAuthenticated, isTrue);
        expect(
            authController.currentUser?.email, 'pembeli.integrasi@gmail.com');
        expect(cartController.itemCount, equals(1));
        expect(addressController.addresses.length, equals(1));
      },
    );

    testWidgets(
      '3. Penegakan RBAC Fail-Closed across Roles + Analitik Laporan Owner',
      (WidgetTester tester) async {
        configurePhoneViewport(tester);

        // 3a. Guest ditolak mengakses Portal Owner, AddProductPage, dan OwnerReportPage
        expect(authController.userRole, isNull);
        await tester.pumpWidget(buildApp(const OwnerMainScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        await tester.pumpWidget(buildApp(const AddProductPage()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        await tester.pumpWidget(buildApp(const OwnerReportPage()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        // 3b. Pembeli tidak dapat mengakses halaman Owner
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-int-buyer',
            email: 'buyer@gmail.com',
            name: 'Buyer',
            role: UserRole.buyer,
            isProfileComplete: true,
          ),
        );
        await tester.pumpWidget(buildApp(const OwnerMainScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        // 3c. Kasir mendapat portal Kasir (tanpa Laporan) dan ditolak di OwnerReportPage
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-int-cashier',
            email: 'kasir@tomugo.com',
            name: 'Dewi Kasir',
            role: UserRole.cashier,
            isProfileComplete: true,
          ),
        );
        await tester.pumpWidget(buildApp(const OwnerMainScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsNothing);
        expect(find.text('Kasir (POS)'), findsOneWidget);
        expect(find.text('Laporan'), findsNothing);

        await tester.pumpWidget(buildApp(const OwnerReportPage()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        // 3d. Owner dapat melihat laporan penjualan & grafik analitik nyata
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-int-owner',
            email: 'owner@tomugo.com',
            name: 'Ibu Muttayah',
            role: UserRole.owner,
            isProfileComplete: true,
            token: 'owner-int-jwt',
          ),
        );

        final reportController = SalesReportController(
          repository: _StaticSalesReportRepository(),
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: reportController)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AccessDeniedPage), findsNothing);
        expect(
          find.byKey(const ValueKey('report_success_state')),
          findsOneWidget,
        );
        expect(find.text('Rp150.000'), findsWidgets);
        expect(find.text('Rp40.000'), findsWidgets);
      },
    );
  });
}
