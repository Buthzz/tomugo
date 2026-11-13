// Klien HTTP untuk komunikasi dengan backend RESTful API TOMUGO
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
  final http.Client _client;
  final String _baseUrl;

  HttpApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConstants.baseUrl;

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
      throw ServerException(
        message: 'Server sedang mengalami kendala (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout = const Duration(seconds: 10),
  }) async {
    try {
      final baseUri = Uri.parse('$_baseUrl$endpoint');
      final uri = queryParameters != null && queryParameters.isNotEmpty
          ? baseUri.replace(queryParameters: queryParameters)
          : baseUri;

      final response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          ...?headers,
        },
      ).timeout(timeout ?? const Duration(seconds: 10));

      return _processResponse(response);
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server API: ${e.message}',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(message: 'Terjadi kesalahan sistem: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout = const Duration(seconds: 10),
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$endpoint');
      final String? encodedBody = body != null ? jsonEncode(body) : null;

      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              ...?headers,
            },
            body: encodedBody,
          )
          .timeout(timeout ?? const Duration(seconds: 10));

      return _processResponse(response);
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server API: ${e.message}',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(message: 'Terjadi kesalahan sistem: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout = const Duration(seconds: 10),
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$endpoint');
      final String? encodedBody = body != null ? jsonEncode(body) : null;

      final response = await _client
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              ...?headers,
            },
            body: encodedBody,
          )
          .timeout(timeout ?? const Duration(seconds: 10));

      return _processResponse(response);
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server API: ${e.message}',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(message: 'Terjadi kesalahan sistem: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout = const Duration(seconds: 10),
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$endpoint');
      final String? encodedBody = body != null ? jsonEncode(body) : null;

      final response = await _client
          .patch(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              ...?headers,
            },
            body: encodedBody,
          )
          .timeout(timeout ?? const Duration(seconds: 10));

      return _processResponse(response);
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server API: ${e.message}',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(message: 'Terjadi kesalahan sistem: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout = const Duration(seconds: 10),
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$endpoint');

      final response = await _client.delete(
        uri,
        headers: {
          'Accept': 'application/json',
          ...?headers,
        },
      ).timeout(timeout ?? const Duration(seconds: 10));

      return _processResponse(response);
    } on SocketException catch (e) {
      throw NetworkException(
        message:
            'Koneksi jaringan terputus. Pastikan perangkat terhubung ke internet. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal terhubung ke server API: ${e.message}',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(message: 'Terjadi kesalahan sistem: $e');
    }
  }
}
