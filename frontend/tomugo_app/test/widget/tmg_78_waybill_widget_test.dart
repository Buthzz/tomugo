import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/orders/order_detail_page.dart';
import 'package:tomugo_app/presentation/pages/owner/store_orders_page.dart';

void main() {
  late AuthController authController;
  late CartController cartController;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    authController = AuthController();
    authController.reset();
    cartController = CartController(
      orderRepository: OrderRepositoryImpl(useFakeOnly: true),
      productController: ProductController(
        repository: ProductRepositoryImpl(),
      ),
      authController: authController,
    );
    cartController.clearAll();
  });

  tearDown(() {
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    AuthController().reset();
    CartController(
      orderRepository: OrderRepositoryImpl(useFakeOnly: true),
      productController: ProductController(
        repository: ProductRepositoryImpl(),
      ),
      authController: AuthController(),
    ).clearAll();
  });

  OrderModel buildCourierOrder({
    String id = 'ord-waybill-1',
    String buyerId = 'buyer-1',
    OrderStatus status = OrderStatus.processing,
    String? waybillNumber,
    String? waybillStatusLabel,
    String? courierName = 'JNE Reguler',
    String? courierCode = 'jne',
  }) {
    final now = DateTime(2026, 12, 1, 10, 0);
    return OrderModel(
      id: id,
      orderNumber: 'ORD-20261201-0078',
      buyerId: buyerId,
      buyerName: 'Siti Aminah',
      buyerPhone: '081234567890',
      deliveryType: 'courier',
      shippingAddress: 'Jl. Pahlawan No. 12 Surabaya 60174',
      items: const [],
      subtotal: 72000,
      shippingCost: 18000,
      totalAmount: 90000,
      status: status,
      paymentMethod: 'qris',
      createdAt: now,
      updatedAt: now,
      itemSummary: 'Minyak Goreng 2L x2',
      totalItemsCount: 2,
      courierName: courierName,
      courierCode: courierCode,
      waybillNumber: waybillNumber,
      waybillStatusLabel: waybillStatusLabel,
    );
  }

  void configurePhoneViewport(WidgetTester tester,
      {Size size = const Size(360, 640)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget wrapMaterial(Widget home) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
    );
  }

  group('TMG-77 / TMG-78 Model & Repository Contract', () {
    test(
        'OrderModel mengembalikan "Belum dikirim" saat resi kosong & URL kurir akurat',
        () {
      final emptyOrder = buildCourierOrder();
      expect(emptyOrder.hasWaybill, isFalse);
      expect(emptyOrder.effectiveWaybillStatusLabel, 'Belum dikirim');

      final shippedOrder = buildCourierOrder(
        status: OrderStatus.shipped,
        waybillNumber: 'JNE99887766',
        courierCode: 'jne',
        courierName: 'JNE Reguler',
      );
      expect(shippedOrder.hasWaybill, isTrue);
      expect(shippedOrder.effectiveWaybillStatusLabel, 'Dikirim');
      expect(
        shippedOrder.courierTrackingUrl,
        'https://www.jne.co.id/tracking-package?awb=JNE99887766',
      );

      final deliveredOrder = buildCourierOrder(
        status: OrderStatus.delivered,
        waybillNumber: 'JP12345678',
        courierCode: 'jnt',
        courierName: 'J&T Express',
      );
      expect(deliveredOrder.effectiveWaybillStatusLabel, 'Sudah diterima');
      expect(
        deliveredOrder.courierTrackingUrl,
        'https://jet.co.id/track?billcode=JP12345678',
      );
    });

    test(
        'OrderRepositoryImpl.updateOrderWaybill memanggil PATCH /api/v1/orders/store/:id/waybill & mem-parse respons',
        () async {
      String? recordedMethod;
      String? recordedPath;
      String? recordedAuth;
      Map<String, dynamic>? recordedBody;

      final client = HttpApiClient(
        client: MockClient((req) async {
          recordedMethod = req.method;
          recordedPath = req.url.path;
          recordedAuth = req.headers['Authorization'];
          recordedBody = jsonDecode(req.body) as Map<String, dynamic>;

          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'ord-waybill-1',
                'order_number': 'ORD-20261201-0078',
                'buyer_id': 'buyer-1',
                'buyer_name': 'Siti Aminah',
                'delivery_type': 'courier',
                'shipping_address': 'Jl. Pahlawan No. 12 Surabaya',
                'status': 'shipped',
                'courier_code': 'jne',
                'courier_name': 'JNE Reguler',
                'waybill_number': 'JNE88776655',
                'waybill_status_label': 'Dikirim',
                'subtotal': 72000,
                'shipping_cost': 18000,
                'total_amount': 90000,
              },
            }),
            200,
          );
        }),
      );

      final repo = OrderRepositoryImpl(apiClient: client);
      final updated = await repo.updateOrderWaybill(
        orderId: 'ord-waybill-1',
        waybillNumber: 'JNE88776655',
        courierName: 'JNE Reguler',
        courierCode: 'jne',
        notes: 'Dikirim sore',
        token: 'jwt-cashier-token',
      );

      expect(recordedMethod, 'PATCH');
      expect(recordedPath, ApiConstants.storeOrderWaybill('ord-waybill-1'));
      expect(recordedAuth, 'Bearer jwt-cashier-token');
      expect(recordedBody?['waybill_number'], 'JNE88776655');
      expect(recordedBody?['courier_name'], 'JNE Reguler');
      expect(recordedBody?['courier_code'], 'jne');
      expect(updated?.status, OrderStatus.shipped);
      expect(updated?.waybillNumber, 'JNE88776655');
      expect(updated?.effectiveWaybillStatusLabel, 'Dikirim');
    });
  });

  group('TMG-77 / TMG-78 Widget Flow: Kasir & Pembeli', () {
    testWidgets(
        'Kasir dapat mencatat resi, memvalidasi input, mengubah status ke Dikirim, & mengubah resi via StoreOrdersPage',
        (tester) async {
      configurePhoneViewport(tester);

      var currentOrder = buildCourierOrder(
        id: 'ord-store-78',
        status: OrderStatus.processing,
        waybillNumber: null,
      );

      final mockClient = HttpApiClient(
        client: MockClient((req) async {
          if (req.method == 'GET' && req.url.path == ApiConstants.storeOrders) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [currentOrder.toJson()],
                },
              }),
              200,
            );
          }
          if (req.method == 'PATCH' &&
              req.url.path == ApiConstants.storeOrderWaybill('ord-store-78')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            currentOrder = OrderModel(
              id: currentOrder.id,
              orderNumber: currentOrder.orderNumber,
              buyerId: currentOrder.buyerId,
              buyerName: currentOrder.buyerName,
              buyerPhone: currentOrder.buyerPhone,
              deliveryType: currentOrder.deliveryType,
              shippingAddress: currentOrder.shippingAddress,
              items: currentOrder.items,
              subtotal: currentOrder.subtotal,
              shippingCost: currentOrder.shippingCost,
              totalAmount: currentOrder.totalAmount,
              status: OrderStatus.shipped,
              paymentMethod: currentOrder.paymentMethod,
              createdAt: currentOrder.createdAt,
              updatedAt: DateTime.now(),
              itemSummary: currentOrder.itemSummary,
              totalItemsCount: currentOrder.totalItemsCount,
              courierName: body['courier_name']?.toString() ?? 'JNE',
              courierCode: body['courier_code']?.toString() ?? 'jne',
              waybillNumber: body['waybill_number']?.toString(),
              waybillStatusLabel: 'Dikirim',
            );
            return http.Response(
              jsonEncode({'success': true, 'data': currentOrder.toJson()}),
              200,
            );
          }
          return http.Response(jsonEncode({'message': 'Not found'}), 404);
        }),
      );

      authController.setCurrentUser(
        const AuthUser(
          id: 'kasir-1',
          name: 'Kasir Zakaria',
          email: 'kasir@tomugo.id',
          role: UserRole.cashier,
          isProfileComplete: true,
          isActive: true,
          token: 'jwt-kasir-78',
        ),
      );
      CartController(
        orderRepository: OrderRepositoryImpl(apiClient: mockClient),
        productController: ProductController(),
        authController: authController,
      );

      await tester.pumpWidget(
        wrapMaterial(const StoreOrdersPage(showBackButton: true)),
      );
      await tester.pumpAndSettle();

      // Awalnya tanpa resi menampilkan "Resi: Belum dikirim" & tombol Catat Nomor Resi
      expect(find.text('Resi: Belum dikirim'), findsOneWidget);
      final quickWaybillBtn =
          find.byKey(const ValueKey('quick_waybill_order_ord-store-78'));
      expect(quickWaybillBtn, findsOneWidget);
      expect(find.text('Catat Nomor Resi'), findsOneWidget);

      await tester.drag(find.byType(NestedScrollView), const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(quickWaybillBtn);
      await tester.pumpAndSettle();

      // Validasi Bahasa Indonesia jika nomor resi terlalu pendek (<4 char)
      await tester.enterText(
          find.byKey(const ValueKey('waybill_number_field')), '12');
      await tester.tap(find.byKey(const ValueKey('waybill_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Nomor resi minimal 4 karakter'), findsOneWidget);

      // Pilih preset kurir & isi nomor resi sah -> simpan
      await tester.tap(find.byKey(const ValueKey('waybill_courier_chip_jnt')));
      await tester.enterText(
          find.byKey(const ValueKey('waybill_number_field')), 'JP99887766');
      await tester.tap(find.byKey(const ValueKey('waybill_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Resi (J&T Express): JP99887766'), findsOneWidget);
      expect(find.text('Ubah Nomor Resi'), findsOneWidget);

      // Kasir dapat mengubah nomor resi yang sudah tersimpan (PPL-24 #2)
      await tester.drag(find.byType(NestedScrollView), const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(quickWaybillBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('waybill_number_field')), 'JP11223344');
      await tester.tap(find.byKey(const ValueKey('waybill_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Resi (J&T Express): JP11223344'), findsOneWidget);
    });

    testWidgets(
        'Pembeli pemilik melihat "Belum dikirim" saat kosong, melihat resi/Salin/Buka Kurir saat terisi, & pembeli lain disembunyikan',
        (tester) async {
      configurePhoneViewport(tester);

      final copiedTexts = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map;
            copiedTexts.add(args['text']?.toString() ?? '');
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      // 1. Pembeli pemilik membuka pesanan kurir tanpa resi -> "Belum dikirim"
      authController.setCurrentUser(
        const AuthUser(
          id: 'buyer-1',
          name: 'Siti Aminah',
          email: 'siti@tomugo.id',
          role: UserRole.buyer,
          isProfileComplete: true,
          isActive: true,
          token: 'jwt-buyer-1',
        ),
      );

      final orderWithoutWaybill = buildCourierOrder(
        buyerId: 'buyer-1',
        status: OrderStatus.processing,
        waybillNumber: null,
      );
      await tester.pumpWidget(
        wrapMaterial(OrderDetailPage(order: orderWithoutWaybill)),
      );
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('order_waybill_section')), findsOneWidget);
      expect(find.byKey(const ValueKey('order_waybill_status_label')),
          findsOneWidget);
      expect(find.text('Belum dikirim'), findsOneWidget);
      expect(find.byKey(const ValueKey('copy_waybill_button')), findsNothing);

      // 2. Pembeli pemilik membuka pesanan kurir yang sudah ber-resi -> tampil resi, Salin & Buka Situs Kurir
      final orderWithWaybill = buildCourierOrder(
        buyerId: 'buyer-1',
        status: OrderStatus.shipped,
        waybillNumber: 'JNE77665544',
        waybillStatusLabel: 'Dikirim',
        courierCode: 'jne',
        courierName: 'JNE Reguler',
      );
      await tester.pumpWidget(
        wrapMaterial(OrderDetailPage(order: orderWithWaybill)),
      );
      await tester.pumpAndSettle();

      expect(find.text('JNE77665544'), findsOneWidget);
      expect(find.text('Dikirim'), findsOneWidget);

      final copyBtn = find.byKey(const ValueKey('copy_waybill_button'));
      await tester.ensureVisible(copyBtn);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();
      expect(copiedTexts, contains('JNE77665544'));
      expect(find.text('Nomor resi disalin ke clipboard.'), findsOneWidget);

      final trackBtn = find.byKey(const ValueKey('open_courier_site_button'));
      await tester.ensureVisible(trackBtn);
      await tester.tap(trackBtn);
      await tester.pumpAndSettle();
      expect(find.text('Situs Pelacakan Kurir'), findsOneWidget);
      expect(
        find.text('https://www.jne.co.id/tracking-package?awb=JNE77665544'),
        findsOneWidget,
      );
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      // 3. Pembeli lain (bukan pemilik pesanan) -> resi tidak terlihat (PPL-25 #2)
      authController.setCurrentUser(
        const AuthUser(
          id: 'buyer-lain-999',
          name: 'Pembeli Lain',
          email: 'lain@tomugo.id',
          role: UserRole.buyer,
          isProfileComplete: true,
          isActive: true,
          token: 'jwt-buyer-999',
        ),
      );
      await tester.pumpWidget(
        wrapMaterial(OrderDetailPage(order: orderWithWaybill)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('order_waybill_section')), findsNothing);
      expect(find.text('JNE77665544'), findsNothing);
    });
  });
}
