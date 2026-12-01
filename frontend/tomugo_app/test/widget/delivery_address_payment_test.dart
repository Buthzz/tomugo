import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_colors.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/payment_instruction_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/widgets/delivery_address_sheet.dart';
import 'package:tomugo_app/presentation/pages/orders/order_detail_page.dart';
import 'package:tomugo_app/presentation/pages/orders/order_history_page.dart';

void main() {
  group('TMG-118 / TMG-56: Delivery, Address, Payment & Orders Widget Suite',
      () {
    late AuthController authController;
    late AddressController addressController;
    late CartController cartController;
    late FakeOrderRepository fakeOrderRepository;

    const dummyBuyer = AuthUser(
      id: 'USR-BUYER-TEST-99',
      name: 'Rina Pembeli',
      email: 'rina@tomugo.com',
      phoneNumber: '081298765432',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    const testProduct = ProductModel(
      id: 'PRD-TEST-GULA',
      name: 'Gula Pasir 1kg',
      unit: '1 kg',
      sellingPrice: 17000,
      costPrice: 14000,
      stock: 20,
      category: 'Sembako',
    );

    final testOrder = OrderModel(
      id: 'ord-test-123',
      orderNumber: 'TMG-ORD-12345678',
      buyerId: 'USR-BUYER-TEST-99',
      buyerName: 'Rina Pembeli',
      buyerPhone: '081298765432',
      deliveryType: 'store_delivery',
      shippingAddress: 'Jl. Raya Telang No. 45 RT 02 / RW 01, Bangkalan',
      items: const [
        CartItemModel(product: testProduct, quantity: 2),
      ],
      subtotal: 34000,
      shippingCost: 0,
      totalAmount: 34000,
      status: OrderStatus.pendingPayment,
      paymentMethod: 'qris',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSimulated: true,
    );

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      authController.setCurrentUser(dummyBuyer);

      addressController = AddressController(authController: authController);
      addressController.clearAll();

      fakeOrderRepository = FakeOrderRepository();
      cartController = CartController(
        authController: authController,
        orderRepository: fakeOrderRepository,
      );
      cartController.clearAll();
    });

    testWidgets(
        '1. DeliveryAddressSheet menampilkan toggle tab dan informasi Toko Muttoyah pada tab Ambil di Toko',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
            useMaterial3: true,
          ),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const ValueKey('open_delivery_sheet_button'),
                onPressed: () => DeliveryAddressSheet.show(ctx),
                child: const Text('Buka Modal Alamat'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester
          .tap(find.byKey(const ValueKey('open_delivery_sheet_button')));
      await tester.pumpAndSettle();

      expect(find.text('Cara Menerima Pesanan'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('delivery_tab_diantar')), findsOneWidget);
      expect(find.byKey(const ValueKey('delivery_tab_pickup')), findsOneWidget);
      expect(find.text('Tambah Alamat Baru'), findsOneWidget);

      // Beralih ke tab Ambil di Toko
      await tester.tap(find.byKey(const ValueKey('delivery_tab_pickup')));
      await tester.pumpAndSettle();

      expect(find.text('Toko Muttoyah'), findsOneWidget);
      expect(find.textContaining('Mitra Resmi Sembako TOMUGO'), findsOneWidget);
      expect(
        find.textContaining(
          'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan',
        ),
        findsOneWidget,
      );
      expect(find.text('Gratis (Rp0)'), findsOneWidget);
      expect(find.text('Panduan Ambil di Toko'), findsOneWidget);

      // Konfirmasi pilihan
      await tester
          .tap(find.byKey(const ValueKey('confirm_delivery_selection_btn')));
      await tester.pumpAndSettle();
      expect(addressController.isPickup, isTrue);
    });

    testWidgets(
        '2. PaymentInstructionPage menampilkan instruksi QRIS dan aksi simulasi pembayaran lunas',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Masukkan order ke fake repo
      await fakeOrderRepository.createOrder(
        buyerId: testOrder.buyerId,
        buyerName: testOrder.buyerName,
        buyerPhone: testOrder.buyerPhone,
        deliveryType: testOrder.deliveryType,
        shippingAddress: testOrder.shippingAddress,
        items: testOrder.items,
        subtotal: testOrder.subtotal,
        shippingCost: testOrder.shippingCost,
        totalAmount: testOrder.totalAmount,
      );

      final createdOrder = fakeOrderRepository.allOrders.first;

      await tester.pumpWidget(
        MaterialApp(home: PaymentInstructionPage(order: createdOrder)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Instruksi Pembayaran'), findsOneWidget);
      expect(find.byKey(const ValueKey('payment_pending_badge_text')),
          findsOneWidget);
      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(find.text('TOKO MUTTOYAH'), findsWidgets);
      expect(find.text('NMID: ID1020039281720 • A01'), findsOneWidget);

      // Tap Salin NMID
      final copyBtn = find.byKey(const ValueKey('copy_qris_nmid_button'));
      expect(copyBtn, findsOneWidget);
      await tester.ensureVisible(copyBtn);
      await tester.tap(copyBtn);
      await tester.pump();

      // Tap Simulasikan Pembayaran Lunas
      final simBtn = find.byKey(const ValueKey('simulate_payment_button'));
      await tester.ensureVisible(simBtn);
      await tester.tap(simBtn);
      await tester.pumpAndSettle();

      // Status berubah menjadi Pembayaran Telah Diterima!
      expect(find.text('Pembayaran Telah Diterima!'), findsOneWidget);
      expect(find.byKey(const ValueKey('payment_success_badge_text')),
          findsOneWidget);
    });

    testWidgets(
        '3. OrderHistoryPage memuat daftar pesanan dan tab filter berfungsi',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await fakeOrderRepository.createOrder(
        buyerId: dummyBuyer.id,
        buyerName: dummyBuyer.name,
        buyerPhone: dummyBuyer.phoneNumber ?? '',
        deliveryType: 'store_delivery',
        shippingAddress: 'Jl. Telang 45',
        items: const [CartItemModel(product: testProduct, quantity: 1)],
        subtotal: 17000,
        shippingCost: 0,
        totalAmount: 17000,
      );

      await tester.pumpWidget(
        const MaterialApp(home: OrderHistoryPage(showBackButton: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Saya'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Menunggu Pembayaran'), findsWidgets);
      expect(find.text('Toko Muttoyah'), findsOneWidget);
      expect(find.textContaining('Gula Pasir 1kg'), findsOneWidget);
      expect(find.text('Bayar Sekarang'), findsOneWidget);

      // Filter tab
      final selesaiChip = find.text('Selesai');
      await tester.ensureVisible(selesaiChip);
      await tester.tap(selesaiChip);
      await tester.pumpAndSettle();
      expect(find.text('Tidak Ada Pesanan "Selesai"'), findsOneWidget);
    });

    testWidgets(
        '4. OrderDetailPage menampilkan detail item dan rincian tagihan',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(home: OrderDetailPage(order: testOrder)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Detail Pesanan'), findsOneWidget);
      expect(find.textContaining('TMG-ORD-12345678'), findsOneWidget);
      expect(find.text('Informasi Pengantaran'), findsOneWidget);
      expect(find.textContaining('Jl. Raya Telang No. 45'), findsOneWidget);
      expect(find.textContaining('Daftar Barang (2 Item)'), findsOneWidget);
      expect(find.text('Gula Pasir 1kg'), findsOneWidget);
      expect(find.text('Lanjutkan Pembayaran Sekarang'), findsOneWidget);
    });
  });
}
