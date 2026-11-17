import '../../data/models/cart_item_model.dart';
import '../../data/models/order_model.dart';

/// Kontrak abstraksi repositori pesanan online TOMUGO (TMG-55 / TMG-56)
abstract class OrderRepository {
  /// Membuat pesanan baru dari checkout keranjang belanja
  Future<OrderModel> createOrder({
    required String buyerId,
    required String buyerName,
    required String buyerPhone,
    required String deliveryType,
    required String shippingAddress,
    required List<CartItemModel> items,
    required int subtotal,
    required int shippingCost,
    required int totalAmount,
    String? paymentMethod,
    String? notes,
    String? idempotencyKey,
  });

  /// Mengambil daftar riwayat pesanan milik pembeli tertentu
  Future<List<OrderModel>> getOrders({required String buyerId});

  /// Mengambil detail pesanan berdasarkan ID pesanan
  Future<OrderModel?> getOrderById(String orderId);

  /// Memperbarui status pesanan (misal saat pembayaran lunas atau simulasi webhook TMG-55)
  Future<OrderModel?> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
  });
}
