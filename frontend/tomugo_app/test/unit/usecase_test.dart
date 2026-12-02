import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/duitku_invoice_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/transaction_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/payment_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/payment_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';

class _RecordingPaymentRepo implements PaymentRepository {
  String? lastCheckedId;
  String? lastToken;
  bool nextPaid = true;

  @override
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  }) async {
    return DuitkuInvoiceModel(
      merchantCode: 'DS37759',
      reference: 'DUITKU-REF-999',
      paymentUrl: 'https://sandbox.duitku.com/inv/999',
      qrString: '000201QR',
      amount: amount,
      statusCode: '00',
      statusMessage: 'SUCCESS',
    );
  }

  @override
  Future<bool> checkTransactionStatus(String orderId, {String? token}) async {
    lastCheckedId = orderId;
    lastToken = token;
    return nextPaid;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
  });

  tearDown(() {
    AuthController(repository: MockAuthRepository()).reset();
    AuthLocalDataSource().disableAndResetForTesting();
  });

  group('Session, Payment & POS Use-Case Flows [TMG-130]', () {
    test(
        'AuthController.refreshSession memperbarui access token pada 200 dan clear sesi pada 401',
        () async {
      bool expireRefresh = false;
      final api = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.url.path == ApiConstants.googleLogin) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'access_token': 'jwt-access-1',
                  'refresh_token': 'refresh-token-1',
                  'user': {
                    'id': 'u-buyer-1',
                    'email': 'buyer@tomugo.com',
                    'name': 'Rina Pembeli',
                    'role': 'pembeli',
                    'is_active': true,
                  }
                }
              }),
              200,
            );
          }
          if (request.url.path == ApiConstants.refreshToken) {
            final decoded = jsonDecode(request.body) as Map<String, dynamic>;
            expect(decoded['refresh_token'], isNotEmpty);
            if (expireRefresh) {
              return http.Response(
                jsonEncode(
                    {'success': false, 'message': 'refresh token kedaluwarsa'}),
                401,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'access_token': 'jwt-access-2',
                  'refresh_token': 'refresh-token-2',
                  'expires_in': 900,
                }
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final repo = AuthRepositoryImpl(apiClient: api);
      final auth = AuthController(repository: repo);
      auth.reset();

      final login =
          await auth.signInWithGoogle(emailOrToken: 'google-id-token');
      expect(login.status, AuthStatus.authenticated);
      expect(auth.accessToken, equals('jwt-access-1'));

      final refreshed = await auth.refreshSession();
      expect(refreshed.status, AuthStatus.authenticated);
      expect(auth.accessToken, equals('jwt-access-2'));
      expect(repo.refreshToken, equals('refresh-token-2'));

      expireRefresh = true;
      final expired = await auth.refreshSession();
      expect(expired.status, AuthStatus.sessionExpired);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.isGuest, isTrue);
      expect(auth.accessToken, isNull);
    });

    test(
        'PaymentController.checkStatus mengirim merchantOrderId ke backend /payments/duitku/status/:orderId',
        () async {
      final repo = _RecordingPaymentRepo();
      final controller = PaymentController(repository: repo);
      controller.reset();

      await controller.generateQris(
        orderId: 'TMG-ORD-12345',
        amount: 25000,
        customerName: 'Dewi Kasir',
        email: 'kasir@tomugo.com',
        productDetails: 'Beras 1kg',
        token: 'kasir-jwt',
      );

      final paid = await controller.checkStatus(token: 'kasir-jwt');
      expect(paid, isTrue);
      expect(repo.lastCheckedId, equals('TMG-ORD-12345'));
      expect(repo.lastToken, equals('kasir-jwt'));
    });

    test(
        'PosController.checkoutOnline menolak fake offline fallback saat token aktif mengalami 401/400 error',
        () async {
      final api = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.url.path == ApiConstants.transactions) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'uang yang diterima kurang dari total belanja'
              }),
              400,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final productController = ProductController();
      productController.resetDefaultProducts();
      final pos = PosController();
      pos.resetDemoData();
      pos.setTransactionRepository(TransactionRepositoryImpl(apiClient: api));

      const product = ProductModel(
        id: 'PRD-001',
        name: 'Minyak Goreng',
        unit: '1 liter',
        sellingPrice: 18000,
        costPrice: 15000,
        stock: 24,
      );
      expect(pos.addToCart(product), isTrue);
      final beforeTxCount = pos.transactions.length;

      final tx = await pos.checkoutOnline(
        paidAmount: 20000,
        token: 'kasir-jwt-aktif',
        cashierName: 'Dewi Kasir',
      );

      expect(tx, isNull);
      expect(pos.lastErrorMessage,
          contains('uang yang diterima kurang dari total belanja'));
      expect(pos.cartItems.length, equals(1));
      expect(pos.transactions.length, equals(beforeTxCount));
      expect(productController.getProductById('PRD-001')?.stock, equals(24));
    });
  });
}
