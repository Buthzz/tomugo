import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../../../data/models/order_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../../widgets/dashboard_guided_tour_card.dart';
import '../../widgets/guided_tour_scope.dart';
import '../../widgets/order_status_badge.dart';
import '../auth/access_denied_page.dart';
import 'pos_cashier_page.dart';
import 'widgets/owner_header.dart';

class OwnerSummaryPage extends StatefulWidget {
  final Function(int) onNavigateToTab;
  final VoidCallback? onOpenGuidedTour;

  const OwnerSummaryPage({
    super.key,
    required this.onNavigateToTab,
    this.onOpenGuidedTour,
  });

  @override
  State<OwnerSummaryPage> createState() => _OwnerSummaryPageState();
}

class _OwnerSummaryPageState extends State<OwnerSummaryPage> {
  final AuthController _auth = AuthController();
  final ProductController _productController = ProductController();
  final PosController _posController = PosController();
  final CartController _cartController = CartController();

  List<OrderModel> _storeOrders = const [];
  bool _isLoadingOrders = false;
  bool _hasLoadedOrders = false;
  String? _ordersErrorMessage;

  static String _greetingPrefix(DateTime now) {
    final hour = now.hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_auth.isAuthenticated &&
          RouteGuard.hasPermission(_auth.userRole, '/owner/dashboard')) {
        unawaited(_loadStoreOrders());
        final token = _auth.accessToken;
        if (token != null &&
            token.isNotEmpty &&
            !_posController.hasLoadedTransactions &&
            !_posController.isLoadingTransactions) {
          unawaited(_posController.loadTransactions(token: token));
        }
      }
    });
  }

  Future<void> _loadStoreOrders() async {
    if (!mounted) return;
    setState(() {
      _isLoadingOrders = true;
      _ordersErrorMessage = null;
    });

    try {
      final orders = await _cartController.getStoreOrders();
      if (!mounted) return;
      setState(() {
        _storeOrders = orders;
        _isLoadingOrders = false;
        _hasLoadedOrders = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ordersErrorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoadingOrders = false;
      });
    }
  }

  Future<void> _refreshAll() async {
    final token = _auth.accessToken;
    await Future.wait([
      _loadStoreOrders(),
      if (token != null && token.isNotEmpty)
        _posController.loadTransactions(token: token),
      _productController.fetchCatalogProducts(forceRefresh: true),
    ]);
  }

  List<OrderModel> get _unprocessedOrders => _storeOrders
      .where((o) =>
          o.status == OrderStatus.pendingPayment ||
          o.status == OrderStatus.paid)
      .toList(growable: false);

  List<OrderModel> get _actionableOrders => _storeOrders
      .where((o) =>
          o.status == OrderStatus.pendingPayment ||
          o.status == OrderStatus.paid ||
          o.status == OrderStatus.processing)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    if (!_auth.isAuthenticated ||
        !RouteGuard.hasPermission(_auth.userRole, '/owner/dashboard')) {
      return const AccessDeniedPage(
        featureName: 'Ringkasan Omzet Toko',
        requiredRole: 'Pemilik Toko',
      );
    }

    final rawName = _auth.currentUser?.name.trim() ?? '';
    final ownerName = rawName.isNotEmpty ? rawName : 'Pemilik Toko';
    final greetingTitle = '${_greetingPrefix(DateTime.now())}, $ownerName';

    return ListenableBuilder(
      listenable: Listenable.merge([_auth, _productController, _posController]),
      builder: (context, _) {
        final lowStock = _productController.lowStockCount;
        final outOfStock = _productController.outOfStockCount;
        final totalWarning = lowStock + outOfStock;

        // Ambil daftar barang yang menipis atau habis secara dinamis
        final warningProducts = _productController.allProducts
            .where((p) => p.isLowStock || p.isOutOfStock)
            .toList();

        final unprocessedOrders = _unprocessedOrders;
        final actionableOrders = _actionableOrders;
        final paidCount =
            unprocessedOrders.where((o) => o.status == OrderStatus.paid).length;

        final isSalesLoading = _posController.isLoadingTransactions &&
            !_posController.hasLoadedTransactions &&
            _posController.todayTransactionCount == 0;
        final salesError = !_posController.hasLoadedTransactions &&
                _posController.todayTransactionCount == 0
            ? _posController.lastErrorMessage
            : null;

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: RefreshIndicator(
            onRefresh: _refreshAll,
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Header Ringkasan
                  OwnerHeader(
                    title: greetingTitle,
                    subtitle: 'Ringkasan toko hari ini',
                    settingsButtonKey: GuidedTourScope.keyOf(
                      context,
                      TourTargetId.ownerSettingsButton,
                    ),
                  ),

                  // Konten Ringkasan
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Tombol Buka Kasir (Navigasi Mandiri dengan Tombol Kembali / Phase 4)
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PosCashierPage(
                                  showBackButton: true,
                                ),
                              ),
                            );
                          },
                          icon:
                              const Icon(Icons.point_of_sale_rounded, size: 20),
                          label: const Text(
                            'Buka Kasir',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kartu Penjualan Hari Ini (Dinamis dari PosController)
                        Container(
                          key: GuidedTourScope.keyOf(
                            context,
                            TourTargetId.ownerSummarySalesCard,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Penjualan hari ini',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              if (isSalesLoading) ...[
                                const Row(
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Memuat transaksi hari ini...',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (salesError != null) ...[
                                const Text(
                                  'Gagal memuat penjualan hari ini',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.danger,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  salesError,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed: () {
                                    final token = _auth.accessToken;
                                    if (token != null && token.isNotEmpty) {
                                      _posController.loadTransactions(
                                          token: token);
                                    }
                                  },
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 16),
                                  label: const Text('Muat Ulang'),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 32),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                              ] else ...[
                                Text(
                                  _posController.formattedTodayTotalSales,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_posController.todayTransactionCount} transaksi selesai',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Kartu Kompak Panduan Penggunaan Pemilik Toko (Tepat setelah ringkasan utama, tidak menutupi Buka Kasir — TMG-88)
                        DashboardGuidedTourCard(
                          role: TourRole.owner,
                          onTap: () {
                            if (widget.onOpenGuidedTour != null) {
                              widget.onOpenGuidedTour!();
                            } else {
                              GuidedTourController().startManualReplay(
                                allowedShellRoles: const {TourRole.owner},
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 12),

                        // Dua Kolom: Stok Diperiksa & Pesanan
                        Row(
                          children: [
                            // Stok Perlu Diperiksa (Dinamis dari ProductController)
                            Expanded(
                              child: InkWell(
                                onTap: () =>
                                    widget.onNavigateToTab(1), // Tab 1: Barang
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Stok perlu diperiksa',
                                        style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '$totalWarning barang',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$lowStock menipis · $outOfStock habis',
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Pesanan Belum Diproses (Dinamis dari API store orders)
                            Expanded(
                              child: InkWell(
                                onTap: () =>
                                    widget.onNavigateToTab(2), // Tab 2: Pesanan
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  key: const ValueKey(
                                      'owner_unprocessed_orders_card'),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pesanan belum diproses',
                                        style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _isLoadingOrders && !_hasLoadedOrders
                                            ? 'Memuat...'
                                            : _ordersErrorMessage != null &&
                                                    !_hasLoadedOrders
                                                ? 'Gagal memuat'
                                                : '${unprocessedOrders.length} pesanan',
                                        style: TextStyle(
                                          fontSize:
                                              _ordersErrorMessage != null &&
                                                      !_hasLoadedOrders
                                                  ? 15
                                                  : 20,
                                          fontWeight: FontWeight.bold,
                                          color: _ordersErrorMessage != null &&
                                                  !_hasLoadedOrders
                                              ? AppColors.danger
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _isLoadingOrders && !_hasLoadedOrders
                                            ? 'Sinkronisasi pesanan...'
                                            : _ordersErrorMessage != null &&
                                                    !_hasLoadedOrders
                                                ? 'Ketuk untuk buka pesanan'
                                                : paidCount > 0
                                                    ? '$paidCount sudah dibayar'
                                                    : unprocessedOrders.isEmpty
                                                        ? 'Semua pesanan terproses'
                                                        : 'Menunggu pembayaran',
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Kartu Periksa Persediaan (Daftar Produk Menipis / Habis)
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Periksa persediaan',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),

                              if (warningProducts.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'Semua stok barang dalam kondisi aman (tersedia).',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              else
                                ...warningProducts.take(4).map((product) {
                                  final isOut = product.isOutOfStock;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${product.name} · ${product.unit}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isOut
                                                ? AppColors.dangerLight
                                                : AppColors.warningLight,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isOut
                                                ? 'Habis'
                                                : '${product.stock} tersisa',
                                            style: TextStyle(
                                              color: isOut
                                                  ? AppColors.dangerText
                                                  : AppColors.warningText,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),

                              const SizedBox(height: 6),

                              // Tombol Buka Barang & Stok
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () => widget
                                      .onNavigateToTab(1), // Tab 1: Barang
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(
                                        color: AppColors.primary),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                  ),
                                  child: const Text('Buka Barang & Stok'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kartu Pesanan Masuk (Live dari API store orders)
                        Container(
                          key: const ValueKey('owner_actionable_orders_card'),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    const Text(
                                      'Pesanan perlu ditangani',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          widget.onNavigateToTab(2),
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text('Lihat Semua'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (_isLoadingOrders && !_hasLoadedOrders)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Memuat daftar pesanan online...',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (_ordersErrorMessage != null &&
                                  !_hasLoadedOrders)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Gagal memuat pesanan: $_ordersErrorMessage',
                                      style: const TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextButton.icon(
                                      onPressed: _loadStoreOrders,
                                      icon: const Icon(Icons.refresh_rounded,
                                          size: 16),
                                      label: const Text('Muat Ulang'),
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                )
                              else if (actionableOrders.isEmpty)
                                const Text(
                                  'Belum ada pesanan online yang perlu ditangani saat ini.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                )
                              else
                                ...actionableOrders.take(3).map(
                                      (order) => InkWell(
                                        onTap: () => widget.onNavigateToTab(2),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 6),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${order.orderNumber} · ${order.buyerName}',
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textPrimary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 13,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      order
                                                          .formattedTotalAmount,
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textSecondary,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              OrderStatusBadge(
                                                status: order.status,
                                                deliveryType:
                                                    order.deliveryType,
                                                isCompact: true,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
