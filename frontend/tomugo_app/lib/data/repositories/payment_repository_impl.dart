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

  /// Memetakan label/slug metode pembayaran aplikasi ke kode channel resmi Duitku.
  static String resolveDuitkuMethodCode(String rawMethod) {
    final normalized = rawMethod.trim().toUpperCase();
    switch (normalized) {
      case 'SP':
      case 'BC':
      case 'M2':
      case 'BR':
      case 'I1':
      case 'OV':
      case 'DA':
        return normalized;
      case 'BK':
        return 'BC';
      case 'BN':
        return 'I1';
      default:
        final lower = rawMethod.trim().toLowerCase();
        if (lower.contains('mandiri')) return 'M2';
        if (lower.contains('bri')) return 'BR';
        if (lower.contains('bni')) return 'I1';
        if (lower.contains('bca') || lower.contains('va')) return 'BC';
        if (lower.contains('ovo')) return 'OV';
        if (lower.contains('dana')) return 'DA';
        return 'SP'; // QRIS default
    }
  }

  @override
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String paymentMethod = 'SP',
    String? phoneNumber,
    String? token,
  }) async {
    try {
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final channelCode = resolveDuitkuMethodCode(paymentMethod);
      final res = await _apiClient.post(
        ApiConstants.duitkuInquiry,
        body: {
          'merchantOrderId': orderId,
          'paymentAmount': amount,
          'paymentMethod': channelCode,
          'productDetails':
              productDetails.isNotEmpty ? productDetails : 'Belanja TOMUGO',
          'email': email.isNotEmpty ? email : 'pelanggan@tomugo.com',
          'customerVaName':
              customerName.isNotEmpty ? customerName : 'Pelanggan TOMUGO',
          if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
            'phoneNumber': phoneNumber.trim(),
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
      throw const FormatException(
        'Format respons tagihan pembayaran dari server tidak valid.',
      );
    } catch (e) {
      debugPrint('PaymentRepositoryImpl.createQrisInvoice error: $e');
      rethrow;
    }
  }

  /// Memicu verifikasi status pesanan ke Duitku atau konfirmasi Sandbox melalui backend.
  Future<bool> verifyOrderPayment(
    String orderId, {
    String? token,
    bool confirmSandbox = false,
  }) async {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final res = await _apiClient.post(
      ApiConstants.verifyOrderPayment(orderId),
      body: confirmSandbox ? const {'confirm_sandbox': true} : const {},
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
    return false;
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
      return false;
    } catch (e) {
      debugPrint('PaymentRepositoryImpl.checkTransactionStatus error: $e');
      rethrow;
    }
  }
}
