import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import 'widgets/owner_header.dart';
import 'widgets/receipt_dialog.dart';

/// Halaman Kasir Interaktif (Point of Sale) TOMUGO (TMG-20, TMG-38)
class PosCashierPage extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onBack;

  const PosCashierPage({
    super.key,
    this.showBackButton = false,
    this.onBack,
  });

  @override
  State<PosCashierPage> createState() => _PosCashierPageState();
}

class _PosCashierPageState extends State<PosCashierPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final _posController = PosController();
  final _productController = ProductController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_posController, _productController]),
      builder: (context, _) {
        final allProducts = _productController.allProducts;
        final filteredProducts = allProducts.where((p) {
          if (_searchQuery.trim().isEmpty) return true;
          final q = _searchQuery.toLowerCase().trim();
          return p.name.toLowerCase().contains(q) ||
              p.unit.toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: Column(
            children: [
              // Header Kasir
              OwnerHeader(
                title: 'Kasir Toko (POS)',
                subtitle: 'Simulasi transaksi kasir · Sinkron stok & penjualan',
                showBackButton: widget.showBackButton,
                onBack: widget.onBack,
              ),

              // Banner Simulasi
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.primaryLight.withValues(alpha: 0.5),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline_rounded,
                        color: AppColors.primaryDark, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mode Simulasi POS: Transaksi memotong stok barang di memori.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bar Pencarian Barang
              Container(
                color: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() => _searchQuery = val);
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama barang untuk kasir...',
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.textSecondary, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),

              // Daftar Produk Kasir
              Expanded(
                child: filteredProducts.isEmpty
                    ? const Center(
                        child: Text(
                          'Barang tidak ditemukan',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = filteredProducts[index];
                          return _buildProductPosCard(product);
                        },
                      ),
              ),
            ],
          ),

          // Bar Bawah Keranjang Transaksi
          bottomSheet: _buildBottomCartBar(context),
        );
      },
    );
  }

  /// Kartu Produk untuk Kasir
  Widget _buildProductPosCard(ProductModel product) {
    final cartItem = _posController.cartItems
        .where((item) => item.product.id == product.id)
        .firstOrNull;
    final qtyInCart = cartItem?.quantity ?? 0;
    final isOutOfStock = product.isOutOfStock;
    final canAddMore = !isOutOfStock && qtyInCart < product.stock;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Icon Produk
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              color: isOutOfStock ? AppColors.textMuted : AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),

          // Info Produk
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product.name} ${product.unit}',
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
                      : 'Stok tersedia: ${product.stock}',
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        isOutOfStock ? AppColors.danger : AppColors.textMuted,
                    fontWeight:
                        isOutOfStock ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),

          // Tombol Tambah ke Keranjang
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
          else if (qtyInCart == 0)
            ElevatedButton.icon(
              onPressed:
                  canAddMore ? () => _posController.addToCart(product) : null,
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
                    onPressed: () =>
                        _posController.updateQuantity(product.id, -1),
                  ),
                  Text(
                    '$qtyInCart',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: canAddMore
                        ? () => _posController.updateQuantity(product.id, 1)
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Bar Bawah Keranjang Transaksi
  Widget _buildBottomCartBar(BuildContext context) {
    final itemCount = _posController.totalCartItemCount;
    final totalPrice = _posController.formattedTotalCartPrice;

    if (itemCount == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            offset: const Offset(0, -4),
            blurRadius: 12,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Detail Keranjang
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '$itemCount barang di keranjang',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    totalPrice,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // Tombol Buka Lembar Pembayaran
            ElevatedButton.icon(
              onPressed: () => _showPaymentSheet(context),
              icon: const Icon(Icons.payments_outlined, size: 18),
              label: const Text('Bayar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Lembar Pembayaran Kasir (BottomSheet)
  void _showPaymentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _PaymentBottomSheet(),
    );
  }
}

/// Widget Lembar Pembayaran (Modal BottomSheet)
class _PaymentBottomSheet extends StatefulWidget {
  const _PaymentBottomSheet();

  @override
  State<_PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<_PaymentBottomSheet> {
  final _pos = PosController();
  final _amountController = TextEditingController();
  int _paidAmount = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Default uang tunai pas
    _paidAmount = _pos.totalCartPrice;
    _amountController.text = _paidAmount.toString();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setAmount(int amount) {
    setState(() {
      _paidAmount = amount;
      _amountController.text = amount.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _pos.totalCartPrice;
    final change = _paidAmount - total;
    final isSufficient = _paidAmount >= total;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle Bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Judul
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pembayaran Kasir',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _pos.clearCart();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Kosongkan',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
            const Divider(color: AppColors.border),

            // Daftar Item di Keranjang
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _pos.cartItems.length,
                itemBuilder: (context, idx) {
                  final item = _pos.cartItems[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.product.name} × ${item.quantity}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          item.formattedSubtotal,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: AppColors.danger),
                          onPressed: () {
                            _pos.removeFromCart(item.product.id);
                            if (_pos.cartItems.isEmpty) {
                              Navigator.of(context).pop();
                            } else {
                              setState(() {
                                _paidAmount = _pos.totalCartPrice;
                                _amountController.text = _paidAmount.toString();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const Divider(color: AppColors.border),
            const SizedBox(height: 8),

            // Total Tagihan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Tagihan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Text(
                  _pos.formattedTotalCartPrice,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Input Nominal Tunai Diterima
            const Text(
              'Uang Tunai Diterima',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                hintText: '0',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (val) {
                final cleaned = val.replaceAll(RegExp(r'[^0-9]'), '');
                setState(() {
                  _paidAmount = int.tryParse(cleaned) ?? 0;
                });
              },
            ),
            const SizedBox(height: 8),

            // Tombol Cepat Pecahan Uang
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Uang Pas'),
                  onPressed: () => _setAmount(total),
                ),
                ActionChip(
                  label: const Text('Rp20.000'),
                  onPressed: () => _setAmount(20000),
                ),
                ActionChip(
                  label: const Text('Rp50.000'),
                  onPressed: () => _setAmount(50000),
                ),
                ActionChip(
                  label: const Text('Rp100.000'),
                  onPressed: () => _setAmount(100000),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Status Kembalian / Kekurangan
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSufficient
                    ? AppColors.successLight
                    : AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isSufficient ? 'Kembalian' : 'Uang Kurang',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isSufficient
                          ? AppColors.successText
                          : AppColors.danger,
                    ),
                  ),
                  Text(
                    ProductModel.formatRupiah(isSufficient ? change : -change),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isSufficient
                          ? AppColors.successText
                          : AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Tombol Selesaikan Transaksi
            ElevatedButton(
              onPressed: (!isSufficient || _isProcessing)
                  ? null
                  : () {
                      setState(() => _isProcessing = true);
                      final tx = _pos.checkout(paidAmount: _paidAmount);
                      Navigator.of(context).pop();

                      if (tx != null) {
                        ReceiptDialog.show(context, tx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.success,
                            content: Text(
                                'Transaksi ${tx.id} berhasil! Stok barang telah diperbarui.'),
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text(
                      'Selesaikan Transaksi',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
