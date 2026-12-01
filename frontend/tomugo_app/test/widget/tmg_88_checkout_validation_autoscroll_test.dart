import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/utils/checkout_form_validator.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/store_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/store_repository.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';

class _FakeStoreRepository implements StoreRepository {
  @override
  Future<StoreModel> getStoreInfo() async => const StoreModel(
        id: 'store-test-1',
        name: 'TOMUGO (Toko Muttoyah Go)',
        address: 'Jl. Raya Telang No. 12, Kamal, Bangkalan',
        phone: '081234567890',
        operatingHours: '07:00 - 21:00 WIB',
        description: 'Mitra Resmi TOMUGO',
      );

  @override
  Future<StoreModel> updateStoreInfo({
    String? token,
    required StoreModel store,
  }) async =>
      store;
}

class _SpyOrderRepository extends FakeOrderRepository {
  int createOrderCalls = 0;
  Object? errorToThrow;
  String? lastDeliveryType;
  String? lastShippingAddress;
  String? lastBuyerPhone;

  @override
  Future<OrderModel> createOrder({
    required String buyerId,
    required String buyerName,
    required String buyerPhone,
    required String deliveryType,
    required String shippingAddress,
    required List<CartItemModel> items,
    required int subtotal,
    required int shippingCost,
    int discount = 0,
    int otherFee = 0,
    required int totalAmount,
    String? paymentMethod,
    String? notes,
    String? courierCode,
    String? courierServiceCode,
    String? destinationPostalCode,
    String? destinationDistrict,
    double? destinationLatitude,
    double? destinationLongitude,
    String? rateQuoteId,
    String? idempotencyKey,
    String? token,
  }) async {
    createOrderCalls++;
    lastDeliveryType = deliveryType;
    lastShippingAddress = shippingAddress;
    lastBuyerPhone = buyerPhone;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return super.createOrder(
      buyerId: buyerId,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      deliveryType: deliveryType,
      shippingAddress: shippingAddress,
      items: items,
      subtotal: subtotal,
      shippingCost: shippingCost,
      discount: discount,
      otherFee: otherFee,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      notes: notes,
      courierCode: courierCode,
      courierServiceCode: courierServiceCode,
      destinationPostalCode: destinationPostalCode,
      destinationDistrict: destinationDistrict,
      destinationLatitude: destinationLatitude,
      destinationLongitude: destinationLongitude,
      rateQuoteId: rateQuoteId,
      idempotencyKey: idempotencyKey,
      token: token,
    );
  }
}

