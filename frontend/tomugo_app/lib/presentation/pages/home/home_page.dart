import 'package:flutter/material.dart';
import '../../../core/router/route_guard.dart';
import '../../../core/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/tomugo_logo.dart';
import '../auth/login_page.dart';
import '../owner/owner_main_screen.dart';

/// Halaman Beranda TOMUGO untuk Pembeli setelah login (PPL-03)
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final currentUser = authController.currentUser;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const TomugoLogo(height: 32),
        actions: [
          IconButton(
            icon:
                const Icon(Icons.storefront_rounded, color: AppColors.primary),
            tooltip: 'Mode Pemilik (PPL-05)',
            onPressed: () {
              // Validasi izin akses RBAC (PPL-02/PPL-03 / Scenario 12)
              RouteGuard.checkAccessOrDeny(
                context,
                routeKey: '/owner/dashboard',
                destination: const OwnerMainScreen(initialIndex: 2),
                featureName: 'Dashboard Pemilik Toko',
                requiredRoleName: 'Pemilik Toko',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded,
                color: AppColors.textSecondary),
            tooltip: 'Keluar',
            onPressed: () async {
              await authController.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Selamat Datang
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF0077A8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${currentUser?.name ?? "Pelanggan"}!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Belanja kebutuhan harian praktis dari toko kelontong sekitar.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.shopping_basket_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Ringkasan Profil Pengguna (Scenario 15: Isolasi Data Pribadi)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Data Akun Pribadi (PPL-03)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.account_circle_outlined,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        currentUser?.email ?? 'buyer@tomugo.com',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        currentUser?.phoneNumber ?? '0812-xxxx-xxxx',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Riwayat belanja dan pesanan Anda terisolasi aman dan tidak dapat diakses pembeli lain.',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Akses Cepat Pengujian (PPL-05)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.inventory_2_rounded,
                      color: AppColors.primaryDark),
                ),
                title: const Text(
                  'Modul Pemilik (Owner)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                    'Kelola Barang, Stok, Harga Beli & Jual (PPL-05)'),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted),
                onTap: () {
                  // Validasi izin akses RBAC (PPL-02/PPL-03 / Scenario 12)
                  RouteGuard.checkAccessOrDeny(
                    context,
                    routeKey: '/owner/dashboard',
                    destination: const OwnerMainScreen(initialIndex: 2),
                    featureName: 'Dashboard Pemilik Toko',
                    requiredRoleName: 'Pemilik Toko',
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
