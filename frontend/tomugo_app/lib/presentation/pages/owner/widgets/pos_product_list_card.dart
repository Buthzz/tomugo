import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Kartu Produk POS Kasir untuk Tampilan Daftar / List View (TMG-38 / TMG-20)
///
/// Fitur visual:
/// - Thumbnail foto produk asli di sisi kiri via [ProductThumbnail] (BoxFit.contain)
/// - Nama produk, harga jual resmi, dan status stok tersedia di bagian tengah
/// - Tombol aksi Tambah ke Keranjang atau Counter kuantitas di sisi kanan
/// - Tidak membeberkan harga modal/beli atau laba kepada kasir
class PosProductListCard extends StatelessWidget {
  final ProductModel product;
  final int quantityInCart;
  final VoidCallback onAddToCart;
  final void Function(int delta) onUpdateQuantity;

  const PosProductListCard({
    super.key,
    required this.product,
    required this.quantityInCart,
    required this.onAddToCart,
    required this.onUpdateQuantity,
  });

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = product.isOutOfStock;
    final canAddMore = !isOutOfStock && quantityInCart < product.stock;

    return Container(
      key: ValueKey('pos_product_list_card_${product.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOutOfStock
              ? AppColors.border
              : AppColors.border.withValues(alpha: 0.9),
        ),
      ),
      child: Row(
        children: [
          // Thumbnail Foto Produk Asli
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: product.hasImage
                  ? Colors.white
                  : (isOutOfStock
                      ? const Color(0xFFF1F5F9)
                      : AppColors.backgroundLight),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: ProductThumbnail(
              product: product,
              fallbackIconSize: 28,
              imagePadding: const EdgeInsets.all(4),
              cacheWidth: 200,
              fit: BoxFit.contain,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 12),

          // Info Produk Kasir (Nama, Harga Jual, Status Stok)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product.name} ${product.unit}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isOutOfStock
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  product.formattedSellingPrice,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOutOfStock
                      ? 'Stok: Habis'
                      : product.isLowStock
                          ? 'Sisa: ${product.stock}'
                          : 'Stok tersedia: ${product.stock}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isOutOfStock
                        ? AppColors.danger
                        : product.isLowStock
                            ? AppColors.warningText
                            : AppColors.textMuted,
                    fontWeight: (isOutOfStock || product.isLowStock)
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Tombol Tambah ke Keranjang atau Counter
          if (isOutOfStock)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Habis',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (quantityInCart == 0)
            ElevatedButton.icon(
              onPressed: canAddMore ? onAddToCart : null,
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
              label: const Text('Tambah'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onUpdateQuantity(-1),
                  ),
                  Text(
                    '$quantityInCart',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: canAddMore ? () => onUpdateQuantity(1) : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
