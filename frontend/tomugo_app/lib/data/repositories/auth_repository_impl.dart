// Implementasi repository autentikasi resmi TOMUGO terhubung ke backend RESTful API (TMG-17, TMG-18)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/cashier_form_validator.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;
  final http.Client _httpClient;
  final String _baseUrl;
  final bool _enableDebugRoleSwitch;
  AuthUser? _currentUser;
  String? _accessToken;
  String? _refreshToken;

  AuthRepositoryImpl({
    ApiClient? apiClient,
    http.Client? httpClient,
    String baseUrl = ApiConstants.baseUrl,
    bool enableDebugRoleSwitch = false,
  })  : _apiClient = apiClient ?? HttpApiClient(baseUrl: baseUrl),
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = baseUrl,
        _enableDebugRoleSwitch = enableDebugRoleSwitch;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  /// Mode switch peran via backend HANYA boleh aktif pada environment pengujian
  /// non-produksi yang secara eksplisit diizinkan (bukan build release / API produksi).
  bool get canDebugRoleSwitch {
    if (kReleaseMode || !_enableDebugRoleSwitch) {
      return false;
    }
    final client = _apiClient;
    if (client is HttpApiClient) {
      final host = Uri.tryParse(client.baseUrl)?.host.toLowerCase() ?? '';
      if (host.isEmpty ||
          host.contains('api-tomugo.zenx.my.id') ||
          host.contains('zenx.my.id')) {
        return false;
      }
    }
    return true;
  }

  /// Memulihkan state sesi tersimpan ke repository saat aplikasi dimulai ulang.
  void restoreSession(
    AuthUser? user, {
    String? refreshToken,
  }) {
    _currentUser = user;
    _accessToken = user?.token;
    _refreshToken = refreshToken;
  }

  @override
  Future<AuthResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    return const AuthResult(
      status: AuthStatus.authFailed,
      errorMessage:
          'Masuk dengan email dinonaktifkan. Silakan gunakan Masuk dengan Google.',
    );
  }

  /// Parsing ketat data profil user dari respon backend tanpa injeksi nilai dummy
  AuthUser _parseUserFromMap(
    Map<String, dynamic> userMap, {
    String? token,
  }) {
    final rawPhone = (userMap['phone'] as String?)?.trim();
    final rawAvatar = (userMap['avatar_url'] as String?)?.trim();
    final rawName = (userMap['name'] as String?)?.trim();
    final rawEmail = (userMap['email'] ?? '').toString().trim();
    final rawCreatedAt = userMap['created_at']?.toString().trim();

    return AuthUser(
      id: (userMap['id'] ?? '').toString(),
      email: rawEmail,
      name: (rawName != null && rawName.isNotEmpty) ? rawName : rawEmail,
      phoneNumber: (rawPhone != null && rawPhone.isNotEmpty) ? rawPhone : null,
      avatarUrl: (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null,
      role: UserRole.fromString(userMap['role']?.toString()),
      isProfileComplete: userMap.containsKey('is_profile_complete')
          ? (userMap['is_profile_complete'] as bool? ?? true)
          : true,
      authProvider: AuthProvider.google,
      token: token ?? _accessToken,
      isActive: userMap['is_active'] as bool? ?? true,
      createdAt: rawCreatedAt != null && rawCreatedAt.isNotEmpty
          ? DateTime.tryParse(rawCreatedAt)
          : null,
    );
  }

  Future<AuthResult> _authenticateWithBackendToken(
    String idToken, {
    bool allowDebugMockToken = false,
  }) async {
    final normalizedToken = idToken.trim();
    if (normalizedToken.isEmpty ||
        (normalizedToken.toLowerCase().startsWith('mock-google-') &&
            (!allowDebugMockToken || !canDebugRoleSwitch))) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Token autentikasi Google tidak valid atau tidak diizinkan pada lingkungan ini.',
      );
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.googleLogin,
        body: {'id_token': normalizedToken},
      );

      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] as Map<String, dynamic>? ?? {};
        final tokenMap = data['token'] as Map<String, dynamic>? ?? {};

        final newAccessToken =
            ((data['access_token'] ?? tokenMap['access_token']) as String?)
                ?.trim();
        final newRefreshToken =
            ((data['refresh_token'] ?? tokenMap['refresh_token']) as String?)
                ?.trim();

        if (newAccessToken == null || newAccessToken.isEmpty) {
          return const AuthResult(
            status: AuthStatus.authFailed,
            errorMessage:
                'Server tidak mengembalikan token akses autentikasi yang sah.',
          );
        }

        final user = _parseUserFromMap(userMap, token: newAccessToken);
        if (user.email.isEmpty) {
          return const AuthResult(
            status: AuthStatus.authFailed,
            errorMessage:
                'Data akun Google dari server tidak lengkap. Silakan coba lagi.',
          );
        }
        if (user.role == UserRole.unknown) {
          return const AuthResult(
            status: AuthStatus.authFailed,
            errorMessage:
                'Peran akun tidak dikenali oleh sistem. Akses ditolak.',
          );
        }
        if (!user.isActive) {
          return const AuthResult(
            status: AuthStatus.accountDisabled,
            errorMessage:
                'Akun Anda telah dinonaktifkan. Hubungi pemilik toko.',
          );
        }

        _accessToken = newAccessToken;
        _refreshToken = newRefreshToken;
        _currentUser = user;

        return AuthResult(
          status: AuthStatus.authenticated,
          user: user,
        );
      }

      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Format respon autentikasi tidak dikenali.',
      );
    } on ClientException catch (e) {
      if (e.statusCode == 403) {
        return AuthResult(
          status: AuthStatus.accountDisabled,
          errorMessage: e.message.isNotEmpty
              ? e.message
              : 'Akun Anda dinonaktifkan. Hubungi pemilik toko.',
        );
      }
      if (e.statusCode == 401) {
        return AuthResult(
          status: AuthStatus.authFailed,
          errorMessage: e.message.isNotEmpty
              ? e.message
              : 'Token Google tidak valid atau telah kedaluwarsa. Silakan coba masuk lagi.',
        );
      }
      return AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: e.message.isNotEmpty
            ? e.message
            : 'Gagal memverifikasi akun Google. Silakan coba lagi.',
      );
    } on NetworkException catch (e) {
      return AuthResult(
        status: AuthStatus.networkError,
        errorMessage: e.message.isNotEmpty
            ? e.message
            : 'Koneksi jaringan terputus. Periksa internet Anda lalu coba lagi.',
      );
    } on ServerException catch (e) {
      return AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: e.message.isNotEmpty
            ? e.message
            : 'Server TOMUGO sedang mengalami kendala. Silakan coba lagi.',
      );
    } catch (_) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Gagal masuk dengan Google. Silakan coba lagi.',
      );
    }
  }

  /// Khusus pengujian terisolasi non-produksi (`enableDebugRoleSwitch: true`).
  /// Tidak pernah mengirim token mock pada rilis produksi atau host produksi.
  Future<AuthResult> debugSwitchRoleWithBackend({
    required String email,
  }) async {
    if (!canDebugRoleSwitch) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Mode pengujian tidak diizinkan mengirim token mock ke lingkungan ini.',
      );
    }

    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Email peran pengujian tidak valid.',
      );
    }

    return _authenticateWithBackendToken(
      'mock-google-$cleanEmail',
      allowDebugMockToken: true,
    );
  }

  @override
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  }) async {
    // Skenario uji mock hanya diizinkan pada environment debug/test non-produksi
    if (mockCase != null) {
      if (kReleaseMode || !kDebugMode) {
        return const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage:
              'Skenario pengujian tidak tersedia pada rilis produksi.',
        );
      }
      if (mockCase == GoogleMockCase.caseCancelled) {
        return const AuthResult(
          status: AuthStatus.cancelled,
          errorMessage: 'Proses masuk dengan Google dibatalkan pengguna.',
        );
      }
      if (mockCase == GoogleMockCase.caseNetworkError) {
        return const AuthResult(
          status: AuthStatus.networkError,
          errorMessage:
              'Koneksi jaringan terputus. Silakan coba beberapa saat lagi.',
        );
      }
      if (mockCase == GoogleMockCase.caseSessionExpired) {
        return const AuthResult(
          status: AuthStatus.sessionExpired,
          errorMessage:
              'Sesi Google Anda telah berakhir. Silakan masuk kembali.',
        );
      }
      if (mockCase == GoogleMockCase.caseAuthFailed) {
        return const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage: 'Autentikasi Google ditolak. Silakan coba lagi.',
        );
      }
      if (mockCase == GoogleMockCase.caseBNewUser) {
        const newUser = AuthUser(
          id: 'usr-google-new-001',
          email: 'siti.khadijah@gmail.com',
          name: 'Siti Khadijah',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: false,
          authProvider: AuthProvider.google,
        );
        return const AuthResult(
          status: AuthStatus.profileIncomplete,
          user: newUser,
          onboardingToken: 'token_mock_onboarding_siti_123',
        );
      }
    }

    // Keamanan wajib (P0): tolak token kosong maupun token mock-* pada jalur login Google resmi.
    final trimmedToken = emailOrToken?.trim() ?? '';
    if (trimmedToken.isEmpty ||
        trimmedToken.toLowerCase().startsWith('mock-google-')) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Token autentikasi Google tidak valid atau tidak sah. Silakan masuk ulang dengan Google.',
      );
    }

    return _authenticateWithBackendToken(trimmedToken);
  }

  @override
  Future<AuthResult> completeProfile({
    required String name,
    required String email,
    required String phoneNumber,
    required UserRole role,
    required bool agreedToTerms,
    String? onboardingToken,
  }) async {
    if (!agreedToTerms) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Anda wajib menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
      );
    }

    final token = (_accessToken ?? onboardingToken)?.trim() ?? '';
    if (token.isEmpty) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Sesi autentikasi Google tidak ditemukan. Silakan masuk ulang.',
      );
    }

    final cleanPhone = phoneNumber.trim();
    if (cleanPhone.length < 10) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Nomor HP minimal 10 digit.',
      );
    }

    try {
      final response = await _apiClient.patch(
        ApiConstants.me,
        body: {
          if (name.trim().isNotEmpty) 'name': name.trim(),
          'phone': cleanPhone,
        },
        headers: {'Authorization': 'Bearer $token'},
      );

      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        final user = _parseUserFromMap(data, token: token);
        if (user.id.isNotEmpty &&
            user.email.isNotEmpty &&
            user.role != UserRole.unknown &&
            user.isActive) {
          _accessToken = token;
          _currentUser = user;
          return AuthResult(
            status: AuthStatus.authenticated,
            user: user,
          );
        }
      }

      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Format respon pembaruan profil tidak valid.',
      );
    } on ClientException catch (e) {
      return AuthResult(
        status: e.statusCode == 401
            ? AuthStatus.sessionExpired
            : AuthStatus.authFailed,
        errorMessage:
            e.message.isNotEmpty ? e.message : 'Gagal menyimpan profil.',
      );
    } on NetworkException catch (e) {
      return AuthResult(
        status: AuthStatus.networkError,
        errorMessage: e.message,
      );
    } catch (_) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Gagal melengkapi profil ke server.',
      );
    }
  }

  @override
  Future<AuthResult> linkAccount({
    required String email,
    required String password,
    required String googleIdToken,
  }) async {
    return const AuthResult(
      status: AuthStatus.authFailed,
      errorMessage: 'Penautan akun tidak didukung pada versi ini.',
    );
  }

  /// Memperbarui access token JWT lewat POST /api/v1/auth/refresh (REQ-AUTH-02)
  Future<AuthResult> refreshSession() async {
    final tokenToRefresh = _refreshToken?.trim() ?? '';
    if (tokenToRefresh.isEmpty) {
      return const AuthResult(
        status: AuthStatus.sessionExpired,
        errorMessage:
            'Refresh token tidak tersedia. Silakan masuk kembali dengan Google.',
      );
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.refreshToken,
        body: {'refresh_token': tokenToRefresh},
      );
      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] as Map<String, dynamic>? ?? {};
        final tokenMap = data['token'] as Map<String, dynamic>? ?? {};
        final newAccessToken =
            ((data['access_token'] ?? tokenMap['access_token']) as String?)
                ?.trim();
        final newRefreshToken =
            ((data['refresh_token'] ?? tokenMap['refresh_token']) as String?)
                ?.trim();

        if (newAccessToken == null || newAccessToken.isEmpty) {
          return const AuthResult(
            status: AuthStatus.sessionExpired,
            errorMessage:
                'Server tidak mengembalikan token akses baru yang sah.',
          );
        }

        final AuthUser? updatedUser = userMap.isNotEmpty
            ? _parseUserFromMap(userMap, token: newAccessToken)
            : _currentUser?.copyWith(token: newAccessToken);
        if (updatedUser == null ||
            updatedUser.role == UserRole.unknown ||
            !updatedUser.isActive) {
          _currentUser = null;
          _accessToken = null;
          _refreshToken = null;
          return const AuthResult(
            status: AuthStatus.accountDisabled,
            errorMessage: 'Akun tidak aktif atau peran tidak valid.',
          );
        }

        _accessToken = newAccessToken;
        if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
          _refreshToken = newRefreshToken;
        }
        _currentUser = updatedUser;
        return AuthResult(status: AuthStatus.authenticated, user: updatedUser);
      }

      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Format respon pembaruan token tidak dikenali.',
      );
    } on ClientException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        _currentUser = null;
        _accessToken = null;
        _refreshToken = null;
        return AuthResult(
          status: AuthStatus.sessionExpired,
          errorMessage: e.message.isNotEmpty
              ? e.message
              : 'Sesi refresh token kedaluwarsa. Silakan masuk kembali.',
        );
      }
      return AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: e.message,
      );
    } on NetworkException catch (e) {
      return AuthResult(
        status: AuthStatus.networkError,
        errorMessage: e.message,
      );
    } on ServerException catch (e) {
      return AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: e.message,
      );
    }
  }

  @override
  Future<void> logout() async {
    try {
      if (_accessToken != null && _refreshToken != null) {
        await _apiClient.post(
          ApiConstants.logout,
          body: {'refresh_token': _refreshToken},
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
      }
    } catch (_) {}
    _currentUser = null;
    _accessToken = null;
    _refreshToken = null;
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    return _currentUser;
  }

  @override
  Future<AuthUser?> fetchProfile() async {
    if (_accessToken == null || _accessToken!.isEmpty) {
      return _currentUser;
    }

    final response = await _apiClient.get(
      ApiConstants.me,
      headers: {'Authorization': 'Bearer $_accessToken'},
    );
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      final fetched = _parseUserFromMap(data, token: _accessToken);
      if (fetched.role == UserRole.unknown || !fetched.isActive) {
        _currentUser = null;
        _accessToken = null;
        _refreshToken = null;
        throw ClientException(
          message: !fetched.isActive
              ? 'Akun Anda telah dinonaktifkan. Hubungi pemilik toko.'
              : 'Peran pengguna tidak dikenali oleh sistem.',
          statusCode: 403,
        );
      }
      _currentUser = fetched;
    }
    return _currentUser;
  }

  @override
  Future<AuthUser?> updateProfile({
    String? name,
    String? phoneNumber,
    String? avatarUrl,
  }) async {
    if (_currentUser == null) return null;

    if (_accessToken == null || _accessToken!.isEmpty) {
      throw const ClientException(
        message: 'Sesi login tidak valid. Silakan masuk ulang.',
        statusCode: 401,
      );
    }

    final response = await _apiClient.patch(
      '/api/v1/users/me',
      body: {
        if (name != null) 'name': name.trim(),
        if (phoneNumber != null) 'phone': phoneNumber.trim(),
        if (avatarUrl != null) 'avatar_url': avatarUrl.trim(),
      },
      headers: {'Authorization': 'Bearer $_accessToken'},
    );

    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      final parsed = _parseUserFromMap(data, token: _accessToken);
      if (parsed.id.isNotEmpty &&
          parsed.email.isNotEmpty &&
          parsed.role != UserRole.unknown &&
          parsed.isActive) {
        _currentUser = parsed;
        return _currentUser;
      }
    }

    throw const ServerException(
      message: 'Server tidak mengembalikan data profil yang valid.',
    );
  }

  @override
  Future<AuthUser?> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  }) async {
    if (_currentUser == null) {
      throw const ClientException(
        message:
            'Sesi pengguna tidak ditemukan. Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi login tidak valid. Silakan masuk ulang.',
        statusCode: 401,
      );
    }
    if (fileBytes.isEmpty) {
      throw const ClientException(
        message: 'Berkas foto profil kosong atau tidak valid.',
        statusCode: 400,
      );
    }

    try {
      final uri = Uri.parse('$_baseUrl${ApiConstants.userAvatar}');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        http.MultipartFile.fromBytes(
          'avatar',
          fileBytes,
          filename: filename,
        ),
      );

      final streamedResponse =
          await _httpClient.send(request).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final dynamic data =
            decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (data is Map<String, dynamic>) {
          final avatarUrl = (data['avatar_url'] as String?)?.trim() ?? '';
          if (avatarUrl.isNotEmpty) {
            if ((data['email'] ?? '').toString().trim().isNotEmpty) {
              _currentUser = _parseUserFromMap(data, token: token);
              return _currentUser;
            }
            return await updateProfile(avatarUrl: avatarUrl);
          }
        }
        throw const ServerException(
          message: 'Server tidak mengembalikan URL foto profil yang valid.',
        );
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        String errMsg = 'Gagal mengunggah foto profil (${response.statusCode})';
        try {
          final errBody = jsonDecode(response.body);
          if (errBody is Map && errBody['message'] != null) {
            errMsg = errBody['message'].toString();
          }
        } catch (_) {}
        throw ClientException(message: errMsg, statusCode: response.statusCode);
      } else {
        throw ServerException(
          message:
              'Server gagal mengunggah foto profil (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw const NetworkException(
        message: 'Waktu unggah foto profil habis. Silakan coba lagi.',
      );
    } on SocketException catch (e) {
      throw NetworkException(
        message: 'Koneksi terputus saat mengunggah foto profil. (${e.message})',
      );
    } on http.ClientException catch (e) {
      throw NetworkException(
        message: 'Gagal mengunggah foto profil ke server: ${e.message}',
      );
    }
  }

  // TODO(TMG-88) - Backend handoff: @Buthzz (PIC: Muhammad Fajar Nugroho).
  // Expected: GET /api/v1/cashiers returns `"data": []` (empty JSON array) when no cashier exists.
  // Actual: backend/internal/service/user_service.go:72 declares nil slice `var res []*response.UserResponse`
  // which serializes as `"data": null`. Frontend treats `data == null` as `[]` until fixed on backend.
  @override
  Future<List<AuthUser>> getCashiers() async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk mengakses daftar kasir.',
        statusCode: 401,
      );
    }

    final response = await _apiClient.get(
      '/api/v1/cashiers',
      headers: {'Authorization': 'Bearer $token'},
    );
    final dynamic data = response['data'];
    if (data == null) {
      return const [];
    }
    if (data is List) {
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        return AuthUser(
          id: (map['id'] ?? '').toString(),
          email: (map['email'] ?? '').toString(),
          name: (map['name'] ?? 'Kasir').toString(),
          phoneNumber: map['phone'] as String?,
          role: UserRole.cashier,
          authProvider: AuthProvider.google,
          isProfileComplete: true,
          isActive: map['is_active'] as bool? ?? true,
        );
      }).toList(growable: false);
    }
    throw const ServerException(
      message: 'Format daftar kasir dari server tidak dikenali.',
    );
  }

  // TODO(TMG-88) - Backend handoff: @Buthzz (PIC: Muhammad Fajar Nugroho).
  // Kontrak Google-only terkonfirmasi: `CreateCashierRequest` (`cashier_request.go:5-9`) hanya
  // menerima `{name, email, phone}` tanpa password dan `UpsertFromGoogle` memetakan `google_id`
  // saat pemilik akun login Google. Namun mohon tindak lanjuti dua edge case backend:
  // 1. `user_repo.go:219` (`CreateCashier`) memakai `ON CONFLICT (email) DO UPDATE SET role = 'kasir'`
  //    tanpa menolak email akun `pemilik` (berisiko menurunkan peran Owner) maupun mengembalikan 409.
  // 2. `user_repo.go:254` (`UpdateCashier`) membungkus pelanggaran unique email sebagai HTTP 500
  //    alih-alih HTTP 409 Conflict.
  @override
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk membuat akun kasir.',
        statusCode: 401,
      );
    }

    final cleanEmail = email.trim().toLowerCase();
    final normalizedPhone = CashierFormValidator.normalizePhone(phone);
    final response = await _apiClient.post(
      '/api/v1/cashiers',
      body: {
        'name': name.trim(),
        'email': cleanEmail,
        'phone': normalizedPhone,
      },
      headers: {'Authorization': 'Bearer $token'},
    );
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      return AuthUser(
        id: (data['id'] ?? '').toString(),
        email: (data['email'] ?? cleanEmail).toString(),
        name: (data['name'] ?? name).toString(),
        phoneNumber: (data['phone'] ?? normalizedPhone).toString(),
        role: UserRole.cashier,
        authProvider: AuthProvider.google,
        isProfileComplete: true,
        isActive: data['is_active'] as bool? ?? true,
      );
    }
    throw const ServerException(
      message: 'Server gagal mengembalikan data akun kasir yang dibuat.',
    );
  }

  @override
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk memperbarui kasir.',
        statusCode: 401,
      );
    }

    final cleanEmail = email.trim().toLowerCase();
    final normalizedPhone = CashierFormValidator.normalizePhone(phone);
    final response = await _apiClient.put(
      '/api/v1/cashiers/$id',
      body: {
        'name': name.trim(),
        'email': cleanEmail,
        'phone': normalizedPhone,
      },
      headers: {'Authorization': 'Bearer $token'},
    );
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      return AuthUser(
        id: (data['id'] ?? id).toString(),
        email: (data['email'] ?? cleanEmail).toString(),
        name: (data['name'] ?? name).toString(),
        phoneNumber: (data['phone'] ?? normalizedPhone).toString(),
        role: UserRole.cashier,
        authProvider: AuthProvider.google,
        isProfileComplete: true,
        isActive: data['is_active'] as bool? ?? true,
      );
    }
    return AuthUser(
      id: id,
      name: name.trim(),
      email: cleanEmail,
      phoneNumber: normalizedPhone,
      role: UserRole.cashier,
      authProvider: AuthProvider.google,
      isProfileComplete: true,
    );
  }

  @override
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  }) async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk mengubah status kasir.',
        statusCode: 401,
      );
    }
    final targetId = id?.trim() ?? '';
    if (targetId.isEmpty) {
      throw const ClientException(
        message: 'ID akun kasir wajib disertakan.',
        statusCode: 400,
      );
    }

    final response = await _apiClient.patch(
      '/api/v1/cashiers/$targetId/status',
      body: {'is_active': isActive},
      headers: {'Authorization': 'Bearer $token'},
    );
    return response['success'] == true;
  }

  @override
  Future<bool> deleteCashier({
    required String id,
    required String email,
  }) async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk menghapus kasir.',
        statusCode: 401,
      );
    }
    if (id.trim().isEmpty) {
      throw const ClientException(
        message: 'ID akun kasir wajib disertakan.',
        statusCode: 400,
      );
    }

    final response = await _apiClient.delete(
      '/api/v1/cashiers/$id',
      headers: {'Authorization': 'Bearer $token'},
    );
    return response['success'] == true;
  }

  @override
  Future<List<AuthUser>> getAllUsers() async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk mengakses daftar akun.',
        statusCode: 401,
      );
    }

    final response = await _apiClient.get(
      ApiConstants.users,
      headers: {'Authorization': 'Bearer $token'},
    );
    final dynamic data = response['data'];
    if (data == null) {
      return const [];
    }
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map((item) => _parseUserFromMap(item))
          .toList(growable: false);
    }
    throw const ServerException(
      message: 'Format daftar seluruh akun dari server tidak dikenali.',
    );
  }

  @override
  Future<AuthUser?> updateUserRole({
    required String userId,
    required UserRole role,
    bool? isActive,
  }) async {
    final token = _accessToken?.trim() ?? '';
    if (token.isEmpty) {
      throw const ClientException(
        message: 'Sesi Pemilik Toko tidak valid untuk mengubah role akun.',
        statusCode: 401,
      );
    }
    final cleanId = userId.trim();
    if (cleanId.isEmpty) {
      throw const ClientException(
        message: 'ID akun pengguna wajib disertakan.',
        statusCode: 400,
      );
    }

    final body = <String, dynamic>{
      'role': role.apiRoleValue,
      if (isActive != null) 'is_active': isActive,
    };
    final response = await _apiClient.patch(
      ApiConstants.userRole(cleanId),
      body: body,
      headers: {'Authorization': 'Bearer $token'},
    );
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      return _parseUserFromMap(data);
    }
    throw const ServerException(
      message: 'Server gagal mengembalikan data akun yang diperbarui.',
    );
  }
}
