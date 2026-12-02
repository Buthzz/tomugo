// Model data pengguna dan status autentikasi TOMUGO
import 'package:flutter/foundation.dart';

/// Peran Pengguna pada ekosistem TOMUGO
enum UserRole {
  buyer('buyer', 'Pembeli'),
  owner('owner', 'Pemilik Toko'),
  cashier('cashier', 'Kasir'),
  admin('admin', 'Administrator'),
  unknown('unknown', 'Tidak Dikenal');

  final String value;
  final String label;
  const UserRole(this.value, this.label);

  /// Nilai peran sesuai kontrak endpoint API backend (`pemilik`, `kasir`, `pembeli`).
  String get apiRoleValue {
    switch (this) {
      case UserRole.owner:
      case UserRole.admin:
        return 'pemilik';
      case UserRole.cashier:
        return 'kasir';
      case UserRole.buyer:
      case UserRole.unknown:
        return 'pembeli';
    }
  }

  /// Mengubah string peran dari server menjadi enum secara fail-closed.
  /// Nilai `null`, kosong, atau tidak dikenal dikembalikan sebagai [UserRole.unknown].
  static UserRole fromString(String? role) {
    switch (role?.trim().toLowerCase()) {
      case 'pemilik':
      case 'owner':
        return UserRole.owner;
      case 'kasir':
      case 'cashier':
        return UserRole.cashier;
      case 'admin':
        return UserRole.admin;
      case 'pembeli':
      case 'buyer':
        return UserRole.buyer;
      default:
        return UserRole.unknown;
    }
  }
}

/// Penyedia Autentikasi
enum AuthProvider {
  emailPassword('email_password', 'Email & Kata Sandi'),
  google('google', 'Google Sign-In');

  final String value;
  final String label;
  const AuthProvider(this.value, this.label);
}

/// Status Hasil Autentikasi
enum AuthStatus {
  authenticated,
  profileIncomplete,
  accountLinkRequired,
  authFailed,
  cancelled,
  networkError,
  accountDisabled,
  sessionExpired,
}

/// Pilihan Kasus Pengujian Mock Google Sign-In (Mode Development)
enum GoogleMockCase {
  caseAExistingComplete('Case A: Akun Google Lama — Owner (Muttayah)'),
  caseCashierComplete('Case: Akun Kasir — Kasir Demo'),
  caseABuyerComplete('Case A2: Akun Google Lama — Pembeli (Rina)'),
  caseBNewUser('Case B: Akun Google Baru (Lengkapi Profil -> Pembeli)'),
  caseCIncompleteProfile('Case C: Akun Google Ada Tapi Profil Belum Lengkap'),
  caseDAccountLinkRequired(
      'Case D: Email Google Sudah Dipakai Akun Email/Password'),
  caseCancelled('Case: Google Sign-In Dibatalkan Pengguna'),
  caseAuthFailed('Case: Login Google Gagal (Token Ditolak)'),
  caseSessionExpired('Case: Sesi Google Berakhir (Session Expired)'),
  caseNetworkError('Case: Koneksi Jaringan / Backend Error');

  final String label;
  const GoogleMockCase(this.label);
}

/// Model Pengguna Terautentikasi
@immutable
class AuthUser {
  final String id;
  final String email;
  final String name;
  final String? phoneNumber;
  final String? avatarUrl;
  final UserRole role;
  final bool isProfileComplete;
  final AuthProvider authProvider;
  final String? token;
  final bool isActive;
  final DateTime? createdAt;

  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    this.phoneNumber,
    this.avatarUrl,
    this.role = UserRole.buyer,
    this.isProfileComplete = false,
    this.authProvider = AuthProvider.emailPassword,
    this.token,
    this.isActive = true,
    this.createdAt,
  });

  AuthUser copyWith({
    String? id,
    String? email,
    String? name,
    String? phoneNumber,
    String? avatarUrl,
    UserRole? role,
    bool? isProfileComplete,
    AuthProvider? authProvider,
    String? token,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      authProvider: authProvider ?? this.authProvider,
      token: token ?? this.token,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phoneNumber,
      'avatar_url': avatarUrl,
      'role': role.value,
      'is_profile_complete': isProfileComplete,
      'auth_provider': authProvider.value,
      'token': token,
      'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    return AuthUser(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phoneNumber: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      isProfileComplete: json['is_profile_complete'] as bool? ?? false,
      authProvider: (json['auth_provider'] == 'google')
          ? AuthProvider.google
          : AuthProvider.emailPassword,
      token: json['token'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

/// Hasil Operasi Autentikasi
@immutable
class AuthResult {
  final AuthStatus status;
  final AuthUser? user;
  final String? onboardingToken;
  final String? errorMessage;
  final String? existingEmail;

  const AuthResult({
    required this.status,
    this.user,
    this.onboardingToken,
    this.errorMessage,
    this.existingEmail,
  });

  bool get isSuccess => status == AuthStatus.authenticated;
}
