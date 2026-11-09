// Kelas exception kustom untuk penanganan error aplikasi TOMUGO

/// Kelas dasar exception aplikasi
abstract class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException({required this.message, this.statusCode});

  @override
  String toString() => message;
}

/// Kesalahan pada sisi server (HTTP 5xx atau respon tidak valid)
class ServerException extends AppException {
  const ServerException({required super.message, super.statusCode});
}

/// Kesalahan koneksi jaringan (timeout, offline, socket error)
class NetworkException extends AppException {
  const NetworkException({required super.message, super.statusCode});
}

/// Kesalahan permintaan klien (HTTP 4xx)
class ClientException extends AppException {
  const ClientException({required super.message, super.statusCode});
}
