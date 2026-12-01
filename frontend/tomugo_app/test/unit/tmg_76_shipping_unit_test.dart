import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/shipping_option_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';

void main() {
  // Fixture independen:
  // Item 1: 2 x Rp68.500 = Rp137.000
  // Item 2: 1 x Rp34.000 = Rp34.000
  // Subtotal independen = 137.000 + 34.000 = Rp171.000
  const productBeras = ProductModel(
    id: '00000000-0000-0000-0000-000000000076',
    name: 'Beras Setra Ramos 5kg',
    unit: 'sak',
    sellingPrice: 68500,
    costPrice: 61000,
    stock: 25,
    category: 'Sembako',
  );
  const productMinyak = ProductModel(
    id: '00000000-0000-0000-0000-000000000077',
    name: 'Minyak Goreng 2L',
    unit: 'pouch',
    sellingPrice: 34000,
    costPrice: 30000,
    stock: 15,
    category: 'Sembako',
  );
  const fixtureItems = [
    CartItemModel(product: productBeras, quantity: 2),
    CartItemModel(product: productMinyak, quantity: 1),
  ];
  const expectedSubtotal = 2 * 68500 + 1 * 34000; // 171000

  const validAddressA = AddressModel(
    id: 'addr-unit-a',
    userId: 'usr-unit-1',
    label: 'Rumah',
    recipientName: 'Siti Aisyah',
    phoneNumber: '081234567890',
    fullAddress: 'Jl. Raya Canditunggal No. 12',
    district: 'Desa Canditunggal, Kalitengah',
    postalCode: '69162',
    benchmark: 'Depan balai desa',
    isDefault: true,
  );

  const validAddressB = AddressModel(
    id: 'addr-unit-b',
    userId: 'usr-unit-1',
    label: 'Kantor',
    recipientName: 'Siti Aisyah',
    phoneNumber: '081234567890',
    fullAddress: 'Jl. Dharmawangsa No. 40',
    district: 'Gubeng, Surabaya',
    postalCode: '60286',
  );

  const buyerUser = AuthUser(
    id: 'usr-unit-1',
    email: 'siti@example.com',
    name: 'Siti Aisyah',
    phoneNumber: '081234567890',
    role: UserRole.buyer,
    isProfileComplete: true,
    token: 'jwt-unit-token',
  );

  setUp(() {
    AuthLocalDataSource().disableAndResetForTesting();
    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    AddressController(authController: auth).clearAll();
    CartController(authController: auth).clearAll();
  });

  tearDown(() {
    AuthController().reset();
    AddressController().clearAll();
    CartController().clearAll();
    AuthLocalDataSource().disableAndResetForTesting();
  });

  group('TMG-76 Unit: Parsing Metode & Ongkos Kirim', () {
    test('U-01 Parsing metode pengiriman lengkap, komposisi judul & fallback',
        () {
      final optionFromNames = ShippingOptionModel.fromJson({
        'delivery_type': 'courier',
        'courier_name': 'JNE',
        'courier_service_name': 'REG',
        'courier_code': 'jne',
        'courier_service_code': 'REG',
        'rate_quote_id': 'q-jne-101',
        'duration': '1-2 hari',
        'description': 'Layanan Reguler Antar Kota',
        'cost': 14500,
        'is_reachable': true,
      });

      expect(optionFromNames.id, 'REG');
      expect(optionFromNames.deliveryType, 'courier');
      expect(optionFromNames.title, 'JNE REG');
      expect(optionFromNames.courierCode, 'jne');
      expect(optionFromNames.serviceCode, 'REG');
      expect(optionFromNames.rateQuoteId, 'q-jne-101');
      expect(optionFromNames.estimatedDuration, '1-2 hari');
      expect(optionFromNames.coverageNote, 'Layanan Reguler Antar Kota');
      expect(optionFromNames.cost, 14500);
      expect(optionFromNames.formattedShortCost, 'Rp14.500');
      expect(optionFromNames.formattedCost, 'Rp14.500');
      expect(optionFromNames.fromRemoteApi, isTrue);

      final optionPriceFallback = ShippingOptionModel.fromJson({
        'company': 'sicepat',
        'service_code': 'BEST',
        'price': 0.0,
      });
      expect(optionPriceFallback.deliveryType, 'courier');
      expect(optionPriceFallback.title, 'Ekspedisi Reguler');
      expect(optionPriceFallback.courierCode, 'sicepat');
      expect(optionPriceFallback.cost, 0);
      expect(optionPriceFallback.formattedShortCost, 'Gratis');
      expect(optionPriceFallback.formattedCost, 'Gratis (Rp0)');
    });

    test(
        'U-02 Parsing hasil kalkulasi server (shipping_cost, discount, other_fee) & OrderModel',
        () {
      final parsed = ShippingCalculationResult.fromJson({
        'data': {
          'is_reachable': true,
          'shipping_cost': 14500,
          'discount': 5000,
          'other_fee': 1500,
          'options': [
            {
              'id': 'jne_reg',
              'delivery_type': 'courier',
              'title': 'JNE Reguler',
              'cost': 14000,
              'duration': '1-2 hari',
              'is_reachable': true,
            },
            {
              'id': 'jne_yes',
              'delivery_type': 'courier',
              'title': 'JNE YES',
              'cost': 25000,
              'duration': '1 hari',
              'is_reachable': true,
            },
          ],
        },
      }, preferredOptionId: 'jne_reg');

      expect(parsed.status, ShippingCalculationStatus.ready);
      expect(parsed.options.length, 2);
      expect(parsed.selectedOption?.id, 'jne_reg');
      expect(parsed.shippingCost, 14500);
      expect(parsed.discount, 5000);
      expect(parsed.otherFee, 1500);

      final order = OrderModel.fromJson({
        'id': 'ord-99',
        'order_number': 'TMG-99',
        'buyer_id': 'usr-unit-1',
        'buyer_name': 'Siti Aisyah',
        'buyer_phone': '081234567890',
        'delivery_type': 'courier',
        'shipping_address': validAddressB.formattedSummary,
        'subtotal': expectedSubtotal,
        'shipping_cost': 14500,
        'discount': 5000,
        'admin_fee': 1500,
        'total_amount': expectedSubtotal + 14500 - 5000 + 1500,
        'courier_name': 'JNE',
        'courier_service': 'REG',
        'estimated_duration': '1-2 hari',
      }, fixtureItems);

      expect(order.subtotal, 171000);
      expect(order.shippingCost, 14500);
      expect(order.discount, 5000);
      expect(order.otherFee, 1500);
      expect(order.totalAmount, 182000);
      expect(order.courierName, 'JNE');
      expect(order.courierService, 'REG');
      expect(order.estimatedDelivery, '1-2 hari');
    });

    test(
        'U-03 Aturan default backend order_service.go (store_delivery Rp0, courier Rp10.000, pickup Rp0)',
        () async {
      final api = HttpApiClient(
        client: MockClient((request) async {
          expect(request.url.path, ApiConstants.store);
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
        }),
      );
      final repo = ShippingRepositoryImpl(
        apiClient: api,
        storeRepository: StoreRepositoryImpl(apiClient: api),
        useRemoteShippingApi: false,
      );

      final storeDeliv = await repo.calculateDeliveryOptions(
        preferredDeliveryType: 'store_delivery',
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(storeDeliv.shippingCost, 0);
      expect(storeDeliv.selectedOption?.deliveryType, 'store_delivery');
      expect(storeDeliv.usesFallbackBackendOrderRule, isTrue);

      final courier = await repo.calculateDeliveryOptions(
        preferredDeliveryType: 'courier',
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
      );
      expect(courier.shippingCost, 10000);
      expect(courier.selectedOption?.deliveryType, 'courier');

      final pickup = await repo.getPickupOption();
      expect(pickup.shippingCost, 0);
      expect(pickup.selectedOption?.deliveryType, 'pickup');
      expect(pickup.storeInfo?.name, 'TOMUGO (Toko Muttoyah Go)');
    });
  });

  group('TMG-76 Unit: Subtotal, Total, Delivery/Pickup State & Alamat', () {
    test('U-04 Perhitungan subtotal & total independen dan clamp minimum 0',
        () async {
      final api = HttpApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'shipping_cost': 14500,
                  'discount': 5000,
                  'other_fee': 1500,
                  'options': [
                    {
                      'id': 'jne_reg',
                      'delivery_type': 'courier',
                      'title': 'JNE REG',
                      'cost': 14500,
                    },
                  ],
                },
              }),
              200,
            )),
      );
      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      // Sebelum kalkulasi -> total harus null (tidak boleh menganggap ongkir Rp0)
      expect(ctrl.calculateTotal(expectedSubtotal), isNull);
      expect(ctrl.canProceedCheckout, isFalse);

      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );

      // Expected independen: 171.000 - 5.000 + 1.500 + 14.500 = 182.000
      expect(ctrl.calculateTotal(expectedSubtotal), 182000);
      // Diskon melebihi subtotal + ongkir -> clamp 0
      expect(ctrl.calculateTotal(1000), 12000);
      // Mock hasil dengan diskon super besar:
      final hugeDiscountResult = ShippingCalculationResult.fromJson({
        'data': {
          'is_reachable': true,
          'discount': 999999,
          'options': [
            {'id': 'opt', 'delivery_type': 'store_delivery', 'cost': 0}
          ],
        },
      });
      expect(hugeDiscountResult.discount, 999999);

      final discountApi = HttpApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'discount': 500000,
                  'options': [
                    {'id': 'opt', 'delivery_type': 'store_delivery', 'cost': 0}
                  ],
                },
              }),
              200,
            )),
      );
      final clampCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: discountApi,
          storeRepository: StoreRepositoryImpl(apiClient: discountApi),
          useRemoteShippingApi: true,
        ),
      );
      await clampCtrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(clampCtrl.calculateTotal(expectedSubtotal), 0);
      ctrl.dispose();
      clampCtrl.dispose();
    });

    test(
        'U-05 CartController.checkout & OrderRepositoryImpl mengirim payload valid & Pickup kosongkan shippingAddress',
        () async {
      final capturedPayloads = <Map<String, dynamic>>[];
      final api = HttpApiClient(
        client: MockClient((req) async {
          final decoded = jsonDecode(req.body) as Map<String, dynamic>;
          capturedPayloads.add(decoded);
          final dtype = decoded['delivery_type'] as String;
          final shipCost = dtype == 'courier' ? 14500 : 0;
          const discount = 5000;
          const otherFee = 1500;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 'ord-${capturedPayloads.length}',
                'order_number': 'TMG-${capturedPayloads.length}',
                'buyer_id': buyerUser.id,
                'buyer_name': buyerUser.name,
                'buyer_phone': buyerUser.phoneNumber,
                'delivery_type': dtype,
                'shipping_address': decoded['shipping_address'],
                'subtotal': expectedSubtotal,
                'shipping_cost': shipCost,
                'discount': discount,
                'other_fee': otherFee,
                'total_amount':
                    expectedSubtotal - discount + otherFee + shipCost,
              },
            }),
            201,
          );
        }),
      );

      final auth = AuthController();
      auth.setCurrentUser(buyerUser);
      final cart = CartController(
        orderRepository: OrderRepositoryImpl(apiClient: api),
        authController: auth,
      );
      cart.clearAll();
      cart.addToCart(productBeras, quantity: 2);
      cart.addToCart(productMinyak, quantity: 1);

      expect(cart.totalAmount, expectedSubtotal);

      // Delivery
      final orderDelivery = await cart.checkout(
        deliveryType: 'courier',
        shippingAddress: validAddressB.formattedSummary,
        shippingCost: 14500,
        discount: 5000,
        otherFee: 1500,
        courierCode: 'jne',
        rateQuoteId: 'q-jne-101',
      );
      expect(capturedPayloads[0]['delivery_type'], 'courier');
      expect(capturedPayloads[0]['shipping_address'],
          validAddressB.formattedSummary);
      expect(capturedPayloads[0]['courier_code'], 'jne');
      expect(capturedPayloads[0]['rate_quote_id'], 'q-jne-101');
      expect(orderDelivery.totalAmount, 182000);

      // Pickup -> harus kirim shipping_address == '' walaupun caller memberi string
      cart.addToCart(productBeras, quantity: 2);
      cart.addToCart(productMinyak, quantity: 1);
      final orderPickup = await cart.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'tidak boleh terkirim',
        shippingCost: 0,
      );
      expect(capturedPayloads[1]['delivery_type'], 'pickup');
      expect(capturedPayloads[1]['shipping_address'], '');
      expect(orderPickup.shippingCost, 0);
    });

    test(
        'U-06 Alamat valid & tidak valid (AddressModel, AddressController, CartController)',
        () async {
      // Valid dengan & tanpa kode pos
      final jsonA = validAddressA.toJson();
      expect(jsonA['postal_code'], '69162');
      expect(validAddressA.formattedSummary, contains('69162'));
      expect(AddressModel.fromJson(jsonA).postalCode, '69162');

      const noPostalAddr = AddressModel(
        id: 'addr-nopost',
        userId: 'usr-unit-1',
        label: 'Rumah',
        recipientName: 'Siti',
        phoneNumber: '081234567890',
        fullAddress: 'Jl. Melati No. 1',
        district: 'Canditunggal',
      );
      expect(noPostalAddr.toJson().containsKey('postal_code'), isFalse);

      // AddressController & Pickup state
      final auth = AuthController();
      auth.setCurrentUser(buyerUser);
      final addrCtrl = AddressController(authController: auth);
      expect(addrCtrl.deliveryMethod, DeliveryMethod.delivery);
      addrCtrl.setDeliveryMethod(DeliveryMethod.pickup);
      expect(addrCtrl.isPickup, isTrue);
      expect(addrCtrl.isDelivery, isFalse);

      // ShippingCheckoutController menolak alamat kosong (needsAddress)
      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(useRemoteShippingApi: true),
      );
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: null,
        destinationAddressText: '   ',
      );
      expect(ctrl.status, ShippingCalculationStatus.needsAddress);
      expect(ctrl.shippingCost, isNull);
      expect(ctrl.canProceedCheckout, isFalse);
      expect(ctrl.formattedShippingCostSummary, 'Isi alamat terlebih dahulu');
      ctrl.dispose();

      // CartController menolak delivery dengan alamat kosong / nomor HP tidak valid
      final cart = CartController(authController: auth);
      cart.clearAll();
      cart.addToCart(productMinyak, quantity: 1);
      await expectLater(
        () => cart.checkout(
          deliveryType: 'store_delivery',
          shippingAddress: '   ',
          shippingCost: 0,
        ),
        throwsException,
      );
      await expectLater(
        () => cart.checkout(
          deliveryType: 'store_delivery',
          shippingAddress: 'Jl. Melati No. 1',
          shippingCost: 0,
          buyerPhone: '123',
        ),
        throwsException,
      );
    });
  });

  group('TMG-76 Unit: Error, Invalid Cost, Response Kosong & Timeout', () {
    test(
        'U-07 Ongkir invalid (negatif, NaN, Infinity, hilang, shipping_cost negatif) ditolak',
        () async {
      final invalidPayloads = <Map<String, dynamic>>[
        {
          'data': {
            'is_reachable': true,
            'options': [
              {'id': 'bad', 'cost': -500}
            ],
          }
        },
        {
          'data': {
            'is_reachable': true,
            'options': [
              {'id': 'bad', 'cost': double.nan}
            ],
          }
        },
        {
          'data': {
            'is_reachable': true,
            'options': [
              {'id': 'bad', 'cost': double.infinity}
            ],
          }
        },
        {
          'data': {
            'is_reachable': true,
            'options': [
              {'id': 'bad', 'title': 'Tanpa harga'}
            ],
          }
        },
        {
          'data': {
            'is_reachable': true,
            'shipping_cost': -100,
            'options': [
              {'id': 'ok', 'cost': 5000}
            ],
          }
        },
        {
          'data': {
            'is_reachable': true,
            'shipping_cost': double.nan,
            'options': [
              {'id': 'ok', 'cost': 5000}
            ],
          }
        },
      ];

      for (final raw in invalidPayloads) {
        expect(
          () => ShippingCalculationResult.fromJson(raw),
          throwsFormatException,
        );
      }

      // Via controller -> menjadi error, shippingCost tetap null (bukan Rp0)
      final badApi = HttpApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'shipping_cost': -100,
                  'options': [
                    {'id': 'ok', 'cost': 5000}
                  ],
                },
              }),
              200,
            )),
      );
      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: badApi,
          storeRepository: StoreRepositoryImpl(apiClient: badApi),
          useRemoteShippingApi: true,
        ),
      );
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(ctrl.status, ShippingCalculationStatus.error);
      expect(ctrl.shippingCost, isNull);
      expect(ctrl.canProceedCheckout, isFalse);
      ctrl.dispose();
    });

    test(
        'U-08 Response kosong, success=false, & opsi kosong menghasilkan error/unreachable aman',
        () async {
      // Response kosong {}
      final emptyApi = HttpApiClient(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: emptyApi,
          storeRepository: StoreRepositoryImpl(apiClient: emptyApi),
          useRemoteShippingApi: true,
        ),
      );
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(ctrl.status, ShippingCalculationStatus.error);
      expect(ctrl.shippingCost, isNull);
      ctrl.dispose();

      // Response options: [] -> unreachable
      final noOptApi = HttpApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'data': {'is_reachable': true, 'options': []},
              }),
              200,
            )),
      );
      final noOptCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: noOptApi,
          storeRepository: StoreRepositoryImpl(apiClient: noOptApi),
          useRemoteShippingApi: true,
        ),
      );
      await noOptCtrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(noOptCtrl.status, ShippingCalculationStatus.unreachable);
      expect(noOptCtrl.shippingCost, isNull);
      expect(noOptCtrl.isReachable, isFalse);
      noOptCtrl.dispose();

      // Response HTTP 200 dengan success: false
      expect(
        () => ShippingCalculationResult.fromJson({
          'success': false,
          'message': 'Kode pos tujuan tidak ditemukan',
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Kode pos tujuan tidak ditemukan',
          ),
        ),
      );
    });

    test(
        'U-09 Timeout HTTP & API error 404/503 tidak pernah menghasilkan ongkir gratis Rp0',
        () async {
      // Timeout di HttpApiClient
      final slowClient = HttpApiClient(
        client: MockClient((_) async {
          await Future.delayed(const Duration(milliseconds: 120));
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        () => slowClient.post(
          ApiConstants.shippingRates,
          body: const {},
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(isA<NetworkException>()),
      );

      // TimeoutException masuk ke ShippingRepositoryImpl -> ShippingCheckoutController
      final timeoutRepoClient = HttpApiClient(
        client: MockClient((_) => Future<http.Response>.error(
              TimeoutException('Simulated timeout'),
            )),
      );
      final timeoutCtrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: timeoutRepoClient,
          storeRepository: StoreRepositoryImpl(apiClient: timeoutRepoClient),
          useRemoteShippingApi: true,
        ),
      );
      await timeoutCtrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(timeoutCtrl.status, ShippingCalculationStatus.error);
      expect(timeoutCtrl.shippingCost, isNull);
      expect(timeoutCtrl.formattedShippingCostSummary, 'Belum tersedia');
      timeoutCtrl.dispose();

      // API error 404 & 503 via MockClient
      for (final statusCode in [404, 503]) {
        final errClient = HttpApiClient(
          client: MockClient((_) async => http.Response(
                jsonEncode({'message': 'Layanan tarif gagal ($statusCode)'}),
                statusCode,
              )),
        );
        final errCtrl = ShippingCheckoutController(
          repository: ShippingRepositoryImpl(
            apiClient: errClient,
            storeRepository: StoreRepositoryImpl(apiClient: errClient),
            useRemoteShippingApi: true,
          ),
        );
        await errCtrl.refreshShipping(
          items: fixtureItems,
          address: validAddressB,
          destinationAddressText: validAddressB.formattedSummary,
        );
        expect(errCtrl.status, ShippingCalculationStatus.error);
        expect(errCtrl.shippingCost, isNull);
        expect(errCtrl.canProceedCheckout, isFalse);
        errCtrl.dispose();
      }
    });
  });

  group('TMG-76 Unit: Pergantian Alamat, Metode & Race Condition', () {
    test(
        'U-10 Pergantian alamat & pergantian metode pengiriman memperbarui ongkir & payload',
        () async {
      final recordedRequests = <Map<String, dynamic>>[];
      final api = HttpApiClient(
        client: MockClient((req) async {
          if (req.url.path == ApiConstants.store) {
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 'default',
                  'name': 'TOMUGO (Toko Muttoyah Go)',
                  'address': 'Jl. Wijaya Kusuma',
                  'phone': '081234567890',
                  'operating_hours': '07:00 - 21:00 WIB',
                },
              }),
              200,
            );
          }
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          recordedRequests.add(body);
          final postal = body['destination_postal_code']?.toString() ?? '';
          if (postal == '60286') {
            return http.Response(
              jsonEncode({
                'data': {
                  'is_reachable': true,
                  'options': [
                    {
                      'id': 'jne_reg',
                      'delivery_type': 'courier',
                      'title': 'JNE REG',
                      'cost': 14500,
                      'is_reachable': true,
                    },
                    {
                      'id': 'jne_yes',
                      'delivery_type': 'courier',
                      'title': 'JNE YES',
                      'cost': 26000,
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
              'data': {
                'is_reachable': true,
                'options': [
                  {
                    'id': 'store_delivery',
                    'delivery_type': 'store_delivery',
                    'title': 'Kurir Toko',
                    'cost': 0,
                    'is_reachable': true,
                  },
                ],
              },
            }),
            200,
          );
        }),
      );

      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      // Alamat A (69162) -> Rp0
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      expect(ctrl.shippingCost, 0);
      expect(ctrl.calculateTotal(expectedSubtotal), 171000);
      expect(recordedRequests.last['destination_postal_code'], '69162');

      // Ganti ke Alamat B (60286) -> JNE REG Rp14.500
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
      );
      expect(ctrl.shippingCost, 14500);
      expect(ctrl.calculateTotal(expectedSubtotal), 185500);
      expect(recordedRequests.last['destination_postal_code'], '60286');

      // Ganti metode ke JNE YES -> Rp26.000
      ctrl.selectDeliveryOption(ctrl.availableOptions[1]);
      expect(ctrl.shippingCost, 26000);
      expect(ctrl.calculateTotal(expectedSubtotal), 197000);

      // Ganti metode ke Pickup -> Rp0
      await ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
        preferredDeliveryType: 'pickup',
      );
      expect(ctrl.selectedDeliveryType, 'pickup');
      expect(ctrl.shippingCost, 0);
      expect(ctrl.calculateTotal(expectedSubtotal), 171000);
      ctrl.dispose();
    });

    test(
        'U-11 Race condition request: response lambat (termasuk error usang) diabaikan',
        () async {
      final slowAddressCompleter = Completer<http.Response>();
      final fastAddressCompleter = Completer<http.Response>();
      var callCount = 0;

      final api = HttpApiClient(
        client: MockClient((req) async {
          if (req.url.path == ApiConstants.store) {
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 'default',
                  'name': 'TOMUGO (Toko Muttoyah Go)',
                  'address': 'Jl. Wijaya Kusuma',
                  'phone': '081234567890',
                  'operating_hours': '07:00 - 21:00 WIB',
                },
              }),
              200,
            );
          }
          callCount++;
          return callCount == 1
              ? slowAddressCompleter.future
              : fastAddressCompleter.future;
        }),
      );

      final ctrl = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api,
          storeRepository: StoreRepositoryImpl(apiClient: api),
          useRemoteShippingApi: true,
        ),
      );

      final f1 = ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressA,
        destinationAddressText: validAddressA.formattedSummary,
      );
      final f2 = ctrl.refreshShipping(
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
      );

      fastAddressCompleter.complete(
        http.Response(
          jsonEncode({
            'data': {
              'is_reachable': true,
              'options': [
                {
                  'id': 'new_fast',
                  'delivery_type': 'courier',
                  'title': 'Tarif Baru',
                  'cost': 11000,
                },
              ],
            },
          }),
          200,
        ),
      );
      await f2;

      // Request lama selesai terakhir dengan status error 500 -> harus diabaikan!
      slowAddressCompleter.complete(http.Response('Server fail', 500));
      await f1;

      expect(ctrl.status, ShippingCalculationStatus.ready);
      expect(ctrl.selectedOption?.id, 'new_fast');
      expect(ctrl.shippingCost, 11000);
      expect(ctrl.errorMessage, isNull);

      // Delivery lambat lalu switch cepat ke Pickup -> Pickup menang
      final slowDeliv = Completer<http.Response>();
      callCount = 0;
      final api2 = HttpApiClient(
        client: MockClient((req) {
          if (req.url.path == ApiConstants.store) {
            return Future.value(
              http.Response(
                jsonEncode({
                  'data': {
                    'id': 'default',
                    'name': 'TOMUGO (Toko Muttoyah Go)',
                    'address': 'Jl. Wijaya Kusuma',
                    'phone': '081234567890',
                    'operating_hours': '07:00 - 21:00 WIB',
                  },
                }),
                200,
              ),
            );
          }
          return slowDeliv.future;
        }),
      );
      final ctrl2 = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: api2,
          storeRepository: StoreRepositoryImpl(apiClient: api2),
          useRemoteShippingApi: true,
        ),
      );
      final slowDeliveryFuture = ctrl2.refreshShipping(
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
        preferredDeliveryType: 'courier',
      );
      final fastPickupFuture = ctrl2.refreshShipping(
        items: fixtureItems,
        address: validAddressB,
        destinationAddressText: validAddressB.formattedSummary,
        preferredDeliveryType: 'pickup',
      );
      await fastPickupFuture;

      slowDeliv.complete(
        http.Response(
          jsonEncode({
            'data': {
              'is_reachable': true,
              'options': [
                {
                  'id': 'stale_courier',
                  'delivery_type': 'courier',
                  'title': 'Stale',
                  'cost': 35000,
                },
              ],
            },
          }),
          200,
        ),
      );
      await slowDeliveryFuture;

      expect(ctrl2.selectedDeliveryType, 'pickup');
      expect(ctrl2.shippingCost, 0);
      ctrl.dispose();
      ctrl2.dispose();
    });
  });
}
