import '../../domain/repositories/order_repository.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';

/// Implementasi repositori pesanan tiruan (Fake / In-Memory Mock)
/// Digunakan untuk development & automated testing tanpa ketergantungan backend live (TMG-55).
class FakeOrderRepository implements OrderRepository {
  static int _orderCounter = 1000;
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
    final count = ++_orderCounter;
    final suffix = '${now.millisecondsSinceEpoch}-$count';
    final orderNumber = 'TMG-ORD-$count';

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
      discount: discount,
      otherFee: otherFee,
      totalAmount: totalAmount,
      status: OrderStatus.pendingPayment, // Status resmi: Menunggu Pembayaran
      paymentMethod: paymentMethod ?? 'qris',
      notes: notes,
      courierName: courierCode,
      createdAt: now,
      updatedAt: now,
      isSimulated: true,
    );

    _orders.insert(0, order);
    return order;
  }

  @override
  Future<List<OrderModel>> getOrders({
    required String buyerId,
    String? token,
  }) async {
    if (simulateNetworkError) {
      throw Exception('Gagal mengambil riwayat pesanan: masalah jaringan.');
    }
    return _orders.where((o) => o.buyerId == buyerId).toList();
  }

  @override
  Future<OrderModel?> getOrderById(String orderId, {String? token}) async {
    if (simulateNetworkError) {
      throw Exception('Gagal mengambil detail pesanan: masalah jaringan.');
    }
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<OrderModel>> getStoreOrders({
    String? status,
    String? deliveryType,
    bool? deliveryOnly,
    String? search,
    int page = 1,
    int limit = 20,
    String? token,
  }) async {
    if (simulateNetworkError) {
      throw Exception('Gagal mengambil daftar pesanan toko: masalah jaringan.');
    }
    var list = List<OrderModel>.from(_orders);
    if (status != null && status.isNotEmpty) {
      list = list.where((o) => o.status.toDbValue() == status).toList();
    }
    if (deliveryType != null && deliveryType.isNotEmpty) {
      list = list.where((o) => o.deliveryType == deliveryType).toList();
    }
    if (deliveryOnly == true) {
      list = list.where((o) => o.deliveryType == 'store_delivery').toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      list = list
          .where((o) =>
              o.orderNumber.toLowerCase().contains(q) ||
              o.buyerName.toLowerCase().contains(q))
          .toList();
    }
    return list;
  }

  @override
  Future<OrderModel?> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? notes,
    String? token,
  }) async {
    if (simulateNetworkError) {
      throw Exception('Gagal memperbarui status pesanan: masalah jaringan.');
    }
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return null;

    final existing = _orders[index];
    final updated = OrderModel(
      id: existing.id,
      orderNumber: existing.orderNumber,
      buyerId: existing.buyerId,
      buyerName: existing.buyerName,
      buyerPhone: existing.buyerPhone,
      deliveryType: existing.deliveryType,
      shippingAddress: existing.shippingAddress,
      items: existing.items,
      subtotal: existing.subtotal,
      shippingCost: existing.shippingCost,
      totalAmount: existing.totalAmount,
      status: status,
      paymentMethod: existing.paymentMethod,
      paymentRef: existing.paymentRef,
      notes: notes ?? existing.notes,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      isSimulated: existing.isSimulated,
      courierName: existing.courierName,
      courierCode: existing.courierCode,
      courierService: existing.courierService,
      estimatedDelivery: existing.estimatedDelivery,
      waybillNumber: existing.waybillNumber,
      waybillStatusLabel: status == OrderStatus.delivered
          ? (existing.hasWaybill ? 'Sudah diterima' : 'Belum dikirim')
          : existing.waybillStatusLabel,
    );

    _orders[index] = updated;
    return updated;
  }

  @override
  Future<OrderModel?> updateOrderWaybill({
    required String orderId,
    required String waybillNumber,
    String? courierName,
    String? courierCode,
    String? notes,
    String? token,
  }) async {
    if (simulateNetworkError) {
      throw Exception('Gagal menyimpan nomor resi: masalah jaringan.');
    }
    final trimmed = waybillNumber.trim();
    if (trimmed.length < 4 || trimmed.length > 100) {
      throw Exception('Nomor resi wajib terdiri dari 4 hingga 100 karakter.');
    }
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return null;

    final existing = _orders[index];
    if (existing.deliveryType != 'courier') {
      throw Exception(
          'Pencatatan nomor resi hanya berlaku untuk metode pengiriman kurir ekspedisi.');
    }
    if (existing.status != OrderStatus.paid &&
        existing.status != OrderStatus.processing &&
        existing.status != OrderStatus.shipped) {
      throw Exception(
          'Nomor resi hanya dapat diisi pada pesanan berstatus Pembayaran Diterima, Diproses, atau Dikirim.');
    }

    final resolvedCourierName =
        (courierName != null && courierName.trim().isNotEmpty)
            ? courierName.trim()
            : existing.courierName;
    final resolvedCourierCode =
        (courierCode != null && courierCode.trim().isNotEmpty)
            ? courierCode.trim().toLowerCase()
            : existing.courierCode;

    final updated = OrderModel(
      id: existing.id,
      orderNumber: existing.orderNumber,
      buyerId: existing.buyerId,
      buyerName: existing.buyerName,
      buyerPhone: existing.buyerPhone,
      deliveryType: existing.deliveryType,
      shippingAddress: existing.shippingAddress,
      items: existing.items,
      subtotal: existing.subtotal,
      shippingCost: existing.shippingCost,
      discount: existing.discount,
      otherFee: existing.otherFee,
      totalAmount: existing.totalAmount,
      status: OrderStatus.shipped,
      paymentMethod: existing.paymentMethod,
      paymentRef: existing.paymentRef,
      notes: (notes != null && notes.trim().isNotEmpty)
          ? notes.trim()
          : 'Nomor resi dicatat kasir ($trimmed)',
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      isSimulated: existing.isSimulated,
      courierName: resolvedCourierName,
      courierCode: resolvedCourierCode,
      courierService: existing.courierService,
      estimatedDelivery: existing.estimatedDelivery,
      waybillNumber: trimmed,
      waybillStatusLabel: 'Dikirim',
    );

    _orders[index] = updated;
    return updated;
  }
}
