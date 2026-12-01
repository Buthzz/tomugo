import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/widgets/cart_feedback_snackbar.dart';

class _RecordedHttpCall {
  final String method;
  final String path;
  final Map<String, String> headers;
  final Map<String, dynamic>? body;

  const _RecordedHttpCall({
    required this.method,
    required this.path,
    required this.headers,
    this.body,
  });
}

void main() {
  const fixtureProduct = ProductModel(
    id: '00000000-0000-0000-0000-000000000078',
    name: 'Beras Integration 5kg',
    unit: 'sak',
    sellingPrice: 68500,
    costPrice: 60000,
    stock: 20,
    category: 'Sembako',
  );

  late List<_RecordedHttpCall> httpCalls;
  late HttpApiClient mockHttpApiClient;
  late AuthController authController;
  late ProductController productController;
  late AddressController addressController;
  late CartController cartController;

  void setupStagingMockBackend({
    int shippingDiscount = 0,
    int shippingOtherFee = 0,
  }) {
    httpCalls = [];
    mockHttpApiClient = HttpApiClient(
      client: MockClient((request) async {
        Map<String, dynamic>? parsedBody;
        if (request.body.trim().isNotEmpty) {
          final decoded = jsonDecode(request.body);
          if (decoded is Map<String, dynamic>) {
            parsedBody = decoded;
          }
        }
        httpCalls.add(
          _RecordedHttpCall(
            method: request.method,
            path: request.url.path,
            headers: Map<String, String>.from(request.headers),
            body: parsedBody,
          ),
        );

        final path = request.url.path;
        if (path == ApiConstants.googleLogin) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'access_token': 'jwt-int-buyer-token',
                'refresh_token': 'refresh-int-buyer-token',
                'user': {
                  'id': 'usr-int-76',
                  'email': 'rina.int76@example.com',
                  'name': 'Rina Integrasi',
                  'phone': '081234567890',
                  'avatar_url': '',
                  'role': 'pembeli',
                  'is_active': true,
                },
              },
            }),
            200,
          );
        }

        if (path == '/api/v1/users/me' || path == ApiConstants.me) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-int-76',
                'email': 'rina.int76@example.com',
                'name': 'Rina Integrasi',
                'phone': '081234567890',
                'avatar_url': '',
                'role': 'pembeli',
                'is_active': true,
              },
            }),
            200,
          );
        }

        if (path == ApiConstants.catalog || path == ApiConstants.products) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': fixtureProduct.id,
                  'name': fixtureProduct.name,
                  'unit': fixtureProduct.unit,
                  'sell_price': fixtureProduct.sellingPrice,
                  'buy_price': fixtureProduct.costPrice,
                  'stock': fixtureProduct.stock,
                  'category': fixtureProduct.category,
                },
              ],
            }),
            200,
          );
        }

        if (path == ApiConstants.store) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'default',
                'name': 'TOMUGO (Toko Muttoyah Go)',
                'address': 'Jl. Wijaya Kusuma, Ds.Canditunggal',
                'phone': '081234567890',
                'operating_hours': '07:00 - 21:00 WIB',
                'description': 'Mitra Resmi TOMUGO',
              },
            }),
            200,
          );
        }

        if (path == ApiConstants.shippingRates) {
          final dest = parsedBody?['destination_address']?.toString() ?? '';
          final postal =
              parsedBody?['destination_postal_code']?.toString() ?? '';
          final isOuterCity = dest.contains('Sukolilo') || postal == '60111';
          if (isOuterCity) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'is_reachable': true,
                  'discount': shippingDiscount,
                  'other_fee': shippingOtherFee,
                  'options': [
                    {
                      'id': 'jne_oke',
                      'delivery_type': 'courier',
                      'courier_name': 'JNE',
                      'courier_service_name': 'OKE',
                      'courier_code': 'jne',
                      'courier_service_code': 'OKE',
                      'rate_quote_id': 'q-oke-1',
                      'duration': '2-3 hari',
                      'cost': 18000,
                      'is_reachable': true,
                    },
                    {
                      'id': 'jne_yes',
                      'delivery_type': 'courier',
                      'courier_name': 'JNE',
                      'courier_service_name': 'YES',
                      'courier_code': 'jne',
                      'courier_service_code': 'YES',
                      'rate_quote_id': 'q-yes-1',
                      'duration': '1 hari',
                      'cost': 28000,
                      'is_reachable': true,
                    },
                  ],
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'is_reachable': true,
                'discount': shippingDiscount,
                'other_fee': shippingOtherFee,
                'options': [
                  {
                    'id': 'store_delivery',
                    'delivery_type': 'store_delivery',
                    'courier_name': 'Kurir Toko',
                    'courier_service_name': 'Dalam Desa',
                    'courier_code': 'store',
                    'rate_quote_id': 'q-store-1',
                    'duration': '1-2 jam',
                    'cost': 0,
                    'is_reachable': true,
                  },
                ],
              },
            }),
            200,
          );
        }

        if (path == ApiConstants.orders) {
          final deliveryType =
              parsedBody?['delivery_type']?.toString() ?? 'pickup';
          final rateQuoteId = parsedBody?['rate_quote_id']?.toString();
          int serverShippingCost = 0;
          if (deliveryType == 'courier') {
            if (rateQuoteId == 'q-yes-1') {
              serverShippingCost = 28000;
            } else if (rateQuoteId == 'q-oke-1') {
              serverShippingCost = 18000;
            } else {
              serverShippingCost = 10000;
            }
          }
          final itemsList = (parsedBody?['items'] as List?) ?? const [];
          int serverSubtotal = 0;
          for (final entry in itemsList) {
            if (entry is Map) {
              final qty = (entry['quantity'] as num?)?.toInt() ?? 0;
              serverSubtotal += qty * fixtureProduct.sellingPrice;
            }
          }
          final serverTotal = serverSubtotal +
              serverShippingCost -
              shippingDiscount +
              shippingOtherFee;

          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'ord-int-201',
                'order_number': 'ORD-INT-201',
                'buyer_id': 'usr-int-76',
                'buyer_name': 'Rina Integrasi',
                'buyer_phone': '081234567890',
                'delivery_type': deliveryType,
                'shipping_address':
                    parsedBody?['shipping_address']?.toString() ?? '',
                'subtotal': serverSubtotal,
                'shipping_cost': serverShippingCost,
                'discount': shippingDiscount,
                'other_fee': shippingOtherFee,
                'total_amount': serverTotal,
                'status': 'menunggu_pembayaran',
                'payment_method': 'qris',
                'courier_name': parsedBody?['courier_code']?.toString(),
              },
            }),
            201,
          );
        }

        return http.Response(jsonEncode({'message': 'Not found: $path'}), 404);
      }),
    );

    authController = AuthController(
      repository: AuthRepositoryImpl(apiClient: mockHttpApiClient),
    );
    authController.reset();

    productController = ProductController(
      repository: ProductRepositoryImpl(apiClient: mockHttpApiClient),
    );
    productController.resetDefaultProducts();

    addressController = AddressController(authController: authController);
    addressController.clearAll();

    cartController = CartController(
      orderRepository: OrderRepositoryImpl(apiClient: mockHttpApiClient),
      productController: productController,
      authController: authController,
    );
    cartController.clearAll();
    ShippingCheckoutController.testDefaultRepository = ShippingRepositoryImpl(
      apiClient: mockHttpApiClient,
      storeRepository: StoreRepositoryImpl(apiClient: mockHttpApiClient),
      useRemoteShippingApi: true,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
  });

  tearDown(() {
    ShippingCheckoutController.testDefaultRepository = null;
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
    ProductController().setRepository(ProductRepositoryImpl());
    AuthController().reset();
    AddressController().clearAll();
    CartController().clearAll();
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

  group('TMG-76 Mocked End-to-End Integration (HttpApiClient + MockClient)',
      () {
    testWidgets(
        'M-01 Login -> Katalog -> Keranjang -> Checkout -> Tambah & Pilih Alamat -> Metode Courier -> Konfirmasi -> Verifikasi HTTP & Total',
        (tester) async {
      configurePhoneViewport(tester);
      setupStagingMockBackend();

      GoogleSignInHelper.testSignInOverride =
          () async => const GoogleSignInOutcome(
                status: GoogleSignInOutcomeStatus.success,
                idToken: 'valid-google-int-id-token',
                email: 'rina.int76@example.com',
                displayName: 'Rina Integrasi',
              );

      // 1. Login Pembeli lewat LoginPage (POST /api/v1/auth/google)
      await tester.pumpWidget(buildApp(const LoginPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_with_google_button')));
      await tester.pumpAndSettle();

      expect(authController.isAuthenticated, isTrue);
      expect(authController.userRole, UserRole.buyer);
      expect(find.byType(BuyerMainScreen), findsOneWidget);
      expect(
        httpCalls.any((c) => c.path == ApiConstants.googleLogin),
        isTrue,
      );
      expect(
        httpCalls.any(
          (c) =>
              c.path == ApiConstants.catalog || c.path == ApiConstants.products,
        ),
        isTrue,
      );

      // 2. Katalog -> tambah produk qty 2 -> Subtotal independen 2 * 68.500 = 137.000
      final addBtn =
          find.byKey(ValueKey('add_to_cart_btn_${fixtureProduct.id}'));
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      final incBtn =
          find.byKey(ValueKey('card_increment_${fixtureProduct.id}'));
      await tester.ensureVisible(incBtn);
      await tester.tap(incBtn);
      await tester.pumpAndSettle();
      expect(cartController.itemCount, 2);
      expect(cartController.totalAmount, 137000);

      // 3. Masuk ke CartPage lalu tekan Checkout -> masuk CheckoutPage
      await tester.tap(find.text('Lihat Keranjang'));
      await tester.pumpAndSettle();
      expect(find.byType(CartPage), findsOneWidget);

      await tester
          .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutPage), findsOneWidget);

      // 4. Tambah & pilih alamat di CheckoutPage -> DeliveryAddressSheet -> AddressFormSheet
      await tester
          .tap(find.byKey(const ValueKey('checkout_change_address_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add_first_address_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('address_recipient_name_field')),
        'Rina Integrasi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_phone_field')),
        '081234567890',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_full_field')),
        'Jl. Raya Surabaya No. 101',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_district_field')),
        'Kec. Sukolilo',
      );
      final postalField =
          find.byKey(const ValueKey('address_postal_code_field'));
      await tester.ensureVisible(postalField);
      await tester.enterText(postalField, '60111');
      final saveAddrBtn = find.byKey(const ValueKey('save_address_button'));
      await tester.ensureVisible(saveAddrBtn);
      await tester.tap(saveAddrBtn);
      await tester.pumpAndSettle();

      await tester
          .tap(find.byKey(const ValueKey('confirm_delivery_selection_btn')));
      await tester.pumpAndSettle();

      // 5. Pilih metode Courier dinamis (JNE OKE) -> ongkir Rp18.000 -> total Rp155.000
      await tester
          .ensureVisible(find.byKey(const ValueKey('delivery_option_jne_oke')));
      await tester.tap(find.byKey(const ValueKey('delivery_option_jne_oke')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Rp18.000',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp155.000',
      );

      // 6. Tunggu snackbar info alamat hilang lalu konfirmasi pesanan -> periksa HTTP POST /api/v1/orders payload, response & UI
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('order_number_text')))
            .data,
        'Nomor Pesanan: ORD-INT-201',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('order_success_total')))
            .data,
        'Rp155.000',
      );
      expect(cartController.itemCount, 0);

      final orderCall =
          httpCalls.where((c) => c.path == ApiConstants.orders).single;
      expect(orderCall.headers['Authorization'], 'Bearer jwt-int-buyer-token');
      expect(orderCall.headers['X-Idempotency-Key'], isNotEmpty);
      expect(orderCall.body?['delivery_type'], 'courier');
      expect(orderCall.body?['shipping_address'], contains('Sukolilo'));
      expect(orderCall.body?['shipping_address'], contains('60111'));
      expect(orderCall.body?['items'], [
        {'product_id': fixtureProduct.id, 'quantity': 2},
      ]);
    });

    testWidgets(
        'M-02 Integrasi Tarif Dinamis (TMG-74 Kontrak HTTP), Ganti Alamat & Kurir, dan Pickup',
        (tester) async {
      configurePhoneViewport(tester);
      setupStagingMockBackend(shippingDiscount: 5000, shippingOtherFee: 1500);

      authController.setCurrentUser(
        const AuthUser(
          id: 'usr-int-76',
          email: 'rina.int76@example.com',
          name: 'Rina Integrasi',
          phoneNumber: '081234567890',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-int-buyer-token',
        ),
      );
      cartController.addToCart(fixtureProduct, quantity: 2); // 137.000

      addressController.addAddress(
        const AddressModel(
          id: 'addr-int-desa',
          userId: 'usr-int-76',
          label: 'Rumah Desa',
          recipientName: 'Rina Integrasi',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Wijaya No. 1',
          district: 'Canditunggal',
          postalCode: '69162',
          isDefault: true,
        ),
      );
      addressController.addAddress(
        const AddressModel(
          id: 'addr-int-kota',
          userId: 'usr-int-76',
          label: 'Kantor Kota',
          recipientName: 'Rina Integrasi',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Arif Rahman No. 9',
          district: 'Sukolilo',
          postalCode: '60111',
        ),
      );

      final shippingCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: mockHttpApiClient,
          storeRepository: StoreRepositoryImpl(apiClient: mockHttpApiClient),
          useRemoteShippingApi: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(CheckoutPage(shippingController: shippingCtrl)),
      );
      await tester.pumpAndSettle();

      // Alamat kota (aktif) memuat JNE OKE (Rp18.000) & JNE YES (Rp28.000)
      final rateCall1 =
          httpCalls.where((c) => c.path == ApiConstants.shippingRates).last;
      expect(rateCall1.body?['destination_postal_code'], '60111');
      expect(rateCall1.body?['items'], hasLength(1));

      // Expected: 137.000 + 18.000 - 5.000 + 1.500 = 151.500
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp151.500',
      );

      // Pilih JNE YES (Rp28.000) -> 137.000 + 28.000 - 5.000 + 1.500 = 161.500
      await tester
          .ensureVisible(find.byKey(const ValueKey('delivery_option_jne_yes')));
      await tester.tap(find.byKey(const ValueKey('delivery_option_jne_yes')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp161.500',
      );

      // Submit order JNE YES -> periksa courier_code & rate_quote_id di POST /api/v1/orders
      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('order_success_total')))
            .data,
        'Rp161.500',
      );

      final courierOrderCall =
          httpCalls.where((c) => c.path == ApiConstants.orders).single;
      expect(courierOrderCall.body?['courier_code'], 'jne');
      expect(courierOrderCall.body?['rate_quote_id'], 'q-yes-1');
    });
  });
}
