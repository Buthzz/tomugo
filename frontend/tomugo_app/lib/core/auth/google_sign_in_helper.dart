// Helper resmi Google Sign-In Android menggunakan google_sign_in v6 (TMG-18)
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../config/app_config.dart';

/// Status hasil pemanggilan native Google Sign-In
enum GoogleSignInOutcomeStatus {
  success,
  cancelled,
  configurationError,
  networkError,
  failed,
}

/// Hasil terstruktur dari alur native Google Sign-In tanpa fallback dummy
@immutable
class GoogleSignInOutcome {
  final GoogleSignInOutcomeStatus status;
  final String? idToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final String? errorMessage;

  const GoogleSignInOutcome({
    required this.status,
    this.idToken,
    this.email,
    this.displayName,
    this.photoUrl,
    this.errorMessage,
  });

  bool get isSuccess =>
      status == GoogleSignInOutcomeStatus.success &&
      idToken != null &&
      idToken!.trim().isNotEmpty;
}

/// Wrapper terpusat untuk Google Sign-In native agar konsisten di LoginPage dan LoginGateBottomSheet
class GoogleSignInHelper {
  GoogleSignInHelper._();

  static String? _lastSignedInPhotoUrl;
  static String? get lastSignedInPhotoUrl => _lastSignedInPhotoUrl;

  /// Hook khusus pengujian otomatis (unit/widget test).
  /// Tidak pernah diset pada alur runtime aplikasi produksi.
  @visibleForTesting
  static Future<GoogleSignInOutcome> Function()? testSignInOverride;

  static GoogleSignIn _createClient() {
    final serverId = AppConfig.googleServerClientId.trim();
    return GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: serverId.isNotEmpty ? serverId : null,
    );
  }

  /// Meluncurkan dialog pemilih akun Google resmi perangkat Android.
  /// Tidak pernah mengembalikan akun dummy atau token palsu saat terjadi error.
  static Future<GoogleSignInOutcome> signIn() async {
    if (!kReleaseMode && testSignInOverride != null) {
      return testSignInOverride!();
    }

    final googleSignIn = _createClient();
    try {
      await googleSignIn.signOut().catchError((_) => null);
      final account = await googleSignIn.signIn();
      if (account == null) {
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.cancelled,
          errorMessage: 'Proses masuk dengan Google dibatalkan.',
        );
      }

      if (account.email.trim().isEmpty) {
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.failed,
          errorMessage:
              'Akun Google tidak menyertakan alamat email yang valid.',
        );
      }

      final auth = await account.authentication;
      final idToken = auth.idToken?.trim();
      if (idToken == null || idToken.isEmpty) {
        debugPrint(
          'Google Sign-In configuration error: idToken kosong untuk ${account.email}',
        );
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.configurationError,
          errorMessage:
              'Masuk dengan Google gagal memverifikasi token perangkat. Periksa konfigurasi OAuth aplikasi atau coba lagi.',
        );
      }

      final trimmedPhoto = account.photoUrl?.trim();
      if (trimmedPhoto != null && trimmedPhoto.isNotEmpty) {
        _lastSignedInPhotoUrl = trimmedPhoto;
      }

      return GoogleSignInOutcome(
        status: GoogleSignInOutcomeStatus.success,
        idToken: idToken,
        email: account.email.trim(),
        displayName: account.displayName,
        photoUrl: account.photoUrl,
      );
    } on PlatformException catch (e) {
      debugPrint(
        'Google Sign-In native PlatformException: code=${e.code}, message=${e.message}, details=${e.details}',
      );
      final combined =
          '${e.code} ${e.message ?? ''} ${e.details ?? ''}'.toLowerCase();

      if (combined.contains('sign_in_canceled') ||
          combined.contains('canceled') ||
          combined.contains('cancelled') ||
          combined.contains('12501')) {
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.cancelled,
          errorMessage: 'Proses masuk dengan Google dibatalkan.',
        );
      }

      if (combined.contains('network_error') ||
          combined.contains('apiexception: 7')) {
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.networkError,
          errorMessage:
              'Koneksi internet terganggu saat menghubungi layanan Google. Periksa jaringan Anda lalu coba lagi.',
        );
      }

      if (combined.contains('apiexception: 10') ||
          combined.contains('developer_error') ||
          combined.contains('sign_in_failed') ||
          combined.contains('12500')) {
        return const GoogleSignInOutcome(
          status: GoogleSignInOutcomeStatus.configurationError,
          errorMessage:
              'Layanan masuk Google tidak dapat memverifikasi aplikasi ini (kesalahan konfigurasi OAuth/SHA-1). Silakan coba lagi atau hubungi tim pengembang.',
        );
      }

      return const GoogleSignInOutcome(
        status: GoogleSignInOutcomeStatus.failed,
        errorMessage:
            'Gagal masuk menggunakan akun Google. Silakan coba lagi beberapa saat.',
      );
    } catch (e) {
      debugPrint('Google Sign-In unexpected error: $e');
      return const GoogleSignInOutcome(
        status: GoogleSignInOutcomeStatus.failed,
        errorMessage:
            'Terjadi kendala saat menghubungkan akun Google. Silakan coba lagi.',
      );
    }
  }

  /// Membersihkan sesi Google Sign-In pada perangkat saat logout
  static Future<void> signOutQuietly() async {
    if (!kReleaseMode && testSignInOverride != null) return;
    try {
      await _createClient().signOut();
    } catch (_) {}
  }
}
