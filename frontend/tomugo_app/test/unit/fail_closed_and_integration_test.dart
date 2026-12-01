import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/config/app_config.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/payment_repository_impl.dart';
import 'package:tomugo_app/data/repositories/sales_report_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';

class _RecordingMockApiClient implements ApiClient {
  final List<String> getEndpoints = [];
  final List<String> postEndpoints = [];
  Map<String, dynamic>? lastPostBody;
  Exception? errorToThrow;
  Map<String, dynamic>? nextResponse;

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    getEndpoints.add(endpoint);
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? const {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    postEndpoints.add(endpoint);
    if (body is Map<String, dynamic>) {
      lastPostBody = body;
    }
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? const {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      nextResponse ?? const {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      nextResponse ?? const {'success': true, 'data': {}};

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      nextResponse ?? const {'success': true};
}

void main() {
  group('Fail-Closed Server & Payment/Report Live Integration', () {
    test(
        'AppConfig mengaktifkan tarif pengiriman dinamis server secara default',
        () {
      expect(AppConfig.enableDynamicShippingRates, isTrue);
    });

    test(
        'PaymentRepositoryImpl memetakan channel Duitku (QRIS & VA), mengirim method, dan fail-closed saat server offline',
        () async {
      final apiClient = _RecordingMockApiClient()
        ..nextResponse = {
          'success': true,
          'data': {
            'merchantCode': 'DS123',
            'reference': 'REF-VA-001',
            'paymentUrl': 'https://sandbox.duitku.com/va',
            'vaNumber': '82770011223344',
            'amount': 55000,
            'statusCode': '00',
            'statusMessage': 'SUCCESS',
          },
        };
      final repo = PaymentRepositoryImpl(apiClient: apiClient);

      final invoice = await repo.createQrisInvoice(
        orderId: 'ORD-001',
        amount: 55000,
        customerName: 'Rina',
        email: 'rina@tomugo.com',
        productDetails: 'Pesanan #ORD-001',
        paymentMethod: 'va_bca',
        token: 'jwt-buyer',
      );

      expect(apiClient.postEndpoints, [ApiConstants.duitkuInquiry]);
      expect(apiClient.lastPostBody?['paymentMethod'], 'BC');
      expect(invoice?.vaNumber, '82770011223344');
      expect(PaymentRepositoryImpl.resolveDuitkuMethodCode('va_bni'), 'I1');
      expect(PaymentRepositoryImpl.resolveDuitkuMethodCode('qris'), 'SP');

      // Verify fallback endpoint & sandbox confirm payload
      apiClient.nextResponse = {
        'success': true,
        'data': {'is_paid': true, 'status': 'paid'},
      };
      final paid = await repo.verifyOrderPayment(
        'ord-uuid',
        token: 'jwt',
        confirmSandbox: true,
      );
      expect(paid, isTrue);
      expect(
        apiClient.postEndpoints.last,
        ApiConstants.verifyOrderPayment('ord-uuid'),
      );
      expect(apiClient.lastPostBody?['confirm_sandbox'], isTrue);

      // Fail closed on network failure
      apiClient.errorToThrow =
          const NetworkException(message: 'Server sedang tidak aktif');
      await expectLater(
        () => repo.createQrisInvoice(
          orderId: 'ORD-001',
          amount: 55000,
          customerName: 'Rina',
          email: 'rina@tomugo.com',
          productDetails: 'Pesanan #ORD-001',
          paymentMethod: 'qris',
          token: 'jwt-buyer',
        ),
        throwsA(isA<NetworkException>()),
      );
    });

    test(
        'SalesReportRepositoryImpl memakai GET /api/v1/reports/sales & fail-closed saat server gagal',
        () async {
      final apiClient = _RecordingMockApiClient()
        ..nextResponse = {
          'success': true,
          'data': {
            'start_date': '2026-12-01T00:00:00Z',
            'end_date': '2026-12-01T23:59:59Z',
            'pos_cash_revenue': 100000,
            'pos_non_cash_revenue': 50000,
            'pos_transaction_count': 3,
            'online_order_revenue': 75000,
            'online_order_count': 2,
            'total_revenue': 225000,
            'total_cost': 180000,
            'total_transactions': 5,
            'daily_points': [
              {
                'date': '2026-12-01',
                'revenue': 225000,
                'cost_of_goods': 180000,
                'gross_profit': 45000,
                'transaction_count': 5,
              },
            ],
            'top_products': [
              {
                'product_id': 'prd-1',
                'name': 'Beras Pulen',
                'unit': '5 kg',
                'total_sold': 4,
                'total_revenue': 225000,
              },
            ],
            'missing_cost_products': [
              {
                'product_id': 'prd-2',
                'name': 'Kerupuk',
                'qty_sold': 1,
              },
            ],
          },
        };

      final repo = SalesReportRepositoryImpl(apiClient: apiClient);
      final report = await repo.getSalesReport(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 1),
        token: 'owner-jwt',
      );

      expect(apiClient.getEndpoints, [ApiConstants.salesReport]);
      expect(report.totalRevenue, 225000);
      expect(report.totalCost, 180000);
      expect(report.grossProfit, 45000);
      expect(report.posCashRevenue, 100000);
      expect(report.posNonCashRevenue, 50000);
      expect(report.onlineOrderRevenue, 75000);
      expect(report.missingCostProducts.single.productName, 'Kerupuk');

      // Server error / network failure tidak pernah jatuh ke fallback atau angka nol palsu
      apiClient.errorToThrow =
          const ServerException(message: 'Database server tidak terjangkau');
      await expectLater(
        () => repo.getSalesReport(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 1),
          token: 'owner-jwt',
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test(
        'ShippingRepositoryImpl getPickupOption fail-closed saat store API down',
        () async {
      final apiClient = _RecordingMockApiClient()
        ..errorToThrow =
            const NetworkException(message: 'Koneksi ke server terputus');
      final repo = ShippingRepositoryImpl(
        apiClient: apiClient,
        useRemoteShippingApi: true,
      );

      await expectLater(
        () => repo.getPickupOption(),
        throwsA(isA<NetworkException>()),
      );
    });

    test(
        'CartController mempertahankan keranjang Tamu setelah login Pembeli & OrderRepositoryImpl mengirim buyer_phone wajib',
        () async {
      final auth = AuthController();
      await auth.logout();

      const prod = ProductModel(
        id: '00000000-0000-0000-0000-000000000068',
        name: 'Indomie Goreng',
        category: 'Sembako',
        sellingPrice: 3200,
        costPrice: 2700,
        stock: 20,
        unit: '85g',
      );
      final cart = CartController(authController: auth);
      cart.clearCart();
      cart.addToCart(prod, quantity: 4);
      expect(cart.items.length, 1);
      expect(cart.items.first.quantity, 4);

      auth.setCurrentUser(const AuthUser(
        id: 'buyer-guest-merge-01',
        email: 'pembeli.uji@gmail.com',
        name: 'Pembeli Uji',
        role: UserRole.buyer,
        isProfileComplete: true,
      ));

      expect(cart.items.length, 1);
      expect(cart.items.first.product.id, prod.id);
      expect(cart.items.first.quantity, 4);

      final apiClient = _RecordingMockApiClient()
        ..nextResponse = {
          'success': true,
          'data': {
            'id': 'ord-uuid-phone-01',
            'order_number': 'ORD-TEST-PHONE',
            'buyer_id': 'buyer-guest-merge-01',
            'status': 'pending_payment',
            'delivery_type': 'pickup',
            'shipping_address': '',
            'subtotal': 12800,
            'shipping_cost': 0,
            'total_amount': 12800,
            'created_at': '2026-12-01T17:00:00Z',
          },
        };
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);
      await orderRepo.createOrder(
        buyerId: 'buyer-guest-merge-01',
        buyerName: 'Pembeli Uji',
        buyerPhone: '081234567890',
        deliveryType: 'pickup',
        shippingAddress: '',
        items: cart.items,
        subtotal: 12800,
        shippingCost: 0,
        totalAmount: 12800,
        paymentMethod: 'qris',
        token: 'jwt-buyer',
      );
      expect(apiClient.lastPostBody?['buyer_phone'], '081234567890');
      expect(apiClient.lastPostBody?['payment_method'], 'qris');

      await expectLater(
        () => CartController(
          authController: auth,
          orderRepository: orderRepo,
        ).checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
          shippingCost: 0,
          buyerPhone: '',
          paymentMethod: 'qris',
        ),
        throwsException,
      );
      await auth.logout();
    });
  });
}
