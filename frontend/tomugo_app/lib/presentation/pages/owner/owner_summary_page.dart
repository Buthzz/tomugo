import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../../widgets/dashboard_guided_tour_card.dart';
import '../../widgets/guided_tour_scope.dart';
import '../auth/access_denied_page.dart';
import 'pos_cashier_page.dart';
import 'widgets/owner_header.dart';

class OwnerSummaryPage extends StatelessWidget {
  final Function(int) onNavigateToTab;
  final VoidCallback? onOpenGuidedTour;

  const OwnerSummaryPage({
    super.key,
    required this.onNavigateToTab,
    this.onOpenGuidedTour,
  });

  static String _greetingPrefix(DateTime now) {
    final hour = now.hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/owner/dashboard')) {
      return const AccessDeniedPage(
        featureName: 'Ringkasan Omzet Toko',
        requiredRole: 'Pemilik Toko',
      );
    }

    final productController = ProductController();
    final posController = PosController();
    final rawName = auth.currentUser?.name.trim() ?? '';
    final ownerName = rawName.isNotEmpty ? rawName : 'Pemilik Toko';
    final greetingTitle = '${_greetingPrefix(DateTime.now())}, $ownerName';

    return ListenableBuilder(
      listenable: Listenable.merge([auth, productController, posController]),
      builder: (context, _) {
        final lowStock = productController.lowStockCount;
        final outOfStock = productController.outOfStockCount;
        final totalWarning = lowStock + outOfStock;

        // Ambil daftar barang yang menipis atau habis secara dinamis
        final warningProducts = productController.allProducts
            .where((p) => p.isLowStock || p.isOutOfStock)
            .toList();

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: SingleChildScrollView(
            child: Column(
              children: [
                // Header Ringkasan
                OwnerHeader(
                  title: greetingTitle,
                  subtitle: 'Ringkasan toko hari ini',
                  settingsButtonKey: GuidedTourScope.keyOf(
                    context,
                    TourTargetId.ownerSettingsButton,
                  ),
                ),

                // Konten Ringkasan
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tombol Buka Kasir (Navigasi Mandiri dengan Tombol Kembali / Phase 4)
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PosCashierPage(
                                showBackButton: true,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.point_of_sale_rounded, size: 20),
                        label: const Text(
                          'Buka Kasir',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Kartu Penjualan Hari Ini (Dinamis dari PosController)
                      Container(
                        key: GuidedTourScope.keyOf(
                          context,
                          TourTargetId.ownerSummarySalesCard,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Penjualan hari ini',
                              style: TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              posController.formattedTodayTotalSales,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${posController.todayTransactionCount} transaksi selesai',
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Kartu Kompak Panduan Penggunaan Pemilik Toko (Tepat setelah ringkasan utama, tidak menutupi Buka Kasir — TMG-88)
                      DashboardGuidedTourCard(
                        role: TourRole.owner,
                        onTap: () {
                          if (onOpenGuidedTour != null) {
                            onOpenGuidedTour!();
                          } else {
                            GuidedTourController().startManualReplay(
                              allowedShellRoles: const {TourRole.owner},
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Dua Kolom: Stok Diperiksa & Pesanan
                      Row(
                        children: [
                          // Stok Perlu Diperiksa (Dinamis dari ProductController)
                          Expanded(
                            child: InkWell(
                              onTap: () => onNavigateToTab(1), // Tab 1: Barang
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Stok perlu diperiksa',
                                      style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$totalWarning barang',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$lowStock menipis · $outOfStock habis',
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Pesanan Belum Diproses
                          Expanded(
                            child: InkWell(
                              onTap: () => onNavigateToTab(2), // Tab 2: Pesanan
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Pesanan belum diproses',
                                      style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      '1 pesanan',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Sudah diverifikasi',
                                      style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Kartu Periksa Persediaan (Daftar Produk Menipis / Habis)
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Periksa persediaan',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),

                            if (warningProducts.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Semua stok barang dalam kondisi aman (tersedia).',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            else
                              ...warningProducts.take(4).map((product) {
                                final isOut = product.isOutOfStock;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${product.name} · ${product.unit}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: isOut
                                              ? AppColors.dangerLight
                                              : AppColors.warningLight,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          isOut
                                              ? 'Habis'
                                              : '${product.stock} tersisa',
                                          style: TextStyle(
                                            color: isOut
                                                ? AppColors.dangerText
                                                : AppColors.warningText,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),

                            const SizedBox(height: 6),

                            // Tombol Buka Barang & Stok
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () =>
                                    onNavigateToTab(1), // Tab 1: Barang
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                      color: AppColors.primary),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: const Text('Buka Barang & Stok'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Kartu Pesanan Masuk
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Pesanan perlu ditangani',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'TG-260601-001 · Siti Aminah',
                              style: TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
