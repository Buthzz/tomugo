import 'package:flutter/foundation.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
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

  // TODO(TMG-88): Backend Blocker Handoff untuk PIC Backend Muhammad Fajar Nugroho (@Buthzz).
  // Hasil verifikasi endpoint produksi https://api-tomugo.zenx.my.id (2026-12-01):
  // - GET /api/v1/catalog?search=Golda&limit=10 -> HTTP 200 dengan UUID resmi
  //   00000000-0000-0000-0000-000000000068 (Golda Coffee Cappuccino Botol, stock 20, active).
  // - GET /api/v1/catalog/00000000-0000-0000-0000-000000000068 -> HTTP 500 Internal Server Error.
  // - GET /api/v1/catalog/00000000-0000-0000-0000-000000000007 -> HTTP 500 Internal Server Error.
  // - Penyebab di backend: `product_repo.go:FindByID` memilih kolom `COALESCE(image_path, '')`
  //   (dari PR #106 / migrasi 000012), sedangkan database server produksi belum menjalankan
  //   migrasi 000012 (`FindAll` pada list katalog tidak memilih `image_path` sehingga tetap 200).
  // - Selanjutnya `order_service.go:CreateOrder` mengubah semua `err != nil` dari `FindByID`
  //   menjadi HTTP 404 "produk dengan ID <uuid> tidak ditemukan" sehingga error SQL tersamarkan.
  // - Frontend mempertahankan UUID produk identik dari katalog tanpa mutasi; mohon jalankan
  //   migrasi 000012 di server produksi dan bedakan error DB (500) vs sql.ErrNoRows (404).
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
        discount: discount,
        otherFee: otherFee,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        notes: notes,
        courierCode: courierCode,
        courierServiceCode: courierServiceCode,
        destinationPostalCode: destinationPostalCode,
        destinationDistrict: destinationDistrict,
        destinationLatitude: destinationLatitude,
        destinationLongitude: destinationLongitude,
        rateQuoteId: rateQuoteId,
        idempotencyKey: idempotencyKey,
      );
    }

    for (final item in items) {
      final rawId = item.product.id.trim();
      if (!ProductModel.isValidBackendUuid(rawId) ||
          ProductModel.isLocalMockId(rawId)) {
        throw ClientException(
          statusCode: 400,
          message:
              '${item.product.name} belum tersinkronisasi dengan katalog server. Perbarui keranjang sebelum melanjutkan.',
        );
      }
    }

    try {
      final payload = {
        'items': items
            .map((i) => {
                  'product_id': i.product.id.trim(),
                  'quantity': i.quantity,
                })
            .toList(),
        'delivery_type': deliveryType,
        'shipping_address': deliveryType == 'pickup' ? '' : shippingAddress,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (courierCode != null && courierCode.isNotEmpty)
          'courier_code': courierCode,
        if (courierServiceCode != null && courierServiceCode.isNotEmpty)
          'courier_service_code': courierServiceCode,
        if (destinationPostalCode != null &&
            destinationPostalCode.trim().isNotEmpty)
          'destination_postal_code': destinationPostalCode.trim(),
        if (destinationDistrict != null &&
            destinationDistrict.trim().isNotEmpty)
          'destination_district': destinationDistrict.trim(),
        if (destinationLatitude != null)
          'destination_latitude': destinationLatitude,
        if (destinationLongitude != null)
          'destination_longitude': destinationLongitude,
        if (rateQuoteId != null && rateQuoteId.isNotEmpty)
          'rate_quote_id': rateQuoteId,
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
      if (_useFakeOnly) {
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
          discount: discount,
          otherFee: otherFee,
          courierCode: courierCode,
          rateQuoteId: rateQuoteId,
          paymentMethod: paymentMethod,
          notes: notes,
          idempotencyKey: idempotencyKey,
        );
      }
      debugPrint('OrderRepositoryImpl.createOrder error: $e');
      rethrow;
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
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      List rawList = [];
      if (data is List) {
        rawList = data;
      } else if (data is Map<String, dynamic>) {
        if (data['items'] is List) {
          rawList = data['items'] as List;
        } else if (data['data'] is List) {
          rawList = data['data'] as List;
        }
      }
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((item) => OrderModel.fromJson(item, const []))
          .toList();
    } catch (e) {
      debugPrint('OrderRepositoryImpl.getOrders error: $e');
      if (_useFakeOnly) {
        return await _fallbackRepo.getOrders(buyerId: buyerId);
      }
      rethrow;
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
      return null;
    } catch (e) {
      debugPrint('OrderRepositoryImpl.getOrderById error: $e');
      if (_useFakeOnly) {
        return await _fallbackRepo.getOrderById(orderId);
      }
      rethrow;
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
    if (_useFakeOnly) {
      return _fallbackRepo.getStoreOrders(
        status: status,
        deliveryType: deliveryType,
        deliveryOnly: deliveryOnly,
        search: search,
        page: page,
        limit: limit,
      );
    }

    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };
      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }
      if (deliveryType != null && deliveryType.isNotEmpty) {
        queryParams['delivery_type'] = deliveryType;
      }
      if (deliveryOnly != null) {
        queryParams['delivery_only'] = deliveryOnly ? 'true' : 'false';
      }
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      final uri = Uri.parse(ApiConstants.storeOrders)
          .replace(queryParameters: queryParams);
      final response = await _apiClient.get(
        uri.toString(),
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      List rawList = [];
      if (data is List) {
        rawList = data;
      } else if (data is Map<String, dynamic>) {
        if (data['items'] is List) {
          rawList = data['items'] as List;
        } else if (data['data'] is List) {
          rawList = data['data'] as List;
        }
      }
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((item) => OrderModel.fromJson(item, const []))
          .toList();
    } catch (e) {
      debugPrint('OrderRepositoryImpl.getStoreOrders error: $e');
      if (_useFakeOnly) {
        return await _fallbackRepo.getStoreOrders(
          status: status,
          deliveryType: deliveryType,
          deliveryOnly: deliveryOnly,
          search: search,
          page: page,
          limit: limit,
        );
      }
      rethrow;
    }
  }

  @override
  Future<OrderModel?> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? notes,
    String? token,
  }) async {
    if (_useFakeOnly) {
      return _fallbackRepo.updateOrderStatus(
        orderId: orderId,
        status: status,
        notes: notes,
      );
    }

    try {
      final body = <String, dynamic>{
        'status': status.toDbValue(),
      };
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }

      final response = await _apiClient.patch(
        ApiConstants.storeOrderStatus(orderId),
        body: body,
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, const []);
      }
      return null;
    } catch (e) {
      debugPrint('OrderRepositoryImpl.updateOrderStatus error: $e');
      if (_useFakeOnly) {
        return await _fallbackRepo.updateOrderStatus(
          orderId: orderId,
          status: status,
          notes: notes,
        );
      }
      rethrow;
    }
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
    if (_useFakeOnly) {
      return _fallbackRepo.updateOrderWaybill(
        orderId: orderId,
        waybillNumber: waybillNumber,
        courierName: courierName,
        courierCode: courierCode,
        notes: notes,
      );
    }

    try {
      final body = <String, dynamic>{
        'waybill_number': waybillNumber.trim(),
      };
      if (courierName != null && courierName.trim().isNotEmpty) {
        body['courier_name'] = courierName.trim();
      }
      if (courierCode != null && courierCode.trim().isNotEmpty) {
        body['courier_code'] = courierCode.trim().toLowerCase();
      }
      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }

      final response = await _apiClient.patch(
        ApiConstants.storeOrderWaybill(orderId),
        body: body,
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, const []);
      }
      return null;
    } catch (e) {
      debugPrint('OrderRepositoryImpl.updateOrderWaybill error: $e');
      rethrow;
    }
  }

  /// Mem-booking kurir & menerbitkan nomor resi otomatis melalui agregator Biteship (`POST /api/v1/orders/:id/book-courier`).
  Future<OrderModel?> bookCourierShipment({
    required String orderId,
    String? courierCode,
    String? courierServiceCode,
    String? notes,
    String? token,
  }) async {
    try {
      final body = <String, dynamic>{
        if (courierCode != null && courierCode.trim().isNotEmpty)
          'courier_code': courierCode.trim().toLowerCase(),
        if (courierServiceCode != null && courierServiceCode.trim().isNotEmpty)
          'courier_service_code': courierServiceCode.trim().toLowerCase(),
        if (notes != null && notes.trim().isNotEmpty)
          'order_note': notes.trim(),
      };

      final response = await _apiClient.post(
        ApiConstants.bookCourier(orderId),
        body: body,
        headers: _buildHeaders(token, null),
      );

      final data = response['data'] ?? response;
      if (data is Map<String, dynamic>) {
        final orderData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return OrderModel.fromJson(orderData, const []);
      }
      return null;
    } catch (e) {
      debugPrint('OrderRepositoryImpl.bookCourierShipment error: $e');
      rethrow;
    }
  }
}
