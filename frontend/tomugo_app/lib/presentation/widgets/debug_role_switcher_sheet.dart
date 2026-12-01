import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/guided_tour_controller.dart';
import '../controllers/payment_controller.dart';
import '../controllers/pos_controller.dart';
import '../controllers/product_controller.dart';
import '../pages/auth/login_page.dart';
import '../pages/owner/owner_main_screen.dart';
import 'tomugo_logo.dart';

/// Subjudul dinamis overlay loading sesuai peran tujuan pergantian sesi.
String roleSwitchingSubtitleFor(UserRole targetRole) {
  switch (targetRole) {
    case UserRole.cashier:
      return 'Mempersiapkan halaman Kasir...';
    case UserRole.buyer:
      return 'Mempersiapkan katalog Pembeli...';
    case UserRole.owner:
    case UserRole.admin:
      return 'Mempersiapkan dashboard Pemilik Toko...';
    case UserRole.unknown:
      return 'Mempersiapkan sesi pengguna...';
  }
}

/// Overlay loading beridentitas TOMUGO saat sesi pergantian peran berlangsung.
/// Diblokir dari tombol kembali/tap luar agar siklus navigasi tidak rusak.
class RoleSwitchingLoadingDialog extends StatelessWidget {
  final UserRole targetRole;

  const RoleSwitchingLoadingDialog({
    super.key,
    required this.targetRole,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        key: const ValueKey('role_switching_loading_dialog'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TomugoLogo(height: 36),
              const SizedBox(height: 20),
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Mengganti peran',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                roleSwitchingSubtitleFor(targetRole),
                key: const ValueKey('role_switching_loading_subtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Membersihkan cache sementara dan state lintas-peran agar data privat peran lama
/// tidak bocor atau tertinggal saat beralih ke peran baru.
void _clearRoleScopedTransientState() {
  GuidedTourController().stopActiveSession();
  PosController().clearCart();
  PaymentController().reset();
  ProductController().resetFilters();
  CartController().clearTransientState();
}

/// Menjalankan siklus penuh transisi peran (loading overlay -> persiapan sesi ->
/// isolasi cache -> pembersihan stack rute -> penanganan error/retry aman).
/// Menggunakan [parentContext] yang tetap terpasang, tidak pernah memakai context bottom sheet.
Future<AuthResult?> performRoleSwitchTransition({
  required BuildContext parentContext,
  required UserRole targetRole,
  bool? overrideDebugMode,
}) async {
  if (!AppConfig.isRoleSwitcherAuthorized(
    overrideDebugMode: overrideDebugMode,
  )) {
    return null;
  }

  final authController = AuthController();
  if (authController.isSwitchingRole) {
    return null;
  }

  final isSameRole = authController.isAuthenticated &&
      (authController.userRole == targetRole ||
          (targetRole == UserRole.owner &&
              authController.userRole == UserRole.admin));
  if (isSameRole) {
    return null;
  }

  if (!parentContext.mounted) return null;

  final hadAuthenticatedSession = authController.isAuthenticated;
  final parentNavigator = Navigator.of(parentContext);
  final rootNavigator = Navigator.of(parentContext, rootNavigator: true);
  final messenger = ScaffoldMessenger.maybeOf(parentContext);

  final loadingRoute = DialogRoute<void>(
    context: parentContext,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    settings: const RouteSettings(name: '/role-switching-loading'),
    builder: (_) => RoleSwitchingLoadingDialog(targetRole: targetRole),
  );

  var loadingActive = true;
  rootNavigator.push(loadingRoute);

  void closeLoadingOverlay() {
    if (!loadingActive) return;
    loadingActive = false;
    if (loadingRoute.isActive && rootNavigator.mounted) {
      rootNavigator.removeRoute(loadingRoute);
    }
  }

  late final AuthResult result;
  try {
    result = await authController.debugSwitchToRole(
      targetRole,
      overrideDebugMode: overrideDebugMode,
    );
  } finally {
    closeLoadingOverlay();
  }

  if (result.status == AuthStatus.authenticated &&
      authController.isAuthenticated) {
    _clearRoleScopedTransientState();

    if (!parentNavigator.mounted) return result;

    switch (targetRole) {
      case UserRole.buyer:
        parentNavigator.pushNamedAndRemoveUntil(
          AppRouter.buyerHome,
          (route) => false,
        );
        break;
      case UserRole.cashier:
        parentNavigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const OwnerMainScreen(initialIndex: 1),
          ),
          (route) => false,
        );
        break;
      case UserRole.owner:
      case UserRole.admin:
        parentNavigator.pushNamedAndRemoveUntil(
          AppRouter.ownerDashboard,
          (route) => false,
        );
        break;
      case UserRole.unknown:
        break;
    }
    return result;
  }

  final sessionInvalidated = result.status == AuthStatus.sessionExpired ||
      result.status == AuthStatus.accountDisabled ||
      (hadAuthenticatedSession && !authController.isAuthenticated);

  if (sessionInvalidated) {
    _clearRoleScopedTransientState();
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          result.errorMessage ??
              'Sesi Anda telah berakhir. Silakan masuk kembali.',
        ),
        backgroundColor: AppColors.danger,
      ),
    );
    if (parentNavigator.mounted) {
      parentNavigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
    return result;
  }

  // Gagal sementara sementara sesi sebelumnya masih valid: pertahankan sesi & tawarkan Coba Lagi
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        result.errorMessage ?? 'Gagal mengganti peran. Silakan coba lagi.',
      ),
      backgroundColor: AppColors.danger,
      action: parentContext.mounted
          ? SnackBarAction(
              label: 'Coba Lagi',
              textColor: Colors.white,
              onPressed: () {
                if (!parentContext.mounted) return;
                performRoleSwitchTransition(
                  parentContext: parentContext,
                  targetRole: targetRole,
                  overrideDebugMode: overrideDebugMode,
                );
              },
            )
          : null,
    ),
  );
  return result;
}

