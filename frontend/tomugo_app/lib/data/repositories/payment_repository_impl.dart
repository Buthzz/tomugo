// Implementasi repository gateway pembayaran terintegrasi REST API backend TOMUGO
import 'package:flutter/foundation.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/payment_repository.dart';
import '../models/duitku_invoice_model.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final ApiClient _apiClient;

  PaymentRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  @override
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  }) async {
    try {
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final res = await _apiClient.post(
        ApiConstants.duitkuInquiry,
        body: {
          'merchantOrderId': orderId,
          'paymentAmount': amount,
          'paymentMethod': 'SP', // QRIS ShopeePay / All e-Wallet
          'productDetails':
              productDetails.isNotEmpty ? productDetails : 'Belanja TOMUGO',
          'email': email.isNotEmpty ? email : 'pelanggan@tomugo.com',
          'customerVaName':
              customerName.isNotEmpty ? customerName : 'Pelanggan TOMUGO',
        },
        headers: headers.isNotEmpty ? headers : null,
      );

      final dynamic data = res['data'] ?? res;
      if (data is Map<String, dynamic>) {
        final invoiceData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return DuitkuInvoiceModel.fromJson(invoiceData);
      }
    } catch (e) {
      debugPrint('PaymentRepositoryImpl.createQrisInvoice error: $e');
    }

    return null;
  }

  @override
  Future<bool> checkTransactionStatus(String orderId, {String? token}) async {
    try {
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final res = await _apiClient.get(
        ApiConstants.duitkuStatus(orderId),
        headers: headers.isNotEmpty ? headers : null,
      );

      final dynamic data = res['data'] ?? res;
      if (data is Map<String, dynamic>) {
        final statusData = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        return statusData['isPaid'] == true ||
            statusData['is_paid'] == true ||
            statusData['statusCode'] == '00';
      }
    } catch (e) {
      debugPrint('PaymentRepositoryImpl.checkTransactionStatus error: $e');
    }

    return false;
  }
}
