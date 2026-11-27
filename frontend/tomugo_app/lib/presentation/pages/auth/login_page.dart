// Halaman Masuk TOMUGO Revisi (Only Google Sign-In sesuai ADR-003 & TMG-18)
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
  final bool popOnSuccess;

  const LoginPage({
    super.key,
    this.initialShowEmailForm = false,
    this.initialMockCase,
    this.popOnSuccess = false,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthController _authController = AuthController();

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

  Future<void> _handleGoogleSignIn() async {
    final result = await _authController.signInWithNativeGoogle(
      mockCase: kReleaseMode ? null : widget.initialMockCase,
    );

    if (!mounted) return;

    switch (result.status) {
      case AuthStatus.authenticated:
        final authenticatedUser = result.user;
        if (authenticatedUser == null ||
            !authenticatedUser.isActive ||
            authenticatedUser.role == UserRole.unknown) {
          _authController.setErrorMessage(
            'Data peran akun tidak valid atau tidak aktif. Silakan coba lagi.',
          );
          return;
        }
        if (widget.popOnSuccess) {
          Navigator.of(context).pop(true);
          return;
        }
        // Navigasi murni berdasarkan peran (RBAC) yang dikonfirmasi oleh database backend
        _navigateBasedOnRole(authenticatedUser.role);
        break;

      case AuthStatus.profileIncomplete:
        // Case B & C: Akun Google baru atau profil belum lengkap
        final completed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => CompleteProfilePage(
              initialUser: result.user,
              onboardingToken: result.onboardingToken,
              returnToCaller: widget.popOnSuccess,
            ),
          ),
        );
        if (!mounted) return;
        if (widget.popOnSuccess &&
            completed == true &&
            _authController.isAuthenticated) {
          Navigator.of(context).pop(true);
        }
        break;

      case AuthStatus.accountLinkRequired:
        // Case D: Email sudah dipakai akun Email/Password
        AccountLinkBottomSheet.show(
          context,
          email: result.existingEmail ?? '',
        );
        break;

      case AuthStatus.cancelled:
      case AuthStatus.networkError:
      case AuthStatus.authFailed:
      case AuthStatus.sessionExpired:
      case AuthStatus.accountDisabled:
        // Ditampilkan otomatis melalui _authController.errorMessage di banner beserta tombol Coba Lagi.
        // Pengguna tetap dipertahankan sebagai Guest bila login gagal/dibatalkan.
        break;
    }
  }

  void _continueAsGuest() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const BuyerMainScreen(),
        ),
        (route) => false,
      );
    }
  }

  void _navigateBasedOnRole(UserRole role) {
    if (role == UserRole.owner || role == UserRole.admin) {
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
    } else if (role == UserRole.buyer) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const BuyerMainScreen(),
        ),
        (route) => false,
      );
    } else {
      _authController.setErrorMessage(
        'Peran pengguna tidak dikenali oleh sistem. Akses ditolak.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.isLoading;
    final errorMessage = _authController.errorMessage;
    final successMessage = _authController.successMessage;
    final lastStatus = _authController.lastResult?.status;
    final showRetry = errorMessage != null &&
        lastStatus != AuthStatus.cancelled &&
        !isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CurvedWaveHeader(
              height: 180,
              showBackButton: Navigator.of(context).canPop(),
              onBackPressed: () => Navigator.of(context).pop(false),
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
                  if (errorMessage != null) ...[
                    AuthFeedbackBanner(
                      title: lastStatus == AuthStatus.cancelled
                          ? 'Masuk Dibatalkan'
                          : 'Masuk Gagal',
                      message: errorMessage,
                      isError: true,
                      onClose: () => _authController.clearMessages(),
                    ),
                    if (showRetry) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('login_retry_button'),
                          onPressed: _handleGoogleSignIn,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text(
                            'Coba Lagi',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],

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
                  const SizedBox(height: 14),

                  // Akses Katalog Tanpa Login (Mode Tamu)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      key: const Key('login_continue_as_guest_button'),
                      onPressed: isLoading ? null : _continueAsGuest,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Lihat Katalog Tanpa Login',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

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
