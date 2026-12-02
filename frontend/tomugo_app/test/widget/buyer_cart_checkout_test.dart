import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/checkout_page.dart';
import 'package:tomugo_app/presentation/pages/checkout/payment_instruction_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';

void main() {
  group('TMG-57 / TMG-54: Cart & Checkout Widget Test Suite', () {
    late CartController cartController;
    late AuthController authController;
    late ProductController productController;
    late FakeOrderRepository fakeOrderRepository;

    const dummyBuyer = AuthUser(
      id: 'USR-BUYER-TEST',
      name: 'Budi Santoso',
      email: 'budi@tomugo.com',
      phoneNumber: '081234567890',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    const testProduct = ProductModel(
      id: 'PRD-MINYAK-01',
      name: 'Minyak Goreng Sawit 1L',
      unit: '1 liter',
      sellingPrice: 18000,
      costPrice: 15000,
      stock: 12,
      category: 'Sembako',
    );

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      productController = ProductController();
      fakeOrderRepository = FakeOrderRepository();
      ShippingCheckoutController.testDefaultRepository =
          ShippingRepositoryImpl(useRemoteShippingApi: false);

      cartController = CartController(
        orderRepository: fakeOrderRepository,
        productController: productController,
        authController: authController,
      );

      cartController.clearAll();
      authController.setCurrentUser(dummyBuyer);
      GuidedTourController().resetForTesting(autoStartEnabled: false);
    });

    tearDown(() {
      ShippingCheckoutController.testDefaultRepository = null;
      cartController.clearAll();
      fakeOrderRepository.clear();
    });

    Widget createTestApp(Widget home) {
      return MaterialApp(
        onGenerateRoute: AppRouter.generateRoute,
        home: home,
      );
    }

    testWidgets(
        '1. CartPage menampilkan empty state saat keranjang kosong (TMG-118 Frame 03)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const CartPage()));
      await tester.pumpAndSettle();

      expect(find.text('Keranjang Belanja'), findsOneWidget);
      expect(find.text('Keranjang Belanja Masih Kosong'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('start_shopping_button')), findsOneWidget);
      expect(find.text('Mulai Belanja Sekarang'), findsOneWidget);
      expect(find.byKey(const ValueKey('empty_cart_view')), findsOneWidget);
    });

    testWidgets(
        '2. CartPage menampilkan daftar item, subtotal, dan total saat terisi (TMG-118 Frame 02)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      cartController.addToCart(testProduct, quantity: 2);

      await tester.pumpWidget(createTestApp(const CartPage()));
      await tester.pumpAndSettle();

      expect(find.text('Minyak Goreng Sawit 1L'), findsOneWidget);
      expect(find.textContaining('Rp18.000'), findsWidgets);
      expect(find.byKey(const ValueKey('cart_subtotal_PRD-MINYAK-01')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('cart_total_amount_text')), findsOneWidget);
      expect(find.byKey(const ValueKey('proceed_to_checkout_button')),
          findsOneWidget);
    });

    testWidgets(
        '3. Interaksi stepper kuantitas di CartPage memperbarui subtotal',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      cartController.addToCart(testProduct, quantity: 1);

      await tester.pumpWidget(createTestApp(const CartPage()));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);

      // Tap tambah
      final incBtn = find.byKey(const ValueKey('cart_increment_PRD-MINYAK-01'));
      await tester.tap(incBtn);
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);
      expect(cartController.itemCount, equals(2));
      expect(cartController.totalAmount, equals(36000));
    });

    testWidgets(
        '4. CheckoutPage menampilkan ringkasan belanja, opsi pengiriman, dan checkout menghasilkan status Menunggu Pembayaran',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      cartController.addToCart(testProduct, quantity: 2);

      await tester.pumpWidget(createTestApp(const CheckoutPage()));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Pesanan'), findsOneWidget);
      expect(find.text('Informasi Penerima'), findsOneWidget);
      expect(find.text('Metode Pengambilan / Pengiriman'), findsOneWidget);
      expect(find.textContaining('Ringkasan Belanja'), findsOneWidget);
      expect(find.textContaining('Minyak Goreng Sawit 1L'), findsOneWidget);

      // Form alamat
      final addressField = find.byKey(const ValueKey('checkout_address_field'));
      await tester.enterText(addressField, 'Jl. Mawar No. 12 Desa Sumberrejo');
      await tester.pumpAndSettle();

      // Tap Buat Pesanan
      final submitBtn = find.byKey(const ValueKey('submit_order_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Layar Konfirmasi Berhasil dengan status resmi "Menunggu Pembayaran"
      expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(find.byKey(const ValueKey('order_status_badge')), findsOneWidget);
      expect(cartController.isEmpty, isTrue);
    });

    testWidgets(
        '5. BuyerMainScreen: Tombol keranjang di AppBar membuka CartPage melalui rute resmi /cart (TMG-54)',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const BuyerMainScreen()));
      await tester.pumpAndSettle();

      final cartBtn = find.byKey(const ValueKey('home_cart_badge_btn'));
      expect(cartBtn, findsOneWidget);

      await tester.tap(cartBtn);
      await tester.pumpAndSettle();

      expect(find.text('Keranjang Belanja'), findsOneWidget);
      expect(find.byType(CartPage), findsOneWidget);
    });

    testWidgets(
        '6. Alur lengkap: Tambah produk di katalog -> CartPage -> CheckoutPage -> Pesanan Menunggu Pembayaran',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const BuyerMainScreen()));
      await tester.pumpAndSettle();

      // Tambah item ke keranjang secara programatik/controller
      cartController.addToCart(testProduct, quantity: 2);
      await tester.pumpAndSettle();

      // Badge keranjang harus menunjukkan kuantitas 2
      expect(find.text('2'), findsWidgets);

      // Buka CartPage melalui AppBar
      final cartBtn = find.byKey(const ValueKey('home_cart_badge_btn'));
      await tester.tap(cartBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CartPage), findsOneWidget);
      expect(find.text('Minyak Goreng Sawit 1L'), findsOneWidget);
      expect(find.byKey(const ValueKey('proceed_to_checkout_button')),
          findsOneWidget);

      // Klik Checkout
      await tester
          .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
      await tester.pumpAndSettle();

      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.text('Konfirmasi Pesanan'), findsOneWidget);

      // Isi alamat pengantaran (karena alamat awal tidak lagi dummy)
      final addressField = find.byKey(const ValueKey('checkout_address_field'));
      await tester.ensureVisible(addressField);
      await tester.enterText(addressField, 'Jl. Melati No. 8 Desa Kamal');
      await tester.pumpAndSettle();

      // Submit pesanan
      final submitBtn = find.byKey(const ValueKey('submit_order_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(cartController.isEmpty, isTrue);

      // Klik Instruksi Pembayaran
      final payBtn =
          find.byKey(const ValueKey('open_payment_instructions_button'));
      expect(payBtn, findsOneWidget);
      await tester.tap(payBtn);
      await tester.pumpAndSettle();

      expect(find.byType(PaymentInstructionPage), findsOneWidget);
      expect(find.text('Instruksi Pembayaran'), findsOneWidget);
      expect(find.textContaining('Menunggu Pembayaran'), findsWidgets);
    });

    testWidgets('7. CartPage: Kosongkan keranjang melalui tombol Hapus Semua',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      cartController.addToCart(testProduct, quantity: 3);

      await tester.pumpWidget(createTestApp(const CartPage()));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Semua'), findsOneWidget);
      await tester.tap(find.text('Hapus Semua'));
      await tester.pumpAndSettle();

      expect(find.text('Kosongkan Keranjang?'), findsOneWidget);
      await tester.tap(find.text('Kosongkan'));
      await tester.pumpAndSettle();

      expect(cartController.isEmpty, isTrue);
      expect(find.text('Keranjang Belanja Masih Kosong'), findsOneWidget);
    });
  });
}
