// Controller autentikasi dengan dukungan persistensi sesi lokal TOMUGO
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/auth/google_sign_in_helper.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/router/route_guard.dart';
import '../../core/utils/cashier_form_validator.dart';
import '../../data/datasources/local/auth_local_datasource.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import 'guided_tour_controller.dart';
import 'pos_controller.dart';

class AuthController extends ChangeNotifier {
  static final AuthController _instance = AuthController._internal();
  factory AuthController({
    AuthRepository? repository,
    AuthLocalDataSource? localDataSource,
  }) {
    if (repository != null) {
      _instance._repository = repository;
    }
    if (localDataSource != null) {
      _instance._localDataSource = localDataSource;
    }
    return _instance;
  }
  AuthController._internal()
      : _repository = AppConfig.isIsolatedDemoMode
            ? MockAuthRepository()
            : AuthRepositoryImpl(
                enableDebugRoleSwitch:
                    !kReleaseMode && AppConfig.enableAuthorizedTestRoleSwitcher,
              ),
        _localDataSource = AuthLocalDataSource();

  AuthRepository _repository;
  AuthLocalDataSource _localDataSource;

  AuthUser? _currentUser;
  AuthUser? _pendingGoogleUser;
  String? _onboardingToken;
  bool _isLoading = false;
  bool _isSwitchingRole = false;
  UserRole? _switchingTargetRole;
  String? _errorMessage;
  String? _successMessage;
  AuthResult? _lastResult;

  // Getters
  AuthUser? get currentUser => _currentUser;
  AuthUser? get pendingGoogleUser => _pendingGoogleUser;
  String? get onboardingToken => _onboardingToken;
  bool get isLoading => _isLoading;
  bool get isSwitchingRole => _isSwitchingRole;
  UserRole? get switchingTargetRole => _switchingTargetRole;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  AuthResult? get lastResult => _lastResult;
  AuthRepository get repository => _repository;
  bool get isDemoAuthMode => _repository is MockAuthRepository;
  bool canSwitchDemoRole({bool? overrideDebugMode}) {
    if (!AppConfig.isRoleSwitcherAuthorized(
      overrideDebugMode: overrideDebugMode,
    )) {
      return false;
    }
    if (_repository is MockAuthRepository) return true;
    if (_repository is AuthRepositoryImpl) {
      return (_repository as AuthRepositoryImpl).canDebugRoleSwitch;
    }
    return false;
  }

  String? get accessToken => _currentUser?.token;

  bool get isAuthenticated =>
      _currentUser != null &&
      _currentUser!.isProfileComplete &&
      _currentUser!.isActive &&
      _currentUser!.role != UserRole.unknown;
  bool get isGuest => !isAuthenticated;
  UserRole? get userRole => isAuthenticated ? _currentUser?.role : null;

  void _persistSession(AuthUser? user) {
    if (user == null ||
        !user.isProfileComplete ||
        !user.isActive ||
        user.role == UserRole.unknown) {
      unawaited(_localDataSource.clearSession());
      return;
    }
    final refresh = _repository is AuthRepositoryImpl
        ? (_repository as AuthRepositoryImpl).refreshToken
        : null;
    unawaited(_localDataSource.saveSession(user: user, refreshToken: refresh));
  }

  /// Memulihkan sesi pengguna tersimpan saat aplikasi dimulai ulang.
  Future<void> restoreSession() async {
    final session = await _localDataSource.loadSession();
    if (session == null ||
        !session.user.isProfileComplete ||
        !session.user.isActive ||
        session.user.role == UserRole.unknown) {
      await _localDataSource.clearSession();
      _currentUser = null;
      return;
    }

    _currentUser = session.user;
    _cachedCashiers = [];
    if (_repository is AuthRepositoryImpl) {
      (_repository as AuthRepositoryImpl).restoreSession(
        session.user,
        refreshToken: session.refreshToken,
      );
    }
    notifyListeners();
  }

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
        _persistSession(_currentUser);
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
          // Case A: Akun Google ada, aktif, peran dikenali, dan profil lengkap
          final authenticatedUser = result.user;
          if (authenticatedUser == null ||
              !authenticatedUser.isActive ||
              authenticatedUser.role == UserRole.unknown) {
            _currentUser = null;
            _pendingGoogleUser = null;
            _onboardingToken = null;
            _persistSession(null);
            final invalidStatus =
                authenticatedUser != null && !authenticatedUser.isActive
                    ? AuthStatus.accountDisabled
                    : AuthStatus.authFailed;
            final invalidMsg = invalidStatus == AuthStatus.accountDisabled
                ? 'Akun Anda telah dinonaktifkan. Hubungi pemilik toko.'
                : 'Data peran akun tidak valid. Silakan masuk ulang.';
            final invalidRes = AuthResult(
              status: invalidStatus,
              errorMessage: invalidMsg,
            );
            _lastResult = invalidRes;
            _errorMessage = invalidMsg;
            _setLoading(false);
            return invalidRes;
          }
          _currentUser = authenticatedUser;
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _persistSession(_currentUser);
          _successMessage = 'Berhasil masuk via Google.';
          break;

