import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/store_model.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../controllers/store_controller.dart';

/// Dialog Nota / Struk Bukti Transaksi Kasir TOMUGO
class ReceiptDialog extends StatelessWidget {
  final TransactionModel transaction;

  const ReceiptDialog({super.key, required this.transaction});

  static Future<void> show(BuildContext context, TransactionModel transaction) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ReceiptDialog(transaction: transaction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      contentPadding: const EdgeInsets.all(24),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ikon Berhasil
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header Toko (tersinkronisasi dengan StoreController)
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
                        ? store.displayAddress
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
                    const Center(
                      child: Text(
                        'Mitra Resmi TOMUGO',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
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
            const SizedBox(height: 4),

            // Indikator Simulasi
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Nota Transaksi Kasir (POS)',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Divider(color: AppColors.border, thickness: 1),
            const SizedBox(height: 8),

            // Info Metadata
            _buildMetaRow('No. Transaksi', transaction.id),
            _buildMetaRow('Waktu', _formatDate(transaction.timestamp)),
            _buildMetaRow('Kasir', transaction.cashierName),
            _buildMetaRow(
              'Metode Pembayaran',
              transaction.paymentMethod.toLowerCase().contains('qris') ||
                      transaction.paymentMethod.toLowerCase().contains('online')
                  ? 'QRIS (Duitku)'
                  : 'Tunai',
            ),

            const SizedBox(height: 12),
            const Divider(color: AppColors.border, thickness: 1),
            const SizedBox(height: 8),

            // Rincian Item
            ...transaction.items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${item.quantity} × ${ProductModel.formatRupiah(item.product.sellingPrice)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      item.formattedSubtotal,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }),

            const Divider(color: AppColors.border, thickness: 1),
            const SizedBox(height: 8),

            // Total, Pembayaran, Kembalian
            _buildAmountRow('Total Belanja', transaction.formattedTotal,
                isBold: true, fontSize: 15),
            const SizedBox(height: 4),
            _buildAmountRow('Uang Diterima', transaction.formattedPaid),
            const SizedBox(height: 4),
            _buildAmountRow('Kembalian', transaction.formattedChange,
                isBold: true, color: AppColors.primary),

            const SizedBox(height: 20),

            // Tombol Selesai
            ElevatedButton(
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
                'Selesai',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(String label, String value,
      {bool isBold = false, double fontSize = 13, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$min';
  }
}
