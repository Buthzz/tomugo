import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../../../data/models/product_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/payment_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../../widgets/dashboard_guided_tour_card.dart';
import '../../widgets/guided_tour_scope.dart';
import '../auth/access_denied_page.dart';
import 'store_orders_page.dart';
import 'widgets/owner_header.dart';
import 'widgets/pos_product_grid_card.dart';
import 'widgets/pos_product_list_card.dart';
import 'widgets/receipt_dialog.dart';

/// Halaman Kasir Interaktif (Point of Sale) TOMUGO (TMG-20, TMG-38)
class PosCashierPage extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onBack;
  final VoidCallback? onOpenGuidedTour;

  const PosCashierPage({
    super.key,
    this.showBackButton = false,
    this.onBack,
    this.onOpenGuidedTour,
  });

  @override
  State<PosCashierPage> createState() => _PosCashierPageState();
}

class _PosCashierPageState extends State<PosCashierPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final _posController = PosController();
  final _productController = ProductController();
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = AuthController();
      if (auth.isAuthenticated &&
          RouteGuard.hasPermission(auth.userRole, '/pos') &&
          !_posController.hasLoadedTransactions &&
          !_posController.isLoadingTransactions) {
        _posController.loadTransactions(token: auth.accessToken);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openTransactionHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PosTransactionHistorySheet(),
    );
  }

  Widget _buildCashierTodayStatsCard() {
    final isLoading = _posController.isLoadingTransactions &&
        !_posController.hasLoadedTransactions;
    final hasError = _posController.lastErrorMessage != null &&
        _posController.transactions.isEmpty &&
        !_posController.hasLoadedTransactions;

    return Container(
      key: const ValueKey('cashier_today_sales_card'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: hasError
          ? Row(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 15,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _posController.lastErrorMessage ??
                        'Gagal memuat statistik penjualan hari ini.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _posController.loadTransactions(
                    token: AuthController().accessToken,
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child:
                      const Text('Muat Ulang', style: TextStyle(fontSize: 11)),
                ),
              ],
            )
          : Row(
              children: [
                const Icon(
                  Icons.bar_chart_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: isLoading
                      ? const Text(
                          'Memuat penjualan hari ini...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'Hari ini: ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              TextSpan(
                                text: _posController.formattedTodayTotalSales,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              TextSpan(
                                text: _posController.todayItemsSold > 0
                                    ? ' · ${_posController.todayTransactionCount} trx (${_posController.todayItemsSold} item)'
                                    : ' · ${_posController.todayTransactionCount} trx',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          key: const ValueKey('cashier_today_sales_amount'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  key: const ValueKey('pos_today_sales_refresh_button'),
                  onTap: _posController.isLoadingTransactions
                      ? null
                      : () {
                          _posController.loadTransactions(
                            token: AuthController().accessToken,
                          );
                          _productController.fetchCatalogProducts(
                            forceRefresh: true,
                          );
                        },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: _posController.isLoadingTransactions
                        ? const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  key: const ValueKey('pos_tx_history_button'),
                  onTap: _openTransactionHistorySheet,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          size: 13,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Riwayat',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/pos')) {
      return const AccessDeniedPage(
        featureName: 'Kasir Toko (POS)',
        requiredRole: 'Kasir / Pemilik Toko',
      );
    }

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
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              // Header Kasir
              SliverToBoxAdapter(
                child: OwnerHeader(
                  title: 'Kasir Toko (POS)',
                  subtitle: 'Transaksi kasir POS · Sinkron stok & penjualan',
                  showBackButton: widget.showBackButton,
                  onBack: widget.onBack,
                  actionButton: KeyedSubtree(
                    key: GuidedTourScope.keyOf(
                      context,
                      TourTargetId.posStoreOrdersButton,
                    ),
                    child: ElevatedButton.icon(
                      key: const ValueKey('pos_pesanan_masuk_button'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const StoreOrdersPage(showBackButton: true),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_outlined, size: 16),
                      label: const Text('Pesanan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),

              // Banner Kasir POS
              SliverToBoxAdapter(
                child: Container(
                  key: GuidedTourScope.keyOf(context, TourTargetId.posBanner),
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  color: AppColors.primaryLight.withValues(alpha: 0.5),
                  child: Row(
                    children: const [
                      Icon(Icons.point_of_sale_rounded,
                          color: AppColors.primaryDark, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kasir POS: Transaksi langsung memotong persediaan stok barang toko.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Ringkasan Statistik Penjualan POS Hari Ini & Akses Riwayat (Tanpa HPP/Laba — TMG-88)
              SliverToBoxAdapter(
                child: _buildCashierTodayStatsCard(),
              ),

              // Kartu Kompak Panduan Penggunaan Kasir (Dekat akses POS, tidak mengganggu tombol transaksi — TMG-88)
              if (!widget.showBackButton && auth.userRole == UserRole.cashier)
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    child: DashboardGuidedTourCard(
                      role: TourRole.cashier,
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      onTap: () {
                        if (widget.onOpenGuidedTour != null) {
                          widget.onOpenGuidedTour!();
                        } else {
                          GuidedTourController().startManualReplay(
                            allowedShellRoles: const {TourRole.cashier},
                          );
                        }
                      },
                    ),
                  ),
                ),

              // Bar Pencarian Barang
              SliverToBoxAdapter(
                child: Container(
                  key:
                      GuidedTourScope.keyOf(context, TourTargetId.posSearchBar),
                  color: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() => _searchQuery = val);
                    },
                    decoration: InputDecoration(
                      isDense: true,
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
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ),

              // Subheader Info Hitungan Barang & Toggle Tampilan Grid / List (TMG-38)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Menampilkan ${filteredProducts.length} dari ${allProducts.length} barang',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Toggle Grid / List View Organizer (TMG-38 / TMG-20)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: const ValueKey('pos_view_mode_grid'),
                              icon:
                                  const Icon(Icons.grid_view_rounded, size: 18),
                              color: _isGridView
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              tooltip: 'Tampilan Grid (2 kolom)',
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                if (!_isGridView) {
                                  setState(() => _isGridView = true);
                                }
                              },
                            ),
                            Container(
                                width: 1, height: 18, color: AppColors.border),
                            IconButton(
                              key: const ValueKey('pos_view_mode_list'),
                              icon:
                                  const Icon(Icons.view_list_rounded, size: 20),
                              color: !_isGridView
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              tooltip: 'Tampilan Daftar (List)',
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                if (_isGridView) {
                                  setState(() => _isGridView = false);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Daftar Produk Kasir (Grid 2 Kolom atau Daftar List)
            body: KeyedSubtree(
              key: GuidedTourScope.keyOf(
                context,
                TourTargetId.posProductArea,
              ),
              child: filteredProducts.isEmpty
                  ? const Center(
                      child: Text(
                        'Barang tidak ditemukan',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : _isGridView
                      ? GridView.builder(
                          key: const ValueKey('pos_product_grid_view'),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: 236 +
                                ((MediaQuery.textScalerOf(context).scale(14.0) /
                                                14.0 -
                                            1.0)
                                        .clamp(0.0, 2.0) *
                                    80.0),
                          ),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            final cartItem = _posController.cartItems
                                .where((item) => item.product.id == product.id)
                                .firstOrNull;
                            final qtyInCart = cartItem?.quantity ?? 0;
                            return PosProductGridCard(
                              product: product,
                              quantityInCart: qtyInCart,
                              onAddToCart: () =>
                                  _posController.addToCart(product),
                              onUpdateQuantity: (delta) => _posController
                                  .updateQuantity(product.id, delta),
                            );
                          },
                        )
                      : ListView.builder(
                          key: const ValueKey('pos_product_list_view'),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            final cartItem = _posController.cartItems
                                .where((item) => item.product.id == product.id)
                                .firstOrNull;
                            final qtyInCart = cartItem?.quantity ?? 0;
                            return PosProductListCard(
                              product: product,
                              quantityInCart: qtyInCart,
                              onAddToCart: () =>
                                  _posController.addToCart(product),
                              onUpdateQuantity: (delta) => _posController
                                  .updateQuantity(product.id, delta),
                            );
                          },
                        ),
            ),
          ),

          // Bar Bawah Keranjang Transaksi
          bottomSheet: _buildBottomCartBar(context),
        );
      },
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
      key: GuidedTourScope.keyOf(context, TourTargetId.posCartBar),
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
                      Expanded(
                        child: Text(
                          '$itemCount barang di keranjang',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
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
  final _payment = PaymentController();
  final _auth = AuthController();
  final _amountController = TextEditingController();
  int _paidAmount = 0;
  bool _isProcessing = false;
  String _selectedPaymentMethod = 'cash'; // 'cash' or 'qris'

  @override
  void initState() {
    super.initState();
    // Default uang tunai pas
    _paidAmount = _pos.totalCartPrice;
    _amountController.text = _paidAmount.toString();
    _payment.addListener(_onPaymentChanged);
  }

  @override
  void dispose() {
    _payment.removeListener(_onPaymentChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onPaymentChanged() {
    if (mounted) setState(() {});
  }

  void _setAmount(int amount) {
    setState(() {
      _paidAmount = amount;
      _amountController.text = amount.toString();
    });
  }

  void _triggerQrisGeneration() {
    final user = _auth.currentUser;
    final orderId = 'TMG-${DateTime.now().millisecondsSinceEpoch}';
    final productSummary = _pos.cartItems
        .map((e) => '${e.product.name} x${e.quantity}')
        .join(', ');
    _payment.generateQris(
      orderId: orderId,
      amount: _pos.totalCartPrice,
      customerName:
          (user?.name.isNotEmpty == true) ? user!.name : 'Kasir TOMUGO',
      email:
          (user?.email.isNotEmpty == true) ? user!.email : 'kasir@tomugo.app',
      productDetails:
          productSummary.isNotEmpty ? productSummary : 'Transaksi POS TOMUGO',
      token: _auth.accessToken,
    );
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
                const Expanded(
                  child: Text(
                    'Pembayaran Kasir',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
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

            // Pilihan Metode Pembayaran
            const Text(
              'Metode Pembayaran',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedPaymentMethod = 'cash';
                      });
                    },
                    icon: const Icon(Icons.money_rounded, size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Tunai', maxLines: 1),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedPaymentMethod == 'cash'
                          ? AppColors.primary
                          : Colors.white,
                      foregroundColor: _selectedPaymentMethod == 'cash'
                          ? Colors.white
                          : AppColors.textSecondary,
                      side: BorderSide(
                        color: _selectedPaymentMethod == 'cash'
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedPaymentMethod = 'qris';
                        _paidAmount = total;
                      });
                      if (_payment.currentInvoice == null) {
                        _triggerQrisGeneration();
                      }
                    },
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('QRIS (Duitku)', maxLines: 1),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedPaymentMethod == 'qris'
                          ? AppColors.primary
                          : Colors.white,
                      foregroundColor: _selectedPaymentMethod == 'qris'
                          ? Colors.white
                          : AppColors.textSecondary,
                      side: BorderSide(
                        color: _selectedPaymentMethod == 'qris'
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Total Tagihan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Total Tagihan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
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

            if (_selectedPaymentMethod == 'cash') ...[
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
                    Expanded(
                      child: Text(
                        isSufficient ? 'Kembalian' : 'Uang Kurang',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSufficient
                              ? AppColors.successText
                              : AppColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        ProductModel.formatRupiah(
                            isSufficient ? change : -change),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isSufficient
                              ? AppColors.successText
                              : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Tampilan Pembayaran QRIS (Duitku)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.verified_outlined,
                            size: 18, color: AppColors.success),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Duitku Payment Gateway (Sandbox)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.successText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_payment.isLoading &&
                        _payment.currentInvoice == null) ...[
                      const SizedBox(
                        height: 160,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                  color: AppColors.primary),
                              SizedBox(height: 12),
                              Text(
                                'Menghubungkan ke Duitku Sandbox...',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (_payment.errorMessage != null &&
                        _payment.currentInvoice == null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _payment.errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.danger),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: _triggerQrisGeneration,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Coba Lagi',
                                  style: TextStyle(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_payment.currentInvoice != null) ...[
                      if (_payment.currentInvoice!.qrString.isNotEmpty ||
                          _payment.currentInvoice!.paymentUrl.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: QrImageView(
                            data: _payment.currentInvoice!.qrString.isNotEmpty
                                ? _payment.currentInvoice!.qrString
                                : _payment.currentInvoice!.paymentUrl,
                            version: QrVersions.auto,
                            size: 160,
                            backgroundColor: Colors.white,
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Kode QRIS belum tersedia dari server Duitku. Silakan muat ulang tagihan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        'Ref: ${_payment.currentInvoice!.reference}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _payment.isPaid
                              ? AppColors.successLight
                              : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _payment.isPaid
                                ? AppColors.success
                                : Colors.amber.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _payment.isPaid
                                  ? Icons.check_circle_rounded
                                  : Icons.hourglass_top_rounded,
                              size: 14,
                              color: _payment.isPaid
                                  ? AppColors.success
                                  : Colors.amber.shade800,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _payment.isPaid
                                    ? 'TERBAYAR (LUNAS)'
                                    : 'Menunggu Pembayaran',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _payment.isPaid
                                      ? AppColors.successText
                                      : Colors.amber.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _payment.isLoading
                            ? null
                            : () async {
                                final paid = await _payment.checkStatus(
                                  token: _auth.accessToken,
                                );
                                if (!context.mounted) return;
                                if (paid) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      backgroundColor: AppColors.success,
                                      content: Text(
                                          'Pembayaran Duitku Terverifikasi LUNAS!'),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      backgroundColor: Colors.orange,
                                      content: Text(
                                          'Status: Belum dibayar oleh pembeli.'),
                                    ),
                                  );
                                }
                              },
                        icon: _payment.isLoading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.primary),
                              )
                            : const Icon(Icons.sync_rounded, size: 16),
                        label: Text(
                          _payment.isLoading
                              ? 'Memeriksa...'
                              : 'Cek Status Pembayaran (Duitku)',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                        ),
                      ),
                    ] else ...[
                      ElevatedButton.icon(
                        onPressed: _triggerQrisGeneration,
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('Buat Tagihan QRIS'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Scan kode QRIS Duitku menggunakan aplikasi e-wallet / mobile banking.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Tombol Selesaikan Transaksi
            ElevatedButton(
              onPressed: ((_selectedPaymentMethod == 'cash' && !isSufficient) ||
                      _isProcessing)
                  ? null
                  : () async {
                      setState(() => _isProcessing = true);
                      final tx = await _pos.checkoutOnline(
                        paidAmount: _selectedPaymentMethod == 'qris'
                            ? total
                            : _paidAmount,
                        token: _auth.accessToken,
                        cashierName:
                            (_auth.currentUser?.name.isNotEmpty == true)
                                ? _auth.currentUser!.name
                                : 'Kasir Toko',
                        paymentMethod:
                            _selectedPaymentMethod == 'qris' ? 'qris' : 'cash',
                      );
                      if (!context.mounted) return;
                      Navigator.of(context).pop();

                      if (tx != null) {
                        ReceiptDialog.show(context, tx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.success,
                            content: Text(
                                'Transaksi ${tx.id} berhasil (${tx.paymentMethod.toUpperCase()})!'),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.danger,
                            content: Text(
                              _pos.lastErrorMessage ??
                                  'Gagal memproses transaksi kasir.',
                            ),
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
                  : Text(
                      _selectedPaymentMethod == 'qris'
                          ? 'Konfirmasi Pembayaran QRIS (Duitku)'
                          : 'Selesaikan Transaksi',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom Sheet Riwayat Transaksi Kasir POS (menggunakan data resmi GET /api/v1/transactions).
/// Menampilkan nomor nota, waktu, kasir, metode pembayaran, dan total tanpa HPP/laba Owner.
class _PosTransactionHistorySheet extends StatelessWidget {
  const _PosTransactionHistorySheet();

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} · $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final pos = PosController();
    final auth = AuthController();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: ListenableBuilder(
        listenable: pos,
        builder: (context, _) {
          final txs = pos.transactions;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat Transaksi POS',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Transaksi tercatat di kasir toko (tanpa data laba)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang',
                      onPressed: pos.isLoadingTransactions
                          ? null
                          : () => pos.loadTransactions(token: auth.accessToken),
                      icon: pos.isLoadingTransactions
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              color: AppColors.primary,
                            ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (pos.isLoadingTransactions && txs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (pos.lastErrorMessage != null && txs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 36,
                        color: AppColors.danger,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pos.lastErrorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () =>
                            pos.loadTransactions(token: auth.accessToken),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              else if (txs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 40,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Belum ada transaksi POS tercatat',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Transaksi yang diselesaikan di kasir akan muncul otomatis di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: txs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final tx = txs[idx];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final detailedTx = await pos.getTransactionDetail(
                            tx,
                            token: auth.accessToken,
                          );
                          if (!context.mounted) return;
                          ReceiptDialog.show(context, detailedTx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.receipt_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.id,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_formatDateTime(tx.timestamp)} · ${tx.cashierName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    ProductModel.formatRupiah(tx.totalAmount),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tx.paymentMethod.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
