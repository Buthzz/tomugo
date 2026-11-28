import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';

void main() {
  const productBeras = ProductModel(
    id: 'prd-w76-beras',
    name: 'Beras Setra 5kg',
    unit: 'sak',
    sellingPrice: 68500,
    costPrice: 61000,
    stock: 20,
    category: 'Sembako',
  );
  const productMinyak = ProductModel(
    id: 'prd-w76-minyak',
    name: 'Minyak 2L',
    unit: 'pouch',
    sellingPrice: 34000,
    costPrice: 30000,
    stock: 15,
    category: 'Sembako',
  );

  const buyerUser = AuthUser(
    id: 'usr-w76-1',
    email: 'rina.w76@example.com',
    name: 'Rina Pembeli',
    phoneNumber: '081234567890',
    role: UserRole.buyer,
    isProfileComplete: true,
    token: 'jwt-w76',
  );

  late FakeOrderRepository fakeOrderRepo;

  setUp(() {
    AuthLocalDataSource().disableAndResetForTesting();
    GoogleSignInHelper.testSignInOverride = null;
    fakeOrderRepo = FakeOrderRepository();

    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    auth.setCurrentUser(buyerUser);

    AddressController(authController: auth).clearAll();
    final cart = CartController(
      orderRepository: fakeOrderRepo,
      authController: auth,
    );
    cart.clearAll();
    cart.addToCart(productBeras, quantity: 2); // 137.000
    cart.addToCart(productMinyak, quantity: 1); // + 34.000 = 171.000
  });

  tearDown(() {
    GoogleSignInHelper.testSignInOverride = null;
    CartController().clearAll();
    AddressController().clearAll();
    AuthController().reset();
    AuthLocalDataSource().disableAndResetForTesting();
  });

  Widget buildApp(Widget home) {
    return MaterialApp(
      onGenerateRoute: AppRouter.generateRoute,
      home: home,
    );
  }

  group('TMG-76 Widget Test Suite', () {
    testWidgets(
        'W-01 Pilihan Delivery, ganti opsi layanan & update ringkasan pembayaran',
        (tester) async {
      AddressController().addAddress(
        const AddressModel(
          id: 'addr-w-1',
          userId: 'usr-w76-1',
          label: 'Rumah',
          recipientName: 'Rina Pembeli',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Wijaya No. 7',
          district: 'Kec. Sukolilo',
          postalCode: '60111',
          isDefault: true,
        ),
      );

      final api = HttpApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'discount': 5000,
                  'other_fee': 1500,
                  'options': [
                    {
                      'id': 'jne_reg',
                      'delivery_type': 'courier',
                      'courier_name': 'JNE',
                      'courier_service_name': 'REG',
                      'duration': '1-2 hari',
                      'description': 'Antar ke alamat tujuan',
                      'cost': 14500,
                      'is_reachable': true,
                    },
                    {
                      'id': 'jne_yes',
                      'delivery_type': 'courier',
                      'courier_name': 'JNE',
                      'courier_service_name': 'YES',
                      'duration': '1 hari',
                      'description': 'Esok sampai',
                      'cost': 26000,
                      'is_reachable': true,
                    },
                  ],
                },
              }),
              200,
            )),
      );
      final shippingCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(CheckoutPage(shippingController: shippingCtrl)),
      );
      await tester.pumpAndSettle();

      // Subtotal 171.000 + JNE REG 14.500 - Diskon 5.000 + Biaya Lain 1.500 = 182.000
      expect(find.text('Rp171.000'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Rp14.500',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_discount_text')))
            .data,
        '-Rp5.000',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_other_fee_text')))
            .data,
        'Rp1.500',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp182.000',
      );

      // Pindah layanan ke JNE YES (Rp26.000) -> 171.000 - 5.000 + 1.500 + 26.000 = 193.500
      final yesOption = find.byKey(const ValueKey('delivery_option_jne_yes'));
      await tester.ensureVisible(yesOption);
      await tester.tap(yesOption);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Rp26.000',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp193.500',
      );
    });

    testWidgets(
        'W-02 Pilihan Pickup menyembunyikan field alamat & menampilkan info toko server',
        (tester) async {
      final api = HttpApiClient(
        client: MockClient((req) async {
          if (req.url.path == ApiConstants.store) {
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 'default',
                  'name': 'TOMUGO (Toko Muttoyah Go)',
                  'address': 'Jl. Wijaya Kusuma, Ds.Canditunggal',
                  'phone': '081234567890',
                  'operating_hours': '07:00 - 21:00 WIB',
                },
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      final shippingCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(CheckoutPage(shippingController: shippingCtrl)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('checkout_mode_pickup')));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('checkout_address_field')), findsNothing);
      expect(find.byKey(const ValueKey('checkout_pickup_store_card')),
          findsOneWidget);
      expect(find.textContaining('TOMUGO (Toko Muttoyah Go)'), findsWidgets);
      expect(find.textContaining('Jl. Wijaya Kusuma, Ds.Canditunggal'),
          findsOneWidget);
      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Gratis',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp171.000',
      );

      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
      expect(fakeOrderRepo.allOrders.single.deliveryType, 'pickup');
      expect(fakeOrderRepo.allOrders.single.shippingAddress, '');
    });

    testWidgets(
        'W-03 Empty address, Tambah alamat baru (+ validasi kode pos) & hitung ulang ongkir',
        (tester) async {
      final recordedPayloads = <Map<String, dynamic>>[];
      final api = HttpApiClient(
        client: MockClient((req) async {
          if (req.url.path == ApiConstants.shippingRates) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            recordedPayloads.add(body);
            return http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'options': [
                    {
                      'id': 'jnt_reg',
                      'delivery_type': 'courier',
                      'title': 'J&T Reguler',
                      'cost': 9000,
                      'duration': '1-2 hari',
                    },
                  ],
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final shippingCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(CheckoutPage(shippingController: shippingCtrl)),
      );
      await tester.pumpAndSettle();

      // Awalnya alamat kosong -> tampil prompt & validasi tombol checkout menolak
      expect(find.byKey(const ValueKey('shipping_needs_address_card')),
          findsOneWidget);
      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();
      expect(find.text('Alamat pengantaran wajib diisi'), findsOneWidget);
      expect(fakeOrderRepo.allOrders, isEmpty);

      // Tambah alamat baru via tombol inline -> DeliveryAddressSheet -> AddressFormSheet
      await tester.ensureVisible(
          find.byKey(const ValueKey('checkout_add_address_inline_btn')));
      await tester
          .tap(find.byKey(const ValueKey('checkout_add_address_inline_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('add_first_address_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('address_recipient_name_field')),
        'Rina Penerima Baru',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_phone_field')),
        '085612345678',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_full_field')),
        'Jl. Raya Kamal No. 25',
      );
      await tester.enterText(
        find.byKey(const ValueKey('address_district_field')),
        'Desa Kamal, Bangkalan',
      );

      // Uji kode pos invalid (bukan 5 digit) -> gagal validasi
      final postalField =
          find.byKey(const ValueKey('address_postal_code_field'));
      await tester.ensureVisible(postalField);
      await tester.enterText(postalField, '6916');
      final saveAddrBtn = find.byKey(const ValueKey('save_address_button'));
      await tester.ensureVisible(saveAddrBtn);
      await tester.tap(saveAddrBtn);
      await tester.pumpAndSettle();
      expect(find.text('Kode pos harus 5 digit angka'), findsOneWidget);

      // Perbaiki kode pos valid 5 digit -> simpan & gunakan alamat
      await tester.ensureVisible(postalField);
      await tester.enterText(postalField, '69162');
      await tester.ensureVisible(saveAddrBtn);
      await tester.tap(saveAddrBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('69162'), findsWidgets);
      await tester
          .tap(find.byKey(const ValueKey('confirm_delivery_selection_btn')));
      await tester.pumpAndSettle();

      // Ongkos kirim otomatis dihitung ulang dengan destination_postal_code 69162
      expect(recordedPayloads.last['destination_postal_code'], '69162');
      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Rp9.000',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp180.000',
      );
    });

    testWidgets(
        'W-04 Loading ongkir & Validasi tombol checkout saat loading/error/unreachable/ready',
        (tester) async {
      AddressController().addAddress(
        const AddressModel(
          id: 'addr-w-load',
          userId: 'usr-w76-1',
          label: 'Rumah',
          recipientName: 'Rina Pembeli',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Pahlawan No. 3',
          district: 'Bangkalan',
          isDefault: true,
        ),
      );

      var completer = Completer<http.Response>();
      final api = HttpApiClient(
        client: MockClient((_) => completer.future),
      );
      final shippingCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(CheckoutPage(shippingController: shippingCtrl)),
      );
      await tester.pump();
      await tester.pump();

      // Selama loading: indicator tampil, ongkir "Menghitung...", total "Belum tersedia", submit disabled
      expect(find.byKey(const ValueKey('shipping_loading_indicator')),
          findsOneWidget);
      expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('checkout_shipping_cost_text')))
            .data,
        'Menghitung...',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Belum tersedia',
      );
      expect(
        tester
            .widget<ElevatedButton>(
                find.byKey(const ValueKey('submit_order_button')))
            .onPressed,
        isNull,
      );

      // Selesaikan dengan error 503 -> error card + tombol disabled + retry
      completer.complete(
        http.Response(jsonEncode({'message': 'Gateway ongkir timeout'}), 503),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('shipping_error_card')), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
                find.byKey(const ValueKey('submit_order_button')))
            .onPressed,
        isNull,
      );

      // Ketuk Retry dan kembalikan tarif valid
      completer = Completer<http.Response>();
      await tester
          .ensureVisible(find.byKey(const ValueKey('shipping_retry_button')));
      await tester.tap(find.byKey(const ValueKey('shipping_retry_button')));
      await tester.pump();

      completer.complete(
        http.Response(
          jsonEncode({
            'data': {
              'is_reachable': true,
              'options': [
                {
                  'id': 'sicepat',
                  'delivery_type': 'courier',
                  'title': 'SiCepat REG',
                  'cost': 11000,
                },
              ],
            },
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('shipping_error_card')), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(
                find.byKey(const ValueKey('submit_order_button')))
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
            .data,
        'Rp182.000', // 171.000 + 11.000
      );
    });

    testWidgets(
        'W-05 Login Gate menahan Guest di CartPage dan memunculkan Checkout setelah Google Login',
        (tester) async {
      final auth = AuthController();
      auth.setRepository(
        AuthRepositoryImpl(
          apiClient: _FakeLoginApiClient(),
        ),
      );
      auth.reset();
      CartController().clearAll();
      CartController().addToCart(productBeras, quantity: 1);

      GoogleSignInHelper.testSignInOverride =
          () async => const GoogleSignInOutcome(
                status: GoogleSignInOutcomeStatus.success,
                idToken: 'valid-google-token-w76',
                email: 'rina.w76@example.com',
                displayName: 'Rina Pembeli',
              );

      await tester.pumpWidget(buildApp(const CartPage()));
      await tester.pumpAndSettle();

      await tester
          .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login_gate_title')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('login_gate_google_button')));
      await tester.pumpAndSettle();

      expect(auth.isAuthenticated, isTrue);
      expect(find.byType(CheckoutPage), findsOneWidget);
    });
  });
}

class _FakeLoginApiClient implements ApiClient {
  final Map<String, dynamic> _userJson = {
    'id': 'usr-w76-1',
    'email': 'rina.w76@example.com',
    'name': 'Rina Pembeli',
    'phone': '081234567890',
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
    if (endpoint.contains('users/me') || endpoint == ApiConstants.me) {
      return {'success': true, 'data': _userJson};
    }
    return {'success': true, 'data': []};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {
        'success': true,
        'data': {
          'access_token': 'jwt-w76-login',
          'refresh_token': 'refresh-w76-login',
          'user': _userJson,
        },
      };

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) =>
      throw UnimplementedError();
}
