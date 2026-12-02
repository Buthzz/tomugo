import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/product_repository.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';

class FakeApiClient implements ApiClient {
  Map<String, dynamic>? responseToReturn;
  Exception? exceptionToThrow;
  String? lastEndpoint;
  Map<String, String>? lastQueryParams;

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastQueryParams = queryParameters;

    if (exceptionToThrow != null) {
      throw exceptionToThrow!;
    }
    return responseToReturn ?? {'success': true, 'data': []};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    if (exceptionToThrow != null) {
      throw exceptionToThrow!;
    }
    return responseToReturn ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    if (exceptionToThrow != null) {
      throw exceptionToThrow!;
    }
    return responseToReturn ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    if (exceptionToThrow != null) {
      throw exceptionToThrow!;
    }
    return responseToReturn ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    if (exceptionToThrow != null) {
      throw exceptionToThrow!;
    }
    return responseToReturn ?? {'success': true};
  }
}

class FakeProductRepository implements ProductRepository {
  List<ProductModel> productsToReturn = [];
  bool shouldThrow = false;
  int fetchCount = 0;

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  }) async {
    fetchCount++;
    if (shouldThrow) {
      throw const NetworkException(message: 'Koneksi jaringan terputus');
    }
    return productsToReturn;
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
    if (shouldThrow) {
      throw const ServerException(message: 'Server error');
    }
    try {
      return productsToReturn.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ProductModel> createProduct(ProductModel product,
      {String? token}) async {
    productsToReturn.insert(0, product);
    return product;
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product,
      {String? token}) async {
    final idx = productsToReturn.indexWhere((p) => p.id == product.id);
    if (idx != -1) productsToReturn[idx] = product;
    return product;
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    if (shouldThrow) {
      throw const ServerException(message: 'Gagal unggah foto');
    }
    onProgress?.call(1.0);
    return 'https://r2-tomugo.zenx.my.id/products/$filename';
  }

  @override
  Future<bool> deleteProduct(String id, {String? token}) async {
    productsToReturn.removeWhere((p) => p.id == id);
    return true;
  }

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async {
    return productsToReturn.where((p) => p.isLowStock).toList();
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
  group('TMG-46 Catalog API Integration - Unit Test Suite', () {
    // -------------------------------------------------------------
    // 1. Model Mapping & Schema Compatibility Tests
    // -------------------------------------------------------------
    group('1. ProductModel API v1 Schema & Safe Mapping', () {
      test(
          '1.1 Memetakan field API v1 (sell_price, buy_price, image_url) ke domain model',
          () {
        final apiJson = {
          'id': 'prd-live-01',
          'name': 'Minyak Kelapa Barco',
          'unit': '1 liter',
          'sell_price': 34500,
          'buy_price': 30000,
          'stock': 15,
          'category': 'Sembako',
          'image_url': 'https://r2.tomugo.my.id/products/barco.webp',
        };

        final product = ProductModel.fromJson(apiJson);

        expect(product.id, 'prd-live-01');
        expect(product.name, 'Minyak Kelapa Barco');
        expect(product.unit, '1 liter');
        expect(product.sellingPrice, 34500);
        expect(product.costPrice, 30000);
        expect(product.stock, 15);
        expect(product.category, 'Sembako');
        expect(
            product.imagePath, 'https://r2.tomugo.my.id/products/barco.webp');
        expect(product.isOutOfStock, isFalse);
        expect(product.isLowStock, isFalse);
      });

      test('1.2 Memetakan stok <= 0 secara akurat sebagai Habis (isOutOfStock)',
          () {
        final outOfStockJson = {
          'id': 'prd-live-02',
          'name': 'Gula Aren Organik',
          'unit': '500 gr',
          'sell_price': 18000,
          'stock': 0,
          'category': 'Sembako',
        };

        final product = ProductModel.fromJson(outOfStockJson);

        expect(product.stock, 0);
        expect(product.isOutOfStock, isTrue);
        expect(product.isLowStock, isFalse);
      });

      test(
          '1.3 Backward compatibility untuk model internal (selling_price, cost_price, image_path)',
          () {
        final internalJson = {
          'id': 'PRD-001',
          'name': 'Minyak Goreng',
          'unit': '1 liter',
          'selling_price': 18000,
          'cost_price': 15000,
          'stock': 24,
          'category': 'Sembako',
          'image_path': 'assets/images/products/minyak.webp',
        };

        final product = ProductModel.fromJson(internalJson);

        expect(product.sellingPrice, 18000);
        expect(product.costPrice, 15000);
        expect(product.imagePath, 'assets/images/products/minyak.webp');
      });

      test('1.4 Toleran terhadap null/missing fields dan nilai non-standar',
          () {
        final looseJson = <String, dynamic>{
          'name': 'Barang Tanpa ID',
          'sell_price': '25000', // string num
          'stock': '10', // string num
        };

        final product = ProductModel.fromJson(looseJson);

        expect(product.id, isEmpty);
        expect(product.name, 'Barang Tanpa ID');
        expect(product.sellingPrice, 25000);
        expect(product.stock, 10);
        expect(product.category, 'Sembako'); // default category
        expect(product.imagePath, isNull);
      });
    });

    // -------------------------------------------------------------
    // 2. HttpApiClient Unit Tests
    // -------------------------------------------------------------
    group('2. HttpApiClient Network & Error Handling', () {
      test(
          '2.1 Berhasil melakukan GET dan mengembalikan parsed Map pada HTTP 200',
          () async {
        final mockHttpClient = MockClient((request) async {
          expect(request.url.path, '/api/v1/products');
          expect(request.headers['Accept'], 'application/json');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'p1',
                    'name': 'Beras Ramos',
                    'sell_price': 65000,
                    'stock': 10,
                  }
                ]
              }
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final client = HttpApiClient(
          client: mockHttpClient,
          baseUrl: 'http://localhost:8080',
        );

        final result = await client.get('/api/v1/products');

        expect(result['success'], isTrue);
        expect(result['data']['items'].length, 1);
        expect(result['data']['items'][0]['name'], 'Beras Ramos');
      });

      test('2.2 Melempar ClientException pada respons HTTP 400-499', () async {
        final mockHttpClient = MockClient((request) async {
          return http.Response(
            jsonEncode({'message': 'Limit parameter harus antara 1 dan 100'}),
            400,
          );
        });

        final client = HttpApiClient(
          client: mockHttpClient,
          baseUrl: 'http://localhost:8080',
        );

        expect(
          () => client.get('/api/v1/products'),
          throwsA(isA<ClientException>().having(
            (e) => e.message,
            'message',
            contains('Limit parameter'),
          )),
        );
      });

      test('2.3 Melempar ServerException pada respons HTTP 500-599', () async {
        final mockHttpClient = MockClient((request) async {
          return http.Response('Internal Server Error', 500);
        });

        final client = HttpApiClient(
          client: mockHttpClient,
          baseUrl: 'http://localhost:8080',
        );

        expect(
          () => client.get('/api/v1/products'),
          throwsA(isA<ServerException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          )),
        );
      });
    });

    // -------------------------------------------------------------
    // 3. ProductRepositoryImpl Tests
    // -------------------------------------------------------------
    group('3. ProductRepositoryImpl Data Parsing & Handling', () {
      late FakeApiClient fakeApi;
      late ProductRepositoryImpl repository;

      setUp(() {
        fakeApi = FakeApiClient();
        repository = ProductRepositoryImpl(apiClient: fakeApi);
      });

      test(
          '3.1 Mem-parse struktur standar Go backend { data: { items: [...] } }',
          () async {
        fakeApi.responseToReturn = {
          'success': true,
          'data': {
            'items': [
              {
                'id': 'api-1',
                'name': 'Kopi Kapal Api Special',
                'unit': '380 gr',
                'sell_price': 15000,
                'stock': 20,
                'category': 'Minuman & Susu',
                'image_url': 'https://r2.tomugo.my.id/products/kopi.webp',
              },
              {
                'id': 'api-2',
                'name': 'Teh Celup Sariwangi',
                'unit': '25 sachet',
                'sell_price': 7500,
                'stock': 0,
                'category': 'Minuman & Susu',
              }
            ],
            'pagination': {'page': 1, 'limit': 100, 'total': 2}
          }
        };

        final products = await repository.getCatalogProducts(limit: 50);

        expect(products.length, 2);
        expect(products[0].name, 'Kopi Kapal Api Special');
        expect(products[0].sellingPrice, 15000);
        expect(products[0].isOutOfStock, isFalse);
        expect(products[1].name, 'Teh Celup Sariwangi');
        expect(products[1].isOutOfStock, isTrue);
        expect(fakeApi.lastQueryParams?['limit'], '50');
      });

      test('3.2 Mem-parse format alternatif { data: [...] }', () async {
        fakeApi.responseToReturn = {
          'success': true,
          'data': [
            {
              'id': 'api-flat-1',
              'name': 'Garam Dapur',
              'unit': '250 gr',
              'sell_price': 3000,
              'stock': 50,
              'category': 'Sembako',
            }
          ]
        };

        final products = await repository.getCatalogProducts();

        expect(products.length, 1);
        expect(products[0].id, 'api-flat-1');
        expect(products[0].sellingPrice, 3000);
      });

      test(
          '3.3 Mengambil detail produk tunggal berdasarkan ID via getProductById',
          () async {
        fakeApi.responseToReturn = {
          'success': true,
          'data': {
            'id': 'api-detail-1',
            'name': 'Kecap Manis Bango',
            'unit': '520 ml',
            'sell_price': 22000,
            'stock': 12,
            'category': 'Sembako',
          }
        };

        final product = await repository.getProductById('api-detail-1');

        expect(product, isNotNull);
        expect(product!.name, 'Kecap Manis Bango');
        expect(product.sellingPrice, 22000);
        expect(fakeApi.lastEndpoint, contains('api-detail-1'));
      });
    });

    // -------------------------------------------------------------
    // 4. ProductController API Integration Tests
    // -------------------------------------------------------------
    group('4. ProductController fetchCatalogProducts State Flow', () {
      late FakeProductRepository fakeRepo;
      late ProductController controller;

      setUp(() {
        fakeRepo = FakeProductRepository();
        controller = ProductController(repository: fakeRepo);
        controller.resetDefaultProducts();
      });

      test(
          '4.1 Memperbarui katalog produk dari API dan menetapkan isFromApi = true',
          () async {
        fakeRepo.productsToReturn = [
          const ProductModel(
            id: 'api-prd-1',
            name: 'Minyak Sania 2L',
            unit: '2 liter',
            sellingPrice: 38000,
            costPrice: 32000,
            stock: 25,
            category: 'Sembako',
          ),
          const ProductModel(
            id: 'api-prd-2',
            name: 'Beras Pandan Wangi',
            unit: '5 kg',
            sellingPrice: 78000,
            costPrice: 70000,
            stock: 0,
            category: 'Sembako',
          ),
        ];

        expect(controller.isFromApi, isFalse);
        expect(controller.totalProductCount, 125); // default fallback

        await controller.fetchCatalogProducts();

        expect(controller.isLoading, isFalse);
        expect(controller.errorMessage, isNull);
        expect(controller.isFromApi, isTrue);
        expect(controller.totalProductCount, 2);
        expect(controller.allProducts[0].name, 'Minyak Sania 2L');
        expect(controller.allProducts[1].isOutOfStock, isTrue);
      });

      test(
          '4.2 Saat request API gagal, controller menetapkan errorMessage dan mempertahankan data lokal',
          () async {
        fakeRepo.shouldThrow = true;

        final countBefore = controller.totalProductCount;

        await controller.fetchCatalogProducts();

        expect(controller.isLoading, isFalse);
        expect(controller.isFromApi, isFalse);
        expect(controller.errorMessage, isNotNull);
        expect(controller.errorMessage, contains('Gagal memperbarui katalog'));
        // Data lokal tetap ada (fallback offline)
        expect(controller.totalProductCount, countBefore);
      });

      test('4.3 forceRefresh memicu pemanggilan ulang ke repository', () async {
        fakeRepo.productsToReturn = [
          const ProductModel(
            id: 'live-01',
            name: 'Sabun Lifebuoy',
            unit: '85 gr',
            sellingPrice: 4500,
            costPrice: 3800,
            stock: 30,
            category: 'Kebersihan',
          ),
        ];

        await controller.fetchCatalogProducts();
        expect(fakeRepo.fetchCount, 1);

        await controller.fetchCatalogProducts(forceRefresh: true);
        expect(fakeRepo.fetchCount, 2);
        expect(controller.allProducts.first.name, 'Sabun Lifebuoy');
      });
    });
  });
}
