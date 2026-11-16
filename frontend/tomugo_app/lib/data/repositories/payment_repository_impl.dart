// Implementasi repository gateway pembayaran Duitku Sandbox untuk TOMUGO
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/payment_repository.dart';
import '../models/duitku_invoice_model.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final ApiClient _apiClient;
  static const String merchantCode = String.fromEnvironment(
    'DUITKU_MERCHANT_CODE',
    defaultValue: 'DS37759',
  );
  static const String apiKey = String.fromEnvironment(
    'DUITKU_API_KEY',
    defaultValue: '',
  );
  static const String sandboxDirectUrl =
      'https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry';
  static const String sandboxStatusUrl =
      'https://sandbox.duitku.com/webapi/api/merchant/transactionStatus';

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
    // 1. Coba panggil melalui backend API resmi
    try {
      final headers = <String, String>{};
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }

      final res = await _apiClient.post(
        ApiConstants.duitkuInquiry,
        body: {
          'merchantOrderId': orderId,
          'paymentAmount': amount,
          'paymentMethod': 'SP', // QRIS
          'productDetails': productDetails,
          'email': email,
          'customerVaName': customerName,
          'callbackUrl': ApiConstants.baseUrl + ApiConstants.duitkuCallback,
        },
        headers: headers.isNotEmpty ? headers : null,
      );

      final dynamic data = res['data'];
      if (data is Map<String, dynamic>) {
        return DuitkuInvoiceModel.fromJson(data);
      }
    } catch (_) {
      // Backend offline atau jaringan terputus, lanjutkan ke pemanggilan direct Duitku Sandbox
    }

    // 2. Direct Sandbox Integration (hanya jika direct apiKey dikonfigurasi via environment)
    if (apiKey.isEmpty) {
      return null;
    }

    try {
      final rawSignature = '$merchantCode$orderId$amount$apiKey';
      final signature = md5.convert(utf8.encode(rawSignature)).toString();

      final payload = {
        'paymentAmount': amount,
        'merchantOrderId': orderId,
        'productDetails':
            productDetails.isNotEmpty ? productDetails : 'Belanja TOMUGO',
        'email': email.isNotEmpty ? email : 'pelanggan@tomugo.com',
        'paymentMethod': 'SP', // QRIS ShopeePay / All e-Wallet
        'merchantCode': merchantCode,
        'signature': signature,
        'customerVaName':
            customerName.isNotEmpty ? customerName : 'Pelanggan TOMUGO',
        'callbackUrl':
            'https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback',
        'returnUrl':
            'https://api-tomugo.zenx.my.id/api/v1/payments/duitku/return',
        'expiryPeriod': 60,
      };

      final response = await http.post(
        Uri.parse(sandboxDirectUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic>) {
          return DuitkuInvoiceModel.fromJson(body);
        }
      }
    } catch (_) {}

    return null;
  }

  @override
  Future<bool> checkTransactionStatus(String orderId, {String? token}) async {
    // 1. Coba melalui backend API
    try {
      final headers = <String, String>{};
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }

      final res = await _apiClient.get(
        ApiConstants.duitkuStatus(orderId),
        headers: headers.isNotEmpty ? headers : null,
      );

      final dynamic data = res['data'];
      if (data is Map<String, dynamic>) {
        return data['is_paid'] == true || data['statusCode'] == '00';
      }
    } catch (_) {}

    // 2. Direct Status Check ke server Duitku Sandbox (hanya jika direct apiKey dikonfigurasi)
    if (apiKey.isEmpty) {
      return false;
    }

    try {
      final rawSignature = '$merchantCode$orderId$apiKey';
      final signature = md5.convert(utf8.encode(rawSignature)).toString();

      final payload = {
        'merchantCode': merchantCode,
        'merchantOrderId': orderId,
        'signature': signature,
      };

      final response = await http.post(
        Uri.parse(sandboxStatusUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic>) {
          return body['statusCode'] == '00';
        }
      }
    } catch (_) {}

    return false;
  }
}
