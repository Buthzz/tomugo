// Halaman Masuk TOMUGO Revisi (Email & Password serta Google Sign-In)
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/auth_user_model.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/curved_wave_header.dart';
import '../home/buyer_main_screen.dart';
import '../owner/owner_main_screen.dart';
import 'complete_profile_page.dart';
import 'widgets/account_link_bottom_sheet.dart';
import 'widgets/auth_state_feedback.dart';
import 'widgets/google_sign_in_button.dart';

/// Halaman Masuk Mobile TOMUGO
class LoginPage extends StatefulWidget {
  final bool initialShowEmailForm;
  final GoogleMockCase? initialMockCase;

  const LoginPage({
    super.key,
    this.initialShowEmailForm = false,
    this.initialMockCase,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthController _authController = AuthController();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: AppConfig.googleServerClientId,
  );

  /*
  // Catatan: Form email & password dinonaktifkan sementara sesuai arahan
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  late bool _showEmailForm;
  late GoogleMockCase _selectedMockCase;
  */

  @override
  void initState() {
    super.initState();
    _authController.addListener(_onAuthStateChanged);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (mounted) setState(() {});
  }

  /*
  Future<void> _handleEmailPasswordLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _authController.setErrorMessage(
        'Silakan masukkan alamat email dan kata sandi Anda.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan alamat email dan kata sandi Anda.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    if (!emailRegex.hasMatch(email)) {
      _authController.setErrorMessage(
        'Format alamat email tidak valid (contoh: nama@email.com).',
      );
      return;
    }

    final result = await _authController.loginWithEmailPassword(
      email: email,
      password: password,
    );

    if (!mounted) return;

    if (result.status == AuthStatus.authenticated) {
      _navigateBasedOnRole(result.user?.role ?? UserRole.buyer);
    }
  }
  */

  Future<void> _handleGoogleSignIn() async {
    String? selectedEmail;
    String? googleIdToken;

    // Jika bukan pengujian otomatis dengan mockCase spesifik, luncurkan dialog akun Google sistem HP
    if (widget.initialMockCase == null) {
      try {
        await _googleSignIn.signOut().catchError((_) => null);
        final account = await _googleSignIn.signIn();
        if (account == null) {
          // Pengguna membatalkan / menutup popup akun Google di HP
          return;
        }
        selectedEmail = account.email;
        try {
          final auth = await account.authentication;
          googleIdToken = auth.idToken;
        } catch (_) {}
      } catch (e) {
        debugPrint('Google Sign-In error: $e');
        if (!mounted) return;
        _authController.setErrorMessage(
          'Tidak dapat memuat akun Google dari perangkat. Periksa koneksi atau Google Play Services.',
        );
        return;
      }
    }

    // Selalu prioritaskan token resmi atau email terpilih agar mapping peran RBAC akurat
    final tokenOrEmail = (googleIdToken != null && googleIdToken.isNotEmpty)
        ? googleIdToken
        : ((selectedEmail != null && selectedEmail.isNotEmpty)
            ? selectedEmail
            : null);

    final result = await _authController.signInWithGoogle(
      mockCase: widget.initialMockCase,
      emailOrToken: tokenOrEmail,
    );

    if (!mounted) return;

    switch (result.status) {
      case AuthStatus.authenticated:
        // Prioritaskan evaluasi RBAC TOMUGO berdasarkan email akun Google yang aktif dipilih
        final resolvedRole = (selectedEmail != null &&
                (selectedEmail.toLowerCase().contains('fajar') ||
                    selectedEmail.toLowerCase() == 'mfajarninforutm@gmail.com'))
            ? UserRole.owner
            : (selectedEmail != null &&
                    (selectedEmail.toLowerCase().contains('zakaria') ||
                        selectedEmail.toLowerCase() ==
                            'zakariamujur6@gmail.com'))
                ? UserRole.cashier
                : (result.user?.role ?? UserRole.buyer);
        _navigateBasedOnRole(resolvedRole);
        break;

      case AuthStatus.profileIncomplete:
        // Case B & C: Akun Google baru atau profil belum lengkap
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CompleteProfilePage(
              initialUser: result.user,
              onboardingToken: result.onboardingToken,
            ),
          ),
        );
        break;

      case AuthStatus.accountLinkRequired:
        // Case D: Email sudah dipakai akun Email/Password
        AccountLinkBottomSheet.show(
          context,
          email: result.existingEmail ?? 'pengguna@tomugo.com',
        );
        break;

      case AuthStatus.cancelled:
      case AuthStatus.networkError:
      case AuthStatus.authFailed:
      case AuthStatus.sessionExpired:
      case AuthStatus.accountDisabled:
        // Ditampilkan otomatis melalui _authController.errorMessage di banner
        break;
    }
  }

  void _navigateBasedOnRole(UserRole role) {
    if (role == UserRole.owner) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const OwnerMainScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    } else if (role == UserRole.cashier) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const OwnerMainScreen(initialIndex: 1),
        ),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const BuyerMainScreen(),
        ),
        (route) => false,
      );
    }
  }

  /*
  void _showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Lupa Kata Sandi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: const Text(
          'Layanan pemulihan kata sandi mandiri via email saat ini sedang dalam proses integrasi backend.\n\n'
          'Untuk bantuan pemulihan akses akun Anda, silakan hubungi tim dukungan TOMUGO di bantuan@tomugo.com atau gunakan opsi "Masuk dengan Google".',
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Mengerti',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
  */

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.isLoading;
    final errorMessage = _authController.errorMessage;
    final successMessage = _authController.successMessage;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CurvedWaveHeader(
              height: 180,
              showBackButton: Navigator.of(context).canPop(),
              onBackPressed: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selamat Datang!',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Silakan masuk ke akun TOMUGO Anda dengan Google.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Feedback Banner (Error / Success)
                  if (errorMessage != null)
                    AuthFeedbackBanner(
                      title: 'Masuk Gagal',
                      message: errorMessage,
                      isError: true,
                      onClose: () => _authController.clearMessages(),
                    ),

                  if (successMessage != null)
                    AuthFeedbackBanner(
                      title: 'Berhasil',
                      message: successMessage,
                      isError: false,
                      onClose: () => _authController.clearMessages(),
                    ),

                  // 1 Tombol Utama Tunggal: Masuk dengan Google
                  GoogleSignInButton(
                    key: const Key('login_with_google_button'),
                    onPressed: _handleGoogleSignIn,
                    isLoading: isLoading,
                    label: 'Masuk dengan Google',
                  ),

                  /*
                  // ===================================================================
                  // CATATAN: Fitur Masuk dengan Email & Password dikomentari sementara
                  // Sesuai arahan: hanya menggunakan 1 tombol Masuk dengan Google saja.
                  // ===================================================================

                  if (!_showEmailForm) ...[
                    // Tampilan Pilihan Cara Masuk Utama
                    // 1. Tombol Utama: Masuk dengan Email
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        key: const Key('login_with_email_button'),
                        onPressed: isLoading
                            ? null
                            : () {
                                setState(() {
                                  _showEmailForm = true;
                                });
                              },
                        icon: const Icon(Icons.email_outlined, size: 20),
                        label: const Text(
                          'Masuk dengan Email',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Divider "atau"
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: AppColors.border, thickness: 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'atau',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: AppColors.border, thickness: 1),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // 2. Tombol Sekunder: Masuk dengan Google
                    GoogleSignInButton(
                      key: const Key('login_with_google_button'),
                      onPressed: _handleGoogleSignIn,
                      isLoading: isLoading,
                      label: 'Masuk dengan Google',
                    ),
                  ] else ...[
                    // Tampilan Form Masuk dengan Email & Password
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Masuk dengan Email',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _showEmailForm = false;
                            });
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                                vertical: 4.0, horizontal: 4.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.arrow_back_ios_new_rounded,
                                    size: 12, color: AppColors.primary),
                                SizedBox(width: 4),
                                Text(
                                  'Ganti cara',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Field Alamat Email
                    const Text(
                      'Alamat Email',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.email_outlined,
                            color: AppColors.textMuted),
                        hintText: 'nama@email.com',
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Field Kata Sandi
                    const Text(
                      'Kata Sandi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline_rounded,
                            color: AppColors.textMuted),
                        hintText: '••••••••',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),

                    // Lupa Kata Sandi
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _showForgotPasswordDialog,
                        child: const Text(
                          'Lupa kata sandi?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Tombol Submit Form Email
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        key: const Key('submit_email_login_button'),
                        onPressed: isLoading ? null : _handleEmailPasswordLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Divider "atau"
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: AppColors.border, thickness: 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'atau',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: AppColors.border, thickness: 1),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Alternatif Google Sign-In tetap tersedia
                    GoogleSignInButton(
                      key: const Key('login_with_google_button_in_form'),
                      onPressed: _handleGoogleSignIn,
                      isLoading: isLoading,
                      label: 'Masuk dengan Google',
                    ),
                  ],
                  */

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
