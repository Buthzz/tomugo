import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/product_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/add_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/edit_product_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/product_image_picker_field.dart';

/// 1x1 piksel PNG valid agar Image.memory terdekode tanpa error pada test widget.
final Uint8List kTestPngBytes = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _FakeGalleryProductRepository implements ProductRepository {
  final Map<String, ProductModel> stored = {};
  Completer<String>? pendingUploadCompleter;
  Exception? uploadErrorToThrow;
  Exception? saveErrorToThrow;
  bool deleteResultToReturn = true;
  String nextUploadedUrl =
      'https://r2-tomugo.zenx.my.id/products/uploaded-from-gallery.webp';
  int uploadCallCount = 0;
  int createCallCount = 0;
  int updateCallCount = 0;

  @override
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    uploadCallCount++;
    onProgress?.call(0.35);
    if (pendingUploadCompleter != null) {
      final result = await pendingUploadCompleter!.future;
      onProgress?.call(1.0);
      return result;
    }
    if (uploadErrorToThrow != null) {
      throw uploadErrorToThrow!;
    }
    onProgress?.call(1.0);
    return nextUploadedUrl;
  }

  @override
  Future<ProductModel> createProduct(ProductModel product,
      {String? token}) async {
    createCallCount++;
    if (saveErrorToThrow != null) throw saveErrorToThrow!;
    final saved = product.copyWith(id: 'PRD-BACKEND-01');
    stored[saved.id] = saved;
    return saved;
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product,
      {String? token}) async {
    updateCallCount++;
    if (saveErrorToThrow != null) throw saveErrorToThrow!;
    stored[product.id] = product;
    return product;
  }

  @override
  Future<ProductModel?> getProductById(String id, {String? token}) async {
    return stored[id];
  }

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  }) async =>
      stored.values.toList();

  @override
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
    String? token,
  }) async =>
      stored.values.toList();

  @override
  Future<bool> deleteProduct(String id, {String? token}) async =>
      deleteResultToReturn;

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async => [];

  @override
  Future<bool> addStock({
    required String productId,
    required int quantity,
    String? notes,
    String? token,
  }) async =>
      true;

  @override
  Future<bool> adjustStock({
    required String productId,
    required int newStock,
    String? reason,
    String? token,
  }) async =>
      true;
}

