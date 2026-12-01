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
    int discount = 0,
    int otherFee = 0,
    required int totalAmount,
    String? paymentMethod,
    String? notes,
    String? courierCode,
    String? courierServiceCode,
    String? destinationPostalCode,
    String? destinationDistrict,
    double? destinationLatitude,
    double? destinationLongitude,
    String? rateQuoteId,
    String? idempotencyKey,
    String? token,
  });

  /// Mengambil daftar riwayat pesanan milik pembeli tertentu
  Future<List<OrderModel>> getOrders({
    required String buyerId,
    String? token,
  });

  /// Mengambil detail pesanan berdasarkan ID pesanan
  Future<OrderModel?> getOrderById(
    String orderId, {
    String? token,
  });

  /// Mengambil daftar pesanan toko bagi Kasir & Owner (PPL-16, PPL-17 / TMG-59)
  Future<List<OrderModel>> getStoreOrders({
    String? status,
    String? deliveryType,
    bool? deliveryOnly,
    String? search,
    int page = 1,
    int limit = 20,
    String? token,
  });

  /// Memperbarui status pesanan oleh Kasir/Owner (PPL-16, PPL-17 / TMG-59)
  Future<OrderModel?> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? notes,
    String? token,
  });

  /// Mencatat atau mengubah nomor resi pengiriman kurir manual oleh Kasir/Owner (PPL-24, TMG-77, TMG-78)
  Future<OrderModel?> updateOrderWaybill({
    required String orderId,
    required String waybillNumber,
    String? courierName,
    String? courierCode,
    String? notes,
    String? token,
  });
}
