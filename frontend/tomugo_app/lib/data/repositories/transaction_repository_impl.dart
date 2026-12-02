// Implementasi TransactionRepository untuk integrasi API transaksi kasir (TMG-38, TMG-39, TMG-43)
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';
import '../models/transaction_model.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final ApiClient _apiClient;

  TransactionRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  Map<String, String> _buildHeaders(String? token) {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  @override
  Future<TransactionModel> createTransaction({
    required List<CartItemModel> items,
    required int paidAmount,
    String paymentMethod = 'cash',
    String? token,
  }) async {
    final payload = {
      'items': items
          .map((item) => {
                'product_id': item.product.id,
                'quantity': item.quantity,
              })
          .toList(),
      'paid_amount': paidAmount,
      'payment_method': paymentMethod,
    };

    final response = await _apiClient.post(
      ApiConstants.transactions,
      body: payload,
      headers: _buildHeaders(token),
    );

    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      // Struktur struk respons: { data: { transaction: { ... }, formatted_total: ... } }
      if (data['transaction'] is Map<String, dynamic>) {
        return TransactionModel.fromJson(
            data['transaction'] as Map<String, dynamic>);
      }
      return TransactionModel.fromJson(data);
    }

    throw Exception('Gagal memproses data transaksi dari server.');
  }

  @override
  Future<TransactionModel?> getTransactionById(
    String id, {
    String? token,
  }) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return null;

    final endpoint = ProductModel.isValidBackendUuid(trimmedId)
        ? ApiConstants.transactionReceipt(trimmedId)
        : ApiConstants.transactionReceiptByCode(trimmedId);

    final response = await _apiClient.get(
      endpoint,
      headers: _buildHeaders(token),
    );

    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      if (data['transaction'] is Map<String, dynamic>) {
        return TransactionModel.fromJson(
            data['transaction'] as Map<String, dynamic>);
      }
      return TransactionModel.fromJson(data);
    }
    return null;
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    int page = 1,
    int limit = 20,
    String? token,
  }) async {
    final response = await _apiClient.get(
      ApiConstants.transactions,
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
      },
      headers: _buildHeaders(token),
    );

    final dynamic data = response['data'];
    List<dynamic> rawItems = [];

    if (data is Map && data['items'] is List) {
      rawItems = data['items'] as List<dynamic>;
    } else if (data is List) {
      rawItems = data;
    }

    return rawItems
        .whereType<Map<String, dynamic>>()
        .map((item) => TransactionModel.fromJson(item))
        .toList();
  }
}
