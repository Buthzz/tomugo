import 'cart_item_model.dart';
import 'product_model.dart';

/// Model transaksi kasir untuk simulasi POS TOMUGO
class TransactionModel {
  final String id;
  final DateTime timestamp;
  final List<CartItemModel> items;
  final int totalAmount;
  final int paidAmount;
  final int changeAmount;
  final String cashierName;

  const TransactionModel({
    required this.id,
    required this.timestamp,
    required this.items,
    required this.totalAmount,
    required this.paidAmount,
    required this.changeAmount,
    this.cashierName = 'Kasir Toko',
  });

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  String get formattedTotal => ProductModel.formatRupiah(totalAmount);
  String get formattedPaid => ProductModel.formatRupiah(paidAmount);
  String get formattedChange => ProductModel.formatRupiah(changeAmount);
}
