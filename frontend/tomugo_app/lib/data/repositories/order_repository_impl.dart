import 'package:flutter/foundation.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import 'fake_order_repository.dart';

/// Implementasi OrderRepository untuk integrasi API pemesanan online (TMG-55 / TMG-56)
/// Memadukan konektor REST API live dengan fallback in-memory yang tangguh.
class OrderRepositoryImpl implements OrderRepository {
  final ApiClient _apiClient;
  final FakeOrderRepository _fallbackRepo;
  bool _useFakeOnly;

  OrderRepositoryImpl({
    ApiClient? apiClient,
    FakeOrderRepository? fallbackRepo,
    bool useFakeOnly = false,
  })  : _apiClient = apiClient ?? HttpApiClient(),
        _fallbackRepo = fallbackRepo ?? FakeOrderRepository(),
        _useFakeOnly = useFakeOnly;

  FakeOrderRepository get fallbackRepo => _fallbackRepo;
  bool get useFakeOnly => _useFakeOnly;
  set useFakeOnly(bool val) => _useFakeOnly = val;

  Map<String, String> _buildHeaders(String? token, String? idempotencyKey) {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['X-Idempotency-Key'] = idempotencyKey;
    }
    return headers;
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
    String? token,
  }) async {
    if (_useFakeOnly) {
      return _fallbackRepo.createOrder(
        buyerId: buyerId,
        buyerName: buyerName,
        buyerPhone: buyerPhone,
        deliveryType: deliveryType,
        shippingAddress: shippingAddress,
        items: items,
        subtotal: subtotal,
        shippingCost: shippingCost,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        notes: notes,
        idempotencyKey: idempotencyKey,
      );
    }

    try {
      final payload = {
        'buyer_id': buyerId,
        'buyer_name': buyerName,
        'buyer_phone': buyerPhone,
        'delivery_type': deliveryType,
        'shipping_address': shippingAddress,
        'subtotal': subtotal,
        'shipping_cost': shippingCost,
        'total_amount': totalAmount,
        'payment_method': paymentMethod ?? 'qris',
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
        'items': items.map((i) => i.toJson()).toList(),
      };

      final response = await _apiClient.post(
        ApiConstants.orders,
        body: payload,
        headers: _buildHeaders(token, idempotencyKey),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, items);
      }
      throw Exception('Format respon pesanan tidak valid.');
    } catch (e) {
      debugPrint(
        'OrderRepositoryImpl: Endpoint live /api/v1/orders belum merespons ($e). '
        'Beralih ke FakeOrderRepository (Simulasi TMG-55).',
      );
      // Fallback ke simulasi lokal terisolasi
      return await _fallbackRepo.createOrder(
        buyerId: buyerId,
        buyerName: buyerName,
        buyerPhone: buyerPhone,
        deliveryType: deliveryType,
        shippingAddress: shippingAddress,
        items: items,
        subtotal: subtotal,
        shippingCost: shippingCost,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        notes: notes,
        idempotencyKey: idempotencyKey,
      );
    }
  }

  @override
  Future<List<OrderModel>> getOrders({
    required String buyerId,
    String? token,
  }) async {
    if (_useFakeOnly) {
      return _fallbackRepo.getOrders(buyerId: buyerId);
    }

    try {
      final response = await _apiClient.get(
        ApiConstants.orders,
        queryParameters: {'buyer_id': buyerId},
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map((item) => OrderModel.fromJson(item, const []))
            .toList();
      }
      if (data is Map<String, dynamic> && data['data'] is List) {
        final list = data['data'] as List;
        return list
            .whereType<Map<String, dynamic>>()
            .map((item) => OrderModel.fromJson(item, const []))
            .toList();
      }
      return await _fallbackRepo.getOrders(buyerId: buyerId);
    } catch (e) {
      debugPrint(
        'OrderRepositoryImpl: Gagal memuat pesanan dari API ($e). Beralih ke fallback.',
      );
      return await _fallbackRepo.getOrders(buyerId: buyerId);
    }
  }

  @override
  Future<OrderModel?> getOrderById(String orderId, {String? token}) async {
    if (_useFakeOnly) {
      return _fallbackRepo.getOrderById(orderId);
    }

    try {
      final response = await _apiClient.get(
        ApiConstants.orderDetail(orderId),
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, const []);
      }
      return await _fallbackRepo.getOrderById(orderId);
    } catch (e) {
      debugPrint(
        'OrderRepositoryImpl: Gagal memuat detail pesanan ($e). Beralih ke fallback.',
      );
      return await _fallbackRepo.getOrderById(orderId);
    }
  }

  @override
  Future<OrderModel?> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? token,
  }) async {
    if (_useFakeOnly) {
      return _fallbackRepo.updateOrderStatus(orderId: orderId, status: status);
    }

    try {
      final response = await _apiClient.put(
        '${ApiConstants.orders}/$orderId/status',
        body: {'status': status.toDbValue()},
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, const []);
      }
      return await _fallbackRepo.updateOrderStatus(
          orderId: orderId, status: status);
    } catch (e) {
      debugPrint(
        'OrderRepositoryImpl: Gagal memperbarui status ke API ($e). Beralih ke fallback.',
      );
      return await _fallbackRepo.updateOrderStatus(
          orderId: orderId, status: status);
    }
  }
}
