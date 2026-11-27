// Konfigurasi aplikasi dari environment (--dart-define / --dart-define-from-file=.env)
// Mengikuti standar industri: tidak ada secret/kredensial yang di-hardcode ke repository.
class AppConfig {
  AppConfig._();

  /// Web OAuth Client ID (Server Client ID) untuk verifikasi backend API
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '592491258182-ht6vi96lq2l5f6l3eim3d5f50228340m.apps.googleusercontent.com',
  );

  /// Android OAuth Client ID
  static const String googleAndroidClientId = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
    defaultValue:
        '592491258182-fugvvhcl90obphnsgf6q8q381mbb9ot1.apps.googleusercontent.com',
  );

  /// URL dasar API backend lingkungan aktif
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-tomugo.zenx.my.id',
  );

  /// Flag integrasi endpoint tarif pengiriman dinamis TMG-74.
  /// Secara default false karena `/api/v1/shipping/rates` belum tersedia di router backend (HTTP 404).
  static const bool enableDynamicShippingRates = bool.fromEnvironment(
    'ENABLE_DYNAMIC_SHIPPING_RATES',
    defaultValue: false,
  );
}
