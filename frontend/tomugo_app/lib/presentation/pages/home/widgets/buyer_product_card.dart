import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/cart_controller.dart';
import '../../../widgets/login_gate_bottom_sheet.dart';
import '../../owner/owner_main_screen.dart';
import 'product_thumbnail.dart';

/// Kartu Produk Khusus Pembeli (TMG-45 / TMG-44 / TMG-54 / TMG-56)
/// Menampilkan informasi harga jual, ketersediaan stok, foto produk, dan tombol + Keranjang.
/// Tidak menampilkan harga beli/modal (HPP) untuk menjaga privasi bisnis UMKM.
class BuyerProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback? onAddToCart;

  const BuyerProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    // Penentuan badge status stok ketersediaan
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
      badgeLabel = 'Stok: ${product.stock}';
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: product.isOutOfStock
              ? AppColors.border
              : AppColors.border.withValues(alpha: 0.9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wadah Thumbnail Produk & Badge Status
          InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            child: Container(
              height: 104,
              width: double.infinity,
              decoration: BoxDecoration(
                color: product.hasImage
                    ? Colors.white
                    : (product.isOutOfStock
                        ? const Color(0xFFF1F5F9)
                        : AppColors.backgroundLight),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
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
                    fallbackIconSize: 42,
                    imagePadding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                    fit: BoxFit.contain,
                    cacheWidth: 320,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(15),
                    ),
                  ),
                  // Badge Status Ketersediaan
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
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
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: badgeTextColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Area Detail & Aksi Kartu
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Nama Produk & Satuan (Klik membuka detail)
                  InkWell(
                    onTap: onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: product.isOutOfStock
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        if (product.unit.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            product.unit,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Harga Jual & Aksi Keranjang
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.formattedSellingPrice,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: product.isOutOfStock
                              ? AppColors.textMuted
                              : AppColors.primary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),

                      // Tombol Tambah ke Keranjang / Stepper Kuantitas
                      AnimatedBuilder(
                        animation: CartController(),
                        builder: (context, _) {
                          final cart = CartController();
                          final inCartQty =
                              cart.getQuantityForProduct(product.id);

                          if (product.isOutOfStock) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Stok Kosong',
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
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.backgroundLight,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    key: ValueKey(
                                        'card_decrement_${product.id}'),
                                    onTap: () =>
                                        cart.decrementQuantity(product.id),
                                    borderRadius: BorderRadius.circular(6),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 3),
                                      child: Icon(
                                        Icons.remove_rounded,
                                        size: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$inCartQty',
                                    key: ValueKey('card_qty_${product.id}'),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  InkWell(
                                    key: ValueKey(
                                        'card_increment_${product.id}'),
                                    onTap: () {
                                      final ok =
                                          cart.incrementQuantity(product.id);
                                      if (!ok) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Maksimal stok tercapai (${product.stock} ${product.unit}).',
                                            ),
                                            duration:
                                                const Duration(seconds: 1),
                                          ),
                                        );
                                      }
                                    },
                                    borderRadius: BorderRadius.circular(6),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 3),
                                      child: Icon(
                                        Icons.add_rounded,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return SizedBox(
                            width: double.infinity,
                            height: 28,
                            child: ElevatedButton.icon(
                              key: ValueKey('add_to_cart_btn_${product.id}'),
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
                                        builder: (_) => const OwnerMainScreen(
                                            initialIndex: 1),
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
                              icon: const Icon(
                                Icons.add_shopping_cart_rounded,
                                size: 12,
                              ),
                              label: const Text(
                                '+ Keranjang',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                elevation: 0,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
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
