import 'package:flutter/material.dart';
import '../../data/models/order_model.dart';

/// Lencana status pesanan terpadu untuk Pembeli, Kasir, dan Pemilik Toko
/// Memastikan representasi status visual konsisten di seluruh aplikasi (TMG-118 / TMG-59).
class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  final String deliveryType;
  final bool isCompact;

  const OrderStatusBadge({
    super.key,
    required this.status,
    this.deliveryType = 'pickup',
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;
    String label;

    switch (status) {
      case OrderStatus.pendingPayment:
        bgColor = const Color(0xFFFFF7ED); // Orange 50
        borderColor = const Color(0xFFFFEDD5); // Orange 100
        textColor = const Color(0xFFC2410C); // Orange 700
        icon = Icons.schedule_rounded;
        label = 'Menunggu Pembayaran';
        break;
      case OrderStatus.paid:
        bgColor = const Color(0xFFDCFCE7); // Green 50
        borderColor = const Color(0xFFBBF7D0); // Green 200
        textColor = const Color(0xFF15803D); // Green 700
        icon = Icons.payments_rounded;
        label = 'Pembayaran Diterima';
        break;
      case OrderStatus.processing:
        bgColor = const Color(0xFFEFF6FF); // Blue 50
        borderColor = const Color(0xFFDBEAFE); // Blue 200
        textColor = const Color(0xFF1D4ED8); // Blue 700
        icon = Icons.inventory_2_outlined;
        label = 'Sedang Diproses';
        break;
      case OrderStatus.shipped:
        bgColor = const Color(0xFFE0F2FE); // Sky 50
        borderColor = const Color(0xFFBAE6FD); // Sky 200
        textColor = const Color(0xFF0369A1); // Sky 700
        icon = deliveryType == 'pickup'
            ? Icons.storefront_rounded
            : Icons.local_shipping_rounded;
        label = deliveryType == 'pickup' ? 'Siap Diambil' : 'Sedang Diantar';
        break;
      case OrderStatus.delivered:
        bgColor = const Color(0xFFECFDF5); // Emerald 50
        borderColor = const Color(0xFFA7F3D0); // Emerald 200
        textColor = const Color(0xFF047857); // Emerald 700
        icon = Icons.check_circle_rounded;
        label = 'Pesanan Selesai';
        break;
      case OrderStatus.cancelled:
        bgColor = const Color(0xFFFEF2F2); // Red 50
        borderColor = const Color(0xFFFECACA); // Red 200
        textColor = const Color(0xFFB91C1C); // Red 700
        icon = Icons.cancel_outlined;
        label = 'Dibatalkan';
        break;
    }

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
