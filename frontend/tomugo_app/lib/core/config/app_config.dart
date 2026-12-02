// Konfigurasi aplikasi dari environment (--dart-define / --dart-define-from-file=.env)
// Mengikuti standar industri: tidak ada secret/kredensial yang di-hardcode ke repository.
import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  /// Versi aplikasi Frontend TOMUGO (wajib sinkron dengan `pubspec.yaml` & `VERSIONS.md`)
  static const String frontendVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '2.2.2',
  );

  /// Nomor build aplikasi Frontend TOMUGO (wajib sinkron dengan `+BUILD` di `pubspec.yaml`)
  static const String frontendBuildNumber = String.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: '2008',
  );

  static String get frontendVersionLabel =>
      'v$frontendVersion (build $frontendBuildNumber)';

  /// Web OAuth Client ID (Server Client ID) untuk verifikasi backend API
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '592491258182-ht6vt58go6dsk1tq4d2lg3oqtpncpcc1.apps.googleusercontent.com',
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

  /// Flag integrasi endpoint tarif pengiriman dinamis TMG-74 (`POST /api/v1/shipping/rates`).
  /// Aktif secara default karena endpoint Biteship & kurir desa sudah tersedia di backend live.
  static const bool enableDynamicShippingRates = bool.fromEnvironment(
    'ENABLE_DYNAMIC_SHIPPING_RATES',
    defaultValue: true,
  );

  /// Flag opt-in eksplisit untuk mengaktifkan Mode Uji Ganti Peran pada
  /// lingkungan pengujian/staging non-produksi
  /// (`--dart-define=ENABLE_AUTHORIZED_TEST_ROLE_SWITCHER=true`).
  /// Selalu false secara default agar APK produksi tidak memiliki jalur role spoofing.
  static const bool enableAuthorizedTestRoleSwitcher = bool.fromEnvironment(
    'ENABLE_AUTHORIZED_TEST_ROLE_SWITCHER',
    defaultValue: false,
  );

  /// Flag opt-in eksplisit untuk demonstrasi lokal terisolasi menggunakan
  /// [MockAuthRepository] tanpa mengirim token mock ke production API
  /// (`--dart-define=USE_ISOLATED_DEMO_AUTH=true`).
  static const bool useIsolatedDemoAuth = bool.fromEnvironment(
    'USE_ISOLATED_DEMO_AUTH',
    defaultValue: false,
  );

  /// Menentukan apakah aplikasi berjalan dalam mode demo lokal terisolasi
  /// (`--dart-define=USE_ISOLATED_DEMO_AUTH=true`) pada build non-release.
  static bool get isIsolatedDemoMode => !kReleaseMode && useIsolatedDemoAuth;

  /// Menentukan apakah lingkungan saat ini diotorisasi untuk menampilkan
  /// kontrol Ganti Peran (Mode Uji).
  /// Tidak pernah aktif pada production release (`kReleaseMode == true`).
  static bool isRoleSwitcherAuthorized({bool? overrideDebugMode}) {
    if (kReleaseMode) {
      return false;
    }
    final isDebug = overrideDebugMode ?? kDebugMode;
    return isDebug || enableAuthorizedTestRoleSwitcher || useIsolatedDemoAuth;
  }
}
