import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/domain/repositories/product_repository.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';

class MockWidgetProductRepository implements ProductRepository {
  List<ProductModel> products = [];
  bool throwError = false;
  Duration delay = Duration.zero;
  int fetchCallCount = 0;

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  }) async {
    fetchCallCount++;
    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }
    if (throwError) {
      throw const NetworkException(message: 'Koneksi ke server terputus.');
    }
    return products;
  }

  @override
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
    String? token,
  }) async {
    return getCatalogProducts(
        search: search, category: category, page: page, limit: limit);
  }

  @override
  Future<ProductModel?> getProductById(String id, {String? token}) async {
    return null;
  }

  @override
  Future<ProductModel> createProduct(ProductModel product,
      {String? token}) async {
    products.insert(0, product);
    return product;
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product,
      {String? token}) async {
    final idx = products.indexWhere((p) => p.id == product.id);
    if (idx != -1) products[idx] = product;
    return product;
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    if (throwError) {
      throw const NetworkException(message: 'Koneksi ke server terputus.');
    }
    onProgress?.call(1.0);
    return 'https://r2-tomugo.zenx.my.id/products/$filename';
  }

  @override
  Future<bool> deleteProduct(String id, {String? token}) async {
    products.removeWhere((p) => p.id == id);
    return true;
  }

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async {
    return products.where((p) => p.isLowStock).toList();
  }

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
  late MockWidgetProductRepository mockRepo;
  late ProductController controller;

  setUp(() {
    mockRepo = MockWidgetProductRepository();
    controller = ProductController(repository: mockRepo);
    controller.resetDefaultProducts();
  });

  Widget buildTestableWidget() {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: const HomePage(),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('TMG-46 Catalog API HomePage Widget States', () {
    testWidgets(
        '1. Menampilkan state loading saat mengambil data katalog baru ketika data lokal kosong',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Kosongkan produk agar menguji initial loading state
      while (controller.allProducts.isNotEmpty) {
        controller.deleteProduct(controller.allProducts.first.id);
      }
      mockRepo.delay = const Duration(seconds: 1);
      mockRepo.products = [
        const ProductModel(
          id: 'p1',
          name: 'Beras Pulen Super',
          unit: '5 kg',
          sellingPrice: 70000,
          costPrice: 65000,
          stock: 10,
        ),
      ];

      await tester.pumpWidget(buildTestableWidget());
      // Biarkan frame awal berjalan agar post-frame callback terpanggil
      await tester.pump();

      // State loading harus tampil
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat katalog produk...'), findsOneWidget);

      // Selesaikan async delay
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Indikator loading hilang, produk tampil
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Beras Pulen Super'), findsOneWidget);
    });

    testWidgets(
        '2. Menampilkan error state dan tombol Coba Lagi saat gagal memuat katalog dengan list kosong',
        (WidgetTester tester) async {
      configureViewport(tester);

      while (controller.allProducts.isNotEmpty) {
        controller.deleteProduct(controller.allProducts.first.id);
      }
      mockRepo.throwError = true;

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Error state tampil
      expect(find.text('Gagal Memuat Katalog'), findsOneWidget);
      expect(find.textContaining('Koneksi ke server terputus'), findsOneWidget);

      final retryBtn = find.widgetWithText(ElevatedButton, 'Coba Lagi');
      expect(retryBtn, findsOneWidget);

      // Perbaiki koneksi lalu tekan Coba Lagi
      mockRepo.throwError = false;
      mockRepo.products = [
        const ProductModel(
          id: 'p-retry',
          name: 'Minyak Goreng SunCo',
          unit: '2 liter',
          sellingPrice: 38000,
          costPrice: 34000,
          stock: 12,
        ),
      ];

      await tester.tap(retryBtn);
      await tester.pumpAndSettle();

      // Katalog pulih dengan produk baru
      expect(find.text('Gagal Memuat Katalog'), findsNothing);
      expect(find.text('Minyak Goreng SunCo'), findsOneWidget);
    });

    testWidgets(
        '3. Menampilkan banner offline ketika gagal memperbarui API namun masih memiliki data lokal',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Controller memiliki produk default lokal (125 items)
      mockRepo.throwError = true;

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Banner peringatan offline muncul
      expect(
        find.text('Gagal memperbarui data server. Menampilkan katalog lokal.'),
        findsOneWidget,
      );
      // Data produk lokal tetap tampil di grid
      expect(find.text('Minyak Goreng'), findsOneWidget);
      expect(find.text('Gula Pasir'), findsOneWidget);

      // Tombol Coba Lagi pada banner berfungsi
      mockRepo.throwError = false;
      mockRepo.products = [
        const ProductModel(
          id: 'p-live',
          name: 'Produk Terkini Server',
          unit: '1 kg',
          sellingPrice: 10000,
          costPrice: 8000,
          stock: 5,
        ),
      ];

      final retryBannerBtn = find.text('Coba Lagi');
      expect(retryBannerBtn, findsOneWidget);

      await tester.tap(retryBannerBtn);
      await tester.pumpAndSettle();

      // Banner hilang dan produk dari server tampil
      expect(
          find.text(
              'Gagal memperbarui data server. Menampilkan katalog lokal.'),
          findsNothing);
      expect(find.text('Produk Terkini Server'), findsOneWidget);
    });

    testWidgets(
        '4. Pull-to-refresh (RefreshIndicator) memicu force refresh ke server',
        (WidgetTester tester) async {
      configureViewport(tester);

      mockRepo.products = [
        const ProductModel(
          id: 'p-ptr',
          name: 'Gula Pasir Kristal',
          unit: '1 kg',
          sellingPrice: 17500,
          costPrice: 15000,
          stock: 20,
        ),
      ];

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final initialFetchCount = mockRepo.fetchCallCount;

      // Tarik ke bawah untuk refresh
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(mockRepo.fetchCallCount, greaterThan(initialFetchCount));
      expect(find.text('Gula Pasir Kristal'), findsOneWidget);
    });
  });
}
