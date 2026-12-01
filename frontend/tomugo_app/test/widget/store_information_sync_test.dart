import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/store_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/store_repository.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/store_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/widgets/delivery_address_sheet.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/orders/widgets/order_invoice_dialog.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/receipt_dialog.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';

class _InMemoryStoreRepository implements StoreRepository {
  StoreModel currentStore;
  int getCalls = 0;
  int updateCalls = 0;

  _InMemoryStoreRepository(this.currentStore);

  @override
  Future<StoreModel> getStoreInfo() async {
    getCalls++;
    return currentStore;
  }

  @override
  Future<StoreModel> updateStoreInfo({
    required StoreModel store,
    String? token,
  }) async {
    updateCalls++;
    currentStore = store;
    return currentStore;
  }
}

void main() {
  late AuthController authController;
  late StoreController storeController;
  late AddressController addressController;
  late _InMemoryStoreRepository storeRepo;

  const ownerUser = AuthUser(
    id: 'usr-owner-001',
    email: 'owner@tomugo.com',
    name: 'Muttayah (Pemilik Toko)',
    role: UserRole.owner,
    isProfileComplete: true,
    token: 'test-owner-jwt',
  );

  const buyerUser = AuthUser(
    id: 'usr-buyer-001',
    email: 'buyer@tomugo.com',
    name: 'Rina Pembeli',
    role: UserRole.buyer,
    isProfileComplete: true,
    token: 'test-buyer-jwt',
  );

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(393, 844);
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

    storeRepo = _InMemoryStoreRepository(
      const StoreModel(
        id: 'store-live-001',
        name: 'TOMUGO (Toko Muttoyah Go)',
        address: 'Jl. Wijaya Kusuma, Ds. Canditunggal',
        phone: '081234567890',
        operatingHours: '07:00 - 21:00 WIB',
        description: 'Mitra Resmi TOMUGO',
      ),
    );
    storeController = StoreController();
    storeController.resetForTesting(repository: storeRepo);

    addressController = AddressController();
    addressController.clearAll();
  });

  tearDown(() {
    authController.reset();
    storeController.resetForTesting();
    addressController.clearAll();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
  });

  group('TMG-88 Store Information Synchronization (Owner -> Buyer)', () {
    testWidgets(
      '1. Perubahan alamat & informasi toko oleh Owner langsung tersinkronisasi ke dialog toko, katalog, profil, dan pickup Buyer tanpa data hardcoded lama',
      (WidgetTester tester) async {
        configureViewport(tester);

        // Langkah 1: Owner memuat dan mengubah informasi toko di Pengaturan -> Tab Informasi toko
        authController.setCurrentUser(ownerUser);
        await storeController.loadStoreInfo();

        await tester.pumpWidget(
          const MaterialApp(
            home: OwnerCashierSettingsPage(initialTab: 1),
          ),
        );
        await tester.pumpAndSettle();

        expect(
            find.text('Jl. Wijaya Kusuma, Ds. Canditunggal'), findsOneWidget);

        final saved = await storeController.updateStoreInfo(
          name: 'Toko Muttoyah Cabang Timur',
          address: 'Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan',
          phone: '081900001234',
          operatingHours: '08:00 - 22:00 WIB',
          description: 'Kelontong Resmi TOMUGO Terbaru',
        );
        expect(saved, isTrue);
        expect(storeRepo.updateCalls, 1);

        // Langkah 2: Beralih ke sisi Buyer -> Halaman Katalog & Dialog Informasi Toko
        authController.setCurrentUser(buyerUser);
        await tester.pumpWidget(const MaterialApp(home: HomePage()));
        await tester.pumpAndSettle();

        expect(find.text('Toko Muttoyah Cabang Timur'), findsOneWidget);
        expect(
          find.text('Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Jl. Raya Kamal No. 12'),
          findsNothing,
        );

        await tester.tap(find.byTooltip('Informasi Toko'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('home_store_info_dialog')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('home_store_info_dialog')),
            matching: find.text('Toko Muttoyah Cabang Timur'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('home_store_info_dialog')),
            matching: find.text('Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('home_store_info_dialog')),
            matching: find.text('08:00 - 22:00 WIB'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('home_store_info_dialog')),
            matching: find.text('081900001234'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Jl. Raya Kamal No. 12'), findsNothing);
        expect(find.textContaining('06:00 - 21:00 WIB'), findsNothing);

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Langkah 3: Halaman Profil Buyer (subtitle tile, dialog Informasi Toko, & dialog Bantuan)
        await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Toko Muttoyah Cabang Timur · Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Jl. Raya Kamal No. 12'), findsNothing);

        await tester.ensureVisible(find.text('Informasi Toko Muttoyah'));
        await tester.tap(find.text('Informasi Toko Muttoyah'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('profile_store_info_dialog')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('profile_store_info_dialog')),
            matching: find.text('Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Langkah 4: Pickup Checkout (DeliveryAddressSheet tab Ambil di Toko) & pemisahan alamat pelanggan
        addressController.addAddress(
          AddressModel(
            id: 'addr-cust-001',
            userId: buyerUser.id,
            label: 'Rumah Pelanggan',
            recipientName: 'Rina Pembeli',
            phoneNumber: '085123456789',
            fullAddress: 'Perum Graha Pelanggan Blok C-7',
            district: 'Socah, Bangkalan',
            isDefault: true,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => DeliveryAddressSheet.show(ctx),
                  child: const Text('Buka Pengiriman'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buka Pengiriman'));
        await tester.pumpAndSettle();

        // Tab Diantar menampilkan alamat PELANGGAN, bukan alamat toko
        expect(
          find.textContaining('Perum Graha Pelanggan Blok C-7'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Jl. Trunojoyo No. 88'),
          findsNothing,
        );

        // Pindah ke tab Ambil di Toko -> menampilkan alamat TOKO hasil sinkronisasi, bukan alamat pelanggan
        await tester.tap(find.text('Ambil di Toko'));
        await tester.pumpAndSettle();

        expect(find.text('Toko Muttoyah Cabang Timur'), findsOneWidget);
        expect(
          find.text('Jl. Trunojoyo No. 88, Kec. Kamal, Bangkalan'),
          findsOneWidget,
        );
        expect(find.text('08:00 - 22:00 WIB'), findsOneWidget);
        expect(find.text('081900001234'), findsOneWidget);
        expect(
          find.textContaining('Perum Graha Pelanggan Blok C-7'),
          findsNothing,
        );
      },
    );

    testWidgets(
      '2. Alamat default resmi Canditunggal Lamongan & sinkronisasi StoreController tampil di Invoice dan Nota POS tanpa alamat hardcoded usang',
      (WidgetTester tester) async {
        configureViewport(tester);

        expect(
          StoreModel.defaultStoreAddress,
          'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan',
        );

        const product = ProductModel(
          id: '00000000-0000-0000-0000-000000000068',
          name: 'Golda Coffee',
          unit: 'botol',
          sellingPrice: 4000,
          costPrice: 3000,
          stock: 10,
          category: 'Minuman',
        );
        final sampleOrder = OrderModel(
          id: 'ord-sync-1',
          orderNumber: 'ORD-SYNC-001',
          buyerId: buyerUser.id,
          buyerName: buyerUser.name,
          buyerPhone: '081234567890',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: product, quantity: 1)],
          subtotal: 4000,
          shippingCost: 0,
          totalAmount: 4000,
          status: OrderStatus.pendingPayment,
          createdAt: DateTime(2026, 12, 1, 10, 0),
          updatedAt: DateTime(2026, 12, 1, 10, 0),
        );
        final sampleTx = TransactionModel(
          id: 'TX-SYNC-001',
          timestamp: DateTime(2026, 12, 1, 10, 5),
          items: const [CartItemModel(product: product, quantity: 1)],
          totalAmount: 4000,
          paidAmount: 5000,
          changeAmount: 1000,
          paymentMethod: 'cash',
          cashierName: 'Kasir Uji',
        );

        // Sebelum sinkronisasi -> tampil alamat default resmi Canditunggal, Lamongan (bukan Sukamaju / Kamal)
        await tester.pumpWidget(
          MaterialApp(home: OrderInvoiceDialog(order: sampleOrder)),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(StoreModel.defaultStoreAddress),
          findsOneWidget,
        );
        expect(find.textContaining('Jl. Raya Pertanian'), findsNothing);

        // Setelah Owner update -> Invoice & ReceiptDialog langsung memakai alamat live
        authController.setCurrentUser(ownerUser);
        await storeController.updateStoreInfo(
          name: 'TOMUGO (Toko Muttoyah Go)',
          address:
              'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan',
          phone: '081234567890',
          operatingHours: '07:00 - 21:00 WIB',
          description: 'Mitra Resmi TOMUGO',
        );

        await tester.pumpWidget(
          MaterialApp(home: ReceiptDialog(transaction: sampleTx)),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Jl. Raya Kamal No. 15'), findsNothing);
      },
    );
  });
}
