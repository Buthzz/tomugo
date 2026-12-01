import 'package:flutter/material.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../../widgets/debug_role_switcher_sheet.dart';
import '../../../widgets/tomugo_logo.dart';
import '../../auth/login_page.dart';
import '../owner_cashier_settings_page.dart';

class OwnerHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? actionButton;
  final bool showBackButton;
  final VoidCallback? onBack;
  final bool showSettingsButton;
  final VoidCallback? onSettings;
  final Key? settingsButtonKey;
  final bool? debugModeOverride;

  const OwnerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionButton,
    this.showBackButton = false,
    this.onBack,
    this.showSettingsButton = true,
    this.onSettings,
    this.settingsButtonKey,
    this.debugModeOverride,
  });

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) => _buildHeader(context, authController),
    );
  }

  Widget _buildHeader(BuildContext context, AuthController authController) {
    final user = authController.currentUser;
    final isAuthenticated = authController.isAuthenticated && user != null;
    final roleLabel = isAuthenticated ? user.role.label : 'Tamu';
    final isOwnerOrAdmin = isAuthenticated &&
        (authController.userRole == UserRole.owner ||
            authController.userRole == UserRole.admin);
    final canShowRoleSwitcher = AppConfig.isRoleSwitcherAuthorized(
      overrideDebugMode: debugModeOverride,
    );

    return Container(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: Branding kiri, aksi & dropdown peran rata pojok kanan
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (showBackButton) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onBack ?? () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                  ],
                  // Logo Tomugo Resmi
                  const TomugoLogo(
                    height: 24,
                    isWhite: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Kontrol Mode Uji Debug (TMG-18)
                        if (canShowRoleSwitcher) ...[
                          DebugTestModeButton(
                            isWhite: true,
                            overrideDebugMode: debugModeOverride,
                          ),
                          const SizedBox(width: 6),
                        ],
                        // Ikon Pengaturan di sebelah dropdown peran (Owner/Admin)
                        if (showSettingsButton &&
                            isOwnerOrAdmin &&
                            title != 'Pengaturan') ...[
                          IconButton(
                            key: settingsButtonKey,
                            tooltip: 'Pengaturan',
                            icon: const Icon(
                              Icons.settings_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: onSettings ??
                                () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const OwnerCashierSettingsPage(
                                        showBackButton: true,
                                      ),
                                    ),
                                  );
                                },
                          ),
                          const SizedBox(width: 8),
                        ],
                        // Badge Peran dengan Menu Keluar (atau badge Tamu saat Guest)
                        if (!isAuthenticated)
                          Container(
                            key: const ValueKey('owner_header_guest_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ownerBadgeBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Tamu',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          Flexible(
                            child: PopupMenuButton<String>(
                              key: const ValueKey('owner_header_role_dropdown'),
                              padding: EdgeInsets.zero,
                              onSelected: (val) async {
                                if (val == 'switch_role') {
                                  showDebugRoleSwitcherSheet(
                                    context,
                                    overrideDebugMode: debugModeOverride,
                                  );
                                } else if (val == 'settings') {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const OwnerCashierSettingsPage(
                                        showBackButton: true,
                                      ),
                                    ),
                                  );
                                } else if (val == 'logout') {
                                  await authController.logout();
                                  if (!context.mounted) return;
                                  Navigator.of(context).pushAndRemoveUntil(
                                    MaterialPageRoute(
                                      builder: (_) => const LoginPage(),
                                    ),
                                    (route) => false,
                                  );
                                }
                              },
                              itemBuilder: (ctx) => [
                                PopupMenuItem(
                                  value: 'role',
                                  enabled: false,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Akun: ${user.name.isNotEmpty ? user.name : user.email}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Peran aktif: $roleLabel',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (canShowRoleSwitcher)
                                  const PopupMenuItem(
                                    key: ValueKey('header_menu_switch_role'),
                                    value: 'switch_role',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.swap_horiz_rounded,
                                          size: 18,
                                          color: AppColors.primary,
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Ganti Peran (Mode Uji)',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (isOwnerOrAdmin)
                                  const PopupMenuItem(
                                    value: 'settings',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.settings_outlined,
                                          size: 18,
                                          color: AppColors.textPrimary,
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Pengaturan Kasir',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const PopupMenuItem(
                                  value: 'logout',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.logout,
                                        size: 18,
                                        color: AppColors.danger,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Keluar',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppColors.danger,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              child: Container(
                                key: const ValueKey('owner_header_role_badge'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.ownerBadgeBg,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        roleLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Judul Halaman & Action Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actionButton != null) ...[
                    const SizedBox(width: 12),
                    actionButton!,
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
