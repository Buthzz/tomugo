import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/cart_controller.dart';
import '../../../widgets/login_gate_bottom_sheet.dart';
import '../../owner/owner_main_screen.dart';
import 'product_thumbnail.dart';

/// Lembar Detail Informasi Barang untuk Pembeli (TMG-45 / TMG-44 / TMG-54)
/// Memberikan kepastian harga jual resmi, ketersediaan stok, dan aksi tambah ke keranjang.
/// Menjaga privasi bisnis: Tidak menampilkan harga beli (HPP) maupun margin toko.
class ProductDetailBottomSheet extends StatefulWidget {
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
  State<ProductDetailBottomSheet> createState() =>
      _ProductDetailBottomSheetState();
}

class _ProductDetailBottomSheetState extends State<ProductDetailBottomSheet> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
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
          'Stok di rak sedang kosong. Silakan cek kembali nanti.';
      statusIcon = Icons.cancel_rounded;
    } else if (product.isLowStock) {
      statusBg = const Color(0xFFFFF8E1);
      statusTextColor = const Color(0xFFE65100);
      statusTitle = 'Stok Menipis (Sisa ${product.stock} ${product.unit})';
      statusDescription =
          'Sisa sedikit di rak. Segera datang ke Toko Muttayah sebelum habis.';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusBg = const Color(0xFFE8F5E9);
      statusTextColor = const Color(0xFF2E7D32);
      statusTitle = 'Stok Tersedia (${product.stock} ${product.unit})';
      statusDescription = 'Barang siap dibeli langsung di Toko Muttayah.';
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

            // Foto Produk Utama
            Center(
              child: Container(
                height: 160,
                width: 160,
                decoration: BoxDecoration(
                  color: product.hasImage
                      ? Colors.white
                      : (product.isOutOfStock
                          ? const Color(0xFFF1F5F9)
                          : AppColors.backgroundLight),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: ProductThumbnail(
                  product: product,
                  fallbackIconSize: 64,
                  imagePadding: const EdgeInsets.all(12),
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nama Produk & Satuan
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            if (product.unit.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Satuan: ${product.unit}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 14),

            // Kartu Harga Jual Resmi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Harga Resmi Toko',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Jaminan harga langsung dari rak',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.formattedSellingPrice,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Kartu Status Ketersediaan Stok (TMG-45 Core Requirement)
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
                          'Toko Muttayah (Pemilik: Muttayah)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Harga dan stok langsung dari catatan Toko Muttayah.',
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
            const SizedBox(height: 16),

            // Pengatur Kuantitas & Tombol Tambah ke Keranjang (TMG-54 / TMG-56)
            if (!product.isOutOfStock && product.stock > 0) ...[
              Row(
                children: [
                  // Stepper Kuantitas
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_rounded, size: 18),
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                          visualDensity: VisualDensity.compact,
                        ),
                        Text(
                          '$_quantity',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_rounded, size: 18),
                          onPressed: _quantity < product.stock
                              ? () => setState(() => _quantity++)
                              : null,
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Tombol Tambah ke Keranjang
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const ValueKey('add_to_cart_sheet_button'),
                      onPressed: () async {
                        final auth = AuthController();
                        if (!auth.isAuthenticated) {
                          final loggedIn =
                              await LoginGateBottomSheet.ensureAuthenticated(
                                  context);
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

                        final res = CartController()
                            .addToCart(product, quantity: _quantity);
                        if (!context.mounted) return;
                        final navigator = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        navigator.pop();

                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            duration: const Duration(seconds: 2),
                            action: SnackBarAction(
                              label: 'Lihat Keranjang',
                              onPressed: () =>
                                  navigator.pushNamed(AppRouter.cart),
                            ),
                          ),
                        );
                      },
                      icon:
                          const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: Text(
                        'Tambah ($_quantity)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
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
              ),
              const SizedBox(height: 10),
            ],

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
}
