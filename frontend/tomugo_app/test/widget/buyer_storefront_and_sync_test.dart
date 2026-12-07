import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/store_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/store_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/store_controller.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/owner/store_orders_page.dart';

class _StubStoreRepo implements StoreRepository {
  StoreModel model;
  _StubStoreRepo(this.model);

  @override
  Future<StoreModel> getStoreInfo() async => model;

  @override
  Future<StoreModel> updateStoreInfo({
    required StoreModel store,
    String? token,
  }) async {
    model = store;
    return model;
  }
}

void main() {
  group('StoreModel smart Lamongan displayAddress override', () {
    test('overrides legacy Bangkalan/Telang/Kamal seed to Lamongan 62255', () {
      const legacy = StoreModel(
        name: 'TOMUGO (Toko Muttoyah Go)',
        address: 'Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura 69162',
      );
      expect(legacy.displayAddress, contains('Canditunggal'));
      expect(legacy.displayAddress, contains('Kalitengah'));
      expect(legacy.displayAddress, contains('Lamongan'));
      expect(legacy.displayAddress.toLowerCase(), isNot(contains('bangkalan')));
    });

    test('preserves custom Owner-edited Lamongan address unchanged', () {
      const updated = StoreModel(
        name: 'TOMUGO',
        address: 'Jl. Melati Baru No. 88, Kec. Kalitengah, Lamongan',
      );
      expect(
        updated.displayAddress,
        'Jl. Melati Baru No. 88, Kec. Kalitengah, Lamongan',
      );
    });
  });

  group('Buyer HomePage warung hero banner & StoreOrdersPage refreshTrigger',
      () {
    late AuthController authController;
    late StoreController storeController;

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      authController.reset();
      GuidedTourController().resetForTesting(autoStartEnabled: false);
      storeController = StoreController();
    });

    tearDown(() {
      authController.reset();
      storeController.resetForTesting();
      GuidedTourController().resetForTesting(autoStartEnabled: false);
    });

    testWidgets(
        'HomePage renders real warung front photo, Lamongan address override, and interior photo in Info Toko dialog',
        (tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      storeController.resetForTesting(
        repository: _StubStoreRepo(
          const StoreModel(
            name: 'TOMUGO (Toko Muttoyah Go)',
            address: 'Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura 69162',
            operatingHours: '07:00 - 21:00 WIB',
          ),
        ),
      );
      await storeController.loadStoreInfo();

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('home_store_front_photo')), findsOneWidget);
      expect(find.textContaining('Canditunggal'), findsOneWidget);
      expect(find.textContaining('Lamongan'), findsOneWidget);
      expect(find.textContaining('Bangkalan'), findsNothing);
      expect(find.text('Stok Real-Time'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home_store_banner_card')));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('home_store_info_dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey('store_info_dialog_interior_photo')),
          findsOneWidget);
      expect(
        find.byKey(const ValueKey('store_info_dialog_address')),
        findsOneWidget,
      );
    });

    testWidgets(
        'StoreOrdersPage reloads orders automatically when refreshTrigger notifies',
        (tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(
        const AuthUser(
          id: 'owner-sync-1',
          email: 'owner@tomugo.id',
          name: 'Pemilik Toko',
          role: UserRole.owner,
          isProfileComplete: true,
        ),
      );

      final fakeOrders = FakeOrderRepository();
      final cartController = CartController();
      cartController.setOrderRepository(fakeOrders);

      final refreshTrigger = ValueNotifier<int>(0);
      addTearDown(refreshTrigger.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: StoreOrdersPage(
            showBackButton: false,
            refreshTrigger: refreshTrigger,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Siti Lamongan'), findsNothing);

      const prod = ProductModel(
        id: 'prd-sync-1',
        name: 'Beras Pulen 5kg',
        unit: '5 kg',
        sellingPrice: 25000,
        costPrice: 20000,
        stock: 10,
      );
      await fakeOrders.createOrder(
        buyerId: 'buyer-1',
        buyerName: 'Siti Lamongan',
        buyerPhone: '081234567890',
        deliveryType: 'pickup',
        shippingAddress: 'Ambil di Toko',
        items: const [CartItemModel(product: prod, quantity: 1)],
        subtotal: 25000,
        shippingCost: 0,
        totalAmount: 25000,
      );
      await fakeOrders.updateOrderStatus(
        orderId: (await fakeOrders.getStoreOrders()).first.id,
        status: OrderStatus.paid,
      );

      refreshTrigger.value++;
      await tester.pumpAndSettle();

      expect(find.textContaining('Siti Lamongan'), findsOneWidget);
    });
  });
}
