// Implementasi ProductRepository untuk integrasi API katalog produk (TMG-46)
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ApiClient _apiClient;

  ProductRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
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

    final response = await _apiClient.get(
      ApiConstants.products,
      queryParameters: queryParams,
    );

    final dynamic data = response['data'];
    List<dynamic> items = [];

    if (data is Map && data['items'] is List) {
      // Format standar response Go backend: { data: { items: [...], pagination: {...} } }
      items = data['items'] as List<dynamic>;
    } else if (data is List) {
      // Format alternatif: { data: [...] }
      items = data;
    } else if (response['items'] is List) {
      items = response['items'] as List<dynamic>;
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map((item) => ProductModel.fromJson(item))
        .toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    try {
      final response = await _apiClient.get('${ApiConstants.products}/$id');
      final dynamic data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        return ProductModel.fromJson(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
