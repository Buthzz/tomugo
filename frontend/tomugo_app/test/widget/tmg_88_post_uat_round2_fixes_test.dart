import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/utils/qr_gallery_saver.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/shipping_option_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/transaction_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/payment_instruction_page.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_summary_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';

class _FakePosTransactionRepository implements TransactionRepository {
  final List<TransactionModel> seeded;

  _FakePosTransactionRepository(this.seeded);

  @override
  Future<TransactionModel> createTransaction({
    required List<CartItemModel> items,
    required int paidAmount,
    String paymentMethod = 'cash',
    String? token,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<TransactionModel?> getTransactionById(String id,
      {String? token}) async {
    return null;
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    int page = 1,
    int limit = 20,
    String? token,
  }) async {
    return List<TransactionModel>.from(seeded);
  }
}

void main() {
  late AuthController authController;
  late FakeOrderRepository fakeOrderRepository;
  late CartController cartController;
  late PosController posController;

  const ownerUser = AuthUser(
    id: 'usr-owner-r2',
    email: 'owner@tomugo.com',
    name: 'Pemilik Toko',
    role: UserRole.owner,
    isProfileComplete: true,
  );

  const cashierUser = AuthUser(
    id: 'usr-cashier-r2',
    email: 'kasir@tomugo.com',
    name: 'Kasir Utama',
    role: UserRole.cashier,
    isProfileComplete: true,
  );

  const buyerUser = AuthUser(
    id: 'usr-buyer-r2',
    email: 'buyer@tomugo.com',
    name: 'Pembeli Uji',
    role: UserRole.buyer,
    isProfileComplete: true,
  );

  void configureViewport(WidgetTester tester,
      {Size size = const Size(393, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    ProductController().resetDefaultProducts();
    posController = PosController();
    posController.resetDemoData();
    fakeOrderRepository = FakeOrderRepository();
    cartController = CartController(
      authController: authController,
      orderRepository: fakeOrderRepository,
    );
    cartController.clearAll();
    QrGallerySaver.testSaveHandler = null;
  });

  tearDown(() {
    QrGallerySaver.testSaveHandler = null;
    authController.reset();
  });

  group('TMG-88 Post-UAT Round 2 Fixes', () {
    test(
        '1. ShippingCalculationResult tidak memantul ke pickup saat preferredDeliveryType adalah delivery',
        () {
      final result = ShippingCalculationResult.fromJson(
        {
          'store_address':
              'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan',
          'is_same_village': false,
          'options': [
            {
              'delivery_type': 'pickup',
              'label': 'Ambil di Toko',
              'cost': 0,
              'is_reachable': true,
            },
            {
              'delivery_type': 'store_delivery',
              'label': 'Kurir Toko',
              'cost': 0,
              'is_reachable': false,
              'message': 'Di luar area antar gratis desa.',
            },
          ],
        },
        preferredDeliveryType: 'store_delivery',
      );

      expect(result.options.any((o) => o.deliveryType == 'pickup'), isFalse);
      expect(result.options.length, 1);
      expect(result.options.first.deliveryType, 'store_delivery');
      expect(result.options.first.isReachable, isFalse);
      expect(result.selectedOption, isNull);
    });

    test('2. Default district AddressModel mengarah ke Lamongan', () {
      const address = AddressModel(
        id: 'addr-1',
        userId: 'usr-buyer-r2',
        label: 'Rumah',
        recipientName: 'Warga Lamongan',
        phoneNumber: '081234567890',
        fullAddress: 'Jl. Wijaya Kusuma No. 5',
      );
      expect(address.district, contains('Lamongan'));
      expect(address.district, isNot(contains('Bangkalan')));
    });

    testWidgets(
        '3. PaymentInstructionPage mengenali kode Duitku SP sebagai QRIS, menyimpan QR nyata, dan tanpa tombol simulasi',
        (tester) async {
      configureViewport(tester);

      final savedCalls = <({Uint8List bytes, String fileName})>[];
      QrGallerySaver.testSaveHandler = (
        Uint8List pngBytes,
        String fileName,
      ) async {
        savedCalls.add((bytes: pngBytes, fileName: fileName));
        return true;
      };

      const prod = ProductModel(
        id: '00000000-0000-0000-0000-000000000068',
        name: 'Biskuit Kentang',
        unit: '1 pcs',
        sellingPrice: 10000,
        costPrice: 8000,
        stock: 10,
        category: 'Makanan',
      );

      final qrisOrder = OrderModel(
        id: 'ord-qris-sp-1',
        orderNumber: 'ORD-20261201-9999',
        buyerId: 'usr-buyer-r2',
        buyerName: 'Pembeli Uji',
        buyerPhone: '081234567890',
        deliveryType: 'pickup',
        shippingAddress: 'Ambil di Toko',
        items: const [CartItemModel(product: prod, quantity: 1)],
        subtotal: 10000,
        shippingCost: 0,
        totalAmount: 10000,
        status: OrderStatus.pendingPayment,
        paymentMethod: 'SP',
        isSimulated: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentInstructionPage(order: qrisOrder),
        ),
      );
      await tester.pumpAndSettle();

      // Harus tampil sebagai QRIS, bukan BCA Virtual Account, tanpa tombol simulasi
      expect(find.text('PEMBAYARAN NASIONAL'), findsOneWidget);
      expect(find.text('BCA Virtual Account'), findsNothing);
      expect(
          find.byKey(const ValueKey('simulate_payment_button')), findsNothing);
      expect(
          find.byKey(const ValueKey('save_qr_image_button')), findsOneWidget);

      // Verifikasi langsung utilitas QrGallerySaver merender PNG valid & memanggil handler
      await tester.runAsync(() async {
        final ok = await QrGallerySaver.saveQrToGallery(
          qrData: '00020101021226660014ID.CO.TOMUGO.TEST5204541153033605802ID',
          fileName: 'TOMUGO_QR_ORD-20261201-9999.png',
        );
        expect(ok, isTrue);
      });

      expect(savedCalls.length, 1);
      expect(savedCalls.first.bytes.length, greaterThan(100));
      // Header PNG: 0x89 0x50 0x4E 0x47
      expect(savedCalls.first.bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      expect(savedCalls.first.fileName, 'TOMUGO_QR_ORD-20261201-9999.png');
    });

    testWidgets(
        '4. PosCashierPage menampilkan statistik penjualan POS hari ini & sheet Riwayat tanpa mengekspos HPP/laba',
        (tester) async {
      configureViewport(tester);
      authController.setCurrentUser(cashierUser);

      final now = DateTime.now();
      posController.setTransactionRepository(
        _FakePosTransactionRepository([
          TransactionModel(
            id: 'TRX-TODAY-01',
            timestamp: now,
            items: const [],
            totalAmount: 21500,
            paidAmount: 25000,
            changeAmount: 3500,
            cashierName: 'Kasir Utama',
          ),
        ]),
      );
      await posController.loadTransactions();

      await tester.pumpWidget(
        const MaterialApp(home: PosCashierPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cashier_today_sales_card')),
          findsOneWidget);
      expect(find.textContaining('Rp21.500'), findsWidgets);
      expect(find.textContaining('1 trx'), findsOneWidget);
      expect(find.textContaining('Laba'), findsNothing);
      expect(find.textContaining('HPP'), findsNothing);

      // Buka sheet Riwayat Transaksi POS
      await tester.tap(find.byKey(const ValueKey('pos_tx_history_button')));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Transaksi POS'), findsOneWidget);
      expect(find.text('TRX-TODAY-01'), findsOneWidget);
    });

    testWidgets(
        '5. OwnerSummaryPage menampilkan pesanan live dari repository tanpa teks hardcoded Siti Aminah / 1 pesanan',
        (tester) async {
      configureViewport(tester);
      authController.setCurrentUser(ownerUser);

      // Kondisi kosong (0 pesanan) -> tidak boleh ada "1 pesanan" atau "Siti Aminah"
      await tester.pumpWidget(
        MaterialApp(home: OwnerSummaryPage(onNavigateToTab: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('TG-260601-001 · Siti Aminah'), findsNothing);
      expect(find.text('0 pesanan'), findsOneWidget);
      expect(
        find.text('Belum ada pesanan online yang perlu ditangani saat ini.'),
        findsOneWidget,
      );

      // Tambah pesanan nyata ke repository -> tampil secara dinamis
      const prod = ProductModel(
        id: 'PRD-LIVE-1',
        name: 'Gula Pasir 1 kg',
        unit: '1 kg',
        sellingPrice: 17000,
        costPrice: 14000,
        stock: 10,
        category: 'Sembako',
      );
      await fakeOrderRepository.createOrder(
        buyerId: 'usr-buyer-r2',
        buyerName: 'Budi Santoso',
        buyerPhone: '081234567890',
        deliveryType: 'pickup',
        shippingAddress: 'Ambil di Toko',
        items: const [CartItemModel(product: prod, quantity: 1)],
        subtotal: 17000,
        shippingCost: 0,
        totalAmount: 17000,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(home: OwnerSummaryPage(onNavigateToTab: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 pesanan'), findsOneWidget);
      expect(find.textContaining('Budi Santoso'), findsOneWidget);
      expect(find.text('TG-260601-001 · Siti Aminah'), findsNothing);
    });

    testWidgets(
        '6. Menu Reset Data Demo & Ganti Peran Akun (Mode Uji) hilang dari ProfilePage, Pengaturan Owner, dan HomePage',
        (tester) async {
      configureViewport(tester);

      // Owner ProfilePage
      authController.setCurrentUser(ownerUser);
      await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
      await tester.pumpAndSettle();
      expect(find.text('Reset Data Demo'), findsNothing);
      expect(find.text('Ganti Peran Akun (Mode Uji)'), findsNothing);
      expect(find.byTooltip('Mode Uji'), findsNothing);

      // OwnerCashierSettingsPage
      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alat Pengujian Demo Frontend'), findsNothing);
      expect(find.text('Reset Data Demo ke Kondisi Awal'), findsNothing);
      expect(find.byTooltip('Mode Uji'), findsNothing);

      // Buyer HomePage
      authController.setCurrentUser(buyerUser);
      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Mode Uji'), findsNothing);
      expect(find.text('Ganti Peran (Mode Uji)'), findsNothing);
      expect(find.byKey(const ValueKey('buyer_header_role_dropdown')),
          findsNothing);
    });
  });
}
