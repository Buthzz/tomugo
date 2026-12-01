import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/order_model.dart';
import '../../../../data/models/store_model.dart';
import '../../../controllers/store_controller.dart';

/// Dialog Faktur (Invoice) dan Kuitansi Pembayaran Resmi Belanja Online TOMUGO (TMG-118 / TMG-63)
class OrderInvoiceDialog extends StatelessWidget {
  final OrderModel order;
  final bool
      isReceipt; // true: Kuitansi Pembayaran Lunas; false: Faktur Tagihan (Invoice)

  const OrderInvoiceDialog({
    super.key,
    required this.order,
    this.isReceipt = false,
  });

  static Future<void> show(
    BuildContext context, {
    required OrderModel order,
    bool isReceipt = false,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => OrderInvoiceDialog(
        order: order,
        isReceipt: isReceipt,
      ),
    );
  }

  bool get _isPaid =>
      order.status != OrderStatus.pendingPayment &&
      order.status != OrderStatus.cancelled;

  @override
  Widget build(BuildContext context) {
    final title =
        isReceipt ? 'KUITANSI PEMBAYARAN' : 'FAKTUR PEMESANAN (INVOICE)';
    final subtitle = isReceipt
        ? 'Bukti Pelunasan Transaksi Sah'
        : 'Rincian Tagihan Belanja Online';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: Colors.white,
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Toko
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isReceipt
                        ? (_isPaid
                            ? AppColors.successLight
                            : const Color(0xFFFFF7ED))
                        : AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isReceipt
                        ? (_isPaid
                            ? Icons.verified_rounded
                            : Icons.hourglass_top_rounded)
                        : Icons.receipt_long_rounded,
                    color: isReceipt
                        ? (_isPaid
                            ? AppColors.success
                            : const Color(0xFFC2410C))
                        : AppColors.primary,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final storeCtrl = StoreController();
                  final store = storeCtrl.store;
                  final useLiveStore = storeCtrl.hasSyncedFromServer &&
                      store.name.trim().isNotEmpty;
                  final storeName = (useLiveStore
                          ? store.name.trim()
                          : StoreModel.defaultStoreName)
                      .toUpperCase();
                  final storeAddress =
                      useLiveStore && store.address.trim().isNotEmpty
                          ? store.address.trim()
                          : StoreModel.defaultStoreAddress;
                  return Column(
                    children: [
                      Center(
                        child: Text(
                          storeName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Center(
                        child: Text(
                          storeAddress,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Divider(color: AppColors.border, thickness: 1),
              const SizedBox(height: 8),

              // Metadata Transaksi
              _buildMetaRow('No. Pesanan', order.orderNumber),
              _buildMetaRow('ID Pesanan', order.id),
              _buildMetaRow('Tanggal', _formatDate(order.createdAt)),
              _buildMetaRow('Nama Pembeli',
                  order.buyerName.isNotEmpty ? order.buyerName : '-'),
              _buildMetaRow('No. Telepon',
                  order.buyerPhone.isNotEmpty ? order.buyerPhone : '-'),
              _buildMetaRow(
                  'Metode Pengiriman', _deliveryLabel(order.deliveryType)),
              if (order.shippingAddress.isNotEmpty)
                _buildMetaRow('Alamat Pengantaran', order.shippingAddress),
              _buildMetaRow(
                  'Metode Pembayaran', order.paymentMethod.toUpperCase()),

              const SizedBox(height: 10),
              const Divider(color: AppColors.border, thickness: 1),
              const SizedBox(height: 8),

              // Daftar Barang
              const Text(
                'Rincian Barang:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              if (order.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    order.summaryText,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                )
              else
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.product.name} x${item.quantity}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          item.formattedSubtotal,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 10),
              const Divider(color: AppColors.border, thickness: 1),
              const SizedBox(height: 8),

              // Ringkasan Pembayaran
              _buildMetaRow('Subtotal Belanja', order.formattedSubtotal),
              _buildMetaRow('Ongkos Kirim', order.formattedShippingCost),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL TAGIHAN',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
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

              const SizedBox(height: 12),
              // Status Pelunasan Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isPaid
                      ? AppColors.successLight
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        _isPaid ? AppColors.success : const Color(0xFFF97316),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isPaid
                          ? Icons.check_circle_rounded
                          : Icons.pending_rounded,
                      size: 20,
                      color:
                          _isPaid ? AppColors.success : const Color(0xFFC2410C),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isPaid
                                ? 'STATUS: LUNAS'
                                : 'STATUS: MENUNGGU PEMBAYARAN',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _isPaid
                                  ? AppColors.success
                                  : const Color(0xFFC2410C),
                            ),
                          ),
                          Text(
                            _isPaid
                                ? 'Pembayaran telah diverifikasi oleh sistem / kasir.'
                                : 'Kuitansi sah berlaku otomatis setelah pelunasan diverifikasi.',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: _isPaid
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF9A3412),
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
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            key: const ValueKey('invoice_dialog_close_button'),
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Tutup',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Text(': ',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _deliveryLabel(String type) {
    switch (type) {
      case 'store_delivery':
        return 'Kurir Toko (Satu Desa)';
      case 'courier':
        return 'Kurir Ekspedisi';
      case 'pickup':
      default:
        return 'Ambil di Toko';
    }
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute WIB';
  }
}
