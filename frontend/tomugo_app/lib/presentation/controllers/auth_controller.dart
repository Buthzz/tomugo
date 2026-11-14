// Controller autentikasi in-memory untuk TOMUGO
import 'package:flutter/foundation.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  static final AuthController _instance = AuthController._internal();
  factory AuthController({AuthRepository? repository}) {
    if (repository != null) {
      _instance._repository = repository;
    }
    return _instance;
  }
  AuthController._internal() : _repository = AuthRepositoryImpl();

  AuthRepository _repository;

  AuthUser? _currentUser;
  AuthUser? _pendingGoogleUser;
  String? _onboardingToken;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  AuthResult? _lastResult;

  // Getters
  AuthUser? get currentUser => _currentUser;
  AuthUser? get pendingGoogleUser => _pendingGoogleUser;
  String? get onboardingToken => _onboardingToken;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  AuthResult? get lastResult => _lastResult;
  AuthRepository get repository => _repository;
  String? get accessToken => _currentUser?.token;

  bool get isAuthenticated =>
      _currentUser != null && _currentUser!.isProfileComplete;
  UserRole? get userRole => _currentUser?.role;

  /// Update repository (berguna untuk testing / mock switching)
  void setRepository(AuthRepository repo) {
    _repository = repo;
    notifyListeners();
  }

  /// Masuk dengan Alamat Email dan Kata Sandi
  Future<AuthResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.loginWithEmailPassword(
        email: email,
        password: password,
      );

      _lastResult = result;
      if (result.status == AuthStatus.authenticated) {
        _currentUser = result.user;
        _successMessage = 'Berhasil masuk ke TOMUGO.';
      } else {
        _errorMessage =
            result.errorMessage ?? 'Alamat email atau kata sandi tidak sesuai.';
      }

      _setLoading(false);
      return result;
    } catch (e) {
      final result = AuthResult(
        status: AuthStatus.networkError,
        errorMessage: 'Terjadi kesalahan sistem: ${e.toString()}',
      );
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return result;
    }
  }

  /// Masuk atau Daftar melalui Google Sign-In resmi
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.signInWithGoogle(
        mockCase: mockCase,
        emailOrToken: emailOrToken,
      );
      _lastResult = result;

      switch (result.status) {
        case AuthStatus.authenticated:
          // Case A: Akun Google ada dan profil sudah lengkap
          _currentUser = result.user;
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _successMessage = 'Berhasil masuk via Google.';
          break;

        case AuthStatus.profileIncomplete:
          // Case B & C: Akun Google valid tetapi profil belum lengkap
          _pendingGoogleUser = result.user;
          _onboardingToken = result.onboardingToken;
          break;

        case AuthStatus.accountLinkRequired:
          // Case D: Email sudah dipakai akun Email/Password
          _errorMessage = result.errorMessage;
          break;

        case AuthStatus.cancelled:
          _errorMessage = result.errorMessage ?? 'Masuk Google dibatalkan.';
          break;

        case AuthStatus.sessionExpired:
          _currentUser = null;
          _errorMessage = result.errorMessage ??
              'Sesi Google Anda telah berakhir. Silakan masuk kembali.';
          break;

        case AuthStatus.networkError:
        case AuthStatus.authFailed:
        case AuthStatus.accountDisabled:
          _errorMessage = result.errorMessage ?? 'Gagal masuk dengan Google.';
          break;
      }

      _setLoading(false);
      return result;
    } catch (e) {
      final result = AuthResult(
        status: AuthStatus.networkError,
        errorMessage: 'Koneksi ke layanan Google terganggu: ${e.toString()}',
      );
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return result;
    }
  }

  /// Lengkapi Profil untuk Pengguna Akun Google Baru / Belum Lengkap
  Future<AuthResult> completeProfile({
    required String name,
    required String email,
    required String phoneNumber,
    required UserRole role,
    required bool agreedToTerms,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.completeProfile(
        name: name,
        email: email,
        phoneNumber: phoneNumber,
        role: role,
        agreedToTerms: agreedToTerms,
        onboardingToken: _onboardingToken,
      );

      _lastResult = result;
      if (result.status == AuthStatus.authenticated) {
        _currentUser = result.user;
        _pendingGoogleUser = null;
        _onboardingToken = null;
        _successMessage = 'Profil berhasil dilengkapi!';
      } else {
        _errorMessage = result.errorMessage ?? 'Gagal melengkapi profil.';
      }

      _setLoading(false);
      return result;
    } catch (e) {
      final result = AuthResult(
        status: AuthStatus.networkError,
        errorMessage: 'Gagal menghubungi server: ${e.toString()}',
      );
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return result;
    }
  }

  /// Hubungkan Akun Google ke Akun Lama (Case D)
  Future<AuthResult> linkAccount({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.linkAccount(
        email: email,
        password: password,
        googleIdToken: 'mock-google-id-token',
      );

      _lastResult = result;
      if (result.status == AuthStatus.authenticated) {
        _currentUser = result.user;
        _successMessage = 'Akun Google berhasil dihubungkan!';
      } else {
        _errorMessage = result.errorMessage ?? 'Gagal menghubungkan akun.';
      }

      _setLoading(false);
      return result;
    } catch (e) {
      final result = AuthResult(
        status: AuthStatus.networkError,
        errorMessage: 'Gagal menghubungkan akun: ${e.toString()}',
      );
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return result;
    }
  }

  /// Keluar dari sesi
  Future<void> logout() async {
    await _repository.logout();
    _currentUser = null;
    _pendingGoogleUser = null;
    _onboardingToken = null;
    _clearMessages();
    notifyListeners();
  }

  /// Set pending google user secara manual (untuk testing/preview)
  void setPendingGoogleUser(AuthUser user, String? onboardingToken) {
    _pendingGoogleUser = user;
    _onboardingToken = onboardingToken;
    notifyListeners();
  }

  void clearMessages() {
    _clearMessages();
    notifyListeners();
  }

  /// Menampilkan pesan kesalahan secara langsung pada UI
  void setErrorMessage(String message) {
    _errorMessage = message;
    _successMessage = null;
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Set user aktif secara manual (untuk pengujian role switching / re-login)
  void setCurrentUser(AuthUser? user) {
    _currentUser = user;
    notifyListeners();
  }

  /// Memperbarui nomor HP profil pengguna aktif (CRUD Profil)
  Future<bool> updatePhoneNumber(String newPhone) async {
    _setLoading(true);
    try {
      final updated = await _repository.updateProfile(phoneNumber: newPhone);
      if (updated != null) {
        _currentUser = updated;
        _successMessage = 'Nomor HP berhasil diperbarui.';
        _setLoading(false);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _errorMessage = 'Gagal memperbarui nomor HP: $e';
    }
    _setLoading(false);
    notifyListeners();
    return false;
  }

  /// Memperbarui nama profil pengguna aktif (CRUD Profil)
  Future<bool> updateName(String newName) async {
    _setLoading(true);
    try {
      final updated = await _repository.updateProfile(name: newName);
      if (updated != null) {
        _currentUser = updated;
        _successMessage = 'Nama berhasil diperbarui.';
        _setLoading(false);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _errorMessage = 'Gagal memperbarui nama: $e';
    }
    _setLoading(false);
    notifyListeners();
    return false;
  }

  /// Memperbarui foto avatar profil pengguna aktif (CRUD Profil)
  Future<bool> updateAvatar(String avatarUrl) async {
    _setLoading(true);
    try {
      final updated = await _repository.updateProfile(avatarUrl: avatarUrl);
      if (updated != null) {
        _currentUser = updated;
        _successMessage = 'Foto profil berhasil diperbarui.';
        _setLoading(false);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _errorMessage = 'Gagal memperbarui foto profil: $e';
    }
    _setLoading(false);
    notifyListeners();
    return false;
  }

  /// Mengunggah berkas foto avatar pengguna ke Cloudflare R2
  Future<bool> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  }) async {
    _setLoading(true);
    try {
      final updated = await _repository.uploadAvatar(
        fileBytes: fileBytes,
        filename: filename,
      );
      if (updated != null) {
        _currentUser = updated;
        _successMessage = 'Foto profil berhasil diunggah ke cloud!';
        _setLoading(false);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _errorMessage = 'Gagal mengunggah foto profil: $e';
    }
    _setLoading(false);
    notifyListeners();
    return false;
  }

  List<AuthUser> _cachedCashiers = [];
  List<AuthUser> get cachedCashiers => _cachedCashiers;

  /// Memuat daftar akun kasir secara asynchronous
  Future<List<AuthUser>> loadCashiers() async {
    final list = await _repository.getCashiers();
    _cachedCashiers = list;
    notifyListeners();
    return list;
  }

  /// Mendapatkan daftar akun kasir (Phase 5 / CRUD Kasir)
  List<AuthUser> getCashiers() {
    if (_cachedCashiers.isNotEmpty) return _cachedCashiers;
    if (_repository is MockAuthRepository) {
      final list = (_repository as MockAuthRepository).getCashiersSync();
      _cachedCashiers = list;
      return list;
    }
    return [];
  }

  /// Membuat akun kasir baru (Phase 5 / CRUD Kasir)
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async {
    final cashier = await _repository.createCashier(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );
    await loadCashiers();
    return cashier;
  }

  /// Memperbarui data akun kasir (nama, email, no hp)
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    final cashier = await _repository.updateCashier(
      id: id,
      name: name,
      email: email,
      phone: phone,
    );
    await loadCashiers();
    return cashier;
  }

  /// Mengaktifkan atau menonaktifkan akun kasir (Phase 5 / CRUD Kasir)
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  }) async {
    final success = await _repository.setCashierStatus(
      id: id,
      email: email,
      isActive: isActive,
    );
    await loadCashiers();
    return success;
  }

  /// Menghapus akun kasir dari sistem (Phase 5 / CRUD Kasir)
  Future<bool> deleteCashier({
    required String id,
    required String email,
  }) async {
    final success = await _repository.deleteCashier(
      id: id,
      email: email,
    );
    await loadCashiers();
    return success;
  }

  /// Validasi isolasi data pengguna lain (Scenario 15)
  bool canAccessUserData({required String targetUserId}) {
    if (_currentUser == null) return false;
    if (_repository is MockAuthRepository) {
      return (_repository as MockAuthRepository).canAccessUserData(
        requesterId: _currentUser!.id,
        targetUserId: targetUserId,
      );
    }
    return _currentUser!.id == targetUserId;
  }

  /// Reset state untuk keperluan pengujian
  void reset() {
    _currentUser = null;
    _pendingGoogleUser = null;
    _onboardingToken = null;
    _isLoading = false;
    _errorMessage = null;
    _successMessage = null;
    _lastResult = null;
    notifyListeners();
  }
}