/// Tombol pintasan Mode Uji di pojok kanan atas header.
/// HANYA aktif dan di-render pada lingkungan pengujian yang diotorisasi.
/// Dilarang keras tampil atau dapat dipanggil pada release build produksi.
class DebugTestModeButton extends StatelessWidget {
  final Color iconColor;
  final bool isWhite;
  final bool? overrideDebugMode;

  const DebugTestModeButton({
    super.key,
    this.iconColor = AppColors.primary,
    this.isWhite = false,
    this.overrideDebugMode,
  });

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.isRoleSwitcherAuthorized(
      overrideDebugMode: overrideDebugMode,
    )) {
      return const SizedBox.shrink();
    }

    return IconButton(
      key: const ValueKey('debug_mode_test_button'),
      tooltip: 'Mode Uji',
      icon: Icon(
        Icons.science_outlined,
        color: isWhite ? Colors.white : iconColor,
        size: 22,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: () => showDebugRoleSwitcherSheet(
        context,
        overrideDebugMode: overrideDebugMode,
      ),
    );
  }
}

/// Menampilkan modal bottom sheet pergantian role untuk keperluan pengujian/demo.
/// Beroperasi HANYA pada lingkungan pengujian terotorisasi (non-produksi).
void showDebugRoleSwitcherSheet(
  BuildContext context, {
  bool? overrideDebugMode,
}) {
  if (!AppConfig.isRoleSwitcherAuthorized(
    overrideDebugMode: overrideDebugMode,
  )) {
    return;
  }

  final authController = AuthController();
  if (authController.isSwitchingRole) {
    return;
  }

  final repo = authController.repository;
  final isSupported = repo is MockAuthRepository ||
      (repo is AuthRepositoryImpl && repo.canDebugRoleSwitch);

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _DebugRoleSwitcherContent(
      parentContext: context,
      isSupported: isSupported,
      overrideDebugMode: overrideDebugMode,
    ),
  );
}

class _DebugRoleSwitcherContent extends StatefulWidget {
  final BuildContext parentContext;
  final bool isSupported;
  final bool? overrideDebugMode;

  const _DebugRoleSwitcherContent({
    required this.parentContext,
    required this.isSupported,
    this.overrideDebugMode,
  });

  @override
  State<_DebugRoleSwitcherContent> createState() =>
      _DebugRoleSwitcherContentState();
}

class _DebugRoleSwitcherContentState extends State<_DebugRoleSwitcherContent> {
  bool _isSubmitting = false;

