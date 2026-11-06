import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';

/// Kartu Produk Khusus Pembeli (PPL-12 / TMG-44)
/// Menampilkan informasi harga jual, ketersediaan stok, dan foto/ikon barang.
/// Tidak menampilkan harga beli/modal (HPP) untuk privasi bisnis UMKM.
class BuyerProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const BuyerProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Penentuan badge status stok ketersediaan
    final Color badgeBgColor;
    final Color badgeTextColor;
    final String badgeLabel;
    final IconData badgeIcon;

    if (product.isOutOfStock) {
      badgeBgColor = const Color(0xFFFFEBEE);
      badgeTextColor = const Color(0xFFC62828);
      badgeLabel = 'Habis';
      badgeIcon = Icons.cancel_outlined;
    } else if (product.isLowStock) {
      badgeBgColor = const Color(0xFFFFF8E1);
      badgeTextColor = const Color(0xFFE65100);
      badgeLabel = 'Sisa ${product.stock}';
      badgeIcon = Icons.warning_amber_rounded;
    } else {
      badgeBgColor = const Color(0xFFE8F5E9);
      badgeTextColor = const Color(0xFF2E7D32);
      badgeLabel = 'Stok: ${product.stock}';
      badgeIcon = Icons.check_circle_outline_rounded;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: product.isOutOfStock
                  ? AppColors.border
                  : AppColors.border.withValues(alpha: 0.9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Wadah Thumbnail Produk & Badge Status
              Container(
                height: 110,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: product.isOutOfStock
                      ? const Color(0xFFF1F5F9)
                      : AppColors.backgroundLight,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        _getProductIcon(product.name),
                        size: 48,
                        color: product.isOutOfStock
                            ? AppColors.textMuted
                            : AppColors.primary,
                      ),
                    ),
                    // Badge Status Ketersediaan
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBgColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: badgeTextColor.withValues(alpha: 0.3),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              badgeIcon,
                              size: 11,
                              color: badgeTextColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              badgeLabel,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: badgeTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Detail Informasi Produk
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: product.isOutOfStock
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          if (product.unit.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              product.unit,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Harga Jual & Aksi Cek Detail
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.formattedSellingPrice,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: product.isOutOfStock
                                        ? AppColors.textMuted
                                        : AppColors.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundLight,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
