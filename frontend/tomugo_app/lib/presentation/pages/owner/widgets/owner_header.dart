import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../controllers/auth_controller.dart';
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

  const OwnerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionButton,
    this.showBackButton = false,
    this.onBack,
    this.showSettingsButton = true,
    this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final roleLabel = authController.currentUser?.role.label ?? 'Pemilik';
    final isOwnerOrAdmin = authController.userRole == UserRole.owner ||
        authController.userRole == UserRole.admin;

    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20,
        right: 20,
        bottom: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top bar: Branding & Profile Role Menu
          Row(
            children: [
              if (showBackButton) ...[
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onBack ?? () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 12),
              ],
              // Logo Tomugo Resmi
              const TomugoLogo(
                height: 28,
                isWhite: true,
              ),
              const Spacer(),
              // Ikon Pengaturan di Kanan Atas Header (Phase 6 / Refinement V2)
              if (showSettingsButton &&
                  isOwnerOrAdmin &&
                  title != 'Pengaturan') ...[
                IconButton(
                  tooltip: 'Pengaturan',
                  icon: const Icon(Icons.settings_outlined,
                      color: Colors.white, size: 22),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onSettings ??
                      () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const OwnerCashierSettingsPage(
                              showBackButton: true,
                            ),
                          ),
                        );
                      },
                ),
                const SizedBox(width: 12),
              ],
              // Badge Peran dengan Menu Keluar
              PopupMenuButton<String>(
                onSelected: (val) async {
                  if (val == 'settings') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OwnerCashierSettingsPage(
                          showBackButton: true,
                        ),
                      ),
                    );
                  } else if (val == 'logout') {
                    await authController.logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'role',
                    enabled: false,
                    child: Text(
                      'Akun: ${authController.currentUser?.name ?? "Muttayah"}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isOwnerOrAdmin)
                    const PopupMenuItem(
                      value: 'settings',
                      child: Row(
                        children: [
                          Icon(Icons.settings_outlined,
                              size: 18, color: AppColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Pengaturan Kasir',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              )),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, size: 18, color: AppColors.danger),
                        SizedBox(width: 8),
                        Text('Keluar',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            )),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.ownerBadgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        roleLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down,
                          color: Colors.white, size: 16),
                    ],
                  ),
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
    );
  }
}
