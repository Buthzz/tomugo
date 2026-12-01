import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';

class _FakeShippingApiClient implements ApiClient {
  int storeCalls = 0;
  int rateCalls = 0;
  final List<Map<String, dynamic>> ratePayloads = [];
  Future<Map<String, dynamic>> Function(Map<String, dynamic> payload)?
      onPostShippingRates;

  Map<String, dynamic> storePayload = {
    'data': {
      'id': 'store-live-1',
      'name': 'TOMUGO (Toko Muttoyah Go)',
      'address': 'Jl. Wijaya Kusuma, Ds.Canditunggal',
      'phone': '081234567890',
      'operating_hours': '07:00 - 21:00 WIB',
      'description': 'Mitra Resmi TOMUGO',
    },
  };

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    if (endpoint == ApiConstants.store) {
      storeCalls++;
      return storePayload;
    }
    throw UnimplementedError('Unexpected GET: $endpoint');
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    if (endpoint == ApiConstants.shippingRates) {
      rateCalls++;
      final payload = (body as Map<String, dynamic>?) ?? <String, dynamic>{};
      ratePayloads.add(payload);
      if (onPostShippingRates != null) {
        return await onPostShippingRates!(payload);
      }
    }
    throw UnimplementedError('Unexpected POST: $endpoint');
  }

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

