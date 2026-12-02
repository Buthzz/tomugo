// Implementasi mock autentikasi untuk pengujian & demo frontend TOMUGO
import '../../core/errors/app_exception.dart';
import '../../core/utils/cashier_form_validator.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_user_model.dart';

class MockAuthRepository implements AuthRepository {
  AuthUser? _currentUser;
  GoogleMockCase _activeMockCase = GoogleMockCase.caseAExistingComplete;

  /// Konfigurasi skenario default untuk pengujian Google Sign-In
  GoogleMockCase get activeMockCase => _activeMockCase;
  set activeMockCase(GoogleMockCase value) {
    _activeMockCase = value;
  }

  // Database kredensial in-memory untuk demo
  final Map<String, _MockAccountData> _registeredAccounts = {
    'owner@tomugo.com': _MockAccountData(
      password: 'password123',
      user: const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Muttayah (Pemilik Toko)',
        phoneNumber: '081234567890',
        role: UserRole.owner,
        isProfileComplete: true,
        authProvider: AuthProvider.emailPassword,
        isActive: true,
      ),
    ),
    'kasir@tomugo.com': _MockAccountData(
      password: 'password123',
      user: const AuthUser(
        id: 'usr-cashier-001',
        email: 'kasir@tomugo.com',
        name: 'Dewi (Kasir Toko)',
        phoneNumber: '081311112222',
        role: UserRole.cashier,
        isProfileComplete: true,
        authProvider: AuthProvider.emailPassword,
        isActive: true,
      ),
    ),
    'kasir.nonaktif@tomugo.com': _MockAccountData(
      password: 'password123',
      user: const AuthUser(
        id: 'usr-cashier-002',
        email: 'kasir.nonaktif@tomugo.com',
        name: 'Budi (Kasir Nonaktif)',
        phoneNumber: '081333334444',
        role: UserRole.cashier,
        isProfileComplete: true,
        authProvider: AuthProvider.emailPassword,
        isActive: false,
      ),
    ),
    'buyer@tomugo.com': _MockAccountData(
      password: 'password123',
      user: const AuthUser(
        id: 'usr-buyer-001',
        email: 'buyer@tomugo.com',
        name: 'Rina Pembeli',
        phoneNumber: '085712345678',
        role: UserRole.buyer,
        isProfileComplete: true,
        authProvider: AuthProvider.emailPassword,
        isActive: true,
      ),
    ),
    'linkable@tomugo.com': _MockAccountData(
      password: 'password123',
      user: const AuthUser(
        id: 'usr-link-001',
        email: 'linkable@tomugo.com',
        name: 'Ahmad Google User',
        phoneNumber: '081298765432',
        role: UserRole.buyer,
        isProfileComplete: true,
        authProvider: AuthProvider.emailPassword,
        isActive: true,
      ),
    ),
  };

  @override
  Future<AuthResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    // Simulasi jeda jaringan
    await Future.delayed(const Duration(milliseconds: 300));

    final normalizedEmail = email.trim().toLowerCase();
    final account = _registeredAccounts[normalizedEmail];

    // Cek kecocokan email dan kata sandi tanpa membocorkan status eksistensi email
    if (account == null || account.password != password) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Alamat email atau kata sandi tidak sesuai.',
      );
    }

    // Periksa status aktif akun (Scenario 5: Akun Nonaktif)
    if (!account.user.isActive) {
      return const AuthResult(
        status: AuthStatus.accountDisabled,
        errorMessage:
            'Akun Anda telah dinonaktifkan oleh pemilik toko. Hubungi pemilik untuk mengaktifkan kembali akses.',
      );
    }

    _currentUser = account.user;
    return AuthResult(
      status: AuthStatus.authenticated,
      user: _currentUser,
    );
  }

  /// Pergantian peran demonstrasi lokal terisolasi (tanpa kredensial di lapisan UI).
  Future<AuthResult> switchDemoRole(UserRole targetRole) async {
    await Future<void>.delayed(Duration.zero);
    final match = _registeredAccounts.values.where(
      (entry) => entry.user.isActive && entry.user.role == targetRole,
    );
    if (match.isEmpty) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Peran demonstrasi tidak tersedia pada repositori lokal.',
      );
    }
    _currentUser = match.first.user;
    return AuthResult(
      status: AuthStatus.authenticated,
      user: _currentUser,
    );
  }

  @override
  Future<AuthResult> signInWithGoogle({
    GoogleMockCase? mockCase,
    String? emailOrToken,
  }) async {
    // Simulasi interaksi Google Account Picker
    await Future.delayed(const Duration(milliseconds: 350));

    if (emailOrToken != null && emailOrToken.trim().isNotEmpty) {
      final clean = emailOrToken.trim().toLowerCase();
      final registered = _registeredAccounts[clean];
      if (registered != null) {
        if (!registered.user.isActive) {
          return const AuthResult(
            status: AuthStatus.accountDisabled,
            errorMessage:
                'Akun Anda telah dinonaktifkan oleh pemilik toko. Hubungi pemilik untuk mengaktifkan kembali akses.',
          );
        }
        final user =
            registered.user.copyWith(authProvider: AuthProvider.google);
        _currentUser = user;
        return AuthResult(status: AuthStatus.authenticated, user: user);
      }

      // Tidak pernah menentukan role Owner/Kasir dari substring email dummy
      final emailPart = clean.contains('@') ? clean.split('@').first : clean;
      final user = AuthUser(
        id: 'usr-google-buyer-001',
        email: clean,
        name: emailPart,
        role: UserRole.buyer,
        isProfileComplete: true,
        authProvider: AuthProvider.google,
      );
      _currentUser = user;
      return AuthResult(status: AuthStatus.authenticated, user: user);
    }

    final selectedCase = mockCase ?? _activeMockCase;

    switch (selectedCase) {
      case GoogleMockCase.caseAExistingComplete:
        // Case A: Akun Google terdaftar dan profil lengkap (Owner)
        final user = const AuthUser(
          id: 'usr-google-owner-001',
          email: 'muttayah@gmail.com',
          name: 'Muttayah',
          phoneNumber: '081234567891',
          role: UserRole.owner,
          isProfileComplete: true,
          authProvider: AuthProvider.google,
        );
        _currentUser = user;
        return AuthResult(
          status: AuthStatus.authenticated,
          user: user,
        );

      case GoogleMockCase.caseCashierComplete:
        // Case: Akun Kasir — Kasir Demo
        final user = const AuthUser(
          id: 'usr-google-cashier-001',
          email: 'dewi.kasir@gmail.com',
          name: 'Dewi (Kasir Toko)',
          phoneNumber: '081311112222',
          role: UserRole.cashier,
          isProfileComplete: true,
          authProvider: AuthProvider.google,
        );
        _currentUser = user;
        return AuthResult(
          status: AuthStatus.authenticated,
          user: user,
        );

      case GoogleMockCase.caseABuyerComplete:
        // Case A2: Akun Google terdaftar dan profil lengkap (Pembeli)
        final user = const AuthUser(
          id: 'usr-google-buyer-001',
          email: 'rina.pembeli@gmail.com',
          name: 'Rina Pembeli',
          phoneNumber: '085712345678',
          role: UserRole.buyer,
          isProfileComplete: true,
          authProvider: AuthProvider.google,
        );
        _currentUser = user;
        return AuthResult(
          status: AuthStatus.authenticated,
          user: user,
        );

      case GoogleMockCase.caseBNewUser:
        // Case B: Akun Google baru, belum memiliki profil lengkap
        final pendingUser = const AuthUser(
          id: 'usr-google-new-002',
          email: 'siti.khadijah@gmail.com',
          name: 'Siti Khadijah',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: false,
          authProvider: AuthProvider.google,
        );
        _currentUser = null;
        return AuthResult(
          status: AuthStatus.profileIncomplete,
          user: pendingUser,
          onboardingToken: 'mock-onboarding-token-case-b-8899',
        );

      case GoogleMockCase.caseCIncompleteProfile:
        // Case C: Akun Google sudah ada tetapi nomor HP/role belum dilengkapi
        final pendingUser = const AuthUser(
          id: 'usr-google-inc-003',
          email: 'ahmad.fauzi@gmail.com',
          name: 'Ahmad Fauzi',
          phoneNumber: null,
          role: UserRole.buyer,
          isProfileComplete: false,
          authProvider: AuthProvider.google,
        );
        _currentUser = null;
        return AuthResult(
          status: AuthStatus.profileIncomplete,
          user: pendingUser,
          onboardingToken: 'mock-onboarding-token-case-c-5544',
        );

      case GoogleMockCase.caseDAccountLinkRequired:
        // Case D: Email Google sudah terdaftar di sistem via email/password
        return const AuthResult(
          status: AuthStatus.accountLinkRequired,
          existingEmail: 'linkable@tomugo.com',
          errorMessage:
              'Email Google ini sudah terhubung dengan akun berbasis kata sandi. Silakan masukkan kata sandi akun Anda untuk menghubungkan akun Google.',
        );

      case GoogleMockCase.caseCancelled:
        // Pengguna membatalkan dialog Google Sign-In
        return const AuthResult(
          status: AuthStatus.cancelled,
          errorMessage: 'Proses masuk dengan Google dibatalkan.',
        );

      case GoogleMockCase.caseAuthFailed:
        // Kegagalan verifikasi token Google OAuth
        return const AuthResult(
          status: AuthStatus.authFailed,
          errorMessage:
              'Autentikasi Google gagal. Token tidak valid atau ditolak oleh server.',
        );

      case GoogleMockCase.caseSessionExpired:
        // Sesi Google berakhir / kedaluwarsa
        _currentUser = null;
        return const AuthResult(
          status: AuthStatus.sessionExpired,
          errorMessage:
              'Sesi Google Anda telah berakhir. Silakan masuk kembali.',
        );

      case GoogleMockCase.caseNetworkError:
        // Kesalahan koneksi jaringan atau backend tidak tersedia
        return const AuthResult(
          status: AuthStatus.networkError,
          errorMessage:
              'Gagal terhubung ke server autentikasi. Periksa koneksi internet Anda.',
        );
    }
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
    await Future.delayed(const Duration(milliseconds: 300));

    // Validasi aturan bisnis
    if (!agreedToTerms) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Anda harus menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
      );
    }

    if (name.trim().length < 3) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Nama lengkap minimal 3 karakter.',
      );
    }

    // Kebijakan RBAC: Pengguna baru Google hanya mendapat hak akses Pembeli.
    // Owner dan Kasir tidak boleh mendapatkan hak akses karena memilih role sendiri.
    if (role != UserRole.buyer) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Akses Pemilik Toko dan Kasir tidak dapat dipilih mandiri saat pendaftaran.',
      );
    }

    // Nomor HP format Indonesia
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^(8\d{8,12}|08\d{8,12})$').hasMatch(cleanPhone)) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Nomor HP tidak valid. Masukkan format Indonesia yang benar.',
      );
    }

    // Skenario simulasi kegagalan jika nama diisi kode khusus pengujian
    if (name.toUpperCase().contains('SIMULASI_GAGAL')) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage:
            'Gagal menyimpan profil ke server. Silakan coba beberapa saat lagi.',
      );
    }

    final formattedPhone =
        cleanPhone.startsWith('0') ? cleanPhone : '0$cleanPhone';

    final completedUser = AuthUser(
      id: 'usr-new-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      name: name.trim(),
      phoneNumber: formattedPhone,
      role: role,
      isProfileComplete: true,
      authProvider: AuthProvider.google,
    );

    _currentUser = completedUser;
    return AuthResult(
      status: AuthStatus.authenticated,
      user: completedUser,
    );
  }

  @override
  Future<AuthResult> linkAccount({
    required String email,
    required String password,
    required String googleIdToken,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final normalizedEmail = email.trim().toLowerCase();
    final account = _registeredAccounts[normalizedEmail];

    if (account == null || account.password != password) {
      return const AuthResult(
        status: AuthStatus.authFailed,
        errorMessage: 'Kata sandi salah. Akun Google tidak dapat ditautkan.',
      );
    }

    final linkedUser = account.user.copyWith(
      authProvider: AuthProvider.google,
    );

    _currentUser = linkedUser;
    return AuthResult(
      status: AuthStatus.authenticated,
      user: linkedUser,
    );
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _currentUser = null;
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    return _currentUser;
  }

  @override
  Future<AuthUser?> fetchProfile() async {
    return _currentUser;
  }

  @override
  Future<AuthUser?> updateProfile({
    String? name,
    String? phoneNumber,
    String? avatarUrl,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (_currentUser == null) return null;
    final updated = _currentUser!.copyWith(
      name: name ?? _currentUser!.name,
      phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
      avatarUrl: avatarUrl ?? _currentUser!.avatarUrl,
    );
    _currentUser = updated;
    final normalized = updated.email.trim().toLowerCase();
    if (_registeredAccounts.containsKey(normalized)) {
      _registeredAccounts[normalized] = _MockAccountData(
        password: _registeredAccounts[normalized]!.password,
        user: updated,
      );
    }
    return updated;
  }

  @override
  Future<AuthUser?> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final mockUrl =
        'https://r2-tomugo.zenx.my.id/avatars/${_currentUser?.id ?? "mock"}-${DateTime.now().millisecondsSinceEpoch}.webp';
    return updateProfile(avatarUrl: mockUrl);
  }

  /// Mendapatkan seluruh akun kasir untuk kebutuhan Owner (Phase 5)
  List<AuthUser> getCashiersSync() {
    return _registeredAccounts.values
        .map((a) => a.user)
        .where((u) => u.role == UserRole.cashier)
        .toList();
  }

  @override
  Future<List<AuthUser>> getCashiers() async {
    return getCashiersSync();
  }

  /// Membuat akun kasir baru oleh Owner dalam mode uji terisolasi (Scenario 9 / TMG-88)
  /// Akun uji tidak disimpan ke server dan menggunakan alur Google-only tanpa password baru.
  @override
  Future<AuthUser> createCashier({
    required String name,
    required String email,
    required String phone,
    String? password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final normalizedEmail = email.trim().toLowerCase();
    final existing = _registeredAccounts[normalizedEmail];
    if (existing != null) {
      if (existing.user.role == UserRole.owner ||
          existing.user.role == UserRole.admin) {
        throw const ClientException(
          statusCode: 409,
          message:
              'Email milik Pemilik Toko tidak dapat didaftarkan sebagai akun kasir.',
        );
      }
      if (existing.user.role == UserRole.cashier) {
        throw const ClientException(
          statusCode: 409,
          message: 'Email akun Google tersebut sudah terdaftar sebagai kasir.',
        );
      }
    }

    final normalizedPhone = CashierFormValidator.normalizePhone(phone);
    final newCashier = AuthUser(
      id: 'usr-cashier-${DateTime.now().millisecondsSinceEpoch}',
      email: normalizedEmail,
      name: name.trim(),
      phoneNumber: normalizedPhone,
      role: UserRole.cashier,
      isProfileComplete: true,
      authProvider: AuthProvider.google,
      isActive: true,
    );

    _registeredAccounts[normalizedEmail] = _MockAccountData(
      password: password ?? '',
      user: newCashier,
    );

    return newCashier;
  }

  /// Memperbarui informasi akun kasir (mode uji terisolasi)
  @override
  Future<AuthUser?> updateCashier({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = CashierFormValidator.normalizePhone(phone);

    String? targetKey;
    _MockAccountData? targetAccount;
    for (final entry in _registeredAccounts.entries) {
      if (entry.value.user.id == id) {
        targetKey = entry.key;
        targetAccount = entry.value;
        break;
      }
    }
    if (targetAccount == null) {
      final byEmail = _registeredAccounts[normalizedEmail];
      if (byEmail != null && byEmail.user.role == UserRole.cashier) {
        targetKey = normalizedEmail;
        targetAccount = byEmail;
      }
    }
    if (targetKey == null || targetAccount == null) {
      return null;
    }

    final conflict = _registeredAccounts[normalizedEmail];
    if (conflict != null && conflict.user.id != targetAccount.user.id) {
      if (conflict.user.role == UserRole.owner ||
          conflict.user.role == UserRole.admin) {
        throw const ClientException(
          statusCode: 409,
          message:
              'Email milik Pemilik Toko tidak dapat didaftarkan sebagai akun kasir.',
        );
      }
      throw const ClientException(
        statusCode: 409,
        message: 'Email akun Google tersebut sudah terdaftar sebagai kasir.',
      );
    }

    final updatedUser = targetAccount.user.copyWith(
      name: name.trim(),
      email: normalizedEmail,
      phoneNumber: normalizedPhone,
      authProvider: AuthProvider.google,
    );
    _registeredAccounts.remove(targetKey);
    _registeredAccounts[normalizedEmail] = _MockAccountData(
      password: targetAccount.password,
      user: updatedUser,
    );
    return updatedUser;
  }

  /// Mengubah status aktif/nonaktif akun kasir oleh Owner (Scenario 10)
  @override
  Future<bool> setCashierStatus({
    String? id,
    required String email,
    required bool isActive,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final normalizedEmail = email.trim().toLowerCase();
    String? matchedKey;
    _MockAccountData? account;
    if (id != null && id.trim().isNotEmpty) {
      for (final entry in _registeredAccounts.entries) {
        if (entry.value.user.id == id.trim()) {
          matchedKey = entry.key;
          account = entry.value;
          break;
        }
      }
    }
    if (account == null) {
      matchedKey = normalizedEmail;
      account = _registeredAccounts[normalizedEmail];
    }
    if (matchedKey == null || account == null) return false;

    _registeredAccounts[matchedKey] = _MockAccountData(
      password: account.password,
      user: account.user.copyWith(isActive: isActive),
    );

    // Jika akun kasir yang sedang login dinonaktifkan, batalkan sesi
    if (_currentUser?.email.toLowerCase() == account.user.email.toLowerCase() &&
        !isActive) {
      _currentUser = null;
    }

    return true;
  }

  /// Menghapus akun kasir dari sistem (mode uji terisolasi)
  @override
  Future<bool> deleteCashier({
    required String id,
    required String email,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final normalizedEmail = email.trim().toLowerCase();
    String? matchedKey;
    for (final entry in _registeredAccounts.entries) {
      if (id.trim().isNotEmpty && entry.value.user.id == id.trim()) {
        matchedKey = entry.key;
        break;
      }
    }
    matchedKey ??= normalizedEmail;
    _registeredAccounts.remove(matchedKey);
    return true;
  }

  @override
  Future<List<AuthUser>> getAllUsers() async {
    await Future.delayed(const Duration(milliseconds: 120));
    return _registeredAccounts.values
        .map((a) => a.user)
        .toList(growable: false);
  }

  @override
  Future<AuthUser?> updateUserRole({
    required String userId,
    required UserRole role,
    bool? isActive,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (role == UserRole.unknown || role == UserRole.admin) {
      throw const ClientException(
        statusCode: 400,
        message: "role harus berupa 'pemilik', 'kasir', atau 'pembeli'",
      );
    }
    for (final entry in _registeredAccounts.entries) {
      if (entry.value.user.id == userId) {
        final nextActive = isActive ?? entry.value.user.isActive;
        if (_currentUser?.id == userId) {
          if (role != UserRole.owner) {
            throw const ClientException(
              statusCode: 400,
              message:
                  'Anda tidak dapat menurunkan peran akun pemilik yang sedang login.',
            );
          }
          if (!nextActive) {
            throw const ClientException(
              statusCode: 400,
              message: 'Anda tidak dapat menonaktifkan akun Anda sendiri.',
            );
          }
        }
        final updatedUser = entry.value.user.copyWith(
          role: role,
          isActive: nextActive,
        );
        _registeredAccounts[entry.key] = _MockAccountData(
          password: entry.value.password,
          user: updatedUser,
        );
        if (_currentUser?.id == userId) {
          _currentUser = updatedUser;
        }
        return updatedUser;
      }
    }
    throw const ClientException(
      statusCode: 404,
      message: 'Akun pengguna tidak ditemukan.',
    );
  }

  /// Memeriksa isolasi data pengguna lain (Scenario 15)
  /// Pembeli tidak boleh membaca data/pesanan milik pengguna lain
  bool canAccessUserData({
    required String requesterId,
    required String targetUserId,
  }) {
    final requester = _registeredAccounts.values.map((a) => a.user).firstWhere(
        (u) => u.id == requesterId,
        orElse: () => const AuthUser(id: '', email: '', name: ''));

    // Owner atau Admin memiliki izin supervisi
    if (requester.role == UserRole.owner || requester.role == UserRole.admin) {
      return true;
    }

    // Pembeli atau Kasir hanya boleh mengakses datanya sendiri
    return requesterId == targetUserId;
  }
}

class _MockAccountData {
  final String password;
  final AuthUser user;

  const _MockAccountData({
    required this.password,
    required this.user,
  });
}
