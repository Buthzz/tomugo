import 'product_model.dart';

/// Model item dalam keranjang belanja (Pembeli & POS Kasir)
class CartItemModel {
  final ProductModel product;
  final int quantity;

  const CartItemModel({
    required this.product,
    required this.quantity,
  });

  int get subtotal => product.sellingPrice * quantity;
  String get formattedSubtotal => ProductModel.formatRupiah(subtotal);

  CartItemModel copyWith({
    ProductModel? product,
    int? quantity,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() => {
        'product_id': product.id,
        'product_name': product.name,
        'quantity': quantity,
        'unit_price': product.sellingPrice,
        'subtotal': subtotal,
      };

  factory CartItemModel.fromJson(
    Map<String, dynamic> json,
    ProductModel product,
  ) {
    return CartItemModel(
      product: product,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartItemModel &&
          runtimeType == other.runtimeType &&
          product.id == other.product.id &&
          quantity == other.quantity;

  @override
  int get hashCode => product.id.hashCode ^ quantity.hashCode;
}