void main() {
  late FakeOrderRepository fakeOrderRepo;
  late MockAuthRepository mockAuthRepo;
  late _FakeShippingApiClient fakeApiClient;

  const testProduct = ProductModel(
    id: 'prod-smoke-beras',
    name: 'Beras Premium 5kg',
    unit: 'sak',
    sellingPrice: 70000,
    costPrice: 60000,
    stock: 20,
    category: 'Sembako',
  );

  setUp(() async {
    AuthLocalDataSource().disableAndResetForTesting();
    mockAuthRepo = MockAuthRepository();
    fakeOrderRepo = FakeOrderRepository();
    fakeApiClient = _FakeShippingApiClient();

    final auth = AuthController();
    auth.setRepository(mockAuthRepo);
    auth.reset();

    CartController(
      orderRepository: fakeOrderRepo,
      authController: auth,
    ).clearAll();
    AddressController(authController: auth).clearAll();

    await auth.loginWithEmailPassword(
      email: 'buyer@tomugo.com',
      password: 'password123',
    );
    CartController().addToCart(testProduct, quantity: 1);
  });

  tearDown(() {
    CartController().clearAll();
    AddressController().clearAll();
    AuthController().reset();
    AuthLocalDataSource().disableAndResetForTesting();
  });

  Widget buildCheckoutApp({ShippingCheckoutController? shippingController}) {
    return MaterialApp(
      home: CheckoutPage(shippingController: shippingController),
    );
  }

  testWidgets('1. Delivery + address switch updates shipping & breakdown total',
      (tester) async {
    AddressController().addAddress(
      const AddressModel(
        id: 'addr-1',
        userId: 'usr-buyer-001',
        label: 'Rumah',
        recipientName: 'Siti Aminah',
        phoneNumber: '081234567890',
        fullAddress: 'Jl. Melati No. 5',
        district: 'Desa Canditunggal',
        postalCode: '69162',
        isDefault: true,
      ),
    );
    AddressController().addAddress(
      const AddressModel(
        id: 'addr-2',
        userId: 'usr-buyer-001',
        label: 'Kantor',
        recipientName: 'Siti Aminah',
        phoneNumber: '081234567890',
        fullAddress: 'Jl. Raya Surabaya No. 88',
        district: 'Kecamatan Sukolilo',
        postalCode: '60111',
        isDefault: false,
      ),
    );

    fakeApiClient.onPostShippingRates = (payload) async {
      final dest = payload['destination_address']?.toString() ?? '';
      final isOuter = dest.contains('Surabaya');
      return {
        'data': {
          'is_reachable': true,
          'discount': 5000,
          'other_fee': 2000,
          'options': [
            {
              'id': isOuter ? 'jne_reg' : 'store_delivery',
              'delivery_type': isOuter ? 'courier' : 'store_delivery',
              'courier_name': isOuter ? 'JNE' : 'Kurir Toko',
              'courier_service_name': isOuter ? 'Reguler' : 'Dalam Desa',
              'courier_code': isOuter ? 'jne' : 'store',
              'rate_quote_id': isOuter ? 'quote-outer-2' : 'quote-local-1',
              'duration': isOuter ? '1-2 hari' : '2-3 jam',
              'cost': isOuter ? 12000 : 0,
              'is_reachable': true,
            },
          ],
        },
      };
    };

    final shippingController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: true,
      ),
    );

    await tester
        .pumpWidget(buildCheckoutApp(shippingController: shippingController));
    await tester.pumpAndSettle();

    // Default address is Kantor (added second, active) -> check cost & totals
    expect(find.textContaining('1-2 hari'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
          .data,
      'Rp79.000',
    ); // 70.000 + 12.000 - 5.000 + 2.000

    // Switch address to Rumah via DeliveryAddressSheet
    await tester.tap(find.byKey(const ValueKey('checkout_change_address_btn')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rumah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rumah'));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey('confirm_delivery_selection_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('2-3 jam'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('checkout_total_text')))
          .data,
      'Rp67.000',
    ); // 70.000 + 0 - 5.000 + 2.000

    await tester
        .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
    expect(fakeOrderRepo.allOrders.single.totalAmount, 67000);
    expect(fakeOrderRepo.allOrders.single.discount, 5000);
    expect(fakeOrderRepo.allOrders.single.otherFee, 2000);
  });

  testWidgets(
      '2. Pickup mode shows synced store info, Rp0 cost, and submits empty shippingAddress',
      (tester) async {
    final shippingController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: true,
      ),
    );

    await tester
        .pumpWidget(buildCheckoutApp(shippingController: shippingController));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('delivery_option_pickup')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('checkout_address_field')), findsNothing);
    expect(find.byKey(const ValueKey('checkout_pickup_store_card')),
        findsOneWidget);
    expect(find.textContaining('TOMUGO (Toko Muttoyah Go)'), findsWidgets);
    expect(find.textContaining('Jl. Wijaya Kusuma, Ds.Canditunggal'),
        findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('checkout_phone_field')),
      '081234567890',
    );
    await tester
        .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
    expect(fakeOrderRepo.allOrders.single.deliveryType, 'pickup');
    expect(fakeOrderRepo.allOrders.single.shippingAddress, '');
    expect(fakeOrderRepo.allOrders.single.shippingCost, 0);
  });

  testWidgets(
      '3. Empty address refuses free shipping & blocks checkout with validation error',
      (tester) async {
    final shippingController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: false,
      ),
    );

    await tester
        .pumpWidget(buildCheckoutApp(shippingController: shippingController));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('shipping_needs_address_card')),
        findsOneWidget);
    expect(
      tester
          .widget<Text>(
              find.byKey(const ValueKey('checkout_shipping_cost_text')))
          .data,
      'Isi alamat terlebih dahulu',
    );

    await tester
        .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();

    expect(find.text('Alamat pengantaran wajib diisi'), findsOneWidget);
    expect(fakeOrderRepo.allOrders, isEmpty);
  });

  testWidgets('4. API error NEVER becomes free Rp0 and enables Retry recovery',
      (tester) async {
    var shouldFail = true;
    fakeApiClient.onPostShippingRates = (_) async {
      if (shouldFail) {
        throw Exception('Koneksi layanan ongkir gagal (503)');
      }
      return {
        'data': {
          'is_reachable': true,
          'options': [
            {
              'id': 'jnt_reg',
              'delivery_type': 'courier',
              'courier_name': 'J&T',
              'courier_service_name': 'EZ',
              'duration': '2 hari',
              'cost': 15000,
              'is_reachable': true,
            },
          ],
        },
      };
    };

    AddressController().addAddress(
      const AddressModel(
        id: 'addr-err',
        userId: 'usr-buyer-001',
        label: 'Rumah',
        recipientName: 'Siti Aminah',
        phoneNumber: '081234567890',
        fullAddress: 'Jl. Ahmad Yani No. 1',
        district: 'Bangkalan',
        isDefault: true,
      ),
    );

    final shippingController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: true,
      ),
    );

    await tester
        .pumpWidget(buildCheckoutApp(shippingController: shippingController));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('shipping_error_card')), findsOneWidget);
    expect(
      tester
          .widget<Text>(
              find.byKey(const ValueKey('checkout_shipping_cost_text')))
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

    shouldFail = false;
    await tester
        .ensureVisible(find.byKey(const ValueKey('shipping_retry_button')));
    await tester.tap(find.byKey(const ValueKey('shipping_retry_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('shipping_error_card')), findsNothing);
    expect(
      tester
          .widget<Text>(
              find.byKey(const ValueKey('checkout_shipping_cost_text')))
          .data,
      'Rp15.000',
    );
    expect(
      tester
          .widget<ElevatedButton>(
              find.byKey(const ValueKey('submit_order_button')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('5. Unreachable area disables submit and offers Pickup fallback',
      (tester) async {
    fakeApiClient.onPostShippingRates = (_) async => {
          'data': {
            'is_reachable': false,
            'message': 'Kecamatan Kepulauan tidak terjangkau pengiriman.',
          },
        };

    AddressController().addAddress(
      const AddressModel(
        id: 'addr-unreach',
        userId: 'usr-buyer-001',
        label: 'Pulau',
        recipientName: 'Siti Aminah',
        phoneNumber: '081234567890',
        fullAddress: 'Pulau Terluar No. 9',
        district: 'Kepulauan',
        isDefault: true,
      ),
    );

    final shippingController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: true,
      ),
    );

    await tester
        .pumpWidget(buildCheckoutApp(shippingController: shippingController));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('shipping_unreachable_card')),
        findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
              find.byKey(const ValueKey('submit_order_button')))
          .onPressed,
      isNull,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('switch_to_pickup_from_unreachable_btn')),
    );
    await tester.tap(
      find.byKey(const ValueKey('switch_to_pickup_from_unreachable_btn')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('checkout_pickup_store_card')),
        findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
              find.byKey(const ValueKey('submit_order_button')))
          .onPressed,
      isNotNull,
    );
  });

  test('6. Stale response guard ignores slower outdated address quote',
      () async {
    final firstCompleter = Completer<Map<String, dynamic>>();
    final secondCompleter = Completer<Map<String, dynamic>>();

    var callNum = 0;
    fakeApiClient.onPostShippingRates = (_) {
      callNum++;
      return callNum == 1 ? firstCompleter.future : secondCompleter.future;
    };

    final controller = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: true,
      ),
    );

    final firstFuture = controller.refreshShipping(
      items: const [],
      destinationAddressText: 'Alamat Pertama Jauh',
    );
    final secondFuture = controller.refreshShipping(
      items: const [],
      destinationAddressText: 'Alamat Kedua Dekat',
    );

    secondCompleter.complete({
      'data': {
        'is_reachable': true,
        'options': [
          {
            'id': 'fast_opt',
            'delivery_type': 'courier',
            'title': 'Kurir Dekat',
            'cost': 8000,
          },
        ],
      },
    });
    await secondFuture;

    firstCompleter.complete({
      'data': {
        'is_reachable': true,
        'options': [
          {
            'id': 'slow_opt',
            'delivery_type': 'courier',
            'title': 'Kurir Jauh Stale',
            'cost': 25000,
          },
        ],
      },
    });
    await firstFuture;

    expect(controller.selectedOption?.id, 'fast_opt');
    expect(controller.shippingCost, 8000);
    controller.dispose();
  });

  testWidgets('7. Guest opening CheckoutPage directly is gated before submit',
      (tester) async {
    AuthController().reset();
    final offlineController = ShippingCheckoutController(
      repository: ShippingRepositoryImpl(
        apiClient: fakeApiClient,
        storeRepository: StoreRepositoryImpl(apiClient: fakeApiClient),
        useRemoteShippingApi: false,
      ),
    );
    addTearDown(offlineController.dispose);

    await tester.pumpWidget(
      buildCheckoutApp(shippingController: offlineController),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('checkout_guest_gate_banner')),
        findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('checkout_name_field')),
      'Tamu',
    );
    await tester.enterText(
      find.byKey(const ValueKey('checkout_phone_field')),
      '081234567890',
    );
    await tester.enterText(
      find.byKey(const ValueKey('checkout_address_field')),
      'Jl. Melati No. 1',
    );
    await tester.pumpAndSettle();

    await tester
        .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('login_gate_title')), findsOneWidget);
    expect(fakeOrderRepo.allOrders, isEmpty);
  });
}
