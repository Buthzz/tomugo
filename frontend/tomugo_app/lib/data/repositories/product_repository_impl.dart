// Implementasi ProductRepository untuk integrasi API katalog & manajemen produk (TMG-23, TMG-37, TMG-45, TMG-46, TMG-135)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/r2_url_helper.dart';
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
    } on ClientException catch (e) {
      if (e.statusCode == 401) rethrow;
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
          await _httpClient.send(request).timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 20));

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

      final serverMessage = _extractUploadErrorMessage(response.body, decoded);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic data = decoded['data'];
        final Map<String, dynamic> dataMap =
            data is Map<String, dynamic> ? data : decoded;
        final rawPresignedUrl =
            (dataMap['presigned_url'] ?? dataMap['upload_url'])
                ?.toString()
                .trim();
        final rawUrl = dataMap['image_url']?.toString().trim();

        if (rawPresignedUrl != null && rawPresignedUrl.isNotEmpty) {
          final presignedUri = Uri.tryParse(rawPresignedUrl);
          if (presignedUri == null ||
              !ProductThumbnail.isValidNetworkImageUrl(rawPresignedUrl)) {
            throw const ServerException(
              message:
                  'Server mengembalikan presigned URL unggah yang tidak valid.',
              statusCode: 500,
            );
          }

          DateTime? expiresAt;
          final rawExpiresAt = dataMap['expires_at']?.toString().trim();
          if (rawExpiresAt != null && rawExpiresAt.isNotEmpty) {
            expiresAt = DateTime.tryParse(rawExpiresAt);
          }

          final resolvedImageUrl =
              (rawUrl != null && rawUrl.isNotEmpty) ? rawUrl : '';
          return await uploadToPresignedUrl(
            presignedUrl: presignedUri,
            fileBytes: fileBytes,
            filename: cleanFilename,
            publicImageUrl: resolvedImageUrl,
            expiresAt: expiresAt,
            onProgress: (putProgress) {
              onProgress?.call(0.50 + (putProgress * 0.50));
            },
          );
        }

        if (rawUrl == null ||
            rawUrl.isEmpty ||
            !ProductThumbnail.isValidNetworkImageUrl(rawUrl)) {
          throw const ServerException(
            message:
                'Respon server tidak menyertakan URL foto produk yang valid.',
            statusCode: 500,
          );
        }

        final normalizedUrl = R2UrlHelper.normalizePublicUrl(rawUrl) ?? rawUrl;
        onProgress?.call(1.0);
        return normalizedUrl;
      }

      if (response.statusCode == 401) {
        throw ClientException(
          message: (serverMessage != null && serverMessage.isNotEmpty)
              ? serverMessage
              : 'Sesi masuk berakhir. Silakan login ulang sebagai Pemilik Toko.',
          statusCode: 401,
        );
      }

      if (_isExpiredUrlResponse(
          response.statusCode, response.body, serverMessage)) {
        throw ClientException(
          message:
              'Tautan unggah foto telah kedaluwarsa. Silakan ulangi permintaan unggah foto.',
          statusCode: response.statusCode,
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

  /// Mengunggah biner gambar langsung ke Cloudflare R2 menggunakan presigned PUT URL (ADR-012 / TMG-135).
  /// Memvalidasi masa berlaku URL terlebih dahulu dan menolak respons kedaluwarsa secara jujur.
  Future<String> uploadToPresignedUrl({
    required Uri presignedUrl,
    required Uint8List fileBytes,
    required String filename,
    required String publicImageUrl,
    String? contentType,
    DateTime? expiresAt,
    DateTime? now,
    void Function(double progress)? onProgress,
  }) async {
    final cleanFilename = _sanitizeFilename(filename);
    final resolvedMime =
        contentType ?? _inferMimeType(cleanFilename, fileBytes);
    final validationError = ProductThumbnail.validateImageBytes(
      bytes: fileBytes,
      filename: cleanFilename,
      mimeType: resolvedMime,
    );
    if (validationError != null) {
      throw ClientException(message: validationError, statusCode: 400);
    }

    final currentTime = (now ?? DateTime.now()).toUtc();
    final effectiveExpiry =
        expiresAt?.toUtc() ?? _parsePresignedExpiry(presignedUrl);
    if (effectiveExpiry != null && !currentTime.isBefore(effectiveExpiry)) {
      throw const ClientException(
        message:
            'Tautan presigned unggah foto sudah kedaluwarsa. Silakan minta ulang tautan unggah dan coba lagi.',
        statusCode: 410,
      );
    }

    final request = http.StreamedRequest('PUT', presignedUrl)
      ..headers['Content-Type'] = resolvedMime
      ..contentLength = fileBytes.length;

    const chunkSize = 16 * 1024;
    final sendFuture = _httpClient.send(request).timeout(
          const Duration(seconds: 30),
        );

    int sentBytes = 0;
    while (sentBytes < fileBytes.length) {
      final end = (sentBytes + chunkSize < fileBytes.length)
          ? sentBytes + chunkSize
          : fileBytes.length;
      request.sink.add(fileBytes.sublist(sentBytes, end));
      sentBytes = end;
      if (fileBytes.isNotEmpty) {
        onProgress?.call((sentBytes / fileBytes.length) * 0.90);
      }
    }
    await request.sink.close();

    try {
      final streamedResponse = await sendFuture;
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
          // Body dapat berupa XML S3/R2 saat signature ditolak
        }
      }

      final serverMessage = _extractUploadErrorMessage(response.body, decoded);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!ProductThumbnail.isValidNetworkImageUrl(publicImageUrl)) {
          throw const ServerException(
            message:
                'Referensi URL publik gambar tidak valid setelah unggah presigned URL.',
            statusCode: 500,
          );
        }
        onProgress?.call(1.0);
        return publicImageUrl.trim();
      }

      if (_isExpiredUrlResponse(
          response.statusCode, response.body, serverMessage)) {
        throw ClientException(
          message:
              'Tautan presigned unggah foto telah kedaluwarsa di penyimpanan R2. Silakan coba unggah ulang.',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode >= 400 && response.statusCode < 500) {
        throw ClientException(
          message: (serverMessage != null && serverMessage.isNotEmpty)
              ? serverMessage
              : 'Unggah ke Cloudflare R2 ditolak (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      throw ServerException(
        message: (serverMessage != null && serverMessage.isNotEmpty)
            ? serverMessage
            : 'Gagal mengunggah berkas ke Cloudflare R2 (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const NetworkException(
        message:
            'Waktu unggah presigned URL ke Cloudflare R2 habis. Periksa koneksi lalu coba lagi.',
      );
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi terputus saat mengunggah ke Cloudflare R2. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke Cloudflare R2: ${e.message}',
      );
    }
  }

  String _inferMimeType(String filename, Uint8List bytes) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50) {
      return 'image/png';
    }
    if (bytes.length >= 12 && bytes[0] == 0x52 && bytes[8] == 0x57) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  DateTime? _parsePresignedExpiry(Uri uri) {
    final amzDate =
        uri.queryParameters['X-Amz-Date'] ?? uri.queryParameters['x-amz-date'];
    final amzExpiresRaw = uri.queryParameters['X-Amz-Expires'] ??
        uri.queryParameters['x-amz-expires'];
    if (amzDate == null || amzExpiresRaw == null) return null;
    final expiresSeconds = int.tryParse(amzExpiresRaw.trim());
    if (expiresSeconds == null) return null;

    // Format ISO8601 basic AWS/R2 SigV4: YYYYMMDDTHHMMSSZ
    final match = RegExp(
      r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$',
    ).firstMatch(amzDate.trim());
    if (match == null) return null;

    final issuedAt = DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
    return issuedAt.add(Duration(seconds: expiresSeconds));
  }

  String? _extractUploadErrorMessage(
    String rawBody,
    Map<String, dynamic> decoded,
  ) {
    final jsonMsg = (decoded['message'] ?? decoded['error'])?.toString().trim();
    if (jsonMsg != null && jsonMsg.isNotEmpty) return jsonMsg;

    final xmlMessage =
        RegExp(r'<Message>([^<]+)</Message>', caseSensitive: false)
            .firstMatch(rawBody)
            ?.group(1)
            ?.trim();
    if (xmlMessage != null && xmlMessage.isNotEmpty) return xmlMessage;

    final xmlCode = RegExp(r'<Code>([^<]+)</Code>', caseSensitive: false)
        .firstMatch(rawBody)
        ?.group(1)
        ?.trim();
    if (xmlCode != null && xmlCode.isNotEmpty) return xmlCode;
    return null;
  }

  bool _isExpiredUrlResponse(
    int statusCode,
    String rawBody,
    String? serverMessage,
  ) {
    if (statusCode == 410) return true;
    final combined = '${serverMessage ?? ''} $rawBody'.toLowerCase();
    return combined.contains('request has expired') ||
        combined.contains('presigned') && combined.contains('expir') ||
        combined.contains('expiredtoken') ||
        combined.contains('kedaluwarsa') ||
        combined.contains('x-amz-expires');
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
    } on AppException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Gagal menghapus barang: $e');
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
        'new_stock': newStock,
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
