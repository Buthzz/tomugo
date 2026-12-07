// Klien HTTP untuk komunikasi dengan backend RESTful API TOMUGO
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../errors/app_exception.dart';

/// Kontrak klien API untuk request jaringan
abstract class ApiClient {
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  });

  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  });

  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  });

  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  });

  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  });
}

/// Implementasi klien API berbasis package http
class HttpApiClient implements ApiClient {
  static const Duration _defaultTimeout = Duration(seconds: 25);

  final http.Client _client;
  final String _baseUrl;

  HttpApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConstants.baseUrl;

  /// URL dasar target API yang sedang digunakan instance ini
  String get baseUrl => _baseUrl;

  Map<String, dynamic> _processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) {
        return {'success': true};
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      } else if (decoded is List) {
        return {'success': true, 'data': decoded};
      }
      throw const ServerException(message: 'Format respon server tidak valid.');
    } else if (response.statusCode >= 400 && response.statusCode < 500) {
      String errMsg = 'Permintaan tidak valid (${response.statusCode})';
      try {
        final errBody = jsonDecode(response.body);
        if (errBody is Map && errBody['message'] != null) {
          errMsg = errBody['message'].toString();
        }
      } catch (_) {}
      throw ClientException(message: errMsg, statusCode: response.statusCode);
    } else {
      String errMsg =
          'Server sedang mengalami kendala (${response.statusCode})';
      if (response.statusCode > 500) {
        try {
          final errBody = jsonDecode(response.body);
          if (errBody is Map && errBody['message'] != null) {
            final parsed = errBody['message'].toString().trim();
            if (parsed.isNotEmpty) {
              errMsg = parsed;
            }
          }
        } catch (_) {}
      }
      throw ServerException(
        message: errMsg,
        statusCode: response.statusCode,
      );
    }
  }

  Uri _buildUri(String endpoint, [Map<String, String>? queryParameters]) {
    final baseUri = Uri.parse('$_baseUrl$endpoint');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      return baseUri.replace(queryParameters: queryParameters);
    }
    return baseUri;
  }

  Future<Map<String, dynamic>> _execute({
    required Future<http.Response> Function() requestFn,
    Duration? timeout,
    bool retryTransientOnce = false,
  }) async {
    final effectiveTimeout = timeout ?? _defaultTimeout;
    int attempt = 0;

    while (true) {
      attempt++;
      try {
        final response = await requestFn().timeout(effectiveTimeout);
        return _processResponse(response);
      } on TimeoutException {
        if (retryTransientOnce && attempt == 1) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        throw const NetworkException(
          message: 'Waktu koneksi ke server habis. Silakan coba lagi.',
        );
      } on SocketException catch (e) {
        if (retryTransientOnce && attempt == 1) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        throw NetworkException(
          message:
              'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
        );
      } on http.ClientException catch (e) {
        if (retryTransientOnce && attempt == 1) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        throw NetworkException(
          message: 'Gagal terhubung ke server API: ${e.message}',
        );
      } catch (e) {
        if (e is AppException) rethrow;
        throw ServerException(message: 'Terjadi kesalahan sistem: $e');
      }
    }
  }

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _buildUri(endpoint, queryParameters);
    return _execute(
      timeout: timeout,
      retryTransientOnce: true,
      requestFn: () => _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          ...?headers,
        },
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _buildUri(endpoint);
    final String? encodedBody = body != null ? jsonEncode(body) : null;
    return _execute(
      timeout: timeout,
      requestFn: () => _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...?headers,
        },
        body: encodedBody,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _buildUri(endpoint);
    final String? encodedBody = body != null ? jsonEncode(body) : null;
    return _execute(
      timeout: timeout,
      requestFn: () => _client.put(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...?headers,
        },
        body: encodedBody,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _buildUri(endpoint);
    final String? encodedBody = body != null ? jsonEncode(body) : null;
    return _execute(
      timeout: timeout,
      requestFn: () => _client.patch(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...?headers,
        },
        body: encodedBody,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _buildUri(endpoint);
    return _execute(
      timeout: timeout,
      requestFn: () => _client.delete(
        uri,
        headers: {
          'Accept': 'application/json',
          ...?headers,
        },
      ),
    );
  }
}
