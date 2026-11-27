import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../widgets/guided_tour_scope.dart';
import 'widgets/owner_header.dart';

class OwnerReportPage extends StatelessWidget {
  const OwnerReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          // Header Laporan
          const OwnerHeader(
            title: 'Laporan penjualan',
            subtitle:
                'Pendapatan dan laba untuk pemilik · Semua angka adalah data contoh',
          ),

          // Konten Laporan
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Dropdown Periode
                  const Text(
                    'Periode laporan',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text('1 Juni 2026 – 1 Juni 2026',
                              style: TextStyle(fontSize: 14)),
                        ),
                        Icon(Icons.arrow_drop_down,
                            color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tombol Tampilkan Laporan
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Tampilkan laporan'),
                  ),
                  const SizedBox(height: 20),

                  // Card 1: Pendapatan Penjualan
                  KeyedSubtree(
                    key: GuidedTourScope.keyOf(
                      context,
                      TourTargetId.ownerReportSection,
                    ),
                    child: _buildStatCard(
                      title: 'Pendapatan penjualan',
                      amount: 'Rp530.000',
                      subtitle: '10 transaksi selesai',
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Card 2: Modal Barang Terjual
                  _buildStatCard(
                    title: 'Modal barang terjual',
                    amount: 'Rp440.000',
                    subtitle: 'Dari harga beli saat transaksi',
                  ),
                  const SizedBox(height: 14),

                  // Card 3: Laba Kotor (Highlight Hijau Lembut)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Laba kotor',
                          style: TextStyle(
                              color: AppColors.successText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Rp90.000',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.successText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Belum termasuk biaya operasional',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Card 4: Barang Terlaris
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Barang terlaris',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 12),
                        Text(
                          '1. Minyak Goreng 1 liter (6 terjual)\n2. Gula Pasir 1 kg (4 terjual)',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                              height: 1.6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String amount,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            amount,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(subtitle,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}
