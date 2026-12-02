import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/sales_report_repository.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/sales_report_model.dart';
import '../models/transaction_model.dart';

/// Implementasi SalesReportRepository yang mengagregasi data penjualan nyata
/// dari endpoint resmi backend TOMUGO:
/// - `GET /api/v1/transactions` (Transaksi Kasir POS beserta rincian item)
/// - `GET /api/v1/orders/store` & `GET /api/v1/orders/:id` (Pesanan Online Toko)
/// - `GET /api/v1/products` (Harga beli / HPP khusus Owner untuk Modal & Laba Kotor)
///
/// Tidak menggunakan dataset dummy pada production path; setiap kegagalan API
/// diteruskan secara jujur agar UI menampilkan error state dengan opsi Coba Lagi.
class _PagedResult<T> {
  final List<T> items;
  final bool hitPageCap;

  const _PagedResult(this.items, {this.hitPageCap = false});
}

class _HydrationResult {
  final List<OrderModel> orders;
  final int skippedDetailCount;

  const _HydrationResult(this.orders, {this.skippedDetailCount = 0});
}

class SalesReportRepositoryImpl implements SalesReportRepository {
  static const int _pageSize = 100;
  static const int _maxPages = 5;
  static const int _maxProductPages = 10;
  static const int _maxOrderDetailFetches = 40;

  final ApiClient _apiClient;

  SalesReportRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  String _formatApiDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Map<String, String> _buildAuthHeaders(String token) => {
        'Authorization': 'Bearer ${token.trim()}',
      };

  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    if (token == null || token.trim().isEmpty) {
      throw const ClientException(
        message:
            'Sesi Pemilik Toko diperlukan untuk memuat laporan penjualan dari server. Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }

    final headers = _buildAuthHeaders(token);
    final normalizedStart = SalesReportSummary.normalizeDate(startDate);
    final normalizedEnd = SalesReportSummary.normalizeDate(endDate);

    // Prioritaskan endpoint agregasi server resmi GET /api/v1/reports/sales (TMG-80 / TMG-81)
    try {
      final response = await _apiClient.get(
        ApiConstants.salesReport,
        queryParameters: {
          'start_date': _formatApiDate(normalizedStart),
          'end_date': _formatApiDate(normalizedEnd),
        },
        headers: headers,
      );

      final dynamic rawData = response['data'] ?? response;
      if (rawData is Map<String, dynamic> &&
          rawData.containsKey('total_revenue') &&
          rawData.containsKey('daily_points')) {
        return SalesReportSummary.fromApiJson(
          rawData,
          fallbackStartDate: normalizedStart,
          fallbackEndDate: normalizedEnd,
        );
      }
    } on ClientException catch (e) {
      // Hanya izinkan fallback ke agregasi 3-endpoint jika endpoint server mengembalikan 404.
      if (e.statusCode != 404) rethrow;
    }

    // Fallback kompatibilitas bila endpoint agregasi belum tersedia (HTTP 404)
    final results = await Future.wait<dynamic>([
      _fetchAllTransactions(headers),
      _fetchAllStoreOrders(headers),
      _fetchProductCostMap(headers),
    ]);

    final txResult = results[0] as _PagedResult<TransactionModel>;
    final ordersResult = results[1] as _PagedResult<OrderModel>;
    final productsResult = results[2] as _PagedResult<ProductModel>;

    final productCostById = <String, int>{};
    for (final product in productsResult.items) {
      if (product.id.isNotEmpty) {
        productCostById[product.id] = product.costPrice;
      }
    }

    // Hidrasi rincian item untuk pesanan online yang masuk periode & belum menyertakan items
    final hydrated = await _hydrateInPeriodOrders(
      orders: ordersResult.items,
      startDate: normalizedStart,
      endDate: normalizedEnd,
      headers: headers,
    );

    final truncationReasons = <String>[];
    if (txResult.hitPageCap) {
      truncationReasons.add(
        'Transaksi POS mencapai batas $_maxPages halaman (${txResult.items.length} item)',
      );
    }
    if (ordersResult.hitPageCap) {
      truncationReasons.add(
        'Pesanan online mencapai batas $_maxPages halaman (${ordersResult.items.length} item)',
      );
    }
    if (productsResult.hitPageCap) {
      truncationReasons.add(
        'Katalog harga beli produk mencapai batas $_maxProductPages halaman (${productsResult.items.length} produk)',
      );
    }
    if (hydrated.skippedDetailCount > 0) {
      truncationReasons.add(
        'Rincian item ${hydrated.skippedDetailCount} pesanan online belum dimuat karena batas $_maxOrderDetailFetches permintaan detail',
      );
    }

    return SalesReportSummary.aggregate(
      startDate: normalizedStart,
      endDate: normalizedEnd,
      transactions: txResult.items,
      orders: hydrated.orders,
      productCostById: productCostById,
      isTruncated: truncationReasons.isNotEmpty,
      truncationReasons: truncationReasons,
    );
  }

  Future<_PagedResult<T>> _fetchPaged<T>({
    required String endpoint,
    required int maxPages,
    required Map<String, String> headers,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final all = <T>[];
    bool hitCap = false;
    int? serverTotalItems;
    int? serverTotalPages;
    int lastFetchedPage = 0;

    for (int page = 1; page <= maxPages; page++) {
      final response = await _apiClient.get(
        endpoint,
        queryParameters: {
          'page': page.toString(),
          'limit': _pageSize.toString(),
        },
        headers: headers,
      );

      final items =
          _extractList(response).map(fromJson).toList(growable: false);
      all.addAll(items);
      lastFetchedPage = page;

      final meta = _extractPaginationMeta(response);
      serverTotalItems ??= meta.totalItems;
      serverTotalPages ??= meta.totalPages;

      if (items.isEmpty) {
        break;
      }

      final reachedServerTotal =
          (serverTotalItems != null && all.length >= serverTotalItems) ||
              (serverTotalPages != null && page >= serverTotalPages);
      if (reachedServerTotal) {
        break;
      }

      final hasKnownRemaining =
          (serverTotalItems != null && all.length < serverTotalItems) ||
              (serverTotalPages != null && page < serverTotalPages);
      if (!hasKnownRemaining && items.length < _pageSize) {
        break;
      }

      if (page == maxPages) {
        final confirmedComplete =
            (serverTotalItems != null && all.length >= serverTotalItems) ||
                (serverTotalPages != null && page >= serverTotalPages);
        if (!confirmedComplete) {
          hitCap = true;
        }
      }
    }

    if ((serverTotalItems != null && all.length < serverTotalItems) ||
        (serverTotalPages != null && lastFetchedPage < serverTotalPages)) {
      hitCap = true;
    }

    return _PagedResult<T>(all, hitPageCap: hitCap);
  }

  ({int? totalItems, int? totalPages}) _extractPaginationMeta(
    Map<String, dynamic> response,
  ) {
    final dynamic data = response['data'];
    final dynamic rawPagination =
        (data is Map<String, dynamic> ? data['pagination'] : null) ??
            response['pagination'] ??
            response['meta'];

    int? totalItems;
    int? totalPages;

    if (rawPagination is Map<String, dynamic>) {
      totalItems = (rawPagination['total_items'] as num?)?.toInt() ??
          (rawPagination['total'] as num?)?.toInt();
      totalPages = (rawPagination['total_pages'] as num?)?.toInt();
    }

    if (totalItems == null && data is Map<String, dynamic>) {
      totalItems = (data['total_items'] as num?)?.toInt() ??
          (data['total'] as num?)?.toInt();
    }
    totalItems ??= (response['total'] as num?)?.toInt();

    return (totalItems: totalItems, totalPages: totalPages);
  }

  Future<_PagedResult<TransactionModel>> _fetchAllTransactions(
    Map<String, String> headers,
  ) {
    return _fetchPaged(
      endpoint: ApiConstants.transactions,
      maxPages: _maxPages,
      headers: headers,
      fromJson: TransactionModel.fromJson,
    );
  }

  Future<_PagedResult<OrderModel>> _fetchAllStoreOrders(
    Map<String, String> headers,
  ) {
    return _fetchPaged(
      endpoint: ApiConstants.storeOrders,
      maxPages: _maxPages,
      headers: headers,
      fromJson: (json) => OrderModel.fromJson(json, const []),
    );
  }

  Future<_PagedResult<ProductModel>> _fetchProductCostMap(
    Map<String, String> headers,
  ) {
    return _fetchPaged(
      endpoint: ApiConstants.products,
      maxPages: _maxProductPages,
      headers: headers,
      fromJson: ProductModel.fromJson,
    );
  }

  Future<_HydrationResult> _hydrateInPeriodOrders({
    required List<OrderModel> orders,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, String> headers,
  }) async {
    final effectiveStart = startDate.isAfter(endDate) ? endDate : startDate;
    final effectiveEnd = startDate.isAfter(endDate) ? startDate : endDate;

    final output = <OrderModel>[];
    int detailFetchCount = 0;
    int skippedDetailCount = 0;

    for (final order in orders) {
      final day = SalesReportSummary.normalizeDate(order.createdAt);
      final inPeriod = !day.isBefore(effectiveStart) &&
          !day.isAfter(effectiveEnd) &&
          SalesReportSummary.isRevenueRecognizedOrderStatus(order.status);

      if (inPeriod && order.items.isEmpty && order.id.isNotEmpty) {
        if (detailFetchCount < _maxOrderDetailFetches) {
          detailFetchCount++;
          try {
            final detailResp = await _apiClient.get(
              ApiConstants.orderDetail(order.id),
              headers: headers,
            );
            final dynamic data = detailResp['data'] ?? detailResp;
            if (data is Map<String, dynamic>) {
              final payload = data['data'] is Map<String, dynamic>
                  ? data['data'] as Map<String, dynamic>
                  : data;
              output.add(OrderModel.fromJson(payload, const []));
              continue;
            }
            skippedDetailCount++;
          } catch (_) {
            // Tandai sebagai data parsial bila rincian item pesanan gagal dimuat agar HPP tidak diklaim utuh
            skippedDetailCount++;
          }
        } else {
          skippedDetailCount++;
        }
      }
      output.add(order);
    }

    return _HydrationResult(output, skippedDetailCount: skippedDetailCount);
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> response) {
    final dynamic data = response['data'];
    List<dynamic> rawList = const [];

    if (data is List) {
      rawList = data;
    } else if (data is Map<String, dynamic>) {
      if (data['items'] is List) {
        rawList = data['items'] as List<dynamic>;
      } else if (data['data'] is List) {
        rawList = data['data'] as List<dynamic>;
      }
    } else if (response['items'] is List) {
      rawList = response['items'] as List<dynamic>;
    }

    return rawList.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