        case AuthStatus.profileIncomplete:
          // Case B & C: Akun Google valid tetapi profil belum lengkap
          _pendingGoogleUser = result.user;
          _onboardingToken = result.onboardingToken;
          break;

        case AuthStatus.accountLinkRequired:
          // Case D: Email sudah dipakai akun Email/Password
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _errorMessage = result.errorMessage;
          break;

        case AuthStatus.cancelled:
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _errorMessage = result.errorMessage ?? 'Masuk Google dibatalkan.';
          break;

        case AuthStatus.sessionExpired:
        case AuthStatus.accountDisabled:
          _currentUser = null;
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _persistSession(null);
          _errorMessage = result.errorMessage ??
              (result.status == AuthStatus.sessionExpired
                  ? 'Sesi Google Anda telah berakhir. Silakan masuk kembali.'
                  : 'Akun Anda dinonaktifkan. Hubungi pemilik toko.');
          break;

        case AuthStatus.networkError:
        case AuthStatus.authFailed:
          _pendingGoogleUser = null;
          _onboardingToken = null;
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
        _persistSession(_currentUser);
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
    String? googleIdToken,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      final token = googleIdToken?.trim() ??
          (!kReleaseMode && kDebugMode && _repository is MockAuthRepository
              ? 'mock-link-session-token'
              : '');
      final result = await _repository.linkAccount(
        email: email,
        password: password,
        googleIdToken: token,
      );

      _lastResult = result;
      if (result.status == AuthStatus.authenticated) {
        _currentUser = result.user;
        _persistSession(_currentUser);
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

  /// Melaksanakan alur lengkap Google Sign-In native -> verifikasi token ke backend.
  /// Jika gagal atau dibatalkan, sesi pengguna tetap dipertahankan sebagai Guest (null).
  Future<AuthResult> signInWithNativeGoogle({
    GoogleMockCase? mockCase,
  }) async {
    if (mockCase != null) {
      if (kReleaseMode || !kDebugMode) {
        const blockedResult = AuthResult(
          status: AuthStatus.authFailed,
          errorMessage:
              'Skenario pengujian tidak tersedia pada rilis produksi.',
        );
        _lastResult = blockedResult;
        _errorMessage = blockedResult.errorMessage;
        notifyListeners();
        return blockedResult;
      }
      return signInWithGoogle(mockCase: mockCase);
    }

    _setLoading(true);
    _clearMessages();

    final outcome = await GoogleSignInHelper.signIn();
    if (!outcome.isSuccess) {
      final AuthStatus mappedStatus;
      switch (outcome.status) {
        case GoogleSignInOutcomeStatus.cancelled:
          mappedStatus = AuthStatus.cancelled;
          break;
        case GoogleSignInOutcomeStatus.networkError:
          mappedStatus = AuthStatus.networkError;
          break;
        case GoogleSignInOutcomeStatus.configurationError:
        case GoogleSignInOutcomeStatus.failed:
        case GoogleSignInOutcomeStatus.success:
          mappedStatus = AuthStatus.authFailed;
          break;
      }

      _pendingGoogleUser = null;
      _onboardingToken = null;
      final fallbackMessage = mappedStatus == AuthStatus.cancelled
          ? 'Proses masuk dengan Google dibatalkan.'
          : 'Gagal masuk dengan akun Google. Silakan coba lagi.';
      final failedResult = AuthResult(
        status: mappedStatus,
        errorMessage: outcome.errorMessage ?? fallbackMessage,
      );
      _lastResult = failedResult;
      _errorMessage = failedResult.errorMessage;
      _setLoading(false);
      return failedResult;
    }

    return signInWithGoogle(emailOrToken: outcome.idToken);
  }

  static String? _stagingAccountIdentifierForRole(UserRole targetRole) {
    switch (targetRole) {
      case UserRole.owner:
      case UserRole.admin:
        return 'owner@tomugo.com';
      case UserRole.cashier:
        return 'kasir@tomugo.com';
      case UserRole.buyer:
        return 'buyer@tomugo.com';
      case UserRole.unknown:
        return null;
    }
  }

  /// Pergantian peran terotorisasi berbasis enum [UserRole] untuk Mode Uji.
  /// Tidak pernah aktif pada rilis produksi (`kReleaseMode`), menolak
  /// double-tap/duplicate request, menolak perpindahan ke peran yang sudah aktif,
  /// dan mempertahankan sesi lama yang valid apabila proses gagal.
  Future<AuthResult> debugSwitchToRole(
    UserRole targetRole, {
    bool? overrideDebugMode,
  }) async {
    if (kReleaseMode ||
        !AppConfig.isRoleSwitcherAuthorized(
          overrideDebugMode: overrideDebugMode,
        )) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Mode pengujian tidak tersedia pada rilis produksi.',
      );
    }

