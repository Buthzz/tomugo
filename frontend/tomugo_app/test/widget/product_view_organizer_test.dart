import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/buyer_product_card.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/buyer_product_list_card.dart';
import 'package:tomugo_app/presentation/pages/owner/product_list_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/owner_product_grid_card.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/product_card.dart';

void main() {
  late AuthController authController;

  setUp(() {
    ProductController().resetDefaultProducts();
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
  });

  Widget buildTestable(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('TMG-23 / TMG-44 Product View Organizer & Sembako Photos', () {
    testWidgets(
      '1. Owner ProductListPage default Grid (2 kolom) dan dapat toggle ke List view serta kembali ke Grid',
      (WidgetTester tester) async {
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-001',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttayah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestable(const ProductListPage()));
        await tester.pumpAndSettle();

        // Verifikasi default view adalah Grid
        expect(find.byKey(const ValueKey('owner_product_grid_view')),
            findsOneWidget);
        expect(find.byType(OwnerProductGridCard), findsWidgets);
        expect(find.byType(ProductCard), findsNothing);

        // Verifikasi susunan grid awal memiliki kartu produk
        expect(find.byKey(const ValueKey('owner_product_card_PRD-001')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('owner_product_card_PRD-002')),
            findsOneWidget);

        // Tombol toggle tampilan tersedia
        final listToggleBtn = find.byKey(const ValueKey('view_mode_list'));
        final gridToggleBtn = find.byKey(const ValueKey('view_mode_grid'));
        expect(listToggleBtn, findsOneWidget);
        expect(gridToggleBtn, findsOneWidget);

        // Alihkan ke List View
        await tester.tap(listToggleBtn);
        await tester.pumpAndSettle();

        // Verifikasi view berubah menjadi List View
        expect(find.byKey(const ValueKey('owner_product_list_view')),
            findsOneWidget);
        expect(find.byType(ProductCard), findsWidgets);
        expect(find.byType(OwnerProductGridCard), findsNothing);
        expect(find.byKey(const ValueKey('owner_product_card_PRD-001')),
            findsOneWidget);

        // Alihkan kembali ke Grid View
        await tester.tap(gridToggleBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('owner_product_grid_view')),
            findsOneWidget);
        expect(find.byType(OwnerProductGridCard), findsWidgets);
        expect(find.byType(ProductCard), findsNothing);
      },
    );

    testWidgets(
      '2. Query pencarian dan filter stok tetap bertahan saat berpindah tampilan Grid <-> List',
      (WidgetTester tester) async {
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-001',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttayah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestable(const ProductListPage()));
        await tester.pumpAndSettle();

        // Cari 'Beras Pulen'
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Beras Pulen');
        await tester.pumpAndSettle();

        // Hasil pencarian muncul di Grid View
        expect(find.byKey(const ValueKey('owner_product_card_PRD-003')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('owner_product_card_PRD-001')),
            findsNothing);

        // Beralih ke List View
        await tester.tap(find.byKey(const ValueKey('view_mode_list')));
        await tester.pumpAndSettle();

        // Filter tetap aktif di List View
        expect(find.byKey(const ValueKey('owner_product_card_PRD-003')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('owner_product_card_PRD-001')),
            findsNothing);

        // Bersihkan teks pencarian
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();

        // Filter chip "Menipis ≤ 5"
        final filterLowStock = find.textContaining('Menipis ≤ 5');
        await tester.tap(filterLowStock);
        await tester.pumpAndSettle();

        // Beralih ke Grid View
        await tester.tap(find.byKey(const ValueKey('view_mode_grid')));
        await tester.pumpAndSettle();

        // Memastikan produk stok aman (PRD-001) tidak ada karena filter aktif
        expect(find.byKey(const ValueKey('owner_product_card_PRD-001')),
            findsNothing);
      },
    );

    testWidgets(
      '3. Buyer HomePage default Grid (2 kolom), dapat toggle ke List view, dan tidak pernah melihat harga beli',
      (WidgetTester tester) async {
        authController.setCurrentUser(const AuthUser(
          id: 'usr-buyer-001',
          email: 'buyer@tomugo.com',
          name: 'Budi Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
        ));

        await tester.pumpWidget(buildTestable(const HomePage()));
        await tester.pumpAndSettle();

        // Verifikasi default HomePage adalah Grid View
        expect(find.byKey(const ValueKey('buyer_product_grid_view')),
            findsOneWidget);
        expect(find.byType(BuyerProductCard), findsWidgets);
        expect(find.byType(BuyerProductListCard), findsNothing);

        // Verifikasi harga beli tidak pernah tampil di Grid View
        expect(find.textContaining('Harga beli'), findsNothing);
        expect(find.textContaining('modal'), findsNothing);

        // Toggle ke List View Pembeli
        final buyerListToggleBtn =
            find.byKey(const ValueKey('buyer_view_mode_list'));
        final buyerGridToggleBtn =
            find.byKey(const ValueKey('buyer_view_mode_grid'));
        expect(buyerListToggleBtn, findsOneWidget);
        expect(buyerGridToggleBtn, findsOneWidget);

        await tester.tap(buyerListToggleBtn);
        await tester.pumpAndSettle();

        // Verifikasi List View aktif dengan BuyerProductListCard
        expect(find.byKey(const ValueKey('buyer_product_list_view')),
            findsOneWidget);
        expect(find.byType(BuyerProductListCard), findsWidgets);
        expect(find.byType(BuyerProductCard), findsNothing);

        // Verifikasi harga beli tetap TIDAK tampil di List View
        expect(find.textContaining('Harga beli'), findsNothing);
        expect(find.textContaining('modal'), findsNothing);

        // Beralih kembali ke Grid View
        await tester.tap(buyerGridToggleBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('buyer_product_grid_view')),
            findsOneWidget);
        expect(find.byType(BuyerProductCard), findsWidgets);
      },
    );

    testWidgets(
      '4. Foto produk sembako terhubung ke model yang tepat dengan BoxFit.contain dan fallback icon',
      (WidgetTester tester) async {
        authController.setCurrentUser(const AuthUser(
          id: 'usr-owner-001',
          email: 'owner@tomugo.com',
          name: 'Ibu Muttayah',
          role: UserRole.owner,
          isProfileComplete: true,
        ));

        final controller = ProductController();
        final pMinyak = controller.getProductById('PRD-001');
        final pGula = controller.getProductById('PRD-002');
        final pBeras = controller.getProductById('PRD-003');
        final pSabun = controller.getProductById('PRD-004');
        final pTelur = controller.getProductById('PRD-005');

        expect(pMinyak?.imagePath, contains('prd-001-minyak-goreng-1l.webp'));
        expect(pGula?.imagePath, contains('prd-002-gula-pasir-1kg.webp'));
        expect(pBeras?.imagePath, contains('prd-003-beras-pulen-5kg.webp'));
        expect(pSabun?.imagePath, isNull);
        expect(pTelur?.imagePath, contains('prd-005-telur-ayam-1kg.webp'));

        await tester.pumpWidget(buildTestable(const ProductListPage()));
        await tester.pumpAndSettle();

        // Sembako berfoto menampilkan widget gambar
        expect(find.byKey(const ValueKey('product_image_PRD-001')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('product_image_PRD-002')),
            findsOneWidget);

        // Cari PRD-004 untuk cek fallback
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Sabun Mandi');
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('product_fallback_PRD-004')),
            findsOneWidget);
      },
    );
  });
}
