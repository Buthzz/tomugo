import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../../../data/models/order_model.dart';
import '../../../../data/repositories/order_repository_impl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../widgets/guided_tour_scope.dart';
import '../../widgets/order_status_badge.dart';
import '../auth/access_denied_page.dart';
import '../orders/order_detail_page.dart';
import '../orders/widgets/waybill_form_dialog.dart';
import 'widgets/owner_header.dart';

/// Halaman Pengelolaan Pesanan Toko bagi Kasir dan Pemilik Toko (TMG-59)
class StoreOrdersPage extends StatefulWidget {
  final bool showBackButton;
  final Listenable? refreshTrigger;

  const StoreOrdersPage({
    super.key,
    this.showBackButton = false,
    this.refreshTrigger,
  });

  @override
  State<StoreOrdersPage> createState() => _StoreOrdersPageState();
}

class _StoreOrdersPageState extends State<StoreOrdersPage> {
  final _cartController = CartController();
  final _searchController = TextEditingController();

  List<OrderModel> _orders = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  bool _isMutatingStatus = false;
  String? _mutatingOrderId;

  final List<String> _filters = [
    'Semua',
    'Perlu Diproses',
    'Perlu Diantar Desa',
    'Sedang Diproses',
    'Siap / Diantar',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_onExternalRefreshRequested);
    final auth = AuthController();
    if (auth.isAuthenticated &&
        RouteGuard.hasPermission(auth.userRole, '/store-orders')) {
      _loadOrders();
    } else {
      _isLoading = false;
    }
  }

  @override
  void didUpdateWidget(covariant StoreOrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_onExternalRefreshRequested);
      widget.refreshTrigger?.addListener(_onExternalRefreshRequested);
    }
  }

  void _onExternalRefreshRequested() {
    if (!mounted) return;
    final auth = AuthController();
    if (auth.isAuthenticated &&
        RouteGuard.hasPermission(auth.userRole, '/store-orders') &&
        !_isLoading) {
      _loadOrders();
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_onExternalRefreshRequested);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String? statusParam;
      bool? deliveryOnlyParam;

      switch (_selectedFilter) {
        case 'Perlu Diproses':
          // Frontend will filter for pending_payment or paid
          break;
        case 'Perlu Diantar Desa':
          deliveryOnlyParam = true;
          break;
        case 'Sedang Diproses':
          statusParam = 'processing';
          break;
        case 'Siap / Diantar':
          statusParam = 'shipped';
          break;
        case 'Selesai':
          statusParam = 'delivered';
          break;
        case 'Dibatalkan':
          statusParam = 'cancelled';
          break;
        default:
          break;
      }

      final orders = await _cartController.getStoreOrders(
        status: statusParam,
        deliveryOnly: deliveryOnlyParam,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );

      if (mounted) {
        setState(() {
          _orders = orders;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  List<OrderModel> get _filteredOrders {
    var list = _orders;

    if (_selectedFilter == 'Perlu Diproses') {
      list = list
          .where((o) =>
              o.status == OrderStatus.pendingPayment ||
              o.status == OrderStatus.paid)
          .toList();
    } else if (_selectedFilter == 'Perlu Diantar Desa') {
      list = list
          .where((o) =>
              o.deliveryType == 'store_delivery' &&
              o.status != OrderStatus.delivered &&
              o.status != OrderStatus.cancelled)
          .toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list
          .where((o) =>
              o.orderNumber.toLowerCase().contains(q) ||
              o.buyerName.toLowerCase().contains(q) ||
              o.buyerPhone.toLowerCase().contains(q))
          .toList();
    }

    return list;
  }

  Future<void> _confirmAndUpdateStatus({
    required OrderModel order,
    required OrderStatus targetStatus,
    required String actionTitle,
    required String message,
  }) async {
    if (_isMutatingStatus) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(actionTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(message, style: const TextStyle(fontSize: 13.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isMutatingStatus = true;
      _mutatingOrderId = order.id;
    });

    try {
      await _cartController.updateOrderStatus(order.id, targetStatus);

      String successMessage =
          'Status pesanan ${order.orderNumber} berhasil diperbarui.';
      Color snackColor = AppColors.success;

      // Untuk pesanan kurir ekspedisi yang baru di-ACC (paid -> processing),
      // otomatis teruskan booking kurir & resi ke Biteship agar tercatat di dashboard.
      if (order.deliveryType == 'courier' &&
          targetStatus == OrderStatus.processing &&
          !order.hasWaybill &&
          _cartController.orderRepository is OrderRepositoryImpl) {
        try {
          final booked = await _cartController.bookCourierShipment(
            orderId: order.id,
            courierCode: order.courierCode,
          );
          final awb = booked?.waybillNumber?.trim() ?? '';
          successMessage = awb.isNotEmpty
              ? 'Pesanan ${order.orderNumber} di-ACC & resi Biteship terbit: $awb'
              : 'Pesanan ${order.orderNumber} di-ACC & diteruskan ke Biteship.';
        } catch (bookErr) {
          successMessage =
              'Pesanan diproses, tetapi booking Biteship gagal: ${bookErr.toString().replaceFirst('Exception: ', '')}. Gunakan tombol Booking Kurir.';
          snackColor = Colors.orange.shade800;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: snackColor,
          ),
        );
      }
      await _loadOrders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Gagal memperbarui status: ${e.toString().replaceFirst('Exception: ', '')}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMutatingStatus = false;
          _mutatingOrderId = null;
        });
      }
    }
  }

  Future<void> _openWaybillModal(OrderModel order) async {
    final updated = await WaybillFormDialog.show(
      context,
      order: order,
      cartController: _cartController,
    );
    if (updated == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Nomor resi pesanan ${updated.orderNumber} tersimpan (${updated.waybillNumber ?? ''}). Status kini Dikirim.',
        ),
        backgroundColor: AppColors.success,
      ),
    );
    await _loadOrders();
  }

  Future<void> _bookBiteshipCourier(OrderModel order) async {
    setState(() => _isMutatingStatus = true);
    try {
      final updated = await _cartController.bookCourierShipment(
        orderId: order.id,
        courierCode: order.courierCode,
      );
      if (mounted) {
        final awb = updated?.waybillNumber ?? '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              awb.isNotEmpty
                  ? 'Booking Biteship berhasil! Resi: $awb'
                  : 'Booking kurir Biteship berhasil diproses.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
      await _loadOrders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal booking Biteship: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isMutatingStatus = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    final role = auth.userRole;
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(role, '/store-orders')) {
      return const AccessDeniedPage(
        featureName: 'Pesanan Masuk Toko',
        requiredRole: 'Kasir / Pemilik Toko',
      );
    }

    final isCashier = role == UserRole.cashier;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          // Header Toko
          SliverToBoxAdapter(
            child: OwnerHeader(
              title: 'Pesanan Masuk',
              subtitle: isCashier
                  ? 'Toko Muttoyah · Manajemen pesanan masuk konsumen'
                  : 'Toko Muttoyah · Pemenuhan & status pesanan online',
              showBackButton: widget.showBackButton,
              showSettingsButton: !widget.showBackButton,
            ),
          ),

          // Area Pencarian & Filter Kategori
          SliverToBoxAdapter(
            child: Container(
              key: GuidedTourScope.keyOf(
                context,
                TourTargetId.ownerOrdersSection,
              ),
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  // Input Pencarian
                  TextField(
                    key: const ValueKey('store_order_search_field'),
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() => _searchQuery = val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari no. pesanan atau nama pembeli...',
                      hintStyle: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search,
                          size: 20, color: AppColors.textSecondary),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      filled: true,
                      fillColor: AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Chips Filter Kategori
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          ChoiceChip(
                            key: ValueKey('store_order_filter_${_filters[i]}'),
                            label: Text(
                              _filters[i],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedFilter == _filters[i]
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: _selectedFilter == _filters[i]
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            selected: _selectedFilter == _filters[i],
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: _selectedFilter == _filters[i]
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedFilter = _filters[i]);
                                _loadOrders();
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Daftar Pesanan
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 54, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadOrders,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final orders = _filteredOrders;

    if (orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadOrders,
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Tidak ada pesanan masuk',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedFilter == 'Semua'
                        ? 'Pesanan online dari pembeli akan muncul di sini.'
                        : 'Tidak ada pesanan dengan filter "$_selectedFilter".',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return _buildOrderCard(order);
        },
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    String deliveryBadgeText;
    IconData deliveryIcon;
    Color deliveryColor;

    switch (order.deliveryType) {
      case 'store_delivery':
        deliveryBadgeText = 'Kurir Toko (Satu Desa)';
        deliveryIcon = Icons.moped_rounded;
        deliveryColor = const Color(0xFF0284C7);
        break;
      case 'courier':
        deliveryBadgeText = 'Kurir Ekspedisi';
        deliveryIcon = Icons.local_shipping_rounded;
        deliveryColor = const Color(0xFF7C3AED);
        break;
      case 'pickup':
      default:
        deliveryBadgeText = 'Ambil di Toko';
        deliveryIcon = Icons.storefront_rounded;
        deliveryColor = const Color(0xFFD97706);
        break;
    }

    return Card(
      key: ValueKey('store_order_card_${order.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => OrderDetailPage(order: order),
            ),
          );
          _loadOrders();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Kartu: No Pesanan & Delivery Type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: deliveryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(deliveryIcon, size: 12, color: deliveryColor),
                        const SizedBox(width: 4),
                        Text(
                          deliveryBadgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: deliveryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Detail Pembeli
              Row(
                children: [
                  const Icon(Icons.person_outline,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      order.buyerName.isNotEmpty ? order.buyerName : 'Pembeli',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (order.buyerPhone.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      '(${order.buyerPhone})',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              if (order.shippingAddress.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.shippingAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 8),
              // Ringkasan Barang
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  order.summaryText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (order.deliveryType == 'courier') ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: order.hasWaybill
                        ? const Color(0xFFF0F9FF)
                        : const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: order.hasWaybill
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : const Color(0xFFFDBA74),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        size: 15,
                        color: order.hasWaybill
                            ? AppColors.primary
                            : const Color(0xFFC2410C),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.hasWaybill
                              ? 'Resi${(order.courierName ?? '').isNotEmpty ? ' (${order.courierName})' : ''}: ${order.waybillNumber}'
                              : 'Resi: Belum dikirim',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: order.hasWaybill
                                ? AppColors.primaryDark
                                : const Color(0xFFC2410C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),
              // Footer Kartu: Status Badge & Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: OrderStatusBadge(
                      status: order.status,
                      deliveryType: order.deliveryType,
                      isCompact: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Total Belanja',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.textSecondary),
                      ),
                      Text(
                        order.formattedTotalAmount,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Tombol Aksi Cepat Sesuai Status
              _buildQuickActionButtons(order),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButtons(OrderModel order) {
    if (order.status == OrderStatus.delivered ||
        order.status == OrderStatus.cancelled) {
      return const SizedBox.shrink();
    }

    Widget actionButton;

    switch (order.status) {
      case OrderStatus.pendingPayment:
        actionButton = ElevatedButton.icon(
          key: ValueKey('quick_confirm_payment_${order.id}'),
          onPressed: _isMutatingStatus
              ? null
              : () => _confirmAndUpdateStatus(
                    order: order,
                    targetStatus: OrderStatus.paid,
                    actionTitle: 'Konfirmasi Pembayaran Diterima',
                    message:
                        'Apakah pembayaran untuk pesanan ${order.orderNumber} telah diterima?',
                  ),
          icon: const Icon(Icons.payments_rounded, size: 16),
          label: const Text('Konfirmasi Pembayaran'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF16A34A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        break;

      case OrderStatus.paid:
        actionButton = ElevatedButton.icon(
          key: ValueKey('quick_process_order_${order.id}'),
          onPressed: _isMutatingStatus
              ? null
              : () => _confirmAndUpdateStatus(
                    order: order,
                    targetStatus: OrderStatus.processing,
                    actionTitle: 'Proses Pesanan',
                    message:
                        'Mulai siapkan dan kemas produk untuk pesanan ${order.orderNumber}?',
                  ),
          icon: const Icon(Icons.inventory_2_outlined, size: 16),
          label: const Text('Proses & Kemas'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        break;

      case OrderStatus.processing:
        final isPickup = order.deliveryType == 'pickup';
        final isUpdatingThis =
            _isMutatingStatus && _mutatingOrderId == order.id;
        actionButton = ElevatedButton.icon(
          key: ValueKey('quick_ship_order_${order.id}'),
          onPressed: _isMutatingStatus
              ? null
              : () => _confirmAndUpdateStatus(
                    order: order,
                    targetStatus: OrderStatus.shipped,
                    actionTitle:
                        isPickup ? 'Pesanan Siap Diambil' : 'Kirim Pesanan',
                    message: isPickup
                        ? 'Tandai pesanan ${order.orderNumber} telah siap untuk diambil pembeli di toko?'
                        : 'Serahkan pesanan ${order.orderNumber} ke kurir untuk diantar ke pembeli?',
                  ),
          icon: isUpdatingThis
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  isPickup ? Icons.storefront_rounded : Icons.moped_rounded,
                  size: 16,
                ),
          label: Text(
            isUpdatingThis
                ? 'Memproses...'
                : (isPickup ? 'Tandai Siap Diambil' : 'Kirim / Antar Pesanan'),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0284C7),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        break;

      case OrderStatus.shipped:
        final isPickup = order.deliveryType == 'pickup';
        actionButton = ElevatedButton.icon(
          key: ValueKey('quick_complete_order_${order.id}'),
          onPressed: _isMutatingStatus
              ? null
              : () => _confirmAndUpdateStatus(
                    order: order,
                    targetStatus: OrderStatus.delivered,
                    actionTitle: 'Selesaikan Pesanan',
                    message: isPickup
                        ? 'Konfirmasi bahwa pembeli telah mengambil pesanan ${order.orderNumber} di toko?'
                        : 'Konfirmasi bahwa pesanan ${order.orderNumber} telah sampai di tangan pembeli?',
                  ),
          icon: const Icon(Icons.check_circle_rounded, size: 16),
          label: const Text('Selesaikan Pesanan'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF059669),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        break;

      default:
        return const SizedBox.shrink();
    }

    final showWaybillAction = order.deliveryType == 'courier' &&
        (order.status == OrderStatus.paid ||
            order.status == OrderStatus.processing ||
            order.status == OrderStatus.shipped);
    final showBiteshipBooking = order.deliveryType == 'courier' &&
        !order.hasWaybill &&
        (order.status == OrderStatus.paid ||
            order.status == OrderStatus.processing);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: actionButton,
          ),
          if (showBiteshipBooking) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: ValueKey('quick_book_biteship_${order.id}'),
                onPressed: _isMutatingStatus
                    ? null
                    : () => _bookBiteshipCourier(order),
                icon: const Icon(Icons.local_shipping_outlined, size: 16),
                label: const Text('Booking Kurir & Resi (Biteship)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0369A1),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
          if (showWaybillAction) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: ValueKey('quick_waybill_order_${order.id}'),
                onPressed:
                    _isMutatingStatus ? null : () => _openWaybillModal(order),
                icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                label: Text(
                  order.hasWaybill ? 'Ubah Nomor Resi' : 'Catat Nomor Resi',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
