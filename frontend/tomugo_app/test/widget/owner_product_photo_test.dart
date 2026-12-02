import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/owner/add_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/edit_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/product_list_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/product_card.dart';

void main() {
  setUp(() {
    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    auth.setCurrentUser(const AuthUser(
      id: 'usr-owner-photo-test',
      email: 'owner@tomugo.com',
      name: 'Ibu Muttoyah',
      role: UserRole.owner,
      isProfileComplete: true,
    ));
    ProductController().resetDefaultProducts();
  });

  tearDown(() {
    AuthController().reset();
  });

  Widget buildTestable(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('TMG-23 Owner Product Photos UI/UX Enhancement', () {
    testWidgets(
      '1. Daftar Barang Owner menampilkan fallback icon untuk produk tanpa foto dan foto .webp asli (BoxFit.contain) untuk produk berfoto',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildTestable(const ProductListPage()));
        await tester.pumpAndSettle();

        // Beralih ke tampilan daftar (List View) untuk menguji format kartu daftar
        if (find
            .byKey(const ValueKey('view_mode_list'))
            .evaluate()
            .isNotEmpty) {
          await tester.tap(find.byKey(const ValueKey('view_mode_list')));
          await tester.pumpAndSettle();
        }

        // Produk baseline pertama (PRD-001 Minyak Goreng) memakai foto sembako asli
        expect(find.text('Minyak Goreng'), findsOneWidget);
        expect(find.byKey(const ValueKey('product_image_PRD-001')),
            findsOneWidget);
        expect(find.text('Harga jual'), findsWidgets);
        expect(find.text('Harga beli (pemilik)'), findsWidgets);
        expect(find.text('Ubah'), findsWidgets);
        expect(find.text('Hapus'), findsWidgets);

        // Cari produk tanpa foto (PRD-004 Sabun Mandi) untuk memvalidasi fallback icon
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Sabun Mandi');
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ProductCard, 'Sabun Mandi'), findsOneWidget);
        expect(find.byKey(const ValueKey('product_fallback_PRD-004')),
            findsOneWidget);

        // Cari produk berfoto webp (PRD-006 Indomie Mi Goreng Original)
        await tester.enterText(searchField, 'Indomie Mi Goreng');
        await tester.pumpAndSettle();

        expect(find.widgetWithText(ProductCard, 'Indomie Mi Goreng Original'),
            findsOneWidget);
        final imageFinder = find.byKey(const ValueKey('product_image_PRD-006'));
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.fit, BoxFit.contain);
        final resizeProvider = imageWidget.image as ResizeImage;
        final innerProvider = resizeProvider.imageProvider;
        if (innerProvider is NetworkImage) {
          expect(innerProvider.url,
              contains('prd-006-indomie-mi-goreng-original-86010947.webp'));
        } else if (innerProvider is AssetImage) {
          expect(innerProvider.assetName,
              contains('prd-006-indomie-mi-goreng-original-86010947.webp'));
        }
      },
    );

    testWidgets(
      '2. Detail Barang Owner menggunakan referensi foto .webp yang sama dengan Katalog Pembeli dan menampilkan metrik khusus Owner',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildTestable(const ProductListPage()));
        await tester.pumpAndSettle();

        // Cari PRD-006 Indomie Mi Goreng Original
        await tester.enterText(
            find.byType(TextField), 'Indomie Mi Goreng Original');
        await tester.pumpAndSettle();

        // Ketuk kartu produk untuk membuka OwnerProductDetailSheet
        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_product_card_PRD-006')),
        );
        await tester.tap(
          find.byKey(const ValueKey('owner_product_card_PRD-006')),
        );
        await tester.pumpAndSettle();

        // Verifikasi bottom sheet detail barang Owner tampil
        expect(
          find.byKey(const ValueKey('owner_product_detail_sheet_PRD-006')),
          findsOneWidget,
        );
        expect(find.text('Harga jual pembeli'), findsOneWidget);
        expect(find.text('Harga beli (khusus pemilik)'), findsOneWidget);
        expect(find.text('Estimasi laba per satuan'), findsOneWidget);
        expect(find.text('PRD-006'), findsOneWidget);

        // Pastikan foto di dalam detail sheet sama persis dengan katalog pembeli
        final detailSheetFinder =
            find.byKey(const ValueKey('owner_product_detail_sheet_PRD-006'));
        final detailImageFinder = find.descendant(
          of: detailSheetFinder,
          matching: find.byKey(const ValueKey('product_image_PRD-006')),
        );
        expect(detailImageFinder, findsOneWidget);
        final detailImage = tester.widget<Image>(detailImageFinder);
        final resizeProvider = detailImage.image as ResizeImage;
        final innerProvider = resizeProvider.imageProvider;
        if (innerProvider is NetworkImage) {
          expect(innerProvider.url,
              contains('prd-006-indomie-mi-goreng-original-86010947.webp'));
        } else if (innerProvider is AssetImage) {
          expect(innerProvider.assetName,
              contains('prd-006-indomie-mi-goreng-original-86010947.webp'));
        }
      },
    );

    testWidgets(
      '3. Tambah Barang memvalidasi tipe file gambar, menampilkan preview foto, dan menyimpan barang baru beserta foto ke ProductController',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildTestable(const AddProductPage()));
        await tester.pumpAndSettle();

        // Awalnya menampilkan status belum ada foto
        expect(find.text('Foto barang'), findsOneWidget);
        expect(find.text('Belum ada foto produk'), findsOneWidget);

        // Buka dialog pemilih foto produk
        await tester.tap(find.byKey(const ValueKey('btn_pick_product_image')));
        await tester.pumpAndSettle();

        // Uji validasi tipe file tidak valid (.exe)
        await tester.enterText(
          find.byKey(const ValueKey('field_custom_image_path')),
          'berkas_berbahaya.exe',
        );
        await tester
            .tap(find.byKey(const ValueKey('btn_apply_custom_image_path')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('image_validation_error')),
          findsOneWidget,
        );
        expect(
            find.textContaining('Format file tidak didukung'), findsOneWidget);

        // Buka kembali dialog pemilih foto dan cari foto produk terdaftar (PRD-006)
        await tester.tap(find.byKey(const ValueKey('btn_pick_product_image')));
        await tester.pumpAndSettle();
        await tester.enterText(
            find.byKey(const ValueKey('field_search_photo_catalog')),
            'Mi Goreng Original');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('photo_option_PRD-006')));
        await tester.pumpAndSettle();

        // Preview foto harus diperbarui
        expect(
          find.text('prd-006-indomie-mi-goreng-original-86010947.webp'),
          findsOneWidget,
        );

        // Isi form tambah barang
        final formFields = find.byType(TextFormField);
        await tester.enterText(formFields.at(0), 'Indomie Goreng Spesial Baru');
        await tester.enterText(formFields.at(1), '85 g');
        await tester.enterText(formFields.at(2), '3500');
        await tester.enterText(formFields.at(3), '3000');
        await tester.enterText(formFields.at(4), '25');
        await tester.pumpAndSettle();

        // Simpan barang
        final saveButton = find.text('Simpan barang');
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        // Pastikan barang baru tersimpan di ProductController beserta imagePath-nya
        final addedProduct = ProductController().allProducts.firstWhere(
              (p) => p.name == 'Indomie Goreng Spesial Baru',
            );
        expect(
          addedProduct.imagePath,
          contains('prd-006-indomie-mi-goreng-original-86010947.webp'),
        );
        expect(addedProduct.hasImage, isTrue);
      },
    );

    testWidgets(
      '4. Ubah Barang menampilkan foto lama, mendukung ganti dan hapus foto, serta menyimpan perubahan ke ProductController',
      (WidgetTester tester) async {
        final initialProduct = ProductController().getProductById('PRD-006')!;
        expect(initialProduct.hasImage, isTrue);

        await tester.pumpWidget(
          buildTestable(EditProductPage(product: initialProduct)),
        );
        await tester.pumpAndSettle();

        // Foto lama tetap ditampilkan saat halaman Ubah Barang dibuka
        expect(
          find.text('prd-006-indomie-mi-goreng-original-86010947.webp'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('product_image_PRD-006')),
          findsOneWidget,
        );

        // Ganti foto dengan PRD-007 (Indomie Ayam Bawang)
        await tester.tap(find.byKey(const ValueKey('btn_pick_product_image')));
        await tester.pumpAndSettle();
        await tester.enterText(
            find.byKey(const ValueKey('field_search_photo_catalog')),
            'Ayam Bawang');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('photo_option_PRD-007')));
        await tester.pumpAndSettle();

        expect(
          find.text('prd-007-indomie-ayam-bawang-86010015.webp'),
          findsOneWidget,
        );

        // Tombol "Foto awal" muncul karena foto berubah dari foto asli
        expect(
          find.byKey(const ValueKey('btn_restore_original_image')),
          findsOneWidget,
        );

        // Simpan perubahan penggantian foto
        final saveButton = find.text('Simpan perubahan');
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('Perubahan tersimpan'), findsOneWidget);
        expect(
          ProductController().getProductById('PRD-006')!.imagePath,
          contains('prd-007-indomie-ayam-bawang-86010015.webp'),
        );

        // Uji fitur Hapus foto dan simpan perubahan
        final removeBtn =
            find.byKey(const ValueKey('btn_remove_product_image'));
        await tester.ensureVisible(removeBtn);
        await tester.tap(removeBtn);
        await tester.pumpAndSettle();

        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(
            ProductController().getProductById('PRD-006')!.hasImage, isFalse);
        expect(
            ProductController().getProductById('PRD-006')!.imagePath, isNull);
      },
    );
  });
}
