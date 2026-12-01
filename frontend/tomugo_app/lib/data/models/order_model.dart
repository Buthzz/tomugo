import 'cart_item_model.dart';
import 'product_model.dart';

/// Siklus status pesanan online sesuai migrasi database PostgreSQL (000006)
enum OrderStatus {
  pendingPayment,
  paid,
  processing,
  shipped,
  delivered,
  cancelled;

  String get label {
    switch (this) {
      case OrderStatus.pendingPayment:
        return 'Menunggu Pembayaran';
      case OrderStatus.paid:
        return 'Pembayaran Diterima';
      case OrderStatus.processing:
        return 'Sedang Diproses';
      case OrderStatus.shipped:
        return 'Sedang Diantar';
      case OrderStatus.delivered:
        return 'Pesanan Selesai';
      case OrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  static OrderStatus fromString(String? val) {
    switch (val?.toLowerCase()) {
      case 'paid':
        return OrderStatus.paid;
      case 'processing':
        return OrderStatus.processing;
      case 'shipped':
        return OrderStatus.shipped;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      case 'pending_payment':
      default:
        return OrderStatus.pendingPayment;
    }
  }

  String toDbValue() {
    switch (this) {
      case OrderStatus.pendingPayment:
        return 'pending_payment';
      case OrderStatus.paid:
        return 'paid';
      case OrderStatus.processing:
        return 'processing';
      case OrderStatus.shipped:
        return 'shipped';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }
}

/// Model representasi data pesanan online TOMUGO (TMG-54)
class OrderModel {
  final String id;
  final String orderNumber;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String deliveryType; // 'pickup', 'store_delivery', 'courier'
  final String shippingAddress;
  final List<CartItemModel> items;
  final int subtotal;
  final int shippingCost;
  final int discount;
  final int otherFee;
  final int totalAmount;
  final OrderStatus status;
  final String paymentMethod;
  final String? paymentRef;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSimulated; // Penanda mode simulasi TMG-55
  final String? itemSummary; // Ringkasan teks barang dari API store_orders
  final int? totalItemsCount; // Jumlah item total dari API
  final String? courierName;
  final String? courierCode;
  final String? courierService;
  final String? estimatedDelivery;
  final String? waybillNumber;
  final String? waybillStatusLabel;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.deliveryType,
    required this.shippingAddress,
    required this.items,
    required this.subtotal,
    required this.shippingCost,
    this.discount = 0,
    this.otherFee = 0,
    required this.totalAmount,
    this.status = OrderStatus.pendingPayment,
    this.paymentMethod = 'qris',
    this.paymentRef,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.isSimulated = false,
    this.itemSummary,
    this.totalItemsCount,
    this.courierName,
    this.courierCode,
    this.courierService,
    this.estimatedDelivery,
    this.waybillNumber,
    this.waybillStatusLabel,
  });

  String get formattedSubtotal => ProductModel.formatRupiah(subtotal);
  String get formattedShippingCost =>
      shippingCost == 0 ? 'Gratis' : ProductModel.formatRupiah(shippingCost);
  String get formattedTotalAmount => ProductModel.formatRupiah(totalAmount);
  bool get hasWaybill =>
      waybillNumber != null && waybillNumber!.trim().isNotEmpty;

  /// Label status resi untuk pembeli & kasir (TMG-77 / PPL-25):
  /// menampilkan "Belum dikirim" bila nomor resi kosong.
  String get effectiveWaybillStatusLabel {
    if (!hasWaybill) {
      return 'Belum dikirim';
    }
    if (waybillStatusLabel != null && waybillStatusLabel!.trim().isNotEmpty) {
      return waybillStatusLabel!.trim();
    }
    return status == OrderStatus.delivered ? 'Sudah diterima' : 'Dikirim';
  }

  /// Tautan halaman pelacakan resmi kurir untuk pembeli (TMG-78).
  String get courierTrackingUrl {
    final trimmedResi = Uri.encodeComponent((waybillNumber ?? '').trim());
    final code = (courierCode ?? '').trim().toLowerCase();
    final name = (courierName ?? '').trim().toLowerCase();
    if (code == 'jne' || name.contains('jne')) {
      return 'https://www.jne.co.id/tracking-package?awb=$trimmedResi';
    }
    if (code == 'jnt' || name.contains('j&t') || name.contains('jnt')) {
      return 'https://jet.co.id/track?billcode=$trimmedResi';
    }
    if (code == 'sicepat' || name.contains('sicepat')) {
      return 'https://www.sicepat.com/checkAwb/$trimmedResi';
    }
    if (code == 'pos' || name.contains('pos')) {
      return 'https://www.posindonesia.co.id/id/tracking?resi=$trimmedResi';
    }
    if (code == 'anteraja' || name.contains('anteraja')) {
      return 'https://anteraja.id/tracking?awb=$trimmedResi';
    }
    return trimmedResi.isEmpty
        ? 'https://cekresi.com/'
        : 'https://cekresi.com/?noresi=$trimmedResi';
  }

  int get totalQuantity => items.isNotEmpty
      ? items.fold(0, (sum, i) => sum + i.quantity)
      : (totalItemsCount ?? 0);

  String get summaryText {
    if (itemSummary != null && itemSummary!.trim().isNotEmpty) {
      return itemSummary!.trim();
    }
    if (items.isNotEmpty) {
      return items.map((e) => '${e.product.name} (${e.quantity}x)').join(', ');
    }
    final qty = totalQuantity;
    return qty > 0 ? '$qty barang' : 'Pesanan online';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_number': orderNumber,
        'buyer_id': buyerId,
        'buyer_name': buyerName,
        'buyer_phone': buyerPhone,
        'delivery_type': deliveryType,
        'shipping_address': shippingAddress,
        'subtotal': subtotal,
        'shipping_cost': shippingCost,
        if (discount > 0) 'discount': discount,
        if (otherFee > 0) 'other_fee': otherFee,
        'total_amount': totalAmount,
        'status': status.toDbValue(),
        'payment_method': paymentMethod,
        'payment_ref': paymentRef,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_simulated': isSimulated,
        'item_summary': itemSummary,
        'total_items': totalItemsCount,
        if (courierName != null) 'courier_name': courierName,
        if (courierCode != null) 'courier_code': courierCode,
        if (courierService != null) 'courier_service': courierService,
        if (estimatedDelivery != null) 'estimated_duration': estimatedDelivery,
        if (waybillNumber != null) 'waybill_number': waybillNumber,
        if (waybillStatusLabel != null)
          'waybill_status_label': waybillStatusLabel,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory OrderModel.fromJson(
    Map<String, dynamic> json,
    List<CartItemModel> items,
  ) {
    List<CartItemModel> effectiveItems = List.from(items);
    if (effectiveItems.isEmpty && json['items'] is List) {
      final rawItems = json['items'] as List;
      effectiveItems = rawItems.whereType<Map<String, dynamic>>().map((it) {
        final product = ProductModel(
          id: it['product_id']?.toString() ?? '',
          name: it['product_name']?.toString() ?? 'Barang',
          sellingPrice: (it['unit_price'] as num?)?.toInt() ?? 0,
          costPrice: (it['cost_price'] as num?)?.toInt() ?? 0,
          stock: 999,
          unit: it['product_unit']?.toString() ?? 'pcs',
        );
        return CartItemModel(
          product: product,
          quantity: (it['quantity'] as num?)?.toInt() ?? 1,
        );
      }).toList();
    }

    return OrderModel(
      id: json['id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      buyerId: json['buyer_id']?.toString() ?? '',
      buyerName: json['buyer_name']?.toString() ?? '',
      buyerPhone: json['buyer_phone']?.toString() ?? '',
      deliveryType: json['delivery_type']?.toString() ?? 'pickup',
      shippingAddress: json['shipping_address']?.toString() ?? '',
      items: effectiveItems,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      shippingCost: (json['shipping_cost'] as num?)?.toInt() ?? 0,
      discount: (json['discount'] as num?)?.toInt() ?? 0,
      otherFee: (json['other_fee'] as num?)?.toInt() ??
          (json['admin_fee'] as num?)?.toInt() ??
          0,
      totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
      status: OrderStatus.fromString(json['status']?.toString()),
      paymentMethod: json['payment_method']?.toString() ?? 'qris',
      paymentRef: json['payment_ref']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isSimulated: json['is_simulated'] == true,
      itemSummary: json['item_summary']?.toString(),
      totalItemsCount: (json['total_items'] as num?)?.toInt(),
      courierName: json['courier_name']?.toString(),
      courierCode: json['courier_code']?.toString(),
      courierService: json['courier_service']?.toString() ??
          json['courier_service_code']?.toString(),
      estimatedDelivery: json['estimated_duration']?.toString(),
      waybillNumber: json['waybill_number']?.toString(),
      waybillStatusLabel: json['waybill_status_label']?.toString(),
    );
  }
}
