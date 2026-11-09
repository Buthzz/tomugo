import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';

void main() {
  group('AuthController & MockAuthRepository Test Suite', () {
    late MockAuthRepository mockRepo;
    late AuthController authController;

    setUp(() {
      mockRepo = MockAuthRepository();
      authController = AuthController(repository: mockRepo);
      authController.reset();
    });

    // Skenario 1: Login email/password berhasil (Owner & Buyer)
    test('1. Login email/password berhasil untuk Owner', () async {
      final result = await authController.loginWithEmailPassword(
        email: 'owner@tomugo.com',
        password: 'password123',
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.currentUser?.role, UserRole.owner);
      expect(authController.currentUser?.name, contains('Muttayah'));
      expect(authController.errorMessage, isNull);
      expect(authController.successMessage, isNotNull);
    });

    test('1b. Login email/password berhasil untuk Buyer', () async {
      final result = await authController.loginWithEmailPassword(
        email: 'buyer@tomugo.com',
        password: 'password123',
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.currentUser?.role, UserRole.buyer);
      expect(authController.currentUser?.email, 'buyer@tomugo.com');
    });

    // Skenario 2: Login password salah / kredensial salah
    test(
        '2. Login password salah menampilkan pesan umum tanpa membocorkan eksistensi akun',
        () async {
      final result = await authController.loginWithEmailPassword(
        email: 'owner@tomugo.com',
        password: 'salah_password',
      );

      expect(result.status, AuthStatus.authFailed);
      expect(authController.isAuthenticated, isFalse);
      expect(authController.errorMessage, contains('tidak sesuai'));
    });

    test('2b. Login email tidak terdaftar menampilkan pesan kesalahan umum',
        () async {
      final result = await authController.loginWithEmailPassword(
        email: 'tidakada@email.com',
        password: 'bebas',
      );

      expect(result.status, AuthStatus.authFailed);
      expect(authController.errorMessage, contains('tidak sesuai'));
    });

    // Skenario 3: Google existing account (Case A)
    test(
        '3. Google Sign-In Case A (Akun Terdaftar & Profil Lengkap) langsung masuk',
        () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseAExistingComplete,
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.currentUser?.authProvider, AuthProvider.google);
      expect(authController.currentUser?.name, 'Muttayah');
      expect(authController.currentUser?.role, UserRole.owner);
    });

    test(
        '3b. Google Sign-In Case: Akun Kasir — Kasir Demo langsung masuk dengan role Kasir dan hak akses POS',
        () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseCashierComplete,
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.currentUser?.authProvider, AuthProvider.google);
      expect(authController.currentUser?.name, 'Dewi (Kasir Toko)');
      expect(authController.currentUser?.role, UserRole.cashier);
      expect(authController.currentUser?.email, 'dewi.kasir@gmail.com');
      expect(RouteGuard.hasPermission(authController.userRole, '/pos'), isTrue);
      expect(
          RouteGuard.canViewFinancialReports(authController.userRole), isFalse);
      expect(RouteGuard.canViewBuyPrice(authController.userRole), isFalse);
    });

    // Skenario 4: Google new account (Case B)
    test(
        '4. Google Sign-In Case B (Akun Baru) mengembalikan profil belum lengkap',
        () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseBNewUser,
      );

      expect(result.status, AuthStatus.profileIncomplete);
      expect(authController.isAuthenticated, isFalse);
      expect(authController.pendingGoogleUser, isNotNull);
      expect(
          authController.pendingGoogleUser?.email, 'siti.khadijah@gmail.com');
      expect(authController.onboardingToken, isNotNull);
    });

    // Skenario 5: Google incomplete profile (Case C)
    test(
        '5. Google Sign-In Case C (Profil Belum Lengkap) mengembalikan profil belum lengkap',
        () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseCIncompleteProfile,
      );

      expect(result.status, AuthStatus.profileIncomplete);
      expect(authController.pendingGoogleUser?.name, 'Ahmad Fauzi');
      expect(authController.onboardingToken, isNotNull);
    });

    // Skenario 6: Account linking required (Case D)
    test('6. Google Sign-In Case D membutuhkan alur hubungkan akun kata sandi',
        () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseDAccountLinkRequired,
      );

      expect(result.status, AuthStatus.accountLinkRequired);
      expect(result.existingEmail, 'linkable@tomugo.com');
      expect(authController.errorMessage, contains('sudah terhubung'));
    });

    // Skenario 7: Google Sign-In dibatalkan
    test('7. Google Sign-In dibatalkan pengguna', () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseCancelled,
      );

      expect(result.status, AuthStatus.cancelled);
      expect(authController.errorMessage, contains('dibatalkan'));
    });

    // Skenario 8: Handling network error
    test('8. Google Sign-In menangani network error dengan baik', () async {
      final result = await authController.signInWithGoogle(
        mockCase: GoogleMockCase.caseNetworkError,
      );

      expect(result.status, AuthStatus.networkError);
      expect(authController.errorMessage, contains('koneksi internet'));
    });

    // Skenario 9: Submit complete profile berhasil
    test('9. Submit complete profile berhasil memperbarui profil pengguna',
        () async {
      // Set status awal akun belum lengkap
      authController.setPendingGoogleUser(
        const AuthUser(
          id: 'usr-new-002',
          email: 'siti.khadijah@gmail.com',
          name: 'Siti Khadijah',
          role: UserRole.buyer,
          authProvider: AuthProvider.google,
        ),
        'valid-token-123',
      );

      final result = await authController.completeProfile(
        name: 'Siti Khadijah Rahma',
        email: 'siti.khadijah@gmail.com',
        phoneNumber: '081234567899',
        role: UserRole.buyer,
        agreedToTerms: true,
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.currentUser?.phoneNumber, '081234567899');
      expect(authController.currentUser?.isProfileComplete, isTrue);
      expect(authController.pendingGoogleUser, isNull);
    });

    // Skenario 10: Validasi Complete Profile (Gagal jika belum setuju S&K)
    test('10. Complete profile gagal bila belum menyetujui S&K', () async {
      final result = await authController.completeProfile(
        name: 'Siti Khadijah',
        email: 'siti.khadijah@gmail.com',
        phoneNumber: '081234567899',
        role: UserRole.buyer,
        agreedToTerms: false,
      );

      expect(result.status, AuthStatus.authFailed);
      expect(authController.errorMessage, contains('Syarat & Ketentuan'));
    });

    // Skenario 11: Validasi nomor HP tidak valid
    test('11. Complete profile gagal jika format nomor HP tidak valid',
        () async {
      final result = await authController.completeProfile(
        name: 'Siti Khadijah',
        email: 'siti.khadijah@gmail.com',
        phoneNumber: '12345',
        role: UserRole.buyer,
        agreedToTerms: true,
      );

      expect(result.status, AuthStatus.authFailed);
      expect(authController.errorMessage, contains('Nomor HP tidak valid'));
    });

    // Skenario 12: Account Linking sukses & gagal
    test(
        '12. Account linking sukses dengan password benar dan gagal dengan password salah',
        () async {
      // Gagal
      final failResult = await authController.linkAccount(
        email: 'linkable@tomugo.com',
        password: 'pass_salah',
      );
      expect(failResult.status, AuthStatus.authFailed);
      expect(authController.errorMessage, contains('Kata sandi salah'));

      // Sukses
      final successResult = await authController.linkAccount(
        email: 'linkable@tomugo.com',
        password: 'password123',
      );
      expect(successResult.status, AuthStatus.authenticated);
      expect(authController.currentUser?.authProvider, AuthProvider.google);
    });

    test('13. Logout menghapus sesi aktif', () async {
      await authController.loginWithEmailPassword(
        email: 'owner@tomugo.com',
        password: 'password123',
      );
      expect(authController.isAuthenticated, isTrue);

      await authController.logout();
      expect(authController.isAuthenticated, isFalse);
      expect(authController.currentUser, isNull);
    });

    // Skenario 14: Login Kasir Berhasil (PPL-02)
    test('14. Login email/password berhasil untuk Kasir', () async {
      final result = await authController.loginWithEmailPassword(
        email: 'kasir@tomugo.com',
        password: 'password123',
      );

      expect(result.status, AuthStatus.authenticated);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.currentUser?.role, UserRole.cashier);
      expect(authController.currentUser?.name, contains('Dewi'));
    });

    // Skenario 15: Akun Nonaktif Ditolak Masuk (PPL-02)
    test('15. Login akun nonaktif ditolak dengan status accountDisabled',
        () async {
      final result = await authController.loginWithEmailPassword(
        email: 'kasir.nonaktif@tomugo.com',
        password: 'password123',
      );

      expect(result.status, AuthStatus.accountDisabled);
      expect(authController.isAuthenticated, isFalse);
      expect(authController.errorMessage, contains('dinonaktifkan'));
    });

    // Skenario 16: Owner membuat akun kasir baru (Phase 5)
    test('16. Owner membuat akun kasir baru dan langsung aktif', () async {
      final newCashier = await authController.createCashier(
        name: 'Rina Kasir Baru',
        email: 'rina.kasir@tomugo.com',
        phone: '081299998888',
        password: 'password123',
      );

      expect(newCashier, isNotNull);
      expect(newCashier?.name, 'Rina Kasir Baru');
      expect(newCashier?.role, UserRole.cashier);
      expect(newCashier?.isActive, isTrue);

      // Pastikan kasir baru bisa login
      final loginResult = await authController.loginWithEmailPassword(
        email: 'rina.kasir@tomugo.com',
        password: 'password123',
      );
      expect(loginResult.status, AuthStatus.authenticated);
      expect(authController.currentUser?.email, 'rina.kasir@tomugo.com');
    });

    // Skenario 17: Owner menonaktifkan kasir (Phase 5)
    test('17. Owner menonaktifkan akun kasir dan mencegah login berikutnya',
        () async {
      // Nonaktifkan Dewi
      final success = await authController.setCashierStatus(
        email: 'kasir@tomugo.com',
        isActive: false,
      );
      expect(success, isTrue);

      // Coba login dengan akun Dewi yang baru saja dinonaktifkan
      final loginResult = await authController.loginWithEmailPassword(
        email: 'kasir@tomugo.com',
        password: 'password123',
      );
      expect(loginResult.status, AuthStatus.accountDisabled);
      expect(authController.errorMessage, contains('dinonaktifkan'));
    });

    // Skenario 18: Re-login dan Perubahan Role (Owner -> Logout -> Kasir)
    test('18. Re-login dan transisi peran Owner ke Kasir', () async {
      // 1. Login sebagai Owner
      await authController.loginWithEmailPassword(
        email: 'owner@tomugo.com',
        password: 'password123',
      );
      expect(authController.userRole, UserRole.owner);

      // 2. Logout
      await authController.logout();
      expect(authController.currentUser, isNull);

      // 3. Login sebagai Pembeli
      await authController.loginWithEmailPassword(
        email: 'buyer@tomugo.com',
        password: 'password123',
      );
      expect(authController.userRole, UserRole.buyer);
    });

    // Skenario 19: Isolasi data pengguna lain (Scenario 15)
    test('19. Lapisan mock menegakkan isolasi data pengguna lain', () async {
      // Login sebagai Pembeli Rina (usr-buyer-001)
      await authController.loginWithEmailPassword(
        email: 'buyer@tomugo.com',
        password: 'password123',
      );

      // Pembeli mencoba mengakses datanya sendiri -> Diizinkan
      expect(authController.canAccessUserData(targetUserId: 'usr-buyer-001'),
          isTrue);

      // Pembeli mencoba mengakses data Ahmad (usr-link-001) -> DITOLAK
      expect(authController.canAccessUserData(targetUserId: 'usr-link-001'),
          isFalse);

      // Logout dan login sebagai Owner Muttayah (usr-owner-001)
      await authController.logout();
      await authController.loginWithEmailPassword(
        email: 'owner@tomugo.com',
        password: 'password123',
      );

      // Owner memiliki akses supervisi ke data pembeli manapun
      expect(authController.canAccessUserData(targetUserId: 'usr-buyer-001'),
          isTrue);
      expect(authController.canAccessUserData(targetUserId: 'usr-link-001'),
          isTrue);
    });
  });
}
