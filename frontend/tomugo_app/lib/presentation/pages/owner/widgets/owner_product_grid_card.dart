import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Kartu Produk Khusus Tampilan Grid untuk Pemilik / Owner (TMG-23 / TMG-117)
/// Mengikuti standar antarmuka Alfagift berpadu identitas desain TOMUGO (#019FDE):
/// - Foto produk besar dan fokus visual dengan BoxFit.contain
/// - Border tipis, sudut membulat, dan latar belakang bersih
/// - Lencana status stok di sudut thumbnail
/// - Nama produk maksimal 2 baris dengan ellipsis
/// - Harga jual jelas dan harga beli khusus pemilik
/// - Aksi pengelolaan barang (Ubah & Hapus) tetap dapat diakses
class OwnerProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const OwnerProductGridCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final role = AuthController().userRole;
    final isOwner = RouteGuard.canViewBuyPrice(role);

    // Penentuan badge status stok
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('owner_product_card_${product.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Wadah Thumbnail Produk & Badge Status
              Container(
                height: 82,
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
                      fallbackIconSize: 40,
                      imagePadding: const EdgeInsets.all(6),
                      fit: BoxFit.contain,
                      cacheWidth: 300,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(15),
                      ),
                    ),
                    // Badge Status Stok di Kanan Atas
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: badgeBgColor,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: badgeTextColor.withValues(alpha: 0.2),
                            width: 0.8,
                          ),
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
                    ),
                  ],
                ),
              ),

              // Rincian Produk & Harga
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kategori & Satuan
                      Text(
                        '${product.category}${product.unit.isNotEmpty ? ' · ${product.unit}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Nama Produk
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      const Spacer(),

                      // Harga Jual
                      const Text(
                        'Harga jual',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        product.formattedSellingPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),

                      // Harga Beli Modal (Khusus Pemilik Toko)
                      if (isOwner) ...[
                        const SizedBox(height: 1),
                        const Text(
                          'Harga beli (pemilik)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          product.formattedCostPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],

                      // Tombol Ubah & Hapus untuk Owner
                      if (isOwner) ...[
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 24,
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: onEdit,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    minimumSize: const Size(0, 24),
                                    maximumSize:
                                        const Size(double.infinity, 24),
                                    visualDensity: VisualDensity.compact,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    textStyle: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    side: const BorderSide(
                                        color: AppColors.primary, width: 0.8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Ubah',
                                      maxLines: 1,
                                      style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: onDelete,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    minimumSize: const Size(0, 24),
                                    maximumSize:
                                        const Size(double.infinity, 24),
                                    visualDensity: VisualDensity.compact,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    textStyle: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    side: const BorderSide(
                                        color: AppColors.danger, width: 0.8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Hapus',
                                      maxLines: 1,
                                      style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.danger),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}
