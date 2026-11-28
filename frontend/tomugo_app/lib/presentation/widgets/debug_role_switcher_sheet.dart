import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../controllers/auth_controller.dart';
import '../controllers/guided_tour_controller.dart';
import '../pages/owner/owner_main_screen.dart';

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

class _DebugRoleSwitcherContent extends StatelessWidget {
  final BuildContext parentContext;
  final bool isSupported;
  final bool? overrideDebugMode;

  const _DebugRoleSwitcherContent({
    required this.parentContext,
    required this.isSupported,
    this.overrideDebugMode,
  });

  Future<void> _switchToRole(
    BuildContext sheetContext, {
    required UserRole targetRole,
    Widget Function()? destinationBuilder,
    String? useNamedRoute,
  }) async {
    if (!AppConfig.isRoleSwitcherAuthorized(
      overrideDebugMode: overrideDebugMode,
    )) {
      return;
    }

    final authController = AuthController();
    // Jangan izinkan perpindahan ke peran yang sudah aktif sebagai request baru
    if (authController.isAuthenticated &&
        authController.userRole == targetRole) {
      return;
    }

    // Tangkap Navigator & ScaffoldMessenger dari halaman induk SEBELUM sheet ditutup
    // agar navigasi tetap berjalan meski bottom sheet sudah unmount saat menunggu respon API.
    final navigator = Navigator.of(parentContext);
    final messenger = ScaffoldMessenger.maybeOf(parentContext);
    GuidedTourController().stopActiveSession();

    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }

    final result = await authController.debugSwitchToRole(
      targetRole,
      overrideDebugMode: overrideDebugMode,
    );

    if (!parentContext.mounted) return;

    if (result.status == AuthStatus.authenticated) {
      // Bersihkan seluruh navigation stack agar tidak ada halaman peran sebelumnya tertinggal
      if (useNamedRoute != null) {
        navigator.pushNamedAndRemoveUntil(
          useNamedRoute,
          (route) => false,
        );
      } else if (destinationBuilder != null) {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => destinationBuilder()),
          (route) => false,
        );
      }
    } else {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ?? 'Gagal berganti peran. Silakan coba lagi.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final currentRole = authController.userRole;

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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode Pengujian',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Simulasi peran mock untuk verifikasi UI/UX (Debug)',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

          if (!isSupported) ...[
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
                  Icon(Icons.warning_amber_rounded, color: AppColors.danger),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode mock tidak tersedia pada lingkungan ini. Sesi berjalan dengan repositori produksi. Untuk demo lokal terisolasi, jalankan dengan --dart-define=USE_ISOLATED_DEMO_AUTH=true atau staging non-produksi yang diotorisasi.',
                      style: TextStyle(fontSize: 12, color: AppColors.danger),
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
              onTap: currentRole == UserRole.buyer
                  ? null
                  : () {
                      _switchToRole(
                        context,
                        targetRole: UserRole.buyer,
                        useNamedRoute: AppRouter.buyerHome,
                      );
                    },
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
              onTap: currentRole == UserRole.cashier
                  ? null
                  : () {
                      _switchToRole(
                        context,
                        targetRole: UserRole.cashier,
                        destinationBuilder: () =>
                            const OwnerMainScreen(initialIndex: 1),
                      );
                    },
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
              onTap: (currentRole == UserRole.owner ||
                      currentRole == UserRole.admin)
                  ? null
                  : () {
                      _switchToRole(
                        context,
                        targetRole: UserRole.owner,
                        destinationBuilder: () =>
                            const OwnerMainScreen(initialIndex: 0),
                      );
                    },
            ),
          ],

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const ValueKey('debug_close_button'),
              onPressed: () => Navigator.of(context).pop(),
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
  }

  Widget _buildRoleTile({
    required BuildContext context,
    required Key key,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isActive,
    required VoidCallback? onTap,
  }) {
    return Material(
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
                  color:
                      isActive ? AppColors.primary : AppColors.backgroundLight,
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
    );
  }
}
