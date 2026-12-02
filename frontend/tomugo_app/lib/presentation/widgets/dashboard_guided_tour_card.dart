import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/guided_tour_model.dart';

/// Kartu akses cepat kompak untuk Panduan Penggunaan di bagian atas dashboard
/// masing-masing peran (Guest, Pembeli, Kasir, Pemilik Toko) — TMG-88.
///
/// Menggunakan state tunggal [GuidedTourController] yang sama dengan akses ulang di Profil
/// sehingga tidak ada duplikasi state panduan.
class DashboardGuidedTourCard extends StatelessWidget {
  final TourRole role;
  final VoidCallback onTap;
  final EdgeInsetsGeometry margin;

  const DashboardGuidedTourCard({
    super.key = const ValueKey('dashboard_guided_tour_card'),
    required this.role,
    required this.onTap,
    this.margin = EdgeInsets.zero,
  });

  /// Deskripsi ringkas sesuai fitur nyata & izin peran pengguna.
  static String descriptionForRole(TourRole role) {
    switch (role) {
      case TourRole.guest:
        return 'Katalog, pencarian, dan kategori produk.';
      case TourRole.buyer:
        return 'Katalog, keranjang, checkout, pesanan, dan profil.';
      case TourRole.cashier:
        return 'POS, transaksi, pembayaran, kembalian, dan pesanan.';
      case TourRole.owner:
        return 'Dashboard, produk, stok, laporan, dan akun kasir.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final description = descriptionForRole(role);
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    return Padding(
      padding: margin,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showTextAction =
              constraints.maxWidth >= 300 && textScale < 1.25;

          return Semantics(
            button: true,
            label:
                'Panduan Penggunaan ${role.label}. $description Lihat Panduan.',
            child: Material(
              color: const Color(0xFFF0F9FD),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: const ValueKey('dashboard_guided_tour_action'),
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.explore_outlined,
                          color: AppColors.primary,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Panduan Penggunaan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (showTextAction)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lihat Panduan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