void main() {
  late _FakeGalleryProductRepository fakeRepo;

  setUp(() async {
    fakeRepo = _FakeGalleryProductRepository();
    ProductController().setRepository(fakeRepo);
    ProductController().resetDefaultProducts();
    AuthController().setRepository(MockAuthRepository());
    AuthController().setCurrentUser(
      const AuthUser(
        id: 'usr-owner-test',
        email: 'owner@tomugo.com',
        name: 'Pemilik Toko',
        role: UserRole.owner,
        isProfileComplete: true,
        token: 'owner-session-jwt',
      ),
    );
  });

  tearDown(() async {
    await AuthController().logout();
  });

  Widget buildApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('TMG-135 Upload Foto Produk dari Galeri Android (Widget & Flow)', () {
    testWidgets(
      '1. Tambah Barang menyediakan opsi Pilih dari Galeri, validasi file, preview lokal, batal/ganti, progress upload, dan simpan URL R2',
      (WidgetTester tester) async {
        PickedProductImage? nextPicked = PickedProductImage(
          bytes: Uint8List.fromList([1, 2, 3, 4]),
          filename: 'dokumen.pdf',
          sizeBytes: 4,
        );

        await tester.pumpWidget(
          buildApp(
            AddProductPage(
              galleryPicker: () async => nextPicked,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tombol Pilih dari Galeri dan Pilih foto katalog sama-sama tersedia
        expect(find.byKey(const ValueKey('btn_pick_gallery_image')),
            findsOneWidget);
        expect(find.text('Pilih dari Galeri'), findsOneWidget);
        expect(find.byKey(const ValueKey('btn_pick_product_image')),
            findsOneWidget);

        // 1a. Pilih berkas tidak valid (.pdf) -> tampil error validasi dan tidak masuk preview
        await tester.tap(find.byKey(const ValueKey('btn_pick_gallery_image')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('image_validation_error')),
            findsOneWidget);
        expect(
            find.textContaining('Format file tidak didukung'), findsOneWidget);

        // 1b. Pilih foto valid dari galeri -> tampil preview Image.memory sebelum disimpan
        nextPicked = PickedProductImage(
          bytes: kTestPngBytes,
          filename: 'kecap_manis.png',
          sizeBytes: kTestPngBytes.length,
        );
        await tester.tap(find.byKey(const ValueKey('btn_pick_gallery_image')));
        await tester.pumpAndSettle();

        expect(
            find.byKey(const ValueKey('image_validation_error')), findsNothing);
        expect(find.byKey(const ValueKey('product_preview_bytes_PREVIEW')),
            findsOneWidget);
        expect(find.text('Foto galeri siap diunggah'), findsOneWidget);
        expect(find.textContaining('kecap_manis.png'), findsOneWidget);
        expect(find.text('Ganti dari Galeri'), findsOneWidget);
        expect(find.text('Batalkan foto'), findsOneWidget);

        // 1c. Uji batalkan foto lalu pilih lagi
        await tester
            .tap(find.byKey(const ValueKey('btn_remove_product_image')));
        await tester.pumpAndSettle();
        expect(find.text('Belum ada foto produk'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('btn_pick_gallery_image')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('product_preview_bytes_PREVIEW')),
            findsOneWidget);

        // 1d. Isi form dan simpan dengan upload async bertahap untuk memverifikasi progress bar
        final completer = Completer<String>();
        fakeRepo.pendingUploadCompleter = completer;

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Kecap Manis Botol');
        await tester.enterText(fields.at(1), '275 ml');
        await tester.enterText(fields.at(2), '16000');
        await tester.enterText(fields.at(3), '13000');
        await tester.enterText(fields.at(4), '15');
        await tester.pumpAndSettle();

        final saveBtn = find.text('Simpan barang');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump();

        // Indikator progres unggah tampil saat proses upload berjalan
        expect(find.byKey(const ValueKey('image_upload_progress')),
            findsOneWidget);
        expect(find.text('Mengunggah foto...'), findsOneWidget);

        // Selesaikan upload dengan URL resmi R2 dari backend
        completer.complete(
            'https://r2-tomugo.zenx.my.id/products/kecap-manis-botol-a1b2c3d4.webp');
        await tester.pumpAndSettle();

        expect(fakeRepo.uploadCallCount, equals(1));
        expect(fakeRepo.createCallCount, equals(1));
        final saved = ProductController().getProductById('PRD-BACKEND-01');
        expect(saved, isNotNull);
        expect(
          saved!.imagePath,
          equals(
              'https://r2-tomugo.zenx.my.id/products/kecap-manis-botol-a1b2c3d4.webp'),
        );
      },
    );

    testWidgets(
      '2. Saat server menolak upload foto, UI menampilkan error jelas, TIDAK mengklaim sukses, dan mendukung coba lagi hingga berhasil tersimpan & muncul saat halaman dibuka kembali',
      (WidgetTester tester) async {
        final existing = ProductController().getProductById('PRD-006')!;
        fakeRepo.stored[existing.id] = existing;
        fakeRepo.uploadErrorToThrow = const ServerException(
          message: 'layanan penyimpanan Cloudflare R2 belum aktif',
          statusCode: 500,
        );

        await tester.pumpWidget(
          buildApp(
            EditProductPage(
              product: existing,
              galleryPicker: () async => PickedProductImage(
                bytes: kTestPngBytes,
                filename: 'indomie_baru.png',
                sizeBytes: kTestPngBytes.length,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pilih foto dari galeri
        await tester.tap(find.byKey(const ValueKey('btn_pick_gallery_image')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('product_preview_bytes_PRD-006')),
            findsOneWidget);

        // Tekan Simpan perubahan -> backend menolak upload
        final saveBtn = find.text('Simpan perubahan');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // Wajib gagal jujur: banner error tampil, banner sukses TIDAK tampil, updateProduct TIDAK dipanggil
        expect(
            find.byKey(const ValueKey('image_upload_error')), findsOneWidget);
        expect(find.textContaining('Cloudflare R2 belum aktif'), findsWidgets);
        expect(find.byKey(const ValueKey('btn_retry_image_upload')),
            findsOneWidget);
        expect(find.text('Perubahan tersimpan'), findsNothing);
        expect(fakeRepo.updateCallCount, equals(0));

        // Perbaiki kondisi server, tutup snackbar error, lalu coba unggah & simpan ulang
        fakeRepo.uploadErrorToThrow = null;
        fakeRepo.nextUploadedUrl =
            'https://r2-tomugo.zenx.my.id/products/indomie-baru-99887766.webp';

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        final retryBtn = find.byKey(const ValueKey('btn_retry_image_upload'));
        await tester.ensureVisible(retryBtn);
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('image_upload_error')), findsNothing);

        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(find.text('Perubahan tersimpan'), findsOneWidget);
        expect(fakeRepo.updateCallCount, equals(1));
        expect(
          fakeRepo.stored['PRD-006']?.imagePath,
          equals(
              'https://r2-tomugo.zenx.my.id/products/indomie-baru-99887766.webp'),
        );

        // Buka ulang EditProductPage dengan model lama -> halaman memuat data terbaru dari backend
        await tester.pumpWidget(
          buildApp(EditProductPage(product: existing)),
        );
        await tester.pumpAndSettle();

        expect(find.text('indomie-baru-99887766.webp'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Form Add/Edit Product aman dari RenderFlex overflow di layar sempit (360x640, textScale 1.5) dan terkunci RBAC (fail-closed) untuk Non-Owner',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final existing = ProductController().getProductById('PRD-006')!;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: const TextScaler.linear(1.5),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const AddProductPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Harga beli'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: const TextScaler.linear(1.5),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
            home: EditProductPage(product: existing),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Harga beli'), findsOneWidget);

        // Non-Owner (Kasir / Guest) ditolak secara fail-closed
        AuthController().setCurrentUser(
          const AuthUser(
            id: 'usr-kasir-deny',
            email: 'kasir@tomugo.com',
            name: 'Kasir',
            role: UserRole.cashier,
            isProfileComplete: true,
          ),
        );

        await tester.pumpWidget(buildApp(const AddProductPage()));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        AuthController().reset();
        await tester.pumpWidget(buildApp(EditProductPage(product: existing)));
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);
      },
    );

    testWidgets(
      '4. deleteProduct memulihkan produk dan mengembalikan false bila server menolak penghapusan saat sesi aktif',
      (WidgetTester tester) async {
        final existing = ProductController().getProductById('PRD-006')!;
        fakeRepo.deleteResultToReturn = false;

        final ok = await ProductController().deleteProduct(existing.id);
        expect(ok, isFalse);
        expect(ProductController().getProductById(existing.id), isNotNull);
      },
    );
  });
}