    if (targetRole == UserRole.unknown) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Peran tujuan pengujian tidak valid.',
      );
    }

    // Mencegah double tap / duplicate request selama proses pergantian berlangsung
    if (_isSwitchingRole) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Perpindahan peran sedang diproses. Mohon tunggu.',
      );
    }

    // Jangan kirim request baru jika pengguna sudah berada pada peran yang sama
    if (isAuthenticated && userRole == targetRole) {
      return AuthResult(
        status: AuthStatus.authenticated,
        user: _currentUser,
      );
    }

    final previousUser = _currentUser;
    _isSwitchingRole = true;
    _switchingTargetRole = targetRole;
    _setLoading(true);
    _clearMessages();

    AuthResult result;
    try {
      if (_repository is MockAuthRepository) {
        result = await (_repository as MockAuthRepository)
            .switchDemoRole(targetRole);
      } else if (_repository is AuthRepositoryImpl) {
        final impl = _repository as AuthRepositoryImpl;
        if (!impl.canDebugRoleSwitch) {
          result = const AuthResult(
            status: AuthStatus.authFailed,
            errorMessage:
                'Mode pengujian tidak tersedia pada lingkungan produksi.',
          );
        } else {
          final stagingId = _stagingAccountIdentifierForRole(targetRole);
          if (stagingId == null) {
            result = const AuthResult(
              status: AuthStatus.authFailed,
              errorMessage: 'Peran tujuan pengujian tidak valid.',
            );
          } else {
            result = await impl.debugSwitchRoleWithBackend(email: stagingId);
          }
        }
      } else {
        result = const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage: 'Repositori aktif tidak mendukung mode pengujian.',
        );
      }
    } on TimeoutException {
      result = const AuthResult(
        status: AuthStatus.networkError,
        errorMessage:
            'Waktu perpindahan peran habis (timeout). Silakan coba lagi.',
      );
    } on SocketException {
      result = const AuthResult(
        status: AuthStatus.networkError,
        errorMessage:
            'Koneksi jaringan terputus saat mengganti peran. Periksa internet Anda lalu coba lagi.',
      );
    } on NetworkException catch (e) {
      result = AuthResult(
        status: AuthStatus.networkError,
        errorMessage: e.message,
      );
    } on AppException catch (e) {
      result = AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: e.message,
      );
    } catch (_) {
      result = const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Gagal mempersiapkan sesi peran tujuan. Silakan coba lagi.',
      );
    } finally {
      _isSwitchingRole = false;
      _switchingTargetRole = null;
    }

    _lastResult = result;
    final switchedUser = result.user;
    final roleMatchesTarget = switchedUser != null &&
        switchedUser.isActive &&
        (switchedUser.role == targetRole ||
            (targetRole == UserRole.owner &&
                switchedUser.role == UserRole.admin));

    if (result.status == AuthStatus.authenticated && roleMatchesTarget) {
      _currentUser = switchedUser;
      _cachedCashiers = [];
      _persistSession(_currentUser);
      _successMessage = 'Berhasil beralih peran ke ${switchedUser.role.label}.';
      _errorMessage = null;
    } else if (result.status == AuthStatus.sessionExpired) {
      _currentUser = null;
      _pendingGoogleUser = null;
      _onboardingToken = null;
      _cachedCashiers = [];
      _persistSession(null);
      _successMessage = null;
      _errorMessage = result.errorMessage ??
          'Sesi Anda telah berakhir. Silakan masuk kembali.';
    } else {
      // Pertahankan sesi sebelumnya jika masih valid; jangan tetapkan role tujuan saat gagal
      _currentUser = previousUser;
      _successMessage = null;
      if (result.status == AuthStatus.authenticated && !roleMatchesTarget) {
        result = const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage:
              'Peran sesi yang diterima tidak sesuai dengan peran tujuan.',
        );
        _lastResult = result;
      }
      _errorMessage = result.errorMessage ?? 'Gagal beralih peran pengujian.';
    }

    _setLoading(false);
    return result;
  }

  /// Khusus mode uji debug (`kDebugMode`) untuk peralihan peran pengujian.
  /// Tidak pernah aktif pada rilis produksi (`kReleaseMode`).
  Future<AuthResult> debugSwitchRole({
    required String email,
    String password = 'password123',
    bool? overrideDebugMode,
  }) async {
    if (kReleaseMode ||
        !AppConfig.isRoleSwitcherAuthorized(
          overrideDebugMode: overrideDebugMode,
        )) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Mode pengujian tidak tersedia pada rilis produksi.',
      );
    }

    if (_repository is MockAuthRepository) {
      await logout();
      return loginWithEmailPassword(email: email, password: password);
    }

    if (_repository is AuthRepositoryImpl) {
      final impl = _repository as AuthRepositoryImpl;
      if (!impl.canDebugRoleSwitch) {
        return const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage:
              'Mode pengujian tidak tersedia pada lingkungan produksi.',
        );
      }
      _setLoading(true);
      _clearMessages();
      final result = await impl.debugSwitchRoleWithBackend(email: email);
      _lastResult = result;
      if (result.status == AuthStatus.authenticated) {
        _currentUser = result.user;
        _persistSession(_currentUser);
        _successMessage = 'Berhasil beralih peran uji.';
      } else {
        _errorMessage = result.errorMessage ?? 'Gagal beralih peran pengujian.';
      }
      _setLoading(false);
      return result;
    }

    return const AuthResult(
      status: AuthStatus.authFailed,
      errorMessage: 'Repositori aktif tidak mendukung mode pengujian.',
    );
  }

  /// Memperbarui access token via refresh token (`POST /api/v1/auth/refresh`)
  Future<AuthResult> refreshSession() async {
    if (_repository is! AuthRepositoryImpl) {
      return AuthResult(
        status: isAuthenticated
            ? AuthStatus.authenticated
            : AuthStatus.sessionExpired,
        user: _currentUser,
        errorMessage: isAuthenticated
            ? null
            : 'Repositori aktif tidak mendukung pembaruan token JWT.',
      );
    }

    _setLoading(true);
    _clearMessages();
    final result = await (_repository as AuthRepositoryImpl).refreshSession();
    _lastResult = result;
    if (result.status == AuthStatus.authenticated && result.user != null) {
      _currentUser = result.user;
      _persistSession(_currentUser);
      _successMessage = 'Sesi berhasil diperbarui.';
    } else if (result.status == AuthStatus.sessionExpired ||
        result.status == AuthStatus.accountDisabled) {
      _currentUser = null;
      _pendingGoogleUser = null;
      _onboardingToken = null;
      _persistSession(null);
      _errorMessage = result.errorMessage;
    } else {
      _errorMessage = result.errorMessage;
    }
    _setLoading(false);
    return result;
  }

  /// Memuat ulang profil terbaru dari backend dan mendeteksi sesi kedaluwarsa (401)
  Future<AuthUser?> refreshProfile() async {
    if (!isAuthenticated) return null;
    try {
      final freshUser = await _repository.fetchProfile();
      if (freshUser != null) {
        if (!freshUser.isActive || freshUser.role == UserRole.unknown) {
          _currentUser = null;
          _pendingGoogleUser = null;
          _onboardingToken = null;
          _persistSession(null);
          _errorMessage = !freshUser.isActive
              ? 'Akun Anda telah dinonaktifkan. Hubungi pemilik toko.'
              : 'Peran akun Anda tidak dikenali oleh sistem.';
          _lastResult = AuthResult(
            status: !freshUser.isActive
                ? AuthStatus.accountDisabled
                : AuthStatus.authFailed,
            errorMessage: _errorMessage,
          );
          notifyListeners();
          return null;
        }
        _currentUser = freshUser;
        _persistSession(_currentUser);
        notifyListeners();
      }
      return freshUser;
    } on ClientException catch (e) {
      if (e.statusCode == 401 && _repository is AuthRepositoryImpl) {
        final refreshed =
            await (_repository as AuthRepositoryImpl).refreshSession();
        if (refreshed.status == AuthStatus.authenticated &&
            refreshed.user != null) {
          _currentUser = refreshed.user;
          _persistSession(_currentUser);
          notifyListeners();
          return _currentUser;
        }
      }
      if (e.statusCode == 401 || e.statusCode == 403) {
        _currentUser = null;
        _pendingGoogleUser = null;
        _onboardingToken = null;
        _persistSession(null);
        _errorMessage = e.statusCode == 403 && e.message.trim().isNotEmpty
            ? e.message
            : 'Sesi Anda telah kedaluwarsa. Silakan masuk kembali dengan Google.';
        _lastResult = AuthResult(
          status: e.statusCode == 403
              ? AuthStatus.accountDisabled
              : AuthStatus.sessionExpired,
          errorMessage: _errorMessage,
        );
        notifyListeners();
      }
      return null;
    } catch (_) {
      return _currentUser;
    }
  }

  /// Keluar dari sesi
  Future<void> logout() async {
    GuidedTourController().stopActiveSession();
    PosController().resetDemoData();
    if (_repository is! MockAuthRepository) {
      unawaited(GoogleSignInHelper.signOutQuietly());
    }
    await _repository.logout();
    _currentUser = null;
    _pendingGoogleUser = null;
    _onboardingToken = null;
    _cachedCashiers = [];
    _persistSession(null);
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
    if (_currentUser?.id != user?.id || _currentUser?.role != user?.role) {
      _cachedCashiers = [];
    }
    _currentUser = user;
    _persistSession(user);
    notifyListeners();
  }

  /// Memperbarui nomor HP profil pengguna aktif (CRUD Profil)
  Future<bool> updatePhoneNumber(String newPhone) async {
    _setLoading(true);
    _clearMessages();
    try {
      final updated = await _repository.updateProfile(phoneNumber: newPhone);
      if (updated != null) {
        _currentUser = updated;
        _persistSession(_currentUser);
        _successMessage = 'Nomor HP berhasil diperbarui.';
        _setLoading(false);
        notifyListeners();
        return true;
      }
      _errorMessage = 'Gagal memperbarui nomor HP.';
    } on ClientException catch (e) {
      if (e.statusCode == 401) {
        _currentUser = null;
        _persistSession(null);
        _errorMessage = 'Sesi Anda telah berakhir. Silakan masuk kembali.';
      } else {
        _errorMessage = e.message;
      }
    } on AppException catch (e) {
      _errorMessage = e.message;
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
    _clearMessages();
    try {
      final updated = await _repository.updateProfile(name: newName);
      if (updated != null) {
        _currentUser = updated;
        _persistSession(_currentUser);
        _successMessage = 'Nama berhasil diperbarui.';
        _setLoading(false);
        notifyListeners();
        return true;
      }
      _errorMessage = 'Gagal memperbarui nama.';
    } on ClientException catch (e) {
      if (e.statusCode == 401) {
        _currentUser = null;
        _persistSession(null);
        _errorMessage = 'Sesi Anda telah berakhir. Silakan masuk kembali.';
      } else {
        _errorMessage = e.message;
      }
    } on AppException catch (e) {
      _errorMessage = e.message;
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
        _persistSession(_currentUser);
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
        _persistSession(_currentUser);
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

  List<AuthUser> _cachedAllUsers = [];
  List<AuthUser> get cachedAllUsers => List.unmodifiable(_cachedAllUsers);

  /// Memuat seluruh akun terdaftar untuk manajemen role (Owner only)
  Future<List<AuthUser>> loadAllUsers() async {
    _ensureOwnerCashierAccess();
    final list = await _repository.getAllUsers();
    _cachedAllUsers = list;
    notifyListeners();
    return list;
  }

  /// Mengubah role & status aktif akun pengguna dan menyegarkan cache (Owner only)
  Future<AuthUser?> updateUserRole({
    required String userId,
    required UserRole role,
    bool? isActive,
  }) async {
    _ensureOwnerCashierAccess();
    if (_currentUser?.id == userId) {
      if (role != UserRole.owner) {
        throw const ClientException(
          statusCode: 400,
          message:
              'Anda tidak dapat menurunkan peran akun pemilik yang sedang login.',
        );
      }
      if (isActive == false) {
        throw const ClientException(
          statusCode: 400,
          message: 'Anda tidak dapat menonaktifkan akun Anda sendiri.',
        );
      }
    }
    final updated = await _repository.updateUserRole(
      userId: userId,
      role: role,
      isActive: isActive,
    );
    await loadAllUsers();
    await loadCashiers();
    return updated;
  }

  /// Memuat daftar akun kasir secara asynchronous
  Future<List<AuthUser>> loadCashiers() async {
    _ensureOwnerCashierAccess();
    final list = await _repository.getCashiers();
    _cachedCashiers = list;
    notifyListeners();
    return list;
  }

  /// Mendapatkan daftar akun kasir dari cache memori (hanya fallback sinkron pada mode demo)
  List<AuthUser> getCashiers() {
    if (isAuthenticated && !RouteGuard.canManageCashiers(userRole)) {
      return const [];
    }
    if (_cachedCashiers.isNotEmpty) return List.unmodifiable(_cachedCashiers);
    if (_repository is MockAuthRepository) {
      final list = (_repository as MockAuthRepository).getCashiersSync();
      _cachedCashiers = list;
      return List.unmodifiable(list);
    }
    return const [];
  }

  void _ensureOwnerCashierAccess() {
    if (isAuthenticated && !RouteGuard.canManageCashiers(userRole)) {
      throw const ClientException(
        message: 'Hanya Pemilik Toko yang berwenang mengelola akun kasir.',
        statusCode: 403,
      );
    }
    if (!isDemoAuthMode && !isAuthenticated) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko diperlukan untuk mengelola akun kasir.',
        statusCode: 401,
      );
    }
  }

  /// Membuat akun kasir baru berbasis Google-only (Phase 5 / TMG-88)
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async {
    _ensureOwnerCashierAccess();
    final cleanEmail = email.trim().toLowerCase();
    final ownerEmail = _currentUser?.email.trim().toLowerCase();
    if (ownerEmail != null &&
        ownerEmail.isNotEmpty &&
        cleanEmail == ownerEmail) {
      throw const ClientException(
        message:
            'Email milik Pemilik Toko tidak dapat didaftarkan sebagai akun kasir.',
        statusCode: 409,
      );
    }

    final normalizedPhone = CashierFormValidator.normalizePhone(phone);
    final cashier = await _repository.createCashier(
      name: name.trim(),
      email: cleanEmail,
      phone: normalizedPhone,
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
    _ensureOwnerCashierAccess();
    final normalizedPhone = CashierFormValidator.normalizePhone(phone);
    final cashier = await _repository.updateCashier(
      id: id,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: normalizedPhone,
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
    _ensureOwnerCashierAccess();
    final success = await _repository.setCashierStatus(
      id: id,
      email: email.trim().toLowerCase(),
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
    _ensureOwnerCashierAccess();
    final success = await _repository.deleteCashier(
      id: id,
      email: email.trim().toLowerCase(),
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
    _isSwitchingRole = false;
    _switchingTargetRole = null;
    _cachedCashiers = [];
    _cachedAllUsers = [];
    _errorMessage = null;
    _successMessage = null;
    _lastResult = null;
    _persistSession(null);
    notifyListeners();
  }
}
