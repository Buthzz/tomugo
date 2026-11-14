import '../../domain/repositories/order_repository.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';

/// Implementasi repositori pesanan tiruan (Fake / In-Memory Mock)
/// Digunakan untuk development & automated testing tanpa ketergantungan backend live (TMG-55).
class FakeOrderRepository implements OrderRepository {
  final List<OrderModel> _orders = [];
  bool simulateNetworkError = false;
  Duration? simulatedDelay;

  List<OrderModel> get allOrders => List.unmodifiable(_orders);

  void clear() {
    _orders.clear();
    simulateNetworkError = false;
  }

  @override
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
  }) async {
    if (simulatedDelay != null) {
      await Future.delayed(simulatedDelay!);
    }

    if (simulateNetworkError) {
      throw Exception('Koneksi internet terputus. Gagal membuat pesanan.');
    }

    if (items.isEmpty) {
      throw Exception('Keranjang belanja kosong.');
    }

    final now = DateTime.now();
    final suffix = now.millisecondsSinceEpoch.toString();
    final orderNumber =
        'TMG-ORD-${suffix.length > 8 ? suffix.substring(suffix.length - 8) : suffix}';

    final order = OrderModel(
      id: 'ord-$suffix',
      orderNumber: orderNumber,
      buyerId: buyerId,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      deliveryType: deliveryType,
      shippingAddress: shippingAddress,
      items: List.from(items),
      subtotal: subtotal,
      shippingCost: shippingCost,
      totalAmount: totalAmount,
      status: OrderStatus.pendingPayment, // Status resmi: Menunggu Pembayaran
      paymentMethod: paymentMethod ?? 'qris',
      notes: notes,
      createdAt: now,
      updatedAt: now,
      isSimulated: true,
    );

    _orders.insert(0, order);
    return order;
  }

  @override
  Future<List<OrderModel>> getOrders({required String buyerId}) async {
    if (simulateNetworkError) {
      throw Exception('Gagal mengambil riwayat pesanan: masalah jaringan.');
    }
    return _orders.where((o) => o.buyerId == buyerId).toList();
  }

  @override
  Future<OrderModel?> getOrderById(String orderId) async {
    if (simulateNetworkError) {
      throw Exception('Gagal mengambil detail pesanan: masalah jaringan.');
    }
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null;
    }
  }
}
