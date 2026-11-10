import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import 'product_thumbnail.dart';

/// Kartu Produk Pembeli untuk Tampilan Daftar / List View (TMG-44 / PPL-12)
/// Menampilkan informasi esensial tanpa membeberkan harga modal/beli pemilik.
class BuyerProductListCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const BuyerProductListCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Status Stok
    final Color badgeBgColor;
    final Color badgeTextColor;
    final String badgeLabel;

    if (product.isOutOfStock) {
      badgeBgColor = const Color(0xFFFFEBEE);
      badgeTextColor = const Color(0xFFC62828);
      badgeLabel = 'Habis';
    } else if (product.isLowStock) {
      badgeBgColor = const Color(0xFFFFF8E1);
      badgeTextColor = const Color(0xFFE65100);
      badgeLabel = 'Sisa ${product.stock}';
    } else {
      badgeBgColor = const Color(0xFFE8F5E9);
      badgeTextColor = const Color(0xFF2E7D32);
      badgeLabel = 'Tersedia';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: product.isOutOfStock
              ? AppColors.border
              : AppColors.border.withValues(alpha: 0.9),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('buyer_list_card_${product.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Thumbnail Produk
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: product.hasImage
                        ? Colors.white
                        : (product.isOutOfStock
                            ? const Color(0xFFF1F5F9)
                            : AppColors.backgroundLight),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.6),
                    ),
                  ),
                  child: ProductThumbnail(
                    product: product,
                    fallbackIconSize: 28,
                    imagePadding: const EdgeInsets.all(4),
                    cacheWidth: 200,
                  ),
                ),
                const SizedBox(width: 12),

                // Info Produk
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kategori & Badge Stok
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${product.category}${product.unit.isNotEmpty ? ' · ${product.unit}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBgColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badgeLabel,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: badgeTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),

                      // Nama Produk
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Harga Jual (Rupiah)
                      Text(
                        product.formattedSellingPrice,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
