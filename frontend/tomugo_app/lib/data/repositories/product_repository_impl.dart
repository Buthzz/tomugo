// Implementasi ProductRepository untuk integrasi API katalog & manajemen produk (TMG-23, TMG-37, TMG-45, TMG-46, TMG-135)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/product_repository.dart';
import '../../presentation/pages/home/widgets/product_thumbnail.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ApiClient _apiClient;
  final http.Client _httpClient;
  final String _baseUrl;

  ProductRepositoryImpl({
    ApiClient? apiClient,
    http.Client? httpClient,
    String baseUrl = ApiConstants.baseUrl,
  })  : _apiClient = apiClient ?? HttpApiClient(baseUrl: baseUrl),
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = baseUrl;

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
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    if (token == null || token.trim().isEmpty) {
      throw const ClientException(
        message:
            'Sesi Pemilik Toko diperlukan untuk mengunggah foto produk. Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }

    final cleanFilename = _sanitizeFilename(filename);
    final validationError = ProductThumbnail.validateImageBytes(
      bytes: fileBytes,
      filename: cleanFilename,
    );
    if (validationError != null) {
      throw ClientException(message: validationError, statusCode: 400);
    }

    onProgress?.call(0.05);

    final uri = Uri.parse('$_baseUrl${ApiConstants.productUploadImage}');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${token.trim()}',
      });

    final totalBytes = fileBytes.length;
    const chunkSize = 16 * 1024;
    final byteStream = http.ByteStream(_chunkedBytes(
      fileBytes,
      chunkSize: chunkSize,
      onChunkSent: (sentBytes) {
        if (totalBytes > 0) {
          final ratio = sentBytes / totalBytes;
          onProgress?.call(0.05 + (ratio * 0.85));
        }
      },
    ));

    request.files.add(
      http.MultipartFile(
        'image',
        byteStream,
        totalBytes,
        filename: cleanFilename,
      ),
    );

    try {
      final streamedResponse =
          await _httpClient.send(request).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic> decoded = {};
      if (response.body.trim().isNotEmpty) {
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        } catch (_) {
          // Biarkan decoded kosong untuk ditangani oleh pengecekan status/payload
        }
      }

      final serverMessage = decoded['message']?.toString().trim();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic data = decoded['data'];
        final rawUrl = data is Map<String, dynamic>
            ? data['image_url']?.toString().trim()
            : decoded['image_url']?.toString().trim();

        if (rawUrl == null ||
            rawUrl.isEmpty ||
            !ProductThumbnail.isValidNetworkImageUrl(rawUrl)) {
          throw const ServerException(
            message:
                'Respon server tidak menyertakan URL foto produk yang valid.',
            statusCode: 500,
          );
        }

        onProgress?.call(1.0);
        return rawUrl;
      }

      if (response.statusCode == 401) {
        throw ClientException(
          message: (serverMessage != null && serverMessage.isNotEmpty)
              ? serverMessage
              : 'Sesi masuk berakhir. Silakan login ulang sebagai Pemilik Toko.',
          statusCode: 401,
        );
      }

      if (response.statusCode == 403) {
        throw ClientException(
          message: (serverMessage != null && serverMessage.isNotEmpty)
              ? serverMessage
              : 'Hanya Pemilik Toko yang diizinkan mengunggah foto produk.',
          statusCode: 403,
        );
      }

      if (response.statusCode >= 400 && response.statusCode < 500) {
        throw ClientException(
          message: (serverMessage != null && serverMessage.isNotEmpty)
              ? serverMessage
              : 'Foto produk ditolak oleh server (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      throw ServerException(
        message: (serverMessage != null && serverMessage.isNotEmpty)
            ? serverMessage
            : 'Server gagal mengunggah foto ke Cloudflare R2 (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const NetworkException(
        message:
            'Waktu unggah foto habis. Periksa koneksi internet lalu coba lagi.',
      );
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus saat mengunggah foto produk. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server unggah foto: ${e.message}',
      );
    } catch (e) {
      throw ServerException(
        message: 'Gagal memproses unggah foto produk: $e',
      );
    }
  }

  Stream<List<int>> _chunkedBytes(
    Uint8List data, {
    required int chunkSize,
    required void Function(int sentBytes) onChunkSent,
  }) async* {
    int offset = 0;
    while (offset < data.length) {
      final end =
          (offset + chunkSize < data.length) ? offset + chunkSize : data.length;
      final chunk = data.sublist(offset, end);
      offset = end;
      onChunkSent(offset);
      yield chunk;
    }
  }

  String _sanitizeFilename(String rawFilename) {
    final normalized = rawFilename.replaceAll('\\', '/').split('/').last.trim();
    if (normalized.isEmpty) return 'product.jpg';
    return normalized;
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
