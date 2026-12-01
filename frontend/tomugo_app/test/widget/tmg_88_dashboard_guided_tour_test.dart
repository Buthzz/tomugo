import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/guided_tour_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/widgets/cart_feedback_snackbar.dart';
import 'package:tomugo_app/presentation/widgets/dashboard_guided_tour_card.dart';

void main() {
  late AuthController authController;
  late ProductController productController;
  late PosController posController;
  late CartController cartController;
  late GuidedTourController tourController;

  const sampleProduct = ProductModel(
    id: 'PRD-DASH-GUIDE-001',
    name: 'Beras Pulen 5kg',
    category: 'Sembako',
    unit: '5 kg',
    costPrice: 60000,
    sellingPrice: 72000,
    stock: 15,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();

    productController = ProductController();
    productController.resetDefaultProducts();
    productController.addProduct(sampleProduct);

    posController = PosController();
    posController.resetDemoData();

    cartController = CartController();
    cartController.clearAll();

    tourController = GuidedTourController();
    tourController.resetForTesting(
      storage: SharedPreferencesTourStorage(),
      autoStartEnabled: false,
    );
  });

  tearDown(() {
    posController.resetDemoData();
    cartController.clearAll();
    authController.reset();
    tourController.resetForTesting(autoStartEnabled: false);
  });

  void configureViewport(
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

  Widget buildApp(
    Widget home, {
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      scaffoldMessengerKey: CartFeedbackSnackBar.messengerKey,
      navigatorObservers: [SnackBarRouteDismissObserver()],
      onGenerateRoute: AppRouter.generateRoute,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home,
    );
  }

  group('TMG-88 Dashboard Guided Tour Access Across All Roles', () {
    testWidgets(
      '1. Guest: kartu Panduan Penggunaan tampil kompak di atas katalog, mendukung klik, next, previous, finish, reopen & skip',
      (tester) async {
        configureViewport(tester);
        expect(authController.isAuthenticated, isFalse);

        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();

        final cardFinder =
            find.byKey(const ValueKey('dashboard_guided_tour_card'));
        expect(cardFinder, findsOneWidget);
        expect(find.text('Panduan Penggunaan'), findsOneWidget);
        expect(
          find.text(DashboardGuidedTourCard.descriptionForRole(TourRole.guest)),
          findsOneWidget,
        );
        expect(find.text('Lihat Panduan'), findsOneWidget);
        expect(find.byIcon(Icons.explore_outlined), findsOneWidget);

        // Pastikan kartu diletakkan sebelum katalog & katalog tetap nyaman terlihat
        final cardRect = tester.getRect(cardFinder);
        final catalogHeaderRect = tester.getRect(find.text('Katalog Barang'));
        expect(cardRect.bottom, lessThan(catalogHeaderRect.top));
        expect(cardRect.height, lessThan(80));
        expect(find.text('Minyak Goreng'), findsOneWidget);

        // Klik kartu untuk memulai tour Guest (3 langkah)
        await tester
            .tap(find.byKey(const ValueKey('dashboard_guided_tour_action')));
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.guest);
        expect(find.text('Langkah 1 dari 3'), findsOneWidget);

        // Next -> Previous -> Next -> Next -> Selesai
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 3'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 1 dari 3'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 3 dari 3'), findsOneWidget);
        expect(find.text('Selesai'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
        expect(
          tourController.hasCompleted(userKey: 'guest', role: TourRole.guest),
          isTrue,
        );

        // Reopen dari dashboard lalu Skip
        await tester
            .tap(find.byKey(const ValueKey('dashboard_guided_tour_action')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(find.text('Langkah 1 dari 3'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
      },
    );

    testWidgets(
      '2. Buyer: kartu dashboard berbagi state tunggal dengan Profil, tidak auto-start ulang setelah restart, & dapat dibuka ulang kapan saja',
      (tester) async {
        configureViewport(tester);
        const buyerUser = AuthUser(
          id: 'usr-buyer-dash-guide',
          email: 'pembeli@tomugo.test',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        );
        authController.setCurrentUser(buyerUser);

        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();

        expect(
          find.text(DashboardGuidedTourCard.descriptionForRole(TourRole.buyer)),
          findsOneWidget,
        );

        // Buka panduan dari Dashboard Buyer (7 langkah: katalog, keranjang, checkout, pesanan, profil)
        await tester
            .tap(find.byKey(const ValueKey('dashboard_guided_tour_action')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);
        expect(find.text('Langkah 1 dari 7'), findsOneWidget);

        // Lewati dan pastikan status tersimpan di state tunggal
        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
        expect(
          tourController.hasCompleted(
            userKey: 'usr-buyer-dash-guide',
            role: TourRole.buyer,
          ),
          isTrue,
        );

        // Simulasikan restart aplikasi dengan autoStartEnabled: true -> tidak auto-start lagi
        await tester.pumpWidget(const SizedBox.shrink());
        tourController.resetForTesting(
          storage: SharedPreferencesTourStorage(),
          autoStartEnabled: true,
        );
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Akses ulang dari Profil masih tersedia dan memakai controller yang sama
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        final profileReplay =
            find.byKey(const ValueKey('profile_guided_tour_tile'));
        await tester.scrollUntilVisible(profileReplay, 120);
        await tester.tap(profileReplay);
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);

        // Logout menghentikan tour aktif
        final logoutFuture = authController.logout();
        await tester.pump(const Duration(milliseconds: 200));
        await logoutFuture;
        expect(tourController.isActive, isFalse);
      },
    );

    testWidgets(
      '3. Kasir: kartu tampil dekat akses POS tanpa mengganggu tombol transaksi, tidak auto-start saat transaksi aktif, & mendukung next/prev/finish',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-dash-guide',
          email: 'kasir@tomugo.test',
          name: 'Dewi Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));

        // Simulasikan transaksi POS sedang aktif -> auto-start tidak boleh berjalan
        tourController.setAutoStartEnabled(true);
        posController.addToCart(sampleProduct);

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 1)));
        await tester.pumpAndSettle();

        expect(tourController.isActive, isFalse);
        expect(find.byKey(const ValueKey('dashboard_guided_tour_card')),
            findsOneWidget);
        expect(
          find.text(
              DashboardGuidedTourCard.descriptionForRole(TourRole.cashier)),
          findsOneWidget,
        );
        // Tombol transaksi utama (Pesanan & Bayar & Tambah) tetap utuh dan tidak tertutup
        expect(find.byKey(const ValueKey('pos_pesanan_masuk_button')),
            findsOneWidget);
        expect(find.text('Bayar'), findsOneWidget);

        // Kosongkan keranjang POS lalu buka panduan manual dari kartu dashboard POS
        posController.clearCart();
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const ValueKey('dashboard_guided_tour_action')));
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.cashier);
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);

        // Next -> Previous -> Selesaikan semua 6 langkah
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 6'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);

        for (int i = 0; i < 6; i++) {
          await tester
              .tap(find.byKey(const ValueKey('guided_tour_next_button')));
          await tester.pumpAndSettle();
        }
        expect(tourController.isActive, isFalse);
        // Kembali ke tab POS Kasir setelah selesai
        expect(find.text('Kasir Toko (POS)'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Owner: kartu tampil di dekat ringkasan tanpa menutupi Buka Kasir, menjalankan 6 langkah Owner, & konsisten saat ganti role',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-dash-guide',
          email: 'owner@tomugo.test',
          name: 'Ibu Muttoyah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 0)));
        await tester.pumpAndSettle();

        final bukaKasirFinder = find.text('Buka Kasir');
        final cardFinder =
            find.byKey(const ValueKey('dashboard_guided_tour_card'));
        expect(bukaKasirFinder, findsOneWidget);
        expect(cardFinder, findsOneWidget);
        expect(
          find.text(DashboardGuidedTourCard.descriptionForRole(TourRole.owner)),
          findsOneWidget,
        );

        // Buka Kasir tetap di atas dan tidak tertutup kartu panduan
        final bukaKasirRect = tester.getRect(bukaKasirFinder);
        final cardRect = tester.getRect(cardFinder);
        expect(bukaKasirRect.bottom, lessThan(cardRect.top));

        // Klik panduan dari dashboard Owner
        await tester
            .tap(find.byKey(const ValueKey('dashboard_guided_tour_action')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.owner);
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);
        expect(find.text('Dashboard Ringkasan'), findsOneWidget);

        // Next -> Previous -> Skip
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 6'), findsOneWidget);
        expect(find.text('Kelola Produk'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Pastikan tombol Mode Uji tidak tampil di header, lalu beralih sesi ke Kasir
        expect(find.byTooltip('Mode Uji'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-dash-switch',
          email: 'kasir@tomugo.com',
          name: 'Dewi (Kasir Toko)',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));
        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 1)));
        await tester.pumpAndSettle();

        expect(authController.userRole, UserRole.cashier);
        expect(
          find.text(
              DashboardGuidedTourCard.descriptionForRole(TourRole.cashier)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '5. Responsif tanpa RenderFlex overflow di layar sempit (320x568) dengan font scaling 1.4x pada Guest, Kasir, dan Owner',
      (tester) async {
        configureViewport(tester, size: const Size(320, 568));

        // 1. Guest
        await tester.pumpWidget(
          buildApp(const BuyerMainScreen(), textScale: 1.4),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('dashboard_guided_tour_card')),
            findsOneWidget);

        // 2. Kasir
        await tester.pumpWidget(const SizedBox.shrink());
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-small',
          email: 'kasir.small@tomugo.test',
          name: 'Kasir Kecil',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));
        await tester.pumpWidget(
          buildApp(const OwnerMainScreen(initialIndex: 1), textScale: 1.4),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Kasir Toko (POS)'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(
            const ValueKey('dashboard_guided_tour_card'),
            skipOffstage: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('dashboard_guided_tour_card')),
            findsOneWidget);

        // 3. Owner
        await tester.pumpWidget(const SizedBox.shrink());
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-small',
          email: 'owner.small@tomugo.test',
          name: 'Owner Kecil',
          role: UserRole.owner,
          isProfileComplete: true,
        ));
        await tester.pumpWidget(
          buildApp(
            const OwnerMainScreen(
              key: ValueKey('owner_small_dash_guide'),
              initialIndex: 0,
            ),
            textScale: 1.4,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('dashboard_guided_tour_card')),
            findsOneWidget);
      },
    );
  });
}
