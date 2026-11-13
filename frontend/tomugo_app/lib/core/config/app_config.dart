// Konfigurasi aplikasi dari environment (--dart-define / --dart-define-from-file=.env)
// Mengikuti standar industri: tidak ada secret/kredensial yang di-hardcode ke repository.
class AppConfig {
  AppConfig._();

  /// Web OAuth Client ID (Server Client ID) untuk verifikasi backend API
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  /// Android OAuth Client ID
  static const String googleAndroidClientId = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
    defaultValue: '',
  );

  /// URL dasar API backend lingkungan aktif
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-tomugo.zenx.my.id',
  );
}
