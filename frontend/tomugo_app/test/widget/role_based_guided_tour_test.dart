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
import 'package:tomugo_app/presentation/widgets/guided_tour_overlay.dart';
import 'package:tomugo_app/presentation/widgets/guided_tour_scope.dart';

void main() {
  late AuthController authController;
  late ProductController productController;
  late PosController posController;
  late CartController cartController;
  late GuidedTourController tourController;

  const sampleProduct = ProductModel(
    id: 'PRD-TOUR-001',
    name: 'Minyak Goreng 1L',
    category: 'Sembako',
    unit: '1L',
    costPrice: 15000,
    sellingPrice: 18500,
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
      autoStartEnabled: true,
    );
  });

  tearDown(() {
    posController.resetDemoData();
    cartController.clearAll();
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
    bool disableAnimations = false,
    double textScale = 1.0,
    EdgeInsets padding = EdgeInsets.zero,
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
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
            padding: padding,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home,
    );
  }

  group('Role-Based Guided Tour TOMUGO', () {
    testWidgets(
      '1. Guest pertama kali hanya mendapat panduan katalog publik (3 langkah) tanpa meminta autentikasi',
      (tester) async {
        configureViewport(tester);
        // Sesi unauthenticated (Guest)
        expect(authController.isAuthenticated, isFalse);

        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.guest);
        expect(find.text('Langkah 1 dari 3'), findsOneWidget);
        expect(find.text('Panduan Tamu'), findsOneWidget);
        expect(find.text('Cari Produk Lebih Cepat'), findsOneWidget);
        // Tidak pernah menampilkan langkah privat atau langkah Owner
        expect(find.text('Pantau Pesanan Saya'), findsNothing);
        expect(find.text('Laporan Penjualan'), findsNothing);

        // Navigasi Lanjut -> Kembali -> Lanjut -> Selesai
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 3'), findsOneWidget);
        expect(find.byKey(const ValueKey('guided_tour_back_button')),
            findsOneWidget);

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
        // Guest tetap unauthenticated (tidak dipaksa login)
        expect(authController.isAuthenticated, isFalse);

        // Membuka ulang BuyerMainScreen tidak memunculkan tour lagi
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
        expect(find.byKey(const ValueKey('guided_tour_progress_label')),
            findsNothing);
      },
    );

    testWidgets(
      '2. Tour pertama kali Pembeli (7 langkah), berpindah tab, dan dapat dilewati lalu dibuka kembali dari Profil',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-tour-1',
          email: 'pembeli1@gmail.com',
          name: 'Rina Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);
        expect(find.text('Langkah 1 dari 7'), findsOneWidget);
        expect(find.text('Cari Produk'), findsOneWidget);

        // Lewati tour
        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
        expect(
          tourController.hasCompleted(
            userKey: 'usr-buyer-tour-1',
            role: TourRole.buyer,
          ),
          isTrue,
        );

        // Buka kembali lewat Profil -> Panduan Penggunaan
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        final replayTile =
            find.byKey(const ValueKey('profile_guided_tour_tile'));
        await tester.scrollUntilVisible(replayTile, 120);
        await tester.tap(replayTile);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);
        expect(find.text('Langkah 1 dari 7'), findsOneWidget);

        // Jalankan hingga langkah 7 untuk memastikan transisi tab Beranda -> Profil aman
        for (int i = 0; i < 6; i++) {
          await tester
              .tap(find.byKey(const ValueKey('guided_tour_next_button')));
          await tester.pumpAndSettle();
        }
        expect(find.text('Langkah 7 dari 7'), findsOneWidget);
        expect(find.text('Kelola Profil & Alamat'), findsOneWidget);
        expect(find.text('Selesai'), findsOneWidget);

        // Selesaikan tour
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);
        // Role tidak pernah berubah
        expect(authController.userRole, UserRole.buyer);
      },
    );

    testWidgets(
      '3. Tour pertama kali Kasir (6 langkah) sesuai menu kasir tanpa menampilkan fitur Owner',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-tour-1',
          email: 'kasir@tomugo.com',
          name: 'Dewi Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 1)));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.cashier);
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);
        expect(find.text('Beranda Kasir'), findsOneWidget);

        final seenTitles = <String>[];
        for (int i = 0; i < 6; i++) {
          final titleWidget = tester.widget<Text>(
            find.byKey(const ValueKey('guided_tour_step_title')),
          );
          seenTitles.add(titleWidget.data ?? '');
          await tester
              .tap(find.byKey(const ValueKey('guided_tour_next_button')));
          await tester.pumpAndSettle();
        }

        expect(seenTitles, contains('Beranda Kasir'));
        expect(seenTitles, contains('Cari & Pilih Produk POS'));
        expect(seenTitles, contains('Konfirmasi Pesanan Online'));
        // Tidak pernah memuat langkah Owner
        expect(seenTitles, isNot(contains('Laporan Penjualan')));
        expect(seenTitles, isNot(contains('Pengaturan Kasir')));
        expect(tourController.isActive, isFalse);
        expect(authController.userRole, UserRole.cashier);
      },
    );

    testWidgets(
      '4. Tour pertama kali Owner (6 langkah) menyorot seluruh fitur utama Owner',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-tour-1',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttoyah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 0)));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.owner);
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);
        expect(find.text('Dashboard Ringkasan'), findsOneWidget);

        final seenTitles = <String>[];
        for (int i = 0; i < 6; i++) {
          final titleWidget = tester.widget<Text>(
            find.byKey(const ValueKey('guided_tour_step_title')),
          );
          seenTitles.add(titleWidget.data ?? '');
          await tester
              .tap(find.byKey(const ValueKey('guided_tour_next_button')));
          await tester.pumpAndSettle();
        }

        expect(
            seenTitles,
            equals([
              'Dashboard Ringkasan',
              'Kelola Produk',
              'Kelola Stok',
              'Pantau Transaksi & Pesanan',
              'Laporan Penjualan',
              'Pengaturan Kasir',
            ]));
        expect(tourController.isActive, isFalse);
        expect(authController.userRole, UserRole.owner);
      },
    );

    testWidgets(
      '5. Logout lalu login ulang mempertahankan status selesai per pengguna & versi, serta isolasi pengguna lain',
      (tester) async {
        configureViewport(tester);

        const buyerA = AuthUser(
          id: 'usr-buyer-a',
          email: 'buyer.a@gmail.com',
          name: 'Pembeli A',
          role: UserRole.buyer,
          isProfileComplete: true,
        );
        const buyerB = AuthUser(
          id: 'usr-buyer-b',
          email: 'buyer.b@gmail.com',
          name: 'Pembeli B',
          role: UserRole.buyer,
          isProfileComplete: true,
        );

        // Buyer A login dan lewati tour
        authController.setCurrentUser(buyerA);
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);

        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Logout Buyer A
        final logoutA = authController.logout();
        await tester.pump(const Duration(milliseconds: 200));
        await logoutA;
        await tester.pumpWidget(const SizedBox.shrink());

        // Simulasikan restart memori controller dengan SharedPreferences yang sama
        tourController.resetForTesting(
          storage: SharedPreferencesTourStorage(),
          autoStartEnabled: true,
        );

        // Buyer A login ulang -> tour TIDAK muncul lagi
        authController.setCurrentUser(buyerA);
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Buyer B login pertama kali -> tour MUNCUL untuk Buyer B
        final logoutA2 = authController.logout();
        await tester.pump(const Duration(milliseconds: 200));
        await logoutA2;
        await tester.pumpWidget(const SizedBox.shrink());
        authController.setCurrentUser(buyerB);
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(tourController.activeUserKey, 'usr-buyer-b');

        // Versi tour baru (v2) dapat memicu panduan baru untuk Buyer A
        tourController.stopActiveSession();
        authController.setCurrentUser(buyerA);
        final startedV2 = await tourController.maybeAutoStart(
          allowedShellRoles: const {TourRole.buyer},
          version: 'v2',
        );
        expect(startedV2, isTrue);
      },
    );

    testWidgets(
      '6. Ganti role pada Mode Uji menghentikan tour lama dan menjalankan tour role baru tanpa bocor',
      (tester) async {
        configureViewport(tester);

        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-001',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttoyah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 0)));
        await tester.pumpAndSettle();
        expect(tourController.activeRole, TourRole.owner);

        // Lewati tour Owner terlebih dahulu, lalu beralih sesi ke akun Kasir (login akun lain)
        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Mode Uji'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-001',
          email: 'kasir@tomugo.com',
          name: 'Dewi (Kasir Toko)',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));
        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 1)));
        await tester.pumpAndSettle();

        // Kini berada pada role Kasir dan menampilkan tour Kasir (bukan Owner)
        expect(authController.userRole, UserRole.cashier);
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.cashier);
        expect(find.text('Panduan Kasir'), findsOneWidget);
      },
    );

    testWidgets(
      '7. Tour tidak memblokir aplikasi saat pengguna sedang melakukan transaksi POS aktif',
      (tester) async {
        configureViewport(tester);

        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-busy',
          email: 'kasir@tomugo.com',
          name: 'Dewi Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));

        // Simulasikan transaksi kasir sedang berjalan (item sudah masuk keranjang POS)
        posController.addToCart(sampleProduct);
        expect(posController.totalCartItemCount, 1);

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 1)));
        await tester.pumpAndSettle();

        // Tour TIDAK boleh muncul otomatis mengganggu transaksi
        expect(tourController.isActive, isFalse);
        expect(find.byKey(const ValueKey('guided_tour_progress_label')),
            findsNothing);
      },
    );

    testWidgets(
      '8. Layar kecil (320x568), text scale 1.2x, reduced-motion, dan Semantics tanpa RenderFlex overflow',
      (tester) async {
        configureViewport(tester, size: const Size(320, 568));
        final semanticsHandle = tester.ensureSemantics();

        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-small',
          email: 'small@gmail.com',
          name: 'Pembeli Layar Kecil',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(
          buildApp(
            const BuyerMainScreen(),
            disableAnimations: true,
            textScale: 1.2,
          ),
        );
        await tester.pumpAndSettle();

        // Tidak ada RenderFlex overflow
        expect(tester.takeException(), isNull);
        expect(tourController.isActive, isTrue);

        // Verifikasi tombol besar & semantics screen reader tersedia
        final skipBtn = find.byKey(const ValueKey('guided_tour_skip_button'));
        final nextBtn = find.byKey(const ValueKey('guided_tour_next_button'));
        expect(skipBtn, findsOneWidget);
        expect(nextBtn, findsOneWidget);
        expect(tester.getSize(nextBtn).height, greaterThanOrEqualTo(44));
        expect(
          tester.getSemantics(nextBtn).label,
          contains('Lanjut ke langkah berikutnya'),
        );
        expect(
          tester.getSemantics(skipBtn).label,
          contains('Lewati panduan penggunaan'),
        );

        // Pastikan tooltip tidak terpotong di dalam batas viewport 320x568
        final cardFinder =
            find.byKey(const ValueKey('guided_tour_card_buyer_search'));
        final cardRect = tester.getRect(cardFinder);
        expect(cardRect.left, greaterThanOrEqualTo(0));
        expect(cardRect.right, lessThanOrEqualTo(320));
        expect(cardRect.top, greaterThanOrEqualTo(0));
        expect(cardRect.bottom, lessThanOrEqualTo(568));

        semanticsHandle.dispose();
      },
    );

    testWidgets(
      '9. Target sangat tinggi di layar sempit (320x568) memusatkan tooltip aman di dalam viewport tanpa terpotong',
      (tester) async {
        configureViewport(tester, size: const Size(320, 568));
        final registry = GuidedTourTargetRegistry();

        await tester.pumpWidget(
          buildApp(
            GuidedTourOverlay(
              registry: registry,
              allowedRoles: const {TourRole.guest},
              child: Scaffold(
                body: Builder(
                  builder: (ctx) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 40,
                    ),
                    child: SizedBox(
                      key: GuidedTourScope.keyOf(
                        ctx,
                        TourTargetId.buyerSearchBar,
                      ),
                      width: double.infinity,
                      height: 480,
                      child: const Placeholder(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tourController.startManualReplay(
          allowedShellRoles: const {TourRole.guest},
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final cardFinder =
            find.byKey(const ValueKey('guided_tour_card_guest_search'));
        expect(cardFinder, findsOneWidget);

        final cardRect = tester.getRect(cardFinder);
        expect(cardRect.left, greaterThanOrEqualTo(0));
        expect(cardRect.right, lessThanOrEqualTo(320));
        expect(cardRect.top, greaterThanOrEqualTo(0));
        expect(cardRect.bottom, lessThanOrEqualTo(568));
      },
    );

    testWidgets(
      '10. Guest dapat memutar ulang Panduan Penggunaan dari tab Profil',
      (tester) async {
        configureViewport(tester);
        expect(authController.isAuthenticated, isFalse);

        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);

        // Selesaikan/lewati tour pertama
        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Buka tab Profil (Mode Tamu) dan tekan Panduan Penggunaan
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        final replayTile =
            find.byKey(const ValueKey('profile_guided_tour_tile'));
        await tester.ensureVisible(replayTile);
        await tester.tap(replayTile);
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.guest);
      },
    );

    testWidgets(
      '11. Owner tidak melihat tombol Panduan duplikat di Pengaturan & dapat memutar ulang dari halaman Profil',
      (tester) async {
        configureViewport(tester);
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-settings-replay',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttoyah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester
            .pumpWidget(buildApp(const OwnerMainScreen(initialIndex: 0)));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);

        // Lewati tour awal
        await tester.tap(find.byKey(const ValueKey('guided_tour_skip_button')));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Buka Pengaturan Owner -> tombol Panduan Penggunaan tidak duplikat di Pengaturan
        await tester.tap(find.byTooltip('Pengaturan').first);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('settings_guided_tour_tile')),
          findsNothing,
        );
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // Buka Panduan Penggunaan dari tab Profil Pemilik Toko
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        final profileReplay =
            find.byKey(const ValueKey('profile_guided_tour_tile'));
        await tester.scrollUntilVisible(profileReplay, 120);
        await tester.tap(profileReplay);
        await tester.pumpAndSettle();

        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.owner);
        expect(find.text('Langkah 1 dari 6'), findsOneWidget);
      },
    );

    testWidgets(
      '12. Layar sempit (320x568), SafeArea notch/nav, font scaling 1.5x & navigasi Lanjut/Kembali bebas overflow di semua role',
      (tester) async {
        configureViewport(tester, size: const Size(320, 568));

        // 1. Uji Buyer + SafeArea + textScale 1.5x + Lanjut -> Kembali
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-scale15',
          email: 'scale15@gmail.com',
          name: 'Pembeli Scale',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(
          buildApp(
            const BuyerMainScreen(),
            textScale: 1.5,
            padding: const EdgeInsets.only(top: 32, bottom: 24),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tourController.isActive, isTrue);

        // Lanjut ke langkah 2 lalu Kembali ke langkah 1 (memastikan tombol side-by-side 1.5x aman)
        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('guided_tour_back_button')),
            findsOneWidget);

        final card2 =
            find.byKey(const ValueKey('guided_tour_card_buyer_category'));
        final rect2 = tester.getRect(card2);
        expect(rect2.left, greaterThanOrEqualTo(0));
        expect(rect2.right, lessThanOrEqualTo(320));
        expect(rect2.top, greaterThanOrEqualTo(0));
        expect(rect2.bottom, lessThanOrEqualTo(568));

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Langkah 1 dari 7'), findsOneWidget);

        // 2. Uji Kasir + SafeArea + textScale 1.5x
        tourController.stopActiveSession();
        authController.setCurrentUser(const AuthUser(
          id: 'usr-cashier-scale15',
          email: 'kasir@tomugo.com',
          name: 'Kasir Scale',
          role: UserRole.cashier,
          isProfileComplete: true,
        ));
        await tester.pumpWidget(
          buildApp(
            const OwnerMainScreen(initialIndex: 1),
            textScale: 1.5,
            padding: const EdgeInsets.only(top: 32, bottom: 24),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tourController.activeRole, TourRole.cashier);

        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 3. Uji Owner + SafeArea + textScale 1.5x + Lanjut -> Kembali
        tourController.stopActiveSession();
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-scale15',
          email: 'owner.scale15@tomugo.com',
          name: 'Owner Scale',
          role: UserRole.owner,
          isProfileComplete: true,
        ));
        await tester.pumpWidget(
          buildApp(
            const OwnerMainScreen(
              key: ValueKey('owner_scale15_shell'),
              initialIndex: 0,
            ),
            textScale: 1.5,
            padding: const EdgeInsets.only(top: 32, bottom: 24),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tourController.activeRole, TourRole.owner);

        await tester.tap(find.byKey(const ValueKey('guided_tour_next_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('guided_tour_back_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '13. Akun lama tanpa fitur baru tidak auto-start tour namun tetap bisa dibuka manual dari Profil',
      (tester) async {
        configureViewport(tester);

        // Akun Pembeli lama (dibuat 10 hari lalu, setelah rilis fitur Pembeli Nov 20) -> tidak auto-start
        final oldBuyer = AuthUser(
          id: 'usr-old-buyer-1',
          email: 'old.buyer@gmail.com',
          name: 'Pembeli Lama',
          role: UserRole.buyer,
          isProfileComplete: true,
          createdAt: DateTime.now().toUtc().subtract(const Duration(days: 10)),
        );
        authController.setCurrentUser(oldBuyer);
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isFalse);

        // Klik panduan manual dari Profil tetap menampilkan tour
        final manualStarted = await tourController.startManualReplay(
          allowedShellRoles: const {TourRole.buyer},
        );
        await tester.pumpAndSettle();
        expect(manualStarted, isTrue);
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);
        tourController.stopActiveSession();
        await tester.pumpWidget(const SizedBox.shrink());

        // Akun Pembeli baru (< 24 jam) tetap auto-start 1x
        final brandNewBuyer = AuthUser(
          id: 'usr-new-buyer-1',
          email: 'new.buyer@gmail.com',
          name: 'Pembeli Baru',
          role: UserRole.buyer,
          isProfileComplete: true,
          createdAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
        );
        authController.setCurrentUser(brandNewBuyer);
        await tester.pumpWidget(buildApp(const BuyerMainScreen()));
        await tester.pumpAndSettle();
        expect(tourController.isActive, isTrue);
        expect(tourController.activeRole, TourRole.buyer);
      },
    );
  });
}
