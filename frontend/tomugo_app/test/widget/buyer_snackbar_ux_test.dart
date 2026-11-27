import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/cart/cart_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/buyer_product_card.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/product_detail_bottom_sheet.dart';
import 'package:tomugo_app/presentation/widgets/cart_feedback_snackbar.dart';
import 'package:tomugo_app/presentation/widgets/login_gate_bottom_sheet.dart';

void main() {
  late AuthController authController;
  late CartController cartController;
  late ProductController productController;
  late GuidedTourController tourController;

  const sampleProduct = ProductModel(
    id: 'PRD-SNACK-001',
    name: 'Minyak Goreng Bimoli 1L',
    category: 'Sembako',
    unit: '1L',
    costPrice: 16000,
    sellingPrice: 19000,
    stock: 2,
  );

  const secondProduct = ProductModel(
    id: 'PRD-SNACK-002',
    name: 'Gula Pasir Gulaku 1kg',
    category: 'Sembako',
    unit: '1kg',
    costPrice: 14000,
    sellingPrice: 17500,
    stock: 5,
  );

  const outOfStockProduct = ProductModel(
    id: 'PRD-SNACK-003',
    name: 'Beras Habis 5kg',
    category: 'Sembako',
    unit: '5kg',
    costPrice: 60000,
    sellingPrice: 72000,
    stock: 0,
  );

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    authController.setCurrentUser(const AuthUser(
      id: 'usr-buyer-snackbar',
      email: 'buyer@tomugo.com',
      name: 'Rina Pembeli',
      role: UserRole.buyer,
      isProfileComplete: true,
    ));

    productController = ProductController();
    productController.resetDefaultProducts();
    productController.addProduct(sampleProduct);
    productController.addProduct(secondProduct);

    cartController = CartController();
    cartController.clearAll();

    tourController = GuidedTourController();
    tourController.resetForTesting(autoStartEnabled: false);
  });

  tearDown(() {
    cartController.clearAll();
    tourController.resetForTesting(autoStartEnabled: false);
  });

  void configureMobileViewport(
    WidgetTester tester, {
    Size size = const Size(412, 915),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildApp({required Widget home}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      scaffoldMessengerKey: CartFeedbackSnackBar.messengerKey,
      navigatorObservers: [SnackBarRouteDismissObserver()],
      onGenerateRoute: AppRouter.generateRoute,
      home: home,
    );
  }

  group('Buyer Cart Feedback SnackBar UX', () {
    testWidgets(
      '1. Tambah ke keranjang berhasil menampilkan snackbar ringkas floating di atas bottom navbar dan hilang otomatis (~2.5s)',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(buildApp(home: const BuyerMainScreen()));
        await tester.pumpAndSettle();

        final addBtn =
            find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        // Tepat 1 snackbar sukses tampil dengan pesan & aksi Lihat Keranjang
        final snackBarFinder =
            find.byKey(const ValueKey('buyer_cart_added_snackbar'));
        expect(snackBarFinder, findsOneWidget);
        expect(find.text('Barang ditambahkan ke keranjang'), findsOneWidget);
        expect(find.text('Lihat Keranjang'), findsOneWidget);

        // Verifikasi perilaku floating, persist == false, dan durasi 2–3 detik
        final snackBarWidget = tester.widget<SnackBar>(snackBarFinder);
        expect(snackBarWidget.behavior, SnackBarBehavior.floating);
        expect(snackBarWidget.persist, isFalse);
        expect(
          snackBarWidget.duration.inMilliseconds,
          inInclusiveRange(2000, 3000),
        );

        // Verifikasi tinggi ringkas dan berada di atas bottom navigation bar
        final snackBarRect = tester.getRect(snackBarFinder);
        final bottomNavRect = tester.getRect(
          find.byKey(const ValueKey('buyer_bottom_navigation_bar')),
        );
        expect(snackBarRect.height, lessThanOrEqualTo(80));
        expect(snackBarRect.bottom, lessThanOrEqualTo(bottomNavRect.top));

        // Verifikasi hilang otomatis setelah durasi selesai (expiry test)
        await tester.pump(const Duration(milliseconds: 2700));
        await tester.pumpAndSettle();

        expect(find.text('Barang ditambahkan ke keranjang'), findsNothing);
        expect(snackBarFinder, findsNothing);
      },
    );

    testWidgets(
      '2. Penambahan gagal (batas stok) hanya menampilkan snackbar error tanpa aksi Lihat Keranjang',
      (tester) async {
        configureMobileViewport(tester);

        // Isi keranjang hingga batas stok maksimal (stock = 2)
        cartController.addToCart(sampleProduct, quantity: 2);

        await tester.pumpWidget(
          buildApp(
            home: Scaffold(
              body: SizedBox(
                width: 190,
                height: 290,
                child: BuyerProductCard(
                  product: sampleProduct,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tekan tombol '+' melebihi batas stok
        await tester.tap(
          find.byKey(ValueKey('card_increment_${sampleProduct.id}')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const ValueKey('buyer_cart_error_snackbar')),
          findsOneWidget,
        );
        expect(find.textContaining('Maksimal stok tercapai'), findsOneWidget);
        expect(find.text('Barang ditambahkan ke keranjang'), findsNothing);
        expect(find.text('Lihat Keranjang'), findsNothing);

        // Hilang otomatis
        await tester.pump(const Duration(milliseconds: 2700));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('buyer_cart_error_snackbar')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '3. ProductDetailBottomSheet menampilkan snackbar error saat gagal (stok habis) dan tidak menampilkan Lihat Keranjang',
      (tester) async {
        configureMobileViewport(tester);

        // Produk masih memiliki stock 1 di snapshot, tetapi sudah 1 di keranjang sehingga gagal saat ditambah 1 lagi
        const singleStockProduct = ProductModel(
          id: 'PRD-LIMIT-1',
          name: 'Kecap Manis 200ml',
          category: 'Bumbu',
          unit: 'Botol',
          costPrice: 8000,
          sellingPrice: 10000,
          stock: 1,
        );
        productController.addProduct(singleStockProduct);
        cartController.addToCart(singleStockProduct, quantity: 1);

        await tester.pumpWidget(
          buildApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      ProductDetailBottomSheet.show(ctx, singleStockProduct),
                  child: const Text('Buka Detail'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('add_to_cart_sheet_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('buyer_cart_error_snackbar')),
          findsOneWidget,
        );
        expect(find.text('Lihat Keranjang'), findsNothing);
        expect(find.text('Barang ditambahkan ke keranjang'), findsNothing);
      },
    );

    testWidgets(
      '4. Aksi Lihat Keranjang membuka CartPage dan menutup snackbar tanpa tertinggal',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(buildApp(home: const BuyerMainScreen()));
        await tester.pumpAndSettle();

        final addBtn =
            find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Lihat Keranjang'), findsOneWidget);

        await tester.tap(find.text('Lihat Keranjang'));
        await tester.pumpAndSettle();

        // Berpindah ke CartPage dan snackbar sudah hilang
        expect(find.byType(CartPage), findsOneWidget);
        expect(find.text('Barang ditambahkan ke keranjang'), findsNothing);
      },
    );

    testWidgets(
      '5. Tambah produk berulang tidak menumpuk banyak snackbar',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(buildApp(home: const BuyerMainScreen()));
        await tester.pumpAndSettle();

        final addFirst =
            find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}'));
        final addSecond =
            find.byKey(ValueKey('add_to_cart_btn_${secondProduct.id}'));

        await tester.ensureVisible(addFirst);
        await tester.tap(addFirst);
        await tester.pump(const Duration(milliseconds: 150));

        await tester.ensureVisible(addSecond);
        await tester.tap(addSecond);
        await tester.pumpAndSettle();

        // Hanya 1 snackbar tampil (tidak menumpuk)
        expect(find.byType(SnackBar), findsOneWidget);
        expect(cartController.itemCount, 2);

        // Setelah durasi 1 snackbar selesai, tidak ada antrean snackbar kedua yang muncul
        await tester.pump(const Duration(milliseconds: 2700));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      '6. Berpindah tab ke Profil atau halaman lain langsung membersihkan snackbar',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(buildApp(home: const BuyerMainScreen()));
        await tester.pumpAndSettle();

        final addBtn =
            find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Barang ditambahkan ke keranjang'), findsOneWidget);

        // Pindah tab ke Profil -> snackbar tidak tertinggal
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Barang ditambahkan ke keranjang'), findsNothing);
      },
    );

    testWidgets(
      '7. Produk stok kosong tidak bisa ditambahkan dan tidak memunculkan snackbar sukses',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(
          buildApp(
            home: Scaffold(
              body: SizedBox(
                width: 190,
                height: 290,
                child: BuyerProductCard(
                  product: outOfStockProduct,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Stok Kosong'), findsOneWidget);
        expect(
          find.byKey(ValueKey('add_to_cart_btn_${outOfStockProduct.id}')),
          findsNothing,
        );
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      '8. ProductDetailBottomSheet sukses tambah menampilkan snackbar dan aksi Lihat Keranjang membuka CartPage',
      (tester) async {
        configureMobileViewport(tester);

        await tester.pumpWidget(
          buildApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      ProductDetailBottomSheet.show(ctx, sampleProduct),
                  child: const Text('Buka Detail'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('add_to_cart_sheet_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('buyer_cart_added_snackbar')),
          findsOneWidget,
        );
        expect(find.text('Lihat Keranjang'), findsOneWidget);

        await tester.tap(find.text('Lihat Keranjang'));
        await tester.pumpAndSettle();
        expect(find.byType(CartPage), findsOneWidget);
      },
    );

    testWidgets(
      '9. Guest dapat menambah + Keranjang lokal, buka CartPage via snackbar, lalu LoginGate muncul saat Checkout (TMG-88)',
      (tester) async {
        configureMobileViewport(tester);
        authController.reset();
        expect(authController.isAuthenticated, isFalse);

        await tester.pumpWidget(
          buildApp(
            home: Scaffold(
              body: SizedBox(
                width: 190,
                height: 290,
                child: BuyerProductCard(
                  product: sampleProduct,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(ValueKey('add_to_cart_btn_${sampleProduct.id}')),
        );
        await tester.pumpAndSettle();

        // Tidak memaksa login saat memilih item di katalog
        expect(find.byType(LoginGateBottomSheet), findsNothing);
        expect(cartController.itemCount, 1);
        expect(
          find.byKey(const ValueKey('buyer_cart_added_snackbar')),
          findsOneWidget,
        );

        await tester.tap(find.text('Lihat Keranjang'));
        await tester.pumpAndSettle();

        expect(find.byType(CartPage), findsOneWidget);
        expect(
          find.byKey(const ValueKey('buyer_cart_added_snackbar')),
          findsNothing,
        );

        // Menekan Checkout memicu LoginGateBottomSheet
        await tester
            .tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginGateBottomSheet), findsOneWidget);
      },
    );
  });
}
