import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../controllers/auth_controller.dart';
import '../../../widgets/tomugo_logo.dart';
import '../../auth/login_page.dart';

class OwnerHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? actionButton;
  final bool showBackButton;
  final VoidCallback? onBack;

  const OwnerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionButton,
    this.showBackButton = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final roleLabel = authController.currentUser?.role.label ?? 'Pemilik';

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
              // Badge Peran dengan Menu Keluar
              PopupMenuButton<String>(
                onSelected: (val) async {
                  if (val == 'logout') {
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