void main() {
  const goldaUuid = '00000000-0000-0000-0000-000000000068';
  const testProduct = ProductModel(
    id: goldaUuid,
    name: 'Golda Coffee Cappuccino Botol',
    unit: 'botol',
    sellingPrice: 4000,
    costPrice: 3200,
    stock: 20,
    category: 'Minuman',
  );

  late _SpyOrderRepository spyOrderRepo;
  late AuthController authController;
  late CartController cartController;

  setUp(() {
    AuthLocalDataSource().disableAndResetForTesting();
    spyOrderRepo = _SpyOrderRepository();
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();

    AddressController(authController: authController).clearAll();
    cartController = CartController(
      orderRepository: spyOrderRepo,
      productController: ProductController(),
      authController: authController,
    );
    cartController.clearAll();
  });

  tearDown(() {
    cartController.clearAll();
    AddressController().clearAll();
    authController.reset();
    AuthLocalDataSource().disableAndResetForTesting();
  });

  void signInBuyer({
    String name = '24-144 Zakaria Mujur Prasetyo',
    String? phoneNumber = '',
  }) {
    authController.setCurrentUser(
      AuthUser(
        id: 'usr-buyer-tmg88',
        name: name,
        email: 'zakaria@tomugo.test',
        phoneNumber: phoneNumber,
        role: UserRole.buyer,
        isProfileComplete: true,
        token: 'jwt-buyer-tmg88',
      ),
    );
    cartController.addToCart(testProduct, quantity: 2);
  }

  ShippingCheckoutController createTestShippingController({
    String initialDeliveryType = 'store_delivery',
  }) {
    final controller = ShippingCheckoutController(
      initialDeliveryType: initialDeliveryType,
      repository: ShippingRepositoryImpl(
        storeRepository: _FakeStoreRepository(),
        useRemoteShippingApi: false,
      ),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  ScrollController getCheckoutScrollController(WidgetTester tester) {
    final scrollView = tester.widget<SingleChildScrollView>(
      find.byKey(const ValueKey('checkout_scroll_view')),
    );
    return scrollView.controller!;
  }

  bool isEditableFocused(WidgetTester tester, Key fieldKey) {
    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(fieldKey),
        matching: find.byType(EditableText),
      ),
    );
    return editable.focusNode.hasFocus;
  }

  group('CheckoutFormValidator Unit Tests', () {
    test('validates name, phone, delivery vs pickup address, payment, and cart',
        () {
      expect(CheckoutFormValidator.validateRecipientName(''), isNotNull);
      expect(CheckoutFormValidator.validateRecipientName('A'), isNotNull);
      expect(CheckoutFormValidator.validateRecipientName('Zakaria'), isNull);

      expect(CheckoutFormValidator.validateRecipientPhone(''),
          'Nomor telepon wajib diisi');
      expect(CheckoutFormValidator.validateRecipientPhone('08123'),
          'Nomor telepon tidak valid (10-15 digit)');
      expect(CheckoutFormValidator.validateRecipientPhone('0812abc67890'),
          'Nomor telepon hanya boleh berisi angka');
      expect(CheckoutFormValidator.validateRecipientPhone('0812-3456-7890'),
          isNull);
      expect(CheckoutFormValidator.validateRecipientPhone('+62 812 3456 7890'),
          isNull);
      expect(CheckoutFormValidator.normalizePhone('+62 812-3456-7890'),
          '+6281234567890');

      // Pickup TIDAK boleh dipaksa mengisi alamat pengantaran
      expect(
        CheckoutFormValidator.validateDeliveryAddress('', isPickup: true),
        isNull,
      );
      expect(
        CheckoutFormValidator.validateDeliveryAddress('', isPickup: false),
        'Alamat pengantaran wajib diisi',
      );
      expect(
        CheckoutFormValidator.validateDeliveryAddress('Jl. Melati No. 5',
            isPickup: false),
        isNull,
      );

      expect(CheckoutFormValidator.validatePaymentMethod(''), isNotNull);
      expect(CheckoutFormValidator.validatePaymentMethod('cod'), isNotNull);
      expect(CheckoutFormValidator.validatePaymentMethod('qris'), isNull);
      expect(CheckoutFormValidator.validatePaymentMethod('va_bca'), isNull);

      expect(CheckoutFormValidator.validateCartItems(const []), isNotNull);
      expect(
        CheckoutFormValidator.validateCartItems([
          const CartItemModel(product: testProduct, quantity: 1),
        ]),
        isNull,
      );
    });
  });

  group('TMG-88 Checkout Form Validation & Auto-Scroll Widget Tests', () {
    testWidgets(
        '1. Multiple invalid fields saat scrolled ke bawah otomatis scroll ke field invalid pertama (Nama) & fokus tanpa panggil API',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      signInBuyer(name: '', phoneNumber: '');

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPage(
            shippingController: createTestShippingController(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollController = getCheckoutScrollController(tester);
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();

      final bottomOffset = scrollController.offset;
      expect(bottomOffset, greaterThan(200));

      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      // Request checkout dibatalkan
      expect(spyOrderRepo.createOrderCalls, 0);

      // Auto-scroll naik menuju field invalid pertama (Nama Penerima)
      expect(scrollController.offset, lessThan(bottomOffset));
      expect(isEditableFocused(tester, const ValueKey('checkout_name_field')),
          isTrue);
      expect(isEditableFocused(tester, const ValueKey('checkout_phone_field')),
          isFalse);

      // Inline error merah & SnackBar informatif tampil
      expect(find.text('Nama penerima wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
      expect(find.text('Lengkapi nama penerima sebelum melanjutkan.'),
          findsOneWidget);
    });

    testWidgets(
        '2. Nomor HP off-screen invalid memicu auto-scroll + focus, dan perbaikan input langsung hapus error tanpa reset field lain atau auto-submit',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      signInBuyer(name: '24-144 Zakaria Mujur Prasetyo', phoneNumber: '');
      AddressController().setDeliveryMethod(DeliveryMethod.pickup);

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPage(
            shippingController: createTestShippingController(
              initialDeliveryType: 'pickup',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollController = getCheckoutScrollController(tester);
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();

      final bottomOffset = scrollController.offset;
      expect(bottomOffset, greaterThan(200));

      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 0);
      expect(scrollController.offset, lessThan(bottomOffset));
      expect(isEditableFocused(tester, const ValueKey('checkout_phone_field')),
          isTrue);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
      expect(
        find.text('Lengkapi nomor telepon penerima sebelum melanjutkan.'),
        findsOneWidget,
      );

      // Ketik huruf -> error validasi spesifik langsung muncul, input nama tetap terjaga
      await tester.enterText(
        find.byKey(const ValueKey('checkout_phone_field')),
        '0812abc67890',
      );
      await tester.pump();
      expect(
          find.text('Nomor telepon hanya boleh berisi angka'), findsOneWidget);
      expect(find.text('24-144 Zakaria Mujur Prasetyo'), findsOneWidget);
      expect(spyOrderRepo.createOrderCalls, 0);

      // Perbaiki dengan nomor valid -> error langsung hilang & tidak auto-submit
      await tester.enterText(
        find.byKey(const ValueKey('checkout_phone_field')),
        '0812-3456-7890',
      );
      await tester.pump();
      expect(find.text('Nomor telepon wajib diisi'), findsNothing);
      expect(find.text('Nomor telepon hanya boleh berisi angka'), findsNothing);
      expect(find.text('24-144 Zakaria Mujur Prasetyo'), findsOneWidget);
      expect(spyOrderRepo.createOrderCalls, 0);

      // Submit eksplisit setelah valid -> pesanan dibuat dengan nomor HP ternormalisasi
      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 1);
      expect(spyOrderRepo.lastBuyerPhone, '081234567890');
      expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
    });

    testWidgets(
        '3. Delivery mewajibkan alamat (auto-scroll + fokus), sedangkan Pickup tidak pernah memaksa alamat pengantaran',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      signInBuyer(name: 'Siti Aminah', phoneNumber: '081234567890');

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPage(
            shippingController: createTestShippingController(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollController = getCheckoutScrollController(tester);
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();

      // Mode Delivery dengan alamat kosong -> gagal validasi & auto-scroll ke field alamat
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 0);
      expect(
        isEditableFocused(tester, const ValueKey('checkout_address_field')),
        isTrue,
      );
      expect(find.text('Alamat pengantaran wajib diisi'), findsOneWidget);
      expect(
        find.text('Pilih alamat pengiriman terlebih dahulu.'),
        findsOneWidget,
      );

      // Pindah ke Ambil di Toko (Pickup) -> alamat tidak diwajibkan & checkout sukses
      await tester
          .ensureVisible(find.byKey(const ValueKey('checkout_mode_pickup')));
      await tester.tap(find.byKey(const ValueKey('checkout_mode_pickup')));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('checkout_address_field')), findsNothing);

      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 1);
      expect(spyOrderRepo.lastDeliveryType, 'pickup');
      expect(spyOrderRepo.lastShippingAddress, '');
      expect(find.byKey(const ValueKey('order_success_title')), findsOneWidget);
    });

    testWidgets(
        '4. Metode pembayaran kosong/tidak tersedia membatalkan submit, scroll ke section pembayaran TANPA membuka keyboard, dan hilang saat dipilih',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      signInBuyer(name: 'Budi Santoso', phoneNumber: '081234567890');
      AddressController().setDeliveryMethod(DeliveryMethod.pickup);

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPage(
            shippingController: createTestShippingController(
              initialDeliveryType: 'pickup',
            ),
            initialPaymentMethod: '',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fokuskan catatan dulu untuk memastikan error non-text memanggil unfocus()
      await tester
          .ensureVisible(find.byKey(const ValueKey('checkout_notes_field')));
      await tester.tap(find.byKey(const ValueKey('checkout_notes_field')));
      await tester.pump();
      expect(isEditableFocused(tester, const ValueKey('checkout_notes_field')),
          isTrue);

      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 0);
      expect(
        find.byKey(const ValueKey('checkout_payment_validation_error')),
        findsOneWidget,
      );
      // Tidak membuka keyboard pada error non-text
      expect(isEditableFocused(tester, const ValueKey('checkout_name_field')),
          isFalse);
      expect(isEditableFocused(tester, const ValueKey('checkout_phone_field')),
          isFalse);
      expect(isEditableFocused(tester, const ValueKey('checkout_notes_field')),
          isFalse);

      // Pilih QRIS -> error metode pembayaran langsung hilang tanpa auto-submit
      await tester
          .ensureVisible(find.byKey(const ValueKey('payment_card_qris')));
      await tester.tap(find.byKey(const ValueKey('payment_card_qris')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('checkout_payment_validation_error')),
        findsNothing,
      );
      expect(spyOrderRepo.createOrderCalls, 0);
    });

    testWidgets(
        '5. Error validasi server berisi UUID mentah diterjemahkan ramah pengguna tanpa bocor UUID atau membuat pesanan palsu',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      signInBuyer(name: 'Rina Pembeli', phoneNumber: '081234567890');
      AddressController().setDeliveryMethod(DeliveryMethod.pickup);
      spyOrderRepo.errorToThrow = const ClientException(
        message: 'produk dengan ID $goldaUuid tidak ditemukan',
        statusCode: 404,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPage(
            shippingController: createTestShippingController(
              initialDeliveryType: 'pickup',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const ValueKey('submit_order_button')));
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(spyOrderRepo.createOrderCalls, 1);
      expect(find.byKey(const ValueKey('order_success_title')), findsNothing);
      expect(
        find.text(
          'Golda Coffee Cappuccino Botol tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(goldaUuid), findsNothing);
      expect(
        find.byKey(const ValueKey('checkout_cart_validation_error')),
        findsOneWidget,
      );
      expect(cartController.items.length, 1);
    });

    testWidgets(
        '6. Layar kecil (320x568), keyboard terbuka (viewInsets 280), dan font scaling 1.3x tetap bebas overflow dan auto-scroll bekerja mulus',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      signInBuyer(name: 'Zakaria', phoneNumber: '');
      AddressController().setDeliveryMethod(DeliveryMethod.pickup);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              viewInsets: EdgeInsets.only(bottom: 280),
              textScaler: TextScaler.linear(1.3),
            ),
            child: CheckoutPage(
              shippingController: createTestShippingController(
                initialDeliveryType: 'pickup',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollController = getCheckoutScrollController(tester);
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();

      final bottomOffset = scrollController.offset;
      await tester.tap(find.byKey(const ValueKey('submit_order_button')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(spyOrderRepo.createOrderCalls, 0);
      expect(scrollController.offset, lessThan(bottomOffset));
      expect(isEditableFocused(tester, const ValueKey('checkout_phone_field')),
          isTrue);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
    });
  });
}
