import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/orders/order_detail_page.dart';
import 'package:tomugo_app/presentation/pages/orders/order_history_page.dart';
import 'package:tomugo_app/presentation/pages/owner/store_orders_page.dart';

void main() {
  late CartController cartController;
  late AuthController authController;
  late FakeOrderRepository fakeOrderRepo;
  late ProductController productController;

  const testProduct = ProductModel(
    id: 'prod-beras-01',
    name: 'Beras Raja Platinum 5kg',
    sellingPrice: 75000,
    costPrice: 65000,
    stock: 20,
    unit: 'karung',
  );

  Widget buildTestApp(Widget home) {
    return MaterialApp(
      onGenerateRoute: AppRouter.generateRoute,
      home: home,
    );
  }

  setUp(() {
    fakeOrderRepo = FakeOrderRepository();
    authController = AuthController();
    productController = ProductController();

    cartController = CartController(
      orderRepository: fakeOrderRepo,
      authController: authController,
      productController: productController,
    );

    // Set repository fake sebagai single source of truth
    cartController.setOrderRepository(fakeOrderRepo);
  });

  group('Cross-Role Order Management & Synchronization Suite (TMG-54, TMG-59)',
      () {
    testWidgets(
      'Skenario 1-6: Alur Lengkap Checkout Pembeli -> Masuk ke Kasir -> Konfirmasi & Proses Kasir -> Update Status di Pembeli',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. SETUP PEMBELI: Login sebagai Pembeli
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          name: 'Budi Pembeli',
          email: 'budi@gmail.com',
          phoneNumber: '081234567890',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        // Pembeli menambahkan produk ke keranjang dan checkout
        cartController.addToCart(testProduct);
        expect(cartController.itemCount, 1);

        final createdOrder = await cartController.checkout(
          deliveryType: 'store_delivery',
          shippingAddress: 'Jl. Melati No. 5, RT 01/02',
          notes: 'Tolong kemas rapat',
        );

        expect(createdOrder.orderNumber, startsWith('TMG-ORD-'));
        expect(createdOrder.status, OrderStatus.pendingPayment);
        expect(createdOrder.buyerName, 'Budi Pembeli');

        // 2. SETUP KASIR: Pergantian sesi ke Akun Kasir
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-001',
          name: 'Dewi Kasir',
          email: 'dewi@tomugo.com',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));

        // Kasir membuka Halaman Pesanan Toko
        await tester.pumpWidget(
            buildTestApp(const StoreOrdersPage(showBackButton: true)));
        await tester.pumpAndSettle();

        // Verifikasi Pesanan Pembeli Masuk di Kasir
        expect(find.text('Pesanan Masuk'), findsOneWidget);
        expect(find.text(createdOrder.orderNumber), findsOneWidget);
        expect(find.text('Budi Pembeli'), findsOneWidget);
        expect(find.text('Menunggu Pembayaran'), findsWidgets);

        // 3. KASIR KONFIRMASI PEMBAYARAN: Kasir mengetuk tombol konfirmasi pembayaran
        final confirmPayBtn =
            find.byKey(ValueKey('quick_confirm_payment_${createdOrder.id}'));
        expect(confirmPayBtn, findsOneWidget);

        await tester.tap(confirmPayBtn);
        await tester.pumpAndSettle();

        // Muncul dialog konfirmasi
        expect(find.text('Konfirmasi Pembayaran Diterima'), findsOneWidget);
        await tester.tap(find.text('Konfirmasi'));
        await tester.pumpAndSettle();

        // Status kini menjadi Pembayaran Diterima (paid)
        expect(find.text('Pembayaran Diterima'), findsWidgets);

        // 4. KASIR MEMPROSES PESANAN: Kasir memproses dan mengemas pesanan
        final processBtn =
            find.byKey(ValueKey('quick_process_order_${createdOrder.id}'));
        expect(processBtn, findsOneWidget);

        await tester.tap(processBtn);
        await tester.pumpAndSettle();

        expect(find.text('Proses Pesanan'), findsOneWidget);
        await tester.tap(find.text('Konfirmasi'));
        await tester.pumpAndSettle();

        // Status kini menjadi Sedang Diproses (processing)
        expect(find.text('Sedang Diproses'), findsWidgets);

        // 5. KASIR MENGIRIM PESANAN: Kasir menandai pesanan dikirim kurir
        final shipBtn =
            find.byKey(ValueKey('quick_ship_order_${createdOrder.id}'));
        expect(shipBtn, findsOneWidget);

        await tester.tap(shipBtn);
        await tester.pumpAndSettle();

        expect(find.text('Kirim Pesanan'), findsOneWidget);
        await tester.tap(find.text('Konfirmasi'));
        await tester.pumpAndSettle();

        // Status kini menjadi Sedang Diantar (shipped)
        expect(find.text('Sedang Diantar'), findsWidgets);

        // 6. SINKRONISASI KE PEMBELI: Kembali login sebagai Pembeli
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          name: 'Budi Pembeli',
          email: 'budi@gmail.com',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        // Pembeli membuka Riwayat Pesanan Saya
        await tester.pumpWidget(buildTestApp(const OrderHistoryPage()));
        await tester.pumpAndSettle();

        // Pembeli melihat nomor pesanan yang sama dengan status terkini "Sedang Diantar"
        expect(find.byKey(ValueKey('order_card_${createdOrder.orderNumber}')),
            findsOneWidget);
        expect(find.text('Sedang Diantar'), findsOneWidget);

        // Pembeli membuka Detail Pesanan
        await tester.tap(
            find.byKey(ValueKey('order_card_${createdOrder.orderNumber}')));
        await tester.pumpAndSettle();

        expect(find.text('Detail Pesanan'), findsOneWidget);
        expect(find.text('Konfirmasi Pesanan Diterima'), findsOneWidget);

        // Pembeli menyelesaikan pesanan
        await tester.ensureVisible(
            find.byKey(const ValueKey('buyer_confirm_delivery_button')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey('buyer_confirm_delivery_button')));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Penerimaan Barang'), findsOneWidget);
        await tester.tap(find.text('Konfirmasi'));
        await tester.pumpAndSettle();

        // Status akhir: Pesanan Selesai (delivered)
        expect(find.text('Pesanan Selesai'), findsWidgets);
      },
    );

    testWidgets(
      'Skenario 7: Faktur Tagihan selalu dapat diakses, Kuitansi Sah hanya tampil bila berstatus Lunas',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-002',
          name: 'Siti Pembeli',
          email: 'siti@gmail.com',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        // Buat pesanan status awal pending payment
        final orderPending = await fakeOrderRepo.createOrder(
          buyerId: 'usr-buyer-002',
          buyerName: 'Siti Pembeli',
          buyerPhone: '081999888777',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: [const CartItemModel(product: testProduct, quantity: 1)],
          subtotal: 75000,
          shippingCost: 0,
          totalAmount: 75000,
        );

        await tester
            .pumpWidget(buildTestApp(OrderDetailPage(order: orderPending)));
        await tester.pumpAndSettle();

        // 1. Uji Faktur Belanja (Invoice)
        expect(
            find.byKey(const ValueKey('view_invoice_button')), findsOneWidget);
        await tester
            .ensureVisible(find.byKey(const ValueKey('view_invoice_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('view_invoice_button')));
        await tester.pumpAndSettle();

        expect(find.text('FAKTUR PEMESANAN (INVOICE)'), findsOneWidget);
        expect(find.text('STATUS: MENUNGGU PEMBAYARAN'), findsOneWidget);
        await tester
            .tap(find.byKey(const ValueKey('invoice_dialog_close_button')));
        await tester.pumpAndSettle();

        // 2. Uji Kuitansi pada status Menunggu Pembayaran
        expect(
            find.byKey(const ValueKey('view_receipt_button')), findsOneWidget);
        await tester
            .ensureVisible(find.byKey(const ValueKey('view_receipt_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('view_receipt_button')));
        await tester.pumpAndSettle();

        expect(find.text('KUITANSI PEMBAYARAN'), findsOneWidget);
        expect(
            find.text(
                'Kuitansi sah berlaku otomatis setelah pelunasan diverifikasi.'),
            findsOneWidget);
        await tester
            .tap(find.byKey(const ValueKey('invoice_dialog_close_button')));
        await tester.pumpAndSettle();

        // 3. Mutasi ke Lunas (Paid)
        await fakeOrderRepo.updateOrderStatus(
            orderId: orderPending.id, status: OrderStatus.paid);
        await tester.pumpWidget(buildTestApp(OrderDetailPage(
            order: (await fakeOrderRepo.getOrderById(orderPending.id))!)));
        await tester.pumpAndSettle();

        // Kuitansi kini berstatus LUNAS
        await tester
            .ensureVisible(find.byKey(const ValueKey('view_receipt_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('view_receipt_button')));
        await tester.pumpAndSettle();

        expect(find.text('STATUS: LUNAS'), findsOneWidget);
        expect(find.text('Pembayaran telah diverifikasi oleh sistem / kasir.'),
            findsOneWidget);
      },
    );

    testWidgets(
      'Skenario 8: Filter Kategori Pesanan Toko (Semua, Perlu Diproses, Perlu Diantar Desa) Berfungsi Presisi',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-001',
          name: 'Dewi Kasir',
          email: 'dewi@tomugo.com',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));

        // Buat 2 pesanan berbeda: 1 Pickup, 1 Store Delivery
        final order1 = await fakeOrderRepo.createOrder(
          buyerId: 'usr-buyer-001',
          buyerName: 'Ani Ambil Toko',
          buyerPhone: '081234567890',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: [const CartItemModel(product: testProduct, quantity: 1)],
          subtotal: 75000,
          shippingCost: 0,
          totalAmount: 75000,
        );

        final order2 = await fakeOrderRepo.createOrder(
          buyerId: 'usr-buyer-002',
          buyerName: 'Joko Antar Desa',
          buyerPhone: '081987654321',
          deliveryType: 'store_delivery',
          shippingAddress: 'Dusun Sukamaju No. 10',
          items: [const CartItemModel(product: testProduct, quantity: 2)],
          subtotal: 150000,
          shippingCost: 0,
          totalAmount: 150000,
        );

        await tester.pumpWidget(
            buildTestApp(const StoreOrdersPage(showBackButton: true)));
        await tester.pumpAndSettle();

        // Tab "Semua": Kedua pesanan muncul
        expect(find.text(order1.orderNumber), findsOneWidget);
        expect(find.text(order2.orderNumber), findsOneWidget);

        // Filter "Perlu Diantar Desa"
        await tester.ensureVisible(find
            .byKey(const ValueKey('store_order_filter_Perlu Diantar Desa')));
        await tester.pumpAndSettle();
        await tester.tap(find
            .byKey(const ValueKey('store_order_filter_Perlu Diantar Desa')));
        await tester.pumpAndSettle();

        // Hanya order 2 (store_delivery) yang tampil
        expect(find.text(order2.orderNumber), findsOneWidget);
        expect(find.text(order1.orderNumber), findsNothing);
      },
    );

    testWidgets(
      'Skenario 9: RouteGuard RBAC melindungi rute /store-orders dari akses Pembeli',
      (WidgetTester tester) async {
        // 1. Role Pembeli ditolak
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          name: 'Budi Pembeli',
          email: 'buyer@gmail.com',
          role: UserRole.buyer,
        ));

        expect(
            RouteGuard.hasPermission(UserRole.buyer, '/store-orders'), isFalse);
        expect(RouteGuard.hasPermission(UserRole.cashier, '/store-orders'),
            isTrue);
        expect(
            RouteGuard.hasPermission(UserRole.owner, '/store-orders'), isTrue);
      },
    );
  });
}
