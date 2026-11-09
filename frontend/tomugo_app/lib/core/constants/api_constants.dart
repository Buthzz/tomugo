// Konstanta URL dan endpoint API backend Tomugo

/// Konfigurasi URL dan path endpoint resmi Tomugo RESTful API.
class ApiConstants {
  ApiConstants._();

  /// URL dasar API backend lingkungan produksi (Arcane)
  static const String baseUrlProduction = 'https://api-tomugo.zenx.my.id';

  /// URL dasar API backend lingkungan lokal (Android Emulator ke Host)
  static const String baseUrlDevelopment = 'http://10.0.2.2:8080';

  /// URL dasar API default yang aktif digunakan
  static const String baseUrl = baseUrlProduction;

  // Endpoint Autentikasi (Google OAuth & JWT)
  static const String googleLogin = '/api/v1/auth/google';
  static const String register = '/api/v1/auth/register';
  static const String refreshToken = '/api/v1/auth/refresh';
  static const String me = '/api/v1/auth/me';

  // Endpoint Manajemen Produk & Stok
  static const String products = '/api/v1/products';

  // Endpoint Server Health & Dokumentasi Scalar
  static const String health = '/health';
  static const String docs = '/docs';
  static const String openapiYaml = '/openapi.yaml';
}
