import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Lembar Detail Barang Khusus Pemilik Toko (TMG-23).
/// Menggunakan referensi foto produk yang sama persis dengan Katalog Pembeli,
/// ditambah rincian harga beli (HPP), laba kotor per satuan, dan aksi kelola barang.
class OwnerProductDetailSheet extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onEdit;

  const OwnerProductDetailSheet({
    super.key,
    required this.product,
    required this.onEdit,
  });

  static Future<void> show(
    BuildContext context, {
    required ProductModel product,
    required VoidCallback onEdit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OwnerProductDetailSheet(
        product: product,
        onEdit: onEdit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color statusBg;
    final Color statusTextColor;
    final String statusTitle;
    final IconData statusIcon;

    if (product.isOutOfStock) {
      statusBg = const Color(0xFFFFEBEE);
      statusTextColor = const Color(0xFFC62828);
      statusTitle = 'Stok Habis (0 ${product.unit})';
      statusIcon = Icons.cancel_rounded;
    } else if (product.isLowStock) {
      statusBg = const Color(0xFFFFF8E1);
      statusTextColor = const Color(0xFFE65100);
      statusTitle = 'Stok Menipis (Sisa ${product.stock} ${product.unit})';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusBg = const Color(0xFFE8F5E9);
      statusTextColor = const Color(0xFF2E7D32);
      statusTitle = 'Stok Tersedia (${product.stock} ${product.unit})';
      statusIcon = Icons.check_circle_rounded;
    }

    final role = AuthController().userRole;
    final canViewBuyPrice = role == null || RouteGuard.canViewBuyPrice(role);
    final canManage = role == null || RouteGuard.canManageCashiers(role);

    return Container(
      key: ValueKey('owner_product_detail_sheet_${product.id}'),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Baris Kategori, Kode Produk, & Tombol Tutup
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.category,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.id,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Tutup',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Foto Produk Utama (Identik dengan Katalog Pembeli)
            Center(
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: product.hasImage
                      ? Colors.white
                      : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: ProductThumbnail(
                  product: product,
                  width: 128,
                  height: 128,
                  fallbackIconSize: 54,
                  imagePadding: const EdgeInsets.all(10),
                  fit: BoxFit.contain,
                  cacheWidth: 400,
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nama & Satuan Barang
            Center(
              child: Text(
                product.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (product.unit.isNotEmpty) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Satuan: ${product.unit}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Rincian Harga Jual, Harga Beli (Khusus Pemilik), & Laba Kotor
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildMetricRow(
                    label: 'Harga jual pembeli',
                    value: product.formattedSellingPrice,
                    valueColor: AppColors.primary,
                  ),
                  if (canViewBuyPrice) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    _buildMetricRow(
                      label: 'Harga beli (khusus pemilik)',
                      value: product.formattedCostPrice,
                      valueColor: AppColors.textPrimary,
                      badge: 'Hanya pemilik',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    _buildMetricRow(
                      label: 'Estimasi laba per satuan',
                      value: product.formattedGrossProfit,
                      valueColor: AppColors.successText,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Status Ketersediaan Stok
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: statusTextColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(statusIcon, color: statusTextColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      statusTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: statusTextColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tombol Aksi: Tutup & Ubah Barang
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
                if (canManage) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onEdit();
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text(
                        'Ubah barang',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow({
    required String label,
    required String value,
    required Color valueColor,
    String? badge,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.onlyOwnerBadgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onlyOwnerBadgeText,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
