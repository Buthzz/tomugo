import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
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
import 'package:tomugo_app/presentation/controllers/store_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/payment_instruction_page.dart';

class _CapturedApiRequest {
  final String method;
  final String path;
  final Map<String, String> headers;
  final Map<String, dynamic>? body;

  const _CapturedApiRequest({
    required this.method,
    required this.path,
    required this.headers,
    this.body,
  });
}

void main() {
  const goldaUuid = '00000000-0000-0000-0000-000000000068';
  const indomieUuid = '00000000-0000-0000-0000-000000000007';

  const buyerUser = AuthUser(
    id: 'usr-tmg88-buyer',
    name: 'Zakaria Pembeli',
    email: 'buyer.tmg88@tomugo.com',
    phoneNumber: '081234567890',
    role: UserRole.buyer,
    isProfileComplete: true,
    token: 'jwt-tmg88-buyer-token',
  );

  const ownerUser = AuthUser(
    id: 'usr-tmg88-owner',
    name: 'Muttayah Pemilik',
    email: 'owner.tmg88@tomugo.com',
    phoneNumber: '081234567890',
    role: UserRole.owner,
    isProfileComplete: true,
    token: 'jwt-tmg88-owner-token',
  );

  late List<_CapturedApiRequest> capturedRequests;
  late List<Map<String, dynamic>> serverCatalog;
  late String orderServerBehavior;
  late Completer<void>? orderDelayCompleter;
  late HttpApiClient apiClient;
  late AuthController authController;
  late ProductController productController;
  late CartController cartController;
  late AddressController addressController;

  List<Map<String, dynamic>> defaultServerCatalog() => [
        {
          'id': goldaUuid,
          'name': 'Golda Coffee Cappuccino Botol',
          'category': 'Minuman & Susu',
          'unit': '200 ml',
          'sell_price': 4000,
          'buy_price': 3200,
          'stock': 20,
          'is_active': true,
        },
        {
          'id': indomieUuid,
          'name': 'Indomie Ayam Bawang',
          'category': 'Makanan & Camilan',
          'unit': '69 gram',
          'sell_price': 3100,
          'buy_price': 2600,
          'stock': 25,
          'is_active': true,
        },
      ];

  void initStack() {
    capturedRequests = [];
    serverCatalog = defaultServerCatalog();
    orderServerBehavior = 'ok';
    orderDelayCompleter = null;

    apiClient = HttpApiClient(
      client: MockClient((request) async {
        Map<String, dynamic>? parsedBody;
        if (request.body.trim().isNotEmpty) {
          final decoded = jsonDecode(request.body);
          if (decoded is Map<String, dynamic>) {
            parsedBody = decoded;
          }
        }
        capturedRequests.add(
          _CapturedApiRequest(
            method: request.method,
            path: request.url.path,
            headers: Map<String, String>.from(request.headers),
            body: parsedBody,
          ),
        );

        final path = request.url.path;
        final method = request.method;
        final authHeader = request.headers['Authorization'] ?? '';

        if (path == ApiConstants.me && method == 'GET') {
          if (authHeader.contains('jwt-tmg88-buyer-token')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': buyerUser.id,
                  'name': buyerUser.name,
                  'email': buyerUser.email,
                  'phone': buyerUser.phoneNumber,
                  'role': 'pembeli',
                  'is_active': true,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }

        if (path == ApiConstants.products && method == 'GET') {
          if (!authHeader.contains('owner')) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Forbidden'}),
              403,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'items': serverCatalog},
            }),
            200,
          );
        }

        if (path == ApiConstants.catalog && method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'items': serverCatalog},
            }),
            200,
          );
        }

        if (path == ApiConstants.store && method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'default',
                'name': 'Toko Muttoyah',
                'address': 'Jl. Raya Kamal No. 15, Bangkalan',
                'phone': '081234567890',
                'operating_hours': '07.00 - 21.00 WIB',
              },
            }),
            200,
          );
        }

        if (path == ApiConstants.orders && method == 'POST') {
          if (orderDelayCompleter != null) {
            await orderDelayCompleter!.future;
          }
          if (orderServerBehavior == 'missing_golda_404') {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'produk dengan ID $goldaUuid tidak ditemukan',
                'error': {
                  'code': 'PRODUCT_NOT_FOUND',
                  'message': 'produk dengan ID $goldaUuid tidak ditemukan',
                },
              }),
              404,
            );
          }
          if (orderServerBehavior == 'server_500') {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'pq: column "image_path" does not exist',
              }),
              500,
            );
          }
          if (orderServerBehavior == 'network_error') {
            throw const SocketException('Network unreachable');
          }

          final items = (parsedBody?['items'] as List<dynamic>? ?? const []);
          var serverSubtotal = 0;
          for (final raw in items) {
            final map = raw as Map<String, dynamic>;
            final pid = map['product_id'] as String;
            final qty = (map['quantity'] as num).toInt();
            final matched = serverCatalog.firstWhere((p) => p['id'] == pid);
            serverSubtotal += ((matched['sell_price'] as num).toInt() * qty);
          }

          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': '11111111-1111-1111-1111-111111118801',
                'order_number': 'ORD-TMG88-001',
                'buyer_id': buyerUser.id,
                'buyer_name': buyerUser.name,
                'buyer_phone': buyerUser.phoneNumber,
                'delivery_type': parsedBody?['delivery_type'] ?? 'pickup',
                'shipping_address': parsedBody?['shipping_address'] ?? '',
                'subtotal': serverSubtotal,
                'shipping_cost': 0,
                'total_amount': serverSubtotal,
                'status': 'pending_payment',
              },
            }),
            201,
          );
        }

        return http.Response(
          jsonEncode({'success': false, 'message': 'Not Found: $path'}),
          404,
        );
      }),
    );

    authController = AuthController(
      repository: AuthRepositoryImpl(apiClient: apiClient),
    );
    authController.reset();
    authController.setCurrentUser(buyerUser);

    productController = ProductController(
      repository: ProductRepositoryImpl(apiClient: apiClient),
    );
    productController.resetDefaultProducts();

    addressController = AddressController(authController: authController);
    addressController.clearAll();

    cartController = CartController(
      orderRepository: OrderRepositoryImpl(apiClient: apiClient),
      productController: productController,
      authController: authController,
    );
    cartController.clearAll();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    initStack();
  });

  tearDown(() {
    AuthLocalDataSource().disableAndResetForTesting();
    ProductController().setRepository(ProductRepositoryImpl());
    AuthController().reset();
    AddressController().clearAll();
    CartController().clearAll();
  });

  group('TMG-88: Checkout Product ID & Order Integrity Suite', () {
    test(
        '1. Produk valid dari API mempertahankan UUID resmi dari katalog hingga POST /api/v1/orders tanpa hit 403 /products',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);

      expect(productController.isFromApi, isTrue);
      expect(productController.errorMessage, isNull);
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.products),
        isFalse,
      );
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.catalog),
        isTrue,
      );

      final golda = productController.findLiveProductById(goldaUuid)!;
      expect(golda.id, equals(goldaUuid));
      expect(golda.hasValidBackendId, isTrue);

      final addRes = cartController.addToCart(golda, quantity: 1);
      expect(addRes.isSuccess, isTrue);

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );

      expect(order.orderNumber, equals('ORD-TMG88-001'));
      expect(order.totalAmount, equals(4000));
      expect(cartController.isEmpty, isTrue);

      final postOrder = capturedRequests
          .where((r) => r.method == 'POST' && r.path == ApiConstants.orders)
          .single;
      expect(postOrder.body?['items'], [
        {'product_id': goldaUuid, 'quantity': 1},
      ]);
    });

    test(
        '2a. Produk yang sudah dihapus di server terdeteksi saat validasi pre-checkout tanpa mengosongkan keranjang atau ekspos UUID',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      final golda = productController.findLiveProductById(goldaUuid)!;
      final indomie = productController.findLiveProductById(indomieUuid)!;

      cartController.addToCart(golda, quantity: 1);
      cartController.addToCart(indomie, quantity: 1);
      expect(cartController.items, hasLength(2));

      // Simulasikan produk Golda dihapus di server sebelum pembeli klik Buat Pesanan
      serverCatalog.removeWhere((p) => p['id'] == goldaUuid);

      ClientException? caught;
      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        );
      } on ClientException catch (e) {
        caught = e;
      }

      expect(caught, isNotNull);
      expect(
        caught!.message,
        equals(
          'Golda Coffee Cappuccino Botol tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.',
        ),
      );
      expect(caught.message, isNot(contains(goldaUuid)));
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.orders),
        isFalse,
      );
      expect(cartController.lastCreatedOrder, isNull);
      // Keranjang tetap utuh agar pembeli bisa menghapus item yang bermasalah
      expect(cartController.items, hasLength(2));
    });

    testWidgets(
        '2b. Error 404 backend "produk dengan ID <uuid> tidak ditemukan" ditampilkan ramah pengguna di CheckoutPage tanpa UUID & tanpa hapus keranjang',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await productController.fetchCatalogProducts(forceRefresh: true);
      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );
      cartController.addToCart(
        productController.findLiveProductById(indomieUuid)!,
        quantity: 1,
      );

      orderServerBehavior = 'missing_golda_404';

      final shippingCtrl = ShippingCheckoutController(
        initialDeliveryType: 'pickup',
        repository: ShippingRepositoryImpl(
          apiClient: apiClient,
          storeRepository: StoreRepositoryImpl(apiClient: apiClient),
          useRemoteShippingApi: false,
        ),
      );
      final storeCtrl = StoreController(
        repository: StoreRepositoryImpl(apiClient: apiClient),
      );
      addressController.setDeliveryMethod(DeliveryMethod.pickup);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          onGenerateRoute: AppRouter.generateRoute,
          home: CheckoutPage(
            shippingController: shippingCtrl,
            storeController: storeCtrl,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitBtn = find.byKey(const ValueKey('submit_order_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Golda Coffee Cappuccino Botol tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(goldaUuid), findsNothing);
      expect(find.text('Pesanan Berhasil Dibuat!'), findsNothing);
      expect(find.byType(PaymentInstructionPage), findsNothing);
      expect(cartController.items, hasLength(2));
      expect(cartController.lastCreatedOrder, isNull);

      shippingCtrl.dispose();
    });

    test(
        '3. Product ID tidak valid / mock lokal ditolak sebelum POST /api/v1/orders tanpa pencocokan nama atau pencampuran mock',
        () async {
      // Skenario A: item mock PRD-999 dengan nama sama persis sudah masuk keranjang saat katalog belum tersinkronisasi
      const mockSameNameProduct = ProductModel(
        id: 'PRD-999',
        name: 'Golda Coffee Cappuccino Botol',
        unit: '200 ml',
        sellingPrice: 4000,
        costPrice: 3200,
        stock: 20,
        category: 'Minuman & Susu',
      );
      cartController.addToCart(mockSameNameProduct, quantity: 1);

      ClientException? caughtMock;
      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        );
      } on ClientException catch (e) {
        caughtMock = e;
      }

      expect(caughtMock, isNotNull);
      expect(caughtMock!.message, contains('Golda Coffee Cappuccino Botol'));
      expect(caughtMock.message, isNot(contains('PRD-999')));
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.orders),
        isFalse,
      );
      expect(cartController.items, hasLength(1));

      // Skenario B: Product ID non-UUID acak juga ditolak sebelum POST /api/v1/orders
      cartController.clearCart();
      const invalidIdProduct = ProductModel(
        id: 'not-a-valid-uuid',
        name: 'Indomie Ayam Bawang',
        unit: '69 gram',
        sellingPrice: 3100,
        costPrice: 2600,
        stock: 10,
      );
      cartController.addToCart(invalidIdProduct, quantity: 1);

      await expectLater(
        () => cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        ),
        throwsA(isA<ClientException>()),
      );
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.orders),
        isFalse,
      );

      // Skenario C: saat katalog API aktif, menambahkan produk mock lokal ke keranjang langsung ditolak
      await productController.fetchCatalogProducts(forceRefresh: true);
      final mixResult = cartController.addToCart(mockSameNameProduct);
      expect(mixResult.isSuccess, isFalse);
      expect(mixResult.status, equals(AddToCartStatus.invalidProduct));
    });

    test(
        '4. Keranjang dengan dua produk mengirim kedua UUID resmi dengan total akurat (Rp7.100)',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );
      cartController.addToCart(
        productController.findLiveProductById(indomieUuid)!,
        quantity: 1,
      );

      expect(cartController.totalAmount, equals(7100));

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );

      expect(order.subtotal, equals(7100));
      expect(order.totalAmount, equals(7100));

      final postOrder = capturedRequests
          .where((r) => r.method == 'POST' && r.path == ApiConstants.orders)
          .single;
      expect(postOrder.body?['items'], [
        {'product_id': goldaUuid, 'quantity': 1},
        {'product_id': indomieUuid, 'quantity': 1},
      ]);
      expect(cartController.isEmpty, isTrue);
    });

    test(
        '5. Perubahan harga dan stok di server disinkronkan sebelum checkout & stok kurang ditolak rapi',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 2,
      );
      cartController.addToCart(
        productController.findLiveProductById(indomieUuid)!,
        quantity: 1,
      );

      // Stok Golda di server turun menjadi 1 (< qty 2 di keranjang)
      serverCatalog[0]['stock'] = 1;

      ClientException? stockError;
      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        );
      } on ClientException catch (e) {
        stockError = e;
      }

      expect(stockError, isNotNull);
      expect(
          stockError!.message, contains('Stok Golda Coffee Cappuccino Botol'));
      expect(stockError.message, contains('tersisa 1'));
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.orders),
        isFalse,
      );
      expect(cartController.items, hasLength(2));

      // Perbarui kuantitas ke 1 dan ubah harga server dari 4000 -> 4500
      cartController.updateQuantity(goldaUuid, 1);
      serverCatalog[0]['sell_price'] = 4500;

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );

      // Total terbaru = 4500 + 3100 = 7600
      expect(order.subtotal, equals(7600));
      expect(order.totalAmount, equals(7600));
    });

    test(
        '6. Delivery dan Pickup mengirim delivery_type, shipping_address, dan UUID resmi dengan benar',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      final golda = productController.findLiveProductById(goldaUuid)!;

      // Metode pengiriman tidak valid ditolak
      cartController.addToCart(golda, quantity: 1);
      await expectLater(
        () => cartController.checkout(
          deliveryType: 'drone_express',
          shippingAddress: 'Jl. Kamal No. 1',
        ),
        throwsException,
      );

      // Store Delivery
      final deliveryOrder = await cartController.checkout(
        deliveryType: 'store_delivery',
        shippingAddress: 'Jl. Raya Kamal No. 15, Bangkalan',
        shippingCost: 0,
      );
      expect(deliveryOrder.deliveryType, equals('store_delivery'));

      // Pickup (shipping_address wajib kosong)
      cartController.addToCart(golda, quantity: 1);
      final pickupOrder = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'Abaikan alamat',
        shippingCost: 0,
      );
      expect(pickupOrder.deliveryType, equals('pickup'));

      final orderPosts = capturedRequests
          .where((r) => r.method == 'POST' && r.path == ApiConstants.orders)
          .toList();
      expect(orderPosts, hasLength(2));
      expect(orderPosts[0].body?['delivery_type'], equals('store_delivery'));
      expect(
        orderPosts[0].body?['shipping_address'],
        equals('Jl. Raya Kamal No. 15, Bangkalan'),
      );
      expect(orderPosts[1].body?['delivery_type'], equals('pickup'));
      expect(orderPosts[1].body?['shipping_address'], equals(''));
    });

    test(
        '7. Checkout setelah app restart mempertahankan UUID resmi dari storage lokal tanpa mutasi',
        () async {
      AuthLocalDataSource().enable();
      await productController.fetchCatalogProducts(forceRefresh: true);

      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );
      cartController.addToCart(
        productController.findLiveProductById(indomieUuid)!,
        quantity: 1,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // Simulasi cold restart (bersihkan state in-memory, pertahankan snapshot sesi & keranjang di disk)
      authController.reset();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      cartController.clearAll();
      productController.resetDefaultProducts();
      await AuthLocalDataSource().saveSession(
        user: buyerUser,
        refreshToken: 'ref-tmg88-buyer',
      );

      await authController.restoreSession();
      await productController.fetchCatalogProducts(forceRefresh: true);
      await cartController.restoreFromStorage();

      expect(authController.isAuthenticated, isTrue);
      expect(cartController.items, hasLength(2));
      expect(cartController.items[0].product.id, equals(goldaUuid));
      expect(cartController.items[1].product.id, equals(indomieUuid));

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );
      expect(order.orderNumber, equals('ORD-TMG88-001'));
      expect(order.totalAmount, equals(7100));
    });

    test(
        '8. Checkout setelah role switching (Owner -> Pembeli) mengambil katalog /api/v1/catalog tanpa 403 dan checkout sukses',
        () async {
      // Mulai sebagai Owner (mengakses /api/v1/products)
      authController.setCurrentUser(ownerUser);
      await productController.fetchCatalogProducts(forceRefresh: true);
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.products),
        isTrue,
      );

      capturedRequests.clear();

      // Switch peran ke Pembeli
      authController.setCurrentUser(buyerUser);
      cartController.clearTransientState();
      await productController.fetchCatalogProducts(forceRefresh: true);

      // Pembeli wajib hit /api/v1/catalog, bukan /api/v1/products (mencegah 403)
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.products),
        isFalse,
      );
      expect(
        capturedRequests.any((r) => r.path == ApiConstants.catalog),
        isTrue,
      );
      expect(productController.isFromApi, isTrue);

      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );
      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );
      expect(order.orderNumber, equals('ORD-TMG88-001'));
    });

    test(
        '9. Order API error (HTTP 500 & gangguan jaringan) tidak membuat pesanan palsu dan mempertahankan keranjang',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );

      // HTTP 500
      orderServerBehavior = 'server_500';
      ServerException? serverErr;
      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        );
      } on ServerException catch (e) {
        serverErr = e;
      }
      expect(serverErr, isNotNull);
      expect(serverErr!.message, contains('gangguan server'));
      expect(serverErr.message, isNot(contains('image_path')));
      expect(cartController.lastCreatedOrder, isNull);
      expect(cartController.items, hasLength(1));

      // Network error
      orderServerBehavior = 'network_error';
      await expectLater(
        () => cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        ),
        throwsA(isA<NetworkException>()),
      );
      expect(cartController.lastCreatedOrder, isNull);
      expect(cartController.items, hasLength(1));
    });

    test(
        '10. Duplicate submission guard mencegah pengiriman POST /api/v1/orders ganda',
        () async {
      await productController.fetchCatalogProducts(forceRefresh: true);
      cartController.addToCart(
        productController.findLiveProductById(goldaUuid)!,
        quantity: 1,
      );

      orderDelayCompleter = Completer<void>();

      final firstCheckout = cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: '',
      );

      await expectLater(
        () => cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        ),
        throwsException,
      );

      orderDelayCompleter!.complete();
      final order = await firstCheckout;
      expect(order.orderNumber, equals('ORD-TMG88-001'));

      final postOrderCount = capturedRequests
          .where((r) => r.method == 'POST' && r.path == ApiConstants.orders)
          .length;
      expect(postOrderCount, equals(1));
    });
  });
}
