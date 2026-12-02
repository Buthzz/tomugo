import 'cart_item_model.dart';
import 'product_model.dart';

/// Model transaksi kasir untuk modul POS TOMUGO (TMG-38, TMG-39, TMG-43)
class TransactionModel {
  final String id;
  final String? backendId;
  final DateTime timestamp;
  final List<CartItemModel> items;
  final int totalAmount;
  final int paidAmount;
  final int changeAmount;
  final String cashierName;
  final String paymentMethod;
  final String status;

  const TransactionModel({
    required this.id,
    this.backendId,
    required this.timestamp,
    required this.items,
    required this.totalAmount,
    required this.paidAmount,
    required this.changeAmount,
    this.cashierName = 'Kasir Toko',
    this.paymentMethod = 'cash',
    this.status = 'completed',
  });

  bool get isCancelled => status.trim().toLowerCase() == 'cancelled';
  bool get isRecognizedSale => !isCancelled;

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  String get formattedTotal => ProductModel.formatRupiah(totalAmount);
  String get formattedPaid => ProductModel.formatRupiah(paidAmount);
  String get formattedChange => ProductModel.formatRupiah(changeAmount);

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    List<CartItemModel> parsedItems = [];
    if (json['items'] is List) {
      parsedItems =
          (json['items'] as List).whereType<Map<String, dynamic>>().map((it) {
        final prodId = (it['product_id'] ?? '').toString();
        final prodName = (it['product_name'] ?? '').toString();
        final prodUnit = (it['product_unit'] ?? '').toString();
        final unitPrice = (it['unit_price'] as num?)?.toInt() ?? 0;
        final qty = (it['quantity'] as num?)?.toInt() ?? 1;
        return CartItemModel(
          product: ProductModel(
            id: prodId,
            name: prodName,
            unit: prodUnit,
            sellingPrice: unitPrice,
            costPrice: 0,
            stock: 0,
          ),
          quantity: qty,
        );
      }).toList();
    }

    final rawUuid = json['id']?.toString().trim();

    return TransactionModel(
      id: (json['code'] ?? json['id'] ?? '').toString(),
      backendId: (rawUuid != null && rawUuid.isNotEmpty) ? rawUuid : null,
      timestamp: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      items: parsedItems,
      totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
      changeAmount: (json['change_amount'] as num?)?.toInt() ?? 0,
      cashierName: (json['cashier_name'] ?? 'Kasir Toko').toString(),
      paymentMethod: (json['payment_method'] ?? 'cash').toString(),
      status: (json['status'] ?? 'completed').toString().trim().toLowerCase(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'created_at': timestamp.toIso8601String(),
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'change_amount': changeAmount,
      'cashier_name': cashierName,
      'payment_method': paymentMethod,
      'status': status,
      'items': items
          .map((item) => {
                'product_id': item.product.id,
                'product_name': item.product.name,
                'quantity': item.quantity,
                'unit_price': item.product.sellingPrice,
                'subtotal': item.subtotal,
              })
          .toList(),
    };
  }
}
