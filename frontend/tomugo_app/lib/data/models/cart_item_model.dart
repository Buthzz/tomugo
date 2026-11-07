import 'product_model.dart';

/// Model item dalam keranjang kasir (POS)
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
}
