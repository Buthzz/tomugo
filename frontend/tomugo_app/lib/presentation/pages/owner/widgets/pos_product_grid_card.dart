import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Kartu Produk POS Kasir untuk Tampilan Grid 2 Kolom (TMG-38 / TMG-20)
///
/// Fitur visual:
/// - Thumbnail foto produk asli via [ProductThumbnail] dengan BoxFit.contain
/// - Lencana status stok di sudut kanan atas thumbnail (Habis / Sisa N / Stok: N)
/// - Nama produk maksimal 2 baris dengan pemotongan teks rapi
/// - Harga jual resmi TOMUGO (tanpa membocorkan harga beli / laba ke kasir)
/// - Tombol Tambah ke Keranjang / Counter kuantitas interaktif
/// - Tombol dinonaktifkan jika stok habis
class PosProductGridCard extends StatelessWidget {
  final ProductModel product;
  final int quantityInCart;
  final VoidCallback onAddToCart;
  final void Function(int delta) onUpdateQuantity;

  const PosProductGridCard({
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

    // Penentuan badge status stok
    final Color badgeBgColor;
    final Color badgeTextColor;
    final String badgeLabel;

    if (isOutOfStock) {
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
      badgeLabel = 'Stok: ${product.stock}';
    }

    return Container(
      key: ValueKey('pos_product_grid_card_${product.id}'),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOutOfStock
              ? AppColors.border
              : AppColors.border.withValues(alpha: 0.9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wadah Thumbnail Produk & Badge Status Stok
          Container(
            height: 104,
            width: double.infinity,
            decoration: BoxDecoration(
              color: product.hasImage
                  ? Colors.white
                  : (isOutOfStock
                      ? const Color(0xFFF1F5F9)
                      : AppColors.backgroundLight),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(13),
              ),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.6),
                  width: 0.8,
                ),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ProductThumbnail(
                  product: product,
                  fallbackIconSize: 38,
                  imagePadding: const EdgeInsets.all(6),
                  fit: BoxFit.contain,
                  cacheWidth: 260,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(13),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBgColor,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: badgeTextColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Deskripsi Produk (Nama, Kategori/Satuan, Harga Jual)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${product.name} ${product.unit}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: isOutOfStock
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.formattedSellingPrice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Aksi Keranjang Kasir (Tombol Tambah atau Counter Qty)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: isOutOfStock
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Habis',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                  )
                : quantityInCart == 0
                    ? SizedBox(
                        width: double.infinity,
                        height: 34,
                        child: ElevatedButton(
                          onPressed: canAddMore ? onAddToCart : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_shopping_cart_rounded, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Tambah',
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          border: Border.all(color: AppColors.primary),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 15),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 34),
                              color: AppColors.primary,
                              onPressed: () => onUpdateQuantity(-1),
                            ),
                            Text(
                              '$quantityInCart',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add, size: 15),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 34),
                              color: canAddMore
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              onPressed:
                                  canAddMore ? () => onUpdateQuantity(1) : null,
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
