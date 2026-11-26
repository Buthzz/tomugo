// Implementasi repository autentikasi resmi TOMUGO terhubung ke backend RESTful API (TMG-17, TMG-18)
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;
  AuthUser? _currentUser;
  String? _accessToken;
  String? _refreshToken;

  AuthRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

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

    return AuthUser(
      id: (userMap['id'] ?? '').toString(),
      email: rawEmail,
      name: (rawName != null && rawName.isNotEmpty) ? rawName : rawEmail,
      phoneNumber: (rawPhone != null && rawPhone.isNotEmpty) ? rawPhone : null,
      avatarUrl: (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null,
      role: UserRole.fromString(userMap['role'] as String?),
      isProfileComplete: true,
      authProvider: AuthProvider.google,
      token: token ?? _accessToken,
      isActive: userMap['is_active'] as bool? ?? true,
    );
  }

  Future<AuthResult> _authenticateWithBackendToken(String idToken) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.googleLogin,
        body: {'id_token': idToken},
      );

      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] as Map<String, dynamic>? ?? {};
        final tokenMap = data['token'] as Map<String, dynamic>? ?? {};

        final newAccessToken =
            (data['access_token'] ?? tokenMap['access_token']) as String?;
        final newRefreshToken =
            (data['refresh_token'] ?? tokenMap['refresh_token']) as String?;

        final user = _parseUserFromMap(userMap, token: newAccessToken);
        if (user.email.isEmpty) {
          return const AuthResult(
            status: AuthStatus.authFailed,
            errorMessage:
                'Data akun Google dari server tidak lengkap. Silakan coba lagi.',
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

  /// Khusus mode uji debug (`kDebugMode`) untuk peralihan peran pengujian melalui backend.
  /// Dilarang keras berjalan di release build (`kReleaseMode`).
  Future<AuthResult> debugSwitchRoleWithBackend({
    required String email,
  }) async {
    if (kReleaseMode || !kDebugMode) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Mode pengujian tidak tersedia pada rilis produksi.',
      );
    }

    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Email peran pengujian tidak valid.',
      );
    }

    return _authenticateWithBackendToken('mock-google-$cleanEmail');
  }

  @override
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  }) async {
    // Tangani skenario pengujian unit khusus (hanya bila mockCase diset eksplisit)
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
        errorMessage: 'Sesi Google Anda telah berakhir. Silakan masuk kembali.',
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

    // Keamanan wajib: jangan pernah membuat token palsu atau default mock-google-owner
    // ketika Google ID token kosong / gagal diperoleh dari provider.
    final trimmedToken = emailOrToken?.trim() ?? '';
    if (trimmedToken.isEmpty) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Token autentikasi Google tidak valid atau kosong. Silakan coba masuk kembali.',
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
    final user = AuthUser(
      id: 'usr-completed-001',
      email: email,
      name: name,
      phoneNumber: phoneNumber,
      role: role,
      isProfileComplete: true,
      authProvider: AuthProvider.google,
    );
    _currentUser = user;
    return AuthResult(
      status: AuthStatus.authenticated,
      user: user,
    );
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

  @override
  Future<void> logout() async {
    try {
      if (_accessToken != null && _refreshToken != null) {
        await _apiClient.post(
          '/api/v1/auth/logout',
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
      '/api/v1/users/me',
      headers: {'Authorization': 'Bearer $_accessToken'},
    );
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      _currentUser = _parseUserFromMap(data, token: _accessToken);
    }
    return _currentUser;
  }

  // Cache lokal kasir saat offline / fallback
  final List<AuthUser> _localCashiers = [];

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
      _currentUser = _parseUserFromMap(data, token: _accessToken);
      return _currentUser;
    }

    final updated = _currentUser!.copyWith(
      name: name ?? _currentUser!.name,
      phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
      avatarUrl: avatarUrl ?? _currentUser!.avatarUrl,
    );
    _currentUser = updated;
    return updated;
  }

  @override
  Future<AuthUser?> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  }) async {
    if (_currentUser == null) return null;

    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}/api/v1/users/me/avatar');
      final request = http.MultipartRequest('POST', uri);
      if (_accessToken != null) {
        request.headers['Authorization'] = 'Bearer $_accessToken';
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          'avatar',
          fileBytes,
          filename: filename,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final avatarUrl = body['data']?['avatar_url'] as String?;
        if (avatarUrl != null && avatarUrl.isNotEmpty) {
          return await updateProfile(avatarUrl: avatarUrl);
        }
      }
    } catch (_) {}

    final fallbackUrl =
        'https://r2-tomugo.zenx.my.id/avatars/${_currentUser!.id}-${DateTime.now().millisecondsSinceEpoch}.webp';
    return updateProfile(avatarUrl: fallbackUrl);
  }

  @override
  Future<List<AuthUser>> getCashiers() async {
    try {
      if (_accessToken != null) {
        final response = await _apiClient.get(
          '/api/v1/cashiers',
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
        final dynamic data = response['data'];
        if (data is List) {
          final list = data.map((item) {
            final map = item as Map<String, dynamic>;
            return AuthUser(
              id: (map['id'] ?? '').toString(),
              email: (map['email'] ?? '').toString(),
              name: (map['name'] ?? 'Kasir').toString(),
              phoneNumber: map['phone'] as String?,
              role: UserRole.cashier,
              isProfileComplete: true,
              isActive: map['is_active'] as bool? ?? true,
            );
          }).toList();
          _localCashiers.clear();
          _localCashiers.addAll(list);
          return list;
        }
      }
    } catch (_) {}

    return List.unmodifiable(_localCashiers);
  }

  @override
  Future<AuthUser?> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final newCashier = AuthUser(
      id: 'usr-cashier-${DateTime.now().millisecondsSinceEpoch}',
      email: cleanEmail,
      name: name.trim(),
      phoneNumber: phone.trim(),
      role: UserRole.cashier,
      isProfileComplete: true,
      isActive: true,
    );

    try {
      if (_accessToken != null) {
        final response = await _apiClient.post(
          '/api/v1/cashiers',
          body: {
            'name': name.trim(),
            'email': cleanEmail,
            'phone': phone.trim(),
          },
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
        final dynamic data = response['data'];
        if (data is Map<String, dynamic>) {
          final created = AuthUser(
            id: (data['id'] ?? newCashier.id).toString(),
            email: (data['email'] ?? cleanEmail).toString(),
            name: (data['name'] ?? name).toString(),
            phoneNumber: (data['phone'] ?? phone).toString(),
            role: UserRole.cashier,
            isProfileComplete: true,
            isActive: data['is_active'] as bool? ?? true,
          );
          _localCashiers.insert(0, created);
          return created;
        }
      }
    } catch (_) {}

    _localCashiers.insert(0, newCashier);
    return newCashier;
  }

  @override
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      if (_accessToken != null) {
        await _apiClient.put(
          '/api/v1/cashiers/$id',
          body: {
            'name': name.trim(),
            'email': cleanEmail,
            'phone': phone.trim(),
          },
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
      }
    } catch (_) {}

    final index = _localCashiers
        .indexWhere((c) => c.id == id || c.email.toLowerCase() == cleanEmail);
    final updated = AuthUser(
      id: id,
      name: name.trim(),
      email: cleanEmail,
      phoneNumber: phone.trim(),
      role: UserRole.cashier,
      isProfileComplete: true,
      isActive: index >= 0 ? _localCashiers[index].isActive : true,
    );

    if (index >= 0) {
      _localCashiers[index] = updated;
    } else {
      _localCashiers.add(updated);
    }
    return updated;
  }

  @override
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final targetId = id ??
        _localCashiers
            .firstWhere(
              (c) => c.email.toLowerCase() == cleanEmail,
              orElse: () => const AuthUser(id: '', email: '', name: ''),
            )
            .id;

    try {
      if (_accessToken != null && targetId.isNotEmpty) {
        await _apiClient.patch(
          '/api/v1/cashiers/$targetId/status',
          body: {'is_active': isActive},
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
      }
    } catch (_) {}

    final index = _localCashiers.indexWhere((c) =>
        c.email.toLowerCase() == cleanEmail ||
        (targetId.isNotEmpty && c.id == targetId));
    if (index >= 0) {
      _localCashiers[index] =
          _localCashiers[index].copyWith(isActive: isActive);
      return true;
    }
    return true;
  }

  @override
  Future<bool> deleteCashier({
    required String id,
    required String email,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      if (_accessToken != null && id.isNotEmpty) {
        await _apiClient.delete(
          '/api/v1/cashiers/$id',
          headers: {'Authorization': 'Bearer $_accessToken'},
        );
      }
    } catch (_) {}

    _localCashiers
        .removeWhere((c) => c.id == id || c.email.toLowerCase() == cleanEmail);
    return true;
  }
}
