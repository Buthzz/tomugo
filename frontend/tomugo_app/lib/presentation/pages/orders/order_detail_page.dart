import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/router/route_guard.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/auth_user_model.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/store_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/store_controller.dart';
import '../auth/access_denied_page.dart';
import '../checkout/payment_instruction_page.dart';
import '../home/widgets/product_thumbnail.dart';
import 'widgets/order_invoice_dialog.dart';
import 'widgets/waybill_form_dialog.dart';

/// Halaman Detail Pesanan Belanja Pembeli (TMG-118 Frame 06 / SRS Bab 3.1)
class OrderDetailPage extends StatefulWidget {
  final OrderModel order;

  const OrderDetailPage({
    super.key,
    required this.order,
  });

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late OrderModel _order;
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    final auth = AuthController();
    if (auth.isAuthenticated &&
        RouteGuard.hasPermission(auth.userRole, '/order-detail')) {
      _refreshOrder();
    }
  }

  @override
  void didUpdateWidget(covariant OrderDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.status != widget.order.status ||
        oldWidget.order != widget.order) {
      setState(() {
        _order = widget.order;
      });
      _refreshOrder();
    }
  }

  Future<void> _refreshOrder() async {
    try {
      final fresh = await CartController().getOrderById(_order.id);
      if (fresh != null && mounted) {
        setState(() => _order = fresh);
      }
    } catch (_) {}
  }

  bool get _isPendingPayment => _order.status == OrderStatus.pendingPayment;

  bool get _canViewCourierWaybill {
    final auth = AuthController();
    final role = auth.userRole;
    if (role == UserRole.cashier ||
        role == UserRole.owner ||
        role == UserRole.admin) {
      return true;
    }
    final uid = auth.currentUser?.id ?? '';
    return _order.buyerId.isEmpty || uid.isEmpty || _order.buyerId == uid;
  }

  void _copyToClipboard(String value, String successMessage) {
    Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(successMessage),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _openWaybillForm() async {
    final updated = await WaybillFormDialog.show(context, order: _order);
    if (updated == null || !mounted) return;
    setState(() => _order = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Nomor resi #${updated.waybillNumber ?? ''} tersimpan. Status pesanan kini Dikirim.',
        ),
        backgroundColor: AppColors.success,
      ),
    );
    await _refreshOrder();
  }

  Future<void> _showCourierTrackingDialog() async {
    final url = _order.courierTrackingUrl;
    _copyToClipboard(
      url,
      'Tautan situs pelacakan kurir disalin ke clipboard.',
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.open_in_browser_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Situs Pelacakan Kurir',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Buka tautan berikut di browser untuk melacak resi ${_order.waybillNumber ?? ''}:',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Salin Tautan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _mutateStatus(
    OrderStatus targetStatus, {
    required String actionTitle,
    required String message,
  }) async {
    if (_isMutating) return;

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

    setState(() => _isMutating = true);

    try {
      final updated = await CartController().updateOrderStatus(
        _order.id,
        targetStatus,
      );
      if (updated != null && mounted) {
        setState(() => _order = updated);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Status pesanan berhasil diperbarui menjadi ${targetStatus.label}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      await _refreshOrder();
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
        setState(() => _isMutating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/order-detail')) {
      return const AccessDeniedPage(
        featureName: 'Detail Pesanan',
        requiredRole: 'Akun Terdaftar (Pembeli / Kasir / Pemilik)',
      );
    }
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('order_detail_back_button'),
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header Card
            _buildStatusCard(),
            const SizedBox(height: 16),

            // Informasi Pengantaran / Pengambilan
            _buildDeliveryCard(),
            const SizedBox(height: 16),

            // Daftar Barang yang Dipesan
            _buildItemsCard(),
            const SizedBox(height: 16),

            // Rincian Pembayaran
            _buildPaymentSummaryCard(),
            const SizedBox(height: 16),

            // Faktur & Kuitansi Pembayaran (TMG-118 / TMG-63)
            _buildInvoiceActionsCard(),
            const SizedBox(height: 20),

            // Operasional Kasir & Toko (Jika Pengguna adalah Kasir/Owner)
            _buildStaffOperationsCard(),

            // Tindakan Khusus Pembeli
            _buildBuyerActions(),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const ValueKey('back_to_catalog_btn'),
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Kembali ke Beranda Belanja',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (_order.status) {
      case OrderStatus.paid:
      case OrderStatus.processing:
        bgColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF15803D);
        icon = Icons.inventory_2_outlined;
        break;
      case OrderStatus.shipped:
        bgColor = const Color(0xFFE0F2FE);
        textColor = const Color(0xFF0284C7);
        icon = Icons.moped_rounded;
        break;
      case OrderStatus.delivered:
        bgColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF15803D);
        icon = Icons.check_circle_rounded;
        break;
      case OrderStatus.cancelled:
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFDC2626);
        icon = Icons.cancel_outlined;
        break;
      case OrderStatus.pendingPayment:
        bgColor = const Color(0xFFFFF7ED);
        textColor = const Color(0xFFC2410C);
        icon = Icons.schedule_rounded;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Nomor Pesanan: #${_order.orderNumber}',
                  key: const ValueKey('order_detail_number_text'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: textColor),
                    const SizedBox(width: 4),
                    Text(
                      _order.status.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Waktu Pemesanan: ${_formatDate(_order.createdAt)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          if (_order.isSimulated) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Mode Simulasi',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeliveryCard() {
    final isPickup = _order.deliveryType == 'pickup';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPickup
                    ? Icons.storefront_rounded
                    : Icons.local_shipping_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPickup ? 'Metode Pengambilan' : 'Informasi Pengantaran',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          if (isPickup) ...[
            Builder(
              builder: (context) {
                final storeCtrl = StoreController();
                final store = storeCtrl.store;
                final useLiveStore = storeCtrl.hasSyncedFromServer &&
                    store.name.trim().isNotEmpty;
                final storeName = useLiveStore
                    ? store.name.trim()
                    : StoreModel.defaultStoreName;
                final storeAddress =
                    useLiveStore && store.address.trim().isNotEmpty
                        ? store.displayAddress
                        : StoreModel.defaultStoreAddress;
                final storeHours =
                    useLiveStore && store.operatingHours.trim().isNotEmpty
                        ? store.operatingHours.trim()
                        : '${StoreModel.defaultOperatingHours} (Setiap Hari)';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ambil Sendiri di $storeName',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      storeAddress,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jam Operasional: $storeHours',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );
              },
            ),
          ] else ...[
            Text(
              '${_order.buyerName} • ${_order.buyerPhone}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _order.shippingAddress,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            if (_order.deliveryType == 'courier' && _canViewCourierWaybill) ...[
              const SizedBox(height: 12),
              _buildWaybillSection(),
            ],
          ],
          if (_order.notes != null && _order.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.note_alt_outlined,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Catatan: ${_order.notes!.trim()}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWaybillSection() {
    final hasWaybill = _order.hasWaybill;
    final waybillStatus = _order.effectiveWaybillStatusLabel;
    final courierLabel = (_order.courierName ?? '').trim().isNotEmpty
        ? _order.courierName!.trim()
        : (_order.courierCode ?? '').trim().isNotEmpty
            ? _order.courierCode!.trim().toUpperCase()
            : 'Kurir Ekspedisi';

    return Container(
      key: const ValueKey('order_waybill_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasWaybill ? const Color(0xFFF0F9FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasWaybill
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Resi Pengiriman ($courierLabel)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hasWaybill
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  waybillStatus,
                  key: const ValueKey('order_waybill_status_label'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: hasWaybill
                        ? const Color(0xFF15803D)
                        : const Color(0xFFC2410C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasWaybill) ...[
            SelectableText(
              _order.waybillNumber!,
              key: const ValueKey('order_waybill_number_text'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('copy_waybill_button'),
                    onPressed: () => _copyToClipboard(
                      _order.waybillNumber!,
                      'Nomor resi disalin ke clipboard.',
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text(
                      'Salin Nomor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    key: const ValueKey('open_courier_site_button'),
                    onPressed: _showCourierTrackingDialog,
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text(
                      'Buka Situs Kurir',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const Text(
              'Belum dikirim — nomor resi akan muncul setelah kasir memproses pengiriman kurir.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_bag_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daftar Barang (${_order.totalQuantity} Item)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          for (final item in _order.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: ProductThumbnail(
                      product: item.product,
                      fallbackIconSize: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.quantity} ${item.product.unit} x ${item.product.formattedSellingPrice}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    item.formattedSubtotal,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Rincian Pembayaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          _buildRow('Metode Pembayaran', _order.paymentMethod.toUpperCase()),
          const SizedBox(height: 6),
          _buildRow('Subtotal Belanja', _order.formattedSubtotal),
          const SizedBox(height: 6),
          _buildRow(
            _order.courierName != null && _order.courierName!.trim().isNotEmpty
                ? 'Ongkos Kirim (${_order.courierName!.trim()})'
                : 'Ongkos Kirim',
            _order.formattedShippingCost,
          ),
          if (_order.discount > 0) ...[
            const SizedBox(height: 6),
            _buildRow(
              'Diskon',
              '-${ProductModel.formatRupiah(_order.discount)}',
            ),
          ],
          if (_order.otherFee > 0) ...[
            const SizedBox(height: 6),
            _buildRow(
              'Biaya Lainnya',
              ProductModel.formatRupiah(_order.otherFee),
            ),
          ],
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Total Pembayaran',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                _order.formattedTotalAmount,
                key: const ValueKey('order_detail_total_amount'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} WIB';
  }

  Widget _buildInvoiceActionsCard() {
    final isPaid = _order.status != OrderStatus.pendingPayment &&
        _order.status != OrderStatus.cancelled;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.description_outlined,
                  size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Dokumen Transaksi',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('view_invoice_button'),
                  onPressed: () {
                    OrderInvoiceDialog.show(
                      context,
                      order: _order,
                      isReceipt: false,
                    );
                  },
                  icon: const Icon(Icons.receipt_outlined, size: 16),
                  label: const Text('Faktur Belanja'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('view_receipt_button'),
                  onPressed: () {
                    OrderInvoiceDialog.show(
                      context,
                      order: _order,
                      isReceipt: true,
                    );
                  },
                  icon: Icon(
                    isPaid
                        ? Icons.verified_outlined
                        : Icons.lock_clock_outlined,
                    size: 16,
                  ),
                  label: Text(isPaid ? 'Kuitansi Sah' : 'Kuitansi (Menunggu)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isPaid
                        ? const Color(0xFF15803D)
                        : AppColors.textSecondary,
                    side: BorderSide(
                      color:
                          isPaid ? const Color(0xFF15803D) : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBuyerActions() {
    final auth = AuthController();
    final role = auth.userRole;
    final isBuyer = auth.isAuthenticated && role == UserRole.buyer;

    if (!isBuyer) return const SizedBox.shrink();

    return Column(
      children: [
        if (_isPendingPayment) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('continue_payment_button'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PaymentInstructionPage(order: _order),
                  ),
                );
              },
              icon: const Icon(Icons.payment_rounded, size: 18),
              label: const Text(
                'Lanjutkan Pembayaran Sekarang',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                ),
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
          const SizedBox(height: 12),
        ],
        if (_order.status == OrderStatus.shipped) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('buyer_confirm_delivery_button'),
              onPressed: _isMutating
                  ? null
                  : () => _mutateStatus(
                        OrderStatus.delivered,
                        actionTitle: 'Konfirmasi Penerimaan Barang',
                        message:
                            'Apakah Anda telah menerima seluruh barang pesanan ini dengan kondisi baik?',
                      ),
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text(
                'Konfirmasi Pesanan Diterima',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildStaffOperationsCard() {
    final role = AuthController().userRole;
    final isStaff = role == UserRole.cashier ||
        role == UserRole.owner ||
        role == UserRole.admin;

    if (!isStaff) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Operasional Kasir & Toko',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Perbarui status pesanan sesuai alur operasional',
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
          const SizedBox(height: 14),
          _buildStaffButtons(),
          if (_order.deliveryType == 'courier' &&
              (_order.status == OrderStatus.paid ||
                  _order.status == OrderStatus.processing ||
                  _order.status == OrderStatus.shipped)) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('staff_waybill_button'),
                onPressed: _isMutating ? null : _openWaybillForm,
                icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: Text(
                  _order.hasWaybill ? 'Ubah Nomor Resi' : 'Catat Nomor Resi',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 11),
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

  Widget _buildStaffButtons() {
    if (_isMutating) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    switch (_order.status) {
      case OrderStatus.pendingPayment:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('staff_cancel_order_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.cancelled,
                  actionTitle: 'Batalkan Pesanan',
                  message:
                      'Apakah Anda yakin ingin membatalkan pesanan #${_order.orderNumber}?',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Batalkan'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                key: const ValueKey('staff_confirm_payment_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.paid,
                  actionTitle: 'Konfirmasi Pembayaran',
                  message:
                      'Konfirmasi bahwa pembayaran untuk #${_order.orderNumber} telah diterima?',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Konfirmasi Bayar'),
              ),
            ),
          ],
        );

      case OrderStatus.paid:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('staff_cancel_paid_order_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.cancelled,
                  actionTitle: 'Batalkan Pesanan',
                  message:
                      'Apakah Anda yakin ingin membatalkan pesanan #${_order.orderNumber}?',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Batalkan'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                key: const ValueKey('staff_process_order_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.processing,
                  actionTitle: 'Proses Pesanan',
                  message:
                      'Mulai siapkan dan kemas barang untuk pesanan #${_order.orderNumber}?',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Proses & Kemas'),
              ),
            ),
          ],
        );

      case OrderStatus.processing:
        final isPickup = _order.deliveryType == 'pickup';
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('staff_cancel_processing_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.cancelled,
                  actionTitle: 'Batalkan Pesanan',
                  message:
                      'Apakah Anda yakin ingin membatalkan pesanan #${_order.orderNumber}?',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Batalkan'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                key: const ValueKey('staff_ship_order_btn'),
                onPressed: () => _mutateStatus(
                  OrderStatus.shipped,
                  actionTitle:
                      isPickup ? 'Pesanan Siap Diambil' : 'Kirim Pesanan',
                  message: isPickup
                      ? 'Tandai pesanan #${_order.orderNumber} siap diambil pembeli di toko?'
                      : 'Serahkan pesanan #${_order.orderNumber} ke kurir untuk pengantaran?',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(isPickup ? 'Siap Diambil' : 'Kirim Pesanan'),
              ),
            ),
          ],
        );

      case OrderStatus.shipped:
        final isPickup = _order.deliveryType == 'pickup';
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const ValueKey('staff_complete_order_btn'),
            onPressed: () => _mutateStatus(
              OrderStatus.delivered,
              actionTitle: 'Selesaikan Pesanan',
              message: isPickup
                  ? 'Konfirmasi pembeli telah mengambil pesanan #${_order.orderNumber}?'
                  : 'Konfirmasi pesanan #${_order.orderNumber} telah sampai di tujuan?',
            ),
            icon: const Icon(Icons.check_circle_rounded, size: 18),
            label: Text(isPickup
                ? 'Konfirmasi Sudah Diambil (Selesai)'
                : 'Konfirmasi Selesai Diantar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        );

      case OrderStatus.delivered:
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 18, color: Color(0xFF047857)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pesanan telah selesai dan barang sudah diterima pembeli.',
                  style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF047857),
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );

      case OrderStatus.cancelled:
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(Icons.cancel_outlined, size: 18, color: Color(0xFFB91C1C)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pesanan ini telah dibatalkan.',
                  style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
    }
  }
}
