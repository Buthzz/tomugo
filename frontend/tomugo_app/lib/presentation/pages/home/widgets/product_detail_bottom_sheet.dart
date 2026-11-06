import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';

/// Lembar Detail Informasi Barang untuk Pembeli (PPL-12 / TMG-44)
/// Memberikan kepastian harga jual resmi dan ketersediaan stok dari rumah.
/// Menjaga privasi bisnis: Tidak menampilkan harga beli (HPP) maupun margin toko.
class ProductDetailBottomSheet extends StatelessWidget {
  final ProductModel product;

  const ProductDetailBottomSheet({
    super.key,
    required this.product,
  });

  static Future<void> show(BuildContext context, ProductModel product) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ProductDetailBottomSheet(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color statusBg;
    final Color statusTextColor;
    final String statusTitle;
    final String statusDescription;
    final IconData statusIcon;

    if (product.isOutOfStock) {
      statusBg = const Color(0xFFFFEBEE);
      statusTextColor = const Color(0xFFC62828);
      statusTitle = 'Stok Sedang Habis';
      statusDescription =
          'Barang ini saat ini tidak tersedia di rak toko. Harap cek kembali nanti.';
      statusIcon = Icons.cancel_rounded;
    } else if (product.isLowStock) {
      statusBg = const Color(0xFFFFF8E1);
      statusTextColor = const Color(0xFFE65100);
      statusTitle = 'Stok Menipis (Sisa ${product.stock} ${product.unit})';
      statusDescription =
          'Ketersediaan sangat terbatas. Disarankan segera ke toko untuk membeli.';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusBg = const Color(0xFFE8F5E9);
      statusTextColor = const Color(0xFF2E7D32);
      statusTitle = 'Stok Tersedia (${product.stock} ${product.unit})';
      statusDescription = 'Barang siap dibeli langsung di Toko Muttoyah.';
      statusIcon = Icons.check_circle_rounded;
    }

    return Container(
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
            // Handle Bar Drag Pill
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

            // Header Lembar Detail & Tombol Tutup
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Tutup',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Foto / Ikon Produk Utama
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Center(
                  child: Icon(
                    _getProductIcon(product.name),
                    size: 52,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nama & Satuan Produk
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

            // Kartu Harga Jual Resmi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Harga Resmi Toko',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.formattedSellingPrice,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Kartu Status Ketersediaan Stok (PPL-12 Core Requirement)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: statusTextColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(statusIcon, color: statusTextColor, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTitle,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: statusTextColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          statusDescription,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: statusTextColor.withValues(alpha: 0.9),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Informasi Lokasi & Jaminan Keaslian Toko
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: const [
                  Icon(Icons.storefront_rounded,
                      color: AppColors.primary, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Toko Muttoyah (Pemilik: Muttoyah)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Informasi ketersediaan dan harga barang sesuai pencatatan inventaris toko.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tombol Kembali / Tutup
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Kembali ke Katalog',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getProductIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('minyak')) return Icons.opacity_rounded;
    if (lower.contains('gula')) return Icons.grain_rounded;
    if (lower.contains('beras')) return Icons.rice_bowl_rounded;
    if (lower.contains('sabun')) return Icons.clean_hands_rounded;
    if (lower.contains('telur')) return Icons.egg_outlined;
    if (lower.contains('kopi') || lower.contains('teh')) {
      return Icons.local_cafe_rounded;
    }
    return Icons.inventory_2_rounded;
  }
}
