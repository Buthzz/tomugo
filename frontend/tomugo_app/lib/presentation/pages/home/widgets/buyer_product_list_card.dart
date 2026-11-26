import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/cart_controller.dart';
import '../../../widgets/login_gate_bottom_sheet.dart';
import '../../owner/owner_main_screen.dart';
import 'product_thumbnail.dart';

/// Kartu Produk Pembeli untuk Tampilan Daftar / List View (TMG-44 / TMG-45 / TMG-54)
/// Menampilkan informasi esensial tanpa membeberkan harga modal/beli pemilik.
class BuyerProductListCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback? onAddToCart;

  const BuyerProductListCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onAddToCart,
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
              crossAxisAlignment: CrossAxisAlignment.center,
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
                              horizontal: 6,
                              vertical: 2,
                            ),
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

                const SizedBox(width: 8),

                // Aksi Keranjang
                SizedBox(
                  width: 104,
                  child: AnimatedBuilder(
                    animation: CartController(),
                    builder: (context, _) {
                      final cart = CartController();
                      final inCartQty = cart.getQuantityForProduct(product.id);

                      if (product.isOutOfStock) {
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Habis',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFC62828),
                            ),
                          ),
                        );
                      }

                      if (inCartQty > 0) {
                        return Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                key: ValueKey('list_decrement_${product.id}'),
                                onTap: () => cart.decrementQuantity(product.id),
                                borderRadius: BorderRadius.circular(8),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    Icons.remove_rounded,
                                    size: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '$inCartQty',
                                key: ValueKey('list_qty_${product.id}'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              InkWell(
                                key: ValueKey('list_increment_${product.id}'),
                                onTap: () {
                                  final ok = cart.incrementQuantity(product.id);
                                  if (!ok) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Maksimal stok tercapai (${product.stock} ${product.unit}).',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  }
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return SizedBox(
                        height: 32,
                        child: ElevatedButton(
                          key: ValueKey('list_add_to_cart_btn_${product.id}'),
                          onPressed: () async {
                            if (onAddToCart != null) {
                              onAddToCart!();
                              return;
                            }

                            final auth = AuthController();
                            if (!auth.isAuthenticated) {
                              final loggedIn = await LoginGateBottomSheet
                                  .ensureAuthenticated(context);
                              if (!loggedIn || !context.mounted) return;
                              if (auth.userRole == UserRole.cashier) {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const OwnerMainScreen(initialIndex: 1),
                                  ),
                                  (route) => false,
                                );
                                return;
                              }
                            }

                            final res = cart.addToCart(product);
                            if (!res.isSuccess && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_shopping_cart_rounded, size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Beli',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
