// Kontrak interface repository autentikasi TOMUGO
import '../../data/models/auth_user_model.dart';

abstract class AuthRepository {
  /// Masuk dengan alamat email dan kata sandi
  Future<AuthResult> loginWithEmailPassword({
    required String email,
    required String password,
  });

  /// Masuk atau daftar menggunakan Google Sign-In
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  });

  /// Lengkapi profil untuk akun Google baru atau profil belum lengkap
  Future<AuthResult> completeProfile({
    required String name,
    required String email,
    required String phoneNumber,
    required UserRole role,
    required bool agreedToTerms,
    String? onboardingToken,
  });

  /// Menautkan akun Google ke akun email/password yang sudah ada
  Future<AuthResult> linkAccount({
    required String email,
    required String password,
    required String googleIdToken,
  });

  /// Keluar dari sesi aplikasi
  Future<void> logout();

  /// Mendapatkan data pengguna yang sedang login saat ini
  Future<AuthUser?> getCurrentUser();

  /// Memuat ulang profil pengguna terbaru dari backend (GET /api/v1/users/me)
  Future<AuthUser?> fetchProfile() async => getCurrentUser();

  /// Memperbarui profil pengguna (misalnya nomor HP, nama, dan foto avatar)
  Future<AuthUser?> updateProfile(
      {String? name, String? phoneNumber, String? avatarUrl});

  /// Mengunggah berkas foto profil pengguna ke Cloudflare R2
  Future<AuthUser?> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  });

  /// Mendapatkan daftar akun kasir (Owner only)
  Future<List<AuthUser>> getCashiers();

  /// Membuat akun kasir baru
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  });

  /// Memperbarui data akun kasir (nama, email, nomor HP)
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  });

  /// Mengaktifkan atau menonaktifkan akun kasir
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  });

  /// Menghapus akun kasir dari sistem
  Future<bool> deleteCashier({
    required String id,
    required String email,
  });

  /// Mendapatkan daftar seluruh akun terdaftar (Owner only)
  Future<List<AuthUser>> getAllUsers() async => getCashiers();

  /// Mengubah peran dan status aktif akun terdaftar (Owner only)
  Future<AuthUser?> updateUserRole({
    required String userId,
    required UserRole role,
    bool? isActive,
  }) async =>
      null;
}
