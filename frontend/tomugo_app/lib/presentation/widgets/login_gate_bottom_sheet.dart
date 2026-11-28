// Bottom Sheet Login Gate Resmi TOMUGO saat Guest melakukan tindakan yang butuh autentikasi (TMG-18)
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_user_model.dart';
import '../controllers/auth_controller.dart';
import '../pages/auth/complete_profile_page.dart';
import '../pages/auth/widgets/account_link_bottom_sheet.dart';
import '../pages/auth/widgets/google_sign_in_button.dart';

/// Bottom sheet autentikasi Material 3 TOMUGO (#019FDE) untuk Guest yang
/// memilih Checkout, Pembayaran, atau tindakan terproteksi lainnya.
class LoginGateBottomSheet extends StatefulWidget {
  final GoogleMockCase? mockCase;

  const LoginGateBottomSheet({
    super.key,
    this.mockCase,
  });

  /// Memastikan pengguna sudah terautentikasi.
  /// - Jika sudah login, langsung mengembalikan `true` tanpa menampilkan Login Gate dua kali.
  /// - Jika Guest, menampilkan LoginGateBottomSheet dan mengembalikan `true` hanya bila login berhasil.
  static Future<bool> ensureAuthenticated(
    BuildContext context, {
    GoogleMockCase? mockCase,
  }) async {
    if (AuthController().isAuthenticated) {
      return true;
    }
    return show(context, mockCase: mockCase);
  }

  /// Menampilkan bottom sheet Login Gate dan mengembalikan `true` bila login berhasil.
  static Future<bool> show(
    BuildContext context, {
    GoogleMockCase? mockCase,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LoginGateBottomSheet(mockCase: mockCase),
    );
    return result == true;
  }

  @override
  State<LoginGateBottomSheet> createState() => _LoginGateBottomSheetState();
}

class _LoginGateBottomSheetState extends State<LoginGateBottomSheet> {
  final AuthController _authController = AuthController();
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _isCancelled = false;

  Future<void> _handleGoogleSignIn() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _isCancelled = false;
    });

    final result = await _authController.signInWithNativeGoogle(
      mockCase: widget.mockCase,
    );

    if (!mounted) return;

    switch (result.status) {
      case AuthStatus.authenticated:
        setState(() => _isSubmitting = false);
        Navigator.of(context).pop(true);
        return;

      case AuthStatus.profileIncomplete:
        setState(() => _isSubmitting = false);
        final completed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => CompleteProfilePage(
              initialUser: result.user,
              onboardingToken: result.onboardingToken,
              returnToCaller: true,
            ),
          ),
        );
        if (!mounted) return;
        if (completed == true && _authController.isAuthenticated) {
          Navigator.of(context).pop(true);
        }
        return;

      case AuthStatus.accountLinkRequired:
        setState(() => _isSubmitting = false);
        await AccountLinkBottomSheet.show(
          context,
          email: result.existingEmail ?? '',
        );
        if (!mounted) return;
        if (_authController.isAuthenticated) {
          Navigator.of(context).pop(true);
        }
        return;

      case AuthStatus.cancelled:
        setState(() {
          _isSubmitting = false;
          _isCancelled = true;
          _errorMessage =
              result.errorMessage ?? 'Proses masuk dengan Google dibatalkan.';
        });
        return;

      case AuthStatus.networkError:
      case AuthStatus.authFailed:
      case AuthStatus.sessionExpired:
      case AuthStatus.accountDisabled:
        setState(() {
          _isSubmitting = false;
          _isCancelled = false;
          _errorMessage = result.errorMessage ??
              'Gagal masuk dengan akun Google. Silakan coba lagi.';
        });
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          key: const ValueKey('login_gate_bottom_sheet'),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag Handle Pill
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Ikon Aksen TOMUGO
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_person_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Judul Resmi Login Gate
                const Text(
                  'Masuk untuk Melanjutkan',
                  key: ValueKey('login_gate_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Deskripsi Resmi Login Gate
                const Text(
                  'Masuk menggunakan akun Google agar pesanan dan informasi pengiriman dapat tersimpan dengan aman.',
                  key: ValueKey('login_gate_description'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),

                // Pesan Error / Pembatalan + Tombol Coba Lagi
                if (_errorMessage != null) ...[
                  Container(
                    key: const ValueKey('login_gate_error_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isCancelled
                          ? const Color(0xFFFFFBEB)
                          : AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isCancelled
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                            : AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _isCancelled
                                  ? Icons.info_outline_rounded
                                  : Icons.error_outline_rounded,
                              size: 18,
                              color: _isCancelled
                                  ? const Color(0xFFD97706)
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: _isCancelled
                                      ? const Color(0xFF92400E)
                                      : AppColors.danger,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!_isCancelled) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              key: const ValueKey('login_gate_retry_button'),
                              onPressed:
                                  _isSubmitting ? null : _handleGoogleSignIn,
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text(
                                'Coba Lagi',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Tombol Utama: Masuk dengan Google (Material 3 + #019FDE + Ikon Google Resmi)
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    key: const ValueKey('login_gate_google_button'),
                    onPressed: _isSubmitting ? null : _handleGoogleSignIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.primary.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const GoogleLogoIcon(size: 18),
                              ),
                              const SizedBox(width: 10),
                              const Flexible(
                                child: Text(
                                  'Masuk dengan Google',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 10),

                // Tombol Kedua: Kembali Belanja
                SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    key: const ValueKey('login_gate_back_button'),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Kembali Belanja',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
