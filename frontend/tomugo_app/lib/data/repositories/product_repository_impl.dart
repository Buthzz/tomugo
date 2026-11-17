// Implementasi ProductRepository untuk integrasi API katalog & manajemen produk (TMG-23, TMG-37, TMG-45 / TMG-23, TMG-46)
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ApiClient _apiClient;

  ProductRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  Map<String, String> _buildHeaders(String? token) {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty && category != 'Semua') {
      queryParams['category'] = category.trim();
    }

    final response = await _apiClient.get(
      ApiConstants.catalog,
      queryParameters: queryParams,
    );

    return _extractProductList(response);
  }

  @override
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
    String? token,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty && category != 'Semua') {
      queryParams['category'] = category.trim();
    }

    final response = await _apiClient.get(
      ApiConstants.products,
      queryParameters: queryParams,
      headers: _buildHeaders(token),
    );

    return _extractProductList(response);
  }

  @override
  Future<ProductModel?> getProductById(String id, {String? token}) async {
    try {
      final response = await _apiClient.get(
        '${ApiConstants.products}/$id',
        headers: _buildHeaders(token),
      );
      final dynamic data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        return ProductModel.fromJson(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ProductModel> createProduct(
    ProductModel product, {
    String? token,
  }) async {
    final payload = {
      'name': product.name,
      'description': 'Kategori: ${product.category} - Satuan: ${product.unit}',
      'image_url': product.imagePath ?? '',
      'category': product.category,
      'sell_price': product.sellingPrice.toDouble(),
      'buy_price': product.costPrice.toDouble(),
      'stock': product.stock,
      'min_stock': 5,
      'unit': product.unit.isEmpty ? 'pcs' : product.unit,
    };

    final response = await _apiClient.post(
      ApiConstants.products,
      body: payload,
      headers: _buildHeaders(token),
    );

    final dynamic data = response['data'] ?? response;
    if (data is Map<String, dynamic>) {
      return ProductModel.fromJson(data);
    }
    throw Exception('Format respon penambahan produk tidak valid.');
  }

  @override
  Future<ProductModel> updateProduct(
    ProductModel product, {
    String? token,
  }) async {
    final payload = {
      'name': product.name,
      'description': 'Kategori: ${product.category} - Satuan: ${product.unit}',
      'image_url': product.imagePath ?? '',
      'category': product.category,
      'sell_price': product.sellingPrice.toDouble(),
      'buy_price': product.costPrice.toDouble(),
      'stock': product.stock,
      'min_stock': 5,
      'unit': product.unit.isEmpty ? 'pcs' : product.unit,
      'is_active': true,
    };

    final response = await _apiClient.put(
      '${ApiConstants.products}/${product.id}',
      body: payload,
      headers: _buildHeaders(token),
    );

    final dynamic data = response['data'] ?? response;
    if (data is Map<String, dynamic>) {
      return ProductModel.fromJson(data);
    }
    throw Exception('Format respon pembaruan produk tidak valid.');
  }

  @override
  Future<bool> deleteProduct(String id, {String? token}) async {
    try {
      final response = await _apiClient.delete(
        '${ApiConstants.products}/$id',
        headers: _buildHeaders(token),
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.lowStockAlerts,
        headers: _buildHeaders(token),
      );
      final dynamic data = response['data'];
      List<dynamic> items = [];
      if (data is Map && data['alerts'] is List) {
        items = data['alerts'] as List<dynamic>;
      } else if (data is List) {
        items = data;
      }
      return items
          .whereType<Map<String, dynamic>>()
          .map((item) => ProductModel.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<bool> addStock({
    required String productId,
    required int quantity,
    String? notes,
    String? token,
  }) async {
    try {
      final payload = {
        'product_id': productId,
        'quantity': quantity,
        'notes': notes ?? 'Restock via Aplikasi',
      };
      final response = await _apiClient.post(
        ApiConstants.stockAdd,
        body: payload,
        headers: _buildHeaders(token),
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adjustStock({
    required String productId,
    required int newStock,
    String? reason,
    String? token,
  }) async {
    try {
      final payload = {
        'product_id': productId,
        'stock': newStock,
        'reason': reason ?? 'Penyesuaian stok via Aplikasi',
      };
      final response = await _apiClient.post(
        ApiConstants.stockAdjust,
        body: payload,
        headers: _buildHeaders(token),
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  List<ProductModel> _extractProductList(Map<String, dynamic> response) {
    final dynamic data = response['data'];
    List<dynamic> items = [];

    if (data is Map && data['items'] is List) {
      items = data['items'] as List<dynamic>;
    } else if (data is List) {
      items = data;
    } else if (response['items'] is List) {
      items = response['items'] as List<dynamic>;
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map((item) => ProductModel.fromJson(item))
        .toList();
  }
}