  Future<void> _switchToRole(
    BuildContext sheetContext, {
    required UserRole targetRole,
  }) async {
    if (_isSubmitting) return;
    if (!AppConfig.isRoleSwitcherAuthorized(
      overrideDebugMode: widget.overrideDebugMode,
    )) {
      return;
    }

    final authController = AuthController();
    if (authController.isSwitchingRole) return;

    // Jangan izinkan perpindahan ke peran yang sudah aktif sebagai request baru
    final isSameRole = authController.isAuthenticated &&
        (authController.userRole == targetRole ||
            (targetRole == UserRole.owner &&
                authController.userRole == UserRole.admin));
    if (isSameRole) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final parentCtx = widget.parentContext;

    // Tutup bottom sheet memakai sheetContext, lalu jalankan transisi memakai parentContext
    if (sheetContext.mounted && Navigator.of(sheetContext).canPop()) {
      Navigator.of(sheetContext).pop();
    }

    await performRoleSwitchTransition(
      parentContext: parentCtx,
      targetRole: targetRole,
      overrideDebugMode: widget.overrideDebugMode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();

    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        final currentRole = authController.userRole;
        final isBusy = _isSubmitting || authController.isSwitchingRole;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header & Badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.science_outlined,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mode Pengujian',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          authController.isDemoAuthMode
                              ? 'Mode Demo Lokal Terisolasi — tidak mengirim token ke produksi'
                              : 'Lingkungan Pengujian Terotorisasi (Non-Produksi)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Text(
                      'DEBUG ONLY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              if (!widget.isSupported) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: AppColors.danger),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Mode mock tidak tersedia pada lingkungan ini. Sesi berjalan dengan repositori produksi. Untuk demo lokal terisolasi, jalankan dengan --dart-define=USE_ISOLATED_DEMO_AUTH=true atau staging non-produksi yang diotorisasi.',
                          style:
                              TextStyle(fontSize: 12, color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                // Pilihan 1: Pembeli
                _buildRoleTile(
                  context: context,
                  key: const ValueKey('debug_switch_to_buyer'),
                  title: 'Uji sebagai Pembeli',
                  subtitle: 'Katalog produk belanja dari rumah',
                  icon: Icons.shopping_bag_outlined,
                  isActive: currentRole == UserRole.buyer,
                  isDisabled: isBusy,
                  onTap: (currentRole == UserRole.buyer || isBusy)
                      ? null
                      : () => _switchToRole(
                            context,
                            targetRole: UserRole.buyer,
                          ),
                ),
                const SizedBox(height: 8),

                // Pilihan 2: Kasir
                _buildRoleTile(
                  context: context,
                  key: const ValueKey('debug_switch_to_cashier'),
                  title: 'Uji sebagai Kasir',
                  subtitle: 'Transaksi POS, tanpa akses laporan & harga beli',
                  icon: Icons.point_of_sale_rounded,
                  isActive: currentRole == UserRole.cashier,
                  isDisabled: isBusy,
                  onTap: (currentRole == UserRole.cashier || isBusy)
                      ? null
                      : () => _switchToRole(
                            context,
                            targetRole: UserRole.cashier,
                          ),
                ),
                const SizedBox(height: 8),

                // Pilihan 3: Pemilik Toko
                _buildRoleTile(
                  context: context,
                  key: const ValueKey('debug_switch_to_owner'),
                  title: 'Uji sebagai Pemilik Toko',
                  subtitle: 'Akses penuh toko, inventaris, dan laporan',
                  icon: Icons.store_rounded,
                  isActive: currentRole == UserRole.owner ||
                      currentRole == UserRole.admin,
                  isDisabled: isBusy,
                  onTap: (currentRole == UserRole.owner ||
                          currentRole == UserRole.admin ||
                          isBusy)
                      ? null
                      : () => _switchToRole(
                            context,
                            targetRole: UserRole.owner,
                          ),
                ),
              ],

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const ValueKey('debug_close_button'),
                  onPressed: isBusy ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoleTile({
    required BuildContext context,
    required Key key,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isActive,
    required bool isDisabled,
    required VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: (!isActive && isDisabled) ? 0.55 : 1.0,
      child: Material(
        color: isActive ? AppColors.primaryLight : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isActive ? AppColors.primary : AppColors.border,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primary
                        : AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: isActive ? Colors.white : AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? AppColors.primaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Sedang Aktif',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: AppColors.primary,
                  )
                else
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
