import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/sales_report_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/sales_report_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/sales_report_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';

class _StubApiClient implements ApiClient {
  final Map<String, Map<String, dynamic>> getResponses = {};
  final List<String> requestedEndpoints = [];
  Exception? errorToThrow;

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    requestedEndpoints.add(endpoint);
    if (errorToThrow != null) throw errorToThrow!;
    return getResponses[endpoint] ?? {'success': true, 'data': []};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};
}

class _CountingSalesReportRepository implements SalesReportRepository {
  int callCount = 0;
  DateTime? lastStart;
  DateTime? lastEnd;
  SalesReportSummary? nextSummary;
  Exception? errorToThrow;

  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    callCount++;
    lastStart = startDate;
    lastEnd = endDate;
    if (errorToThrow != null) throw errorToThrow!;
    return nextSummary ??
        SalesReportSummary.aggregate(
          startDate: startDate,
          endDate: endDate,
          transactions: const [],
          orders: const [],
        );
  }
}

void main() {
  group('SalesReportSummary Aggregation & Formatting', () {
    test(
        'mengagregasi transaksi POS + pesanan online sah secara konsisten dan mengecualikan pending/cancelled/luar periode',
        () {
      const minyak = ProductModel(
        id: 'PRD-001',
        name: 'Minyak Goreng',
        unit: '1 liter',
        sellingPrice: 18000,
        costPrice: 15000,
        stock: 20,
      );
      const gula = ProductModel(
        id: 'PRD-002',
        name: 'Gula Pasir',
        unit: '1 kg',
        sellingPrice: 17000,
        costPrice: 14000,
        stock: 15,
      );

      final transactions = [
        TransactionModel(
          id: 'TRX-1',
          timestamp: DateTime(2026, 11, 20, 9, 30),
          items: const [
            CartItemModel(product: minyak, quantity: 2),
          ],
          totalAmount: 36000,
          paidAmount: 40000,
          changeAmount: 4000,
        ),
        // Di luar periode (harus diabaikan)
        TransactionModel(
          id: 'TRX-OLD',
          timestamp: DateTime(2026, 11, 10, 8, 0),
          items: const [
            CartItemModel(product: gula, quantity: 5),
          ],
          totalAmount: 85000,
          paidAmount: 100000,
          changeAmount: 15000,
        ),
      ];

      final orders = [
        // Sah (delivered)
        OrderModel(
          id: 'ORD-1',
          orderNumber: 'ORD-001',
          buyerId: 'B1',
          buyerName: 'Siti',
          buyerPhone: '0812',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [
            CartItemModel(product: minyak, quantity: 3),
            CartItemModel(product: gula, quantity: 1),
          ],
          subtotal: 71000,
          shippingCost: 0,
          totalAmount: 71000,
          status: OrderStatus.delivered,
          createdAt: DateTime(2026, 11, 22, 14, 0),
          updatedAt: DateTime(2026, 11, 22, 15, 0),
        ),
        // Pending payment -> TIDAK boleh dihitung
        OrderModel(
          id: 'ORD-PENDING',
          orderNumber: 'ORD-002',
          buyerId: 'B2',
          buyerName: 'Budi',
          buyerPhone: '0813',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: gula, quantity: 10)],
          subtotal: 170000,
          shippingCost: 0,
          totalAmount: 170000,
          status: OrderStatus.pendingPayment,
          createdAt: DateTime(2026, 11, 21, 10, 0),
          updatedAt: DateTime(2026, 11, 21, 10, 0),
        ),
        // Cancelled -> TIDAK boleh dihitung
        OrderModel(
          id: 'ORD-CANCEL',
          orderNumber: 'ORD-003',
          buyerId: 'B3',
          buyerName: 'Ani',
          buyerPhone: '0814',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: gula, quantity: 4)],
          subtotal: 68000,
          shippingCost: 0,
          totalAmount: 68000,
          status: OrderStatus.cancelled,
          createdAt: DateTime(2026, 11, 22, 11, 0),
          updatedAt: DateTime(2026, 11, 22, 11, 0),
        ),
      ];

      final summary = SalesReportSummary.aggregate(
        startDate: DateTime(2026, 11, 20),
        endDate: DateTime(2026, 11, 22),
        transactions: transactions,
        orders: orders,
        productCostById: const {
          'PRD-001': 15000,
          'PRD-002': 14000,
        },
      );

      // 3 hari kontinyu: 20, 21, 22 Nov 2026
      expect(summary.dailyPoints.length, equals(3));
      expect(summary.totalRevenue, equals(107000)); // 36.000 + 71.000
      expect(summary.totalCost, equals(89000)); // 5*15.000 + 1*14.000
      expect(summary.grossProfit, equals(18000));
      expect(summary.totalTransactions, equals(2));
      expect(summary.posTransactionCount, equals(1));
      expect(summary.onlineOrderCount, equals(1));

      // Konsistensi absolut antara ringkasan & titik grafik harian
      final sumChartRevenue =
          summary.dailyPoints.fold<int>(0, (s, p) => s + p.revenue);
      final sumChartCount =
          summary.dailyPoints.fold<int>(0, (s, p) => s + p.transactionCount);
      expect(sumChartRevenue, equals(summary.totalRevenue));
      expect(sumChartCount, equals(summary.totalTransactions));

      // Produk terlaris terurut benar
      expect(summary.topProducts.length, equals(2));
      expect(summary.topProducts.first.productName, equals('Minyak Goreng'));
      expect(summary.topProducts.first.quantitySold, equals(5));
      expect(summary.topProducts.last.productName, equals('Gula Pasir'));
      expect(summary.topProducts.last.quantitySold, equals(1));

      // Format ringkas Rupiah & tanggal
      expect(SalesReportSummary.formatCompactRupiah(0), equals('Rp0'));
      expect(SalesReportSummary.formatCompactRupiah(50000), equals('Rp50rb'));
      expect(
          SalesReportSummary.formatCompactRupiah(1500000), equals('Rp1,5jt'));
      expect(SalesReportSummary.formatRupiah(-15000), equals('-Rp15.000'));
    });
  });

  group('SalesReportRepositoryImpl Official API Integration', () {
    test(
        'mengambil data dari endpoint resmi dan menghidrasi detail item pesanan online',
        () async {
      final api = _StubApiClient();
      api.getResponses[ApiConstants.transactions] = {
        'success': true,
        'data': {
          'items': [
            {
              'id': 'TRX-101',
              'code': 'TRX-101',
              'total_amount': 36000,
              'paid_amount': 50000,
              'change_amount': 14000,
              'created_at': '2026-11-25T08:00:00',
              'items': [
                {
                  'product_id': 'PRD-001',
                  'product_name': 'Minyak Goreng',
                  'product_unit': '1 liter',
                  'quantity': 2,
                  'unit_price': 18000,
                  'subtotal': 36000,
                }
              ],
            }
          ]
        }
      };
      api.getResponses[ApiConstants.storeOrders] = {
        'success': true,
        'data': {
          'items': [
            {
              'id': 'ord-999',
              'order_number': 'ORD-999',
              'status': 'paid',
              'subtotal': 17000,
              'total_amount': 17000,
              'created_at': '2026-11-26T10:00:00',
            }
          ]
        }
      };
      api.getResponses[ApiConstants.orderDetail('ord-999')] = {
        'success': true,
        'data': {
          'id': 'ord-999',
          'order_number': 'ORD-999',
          'status': 'paid',
          'subtotal': 17000,
          'total_amount': 17000,
          'created_at': '2026-11-26T10:00:00',
          'items': [
            {
              'product_id': 'PRD-002',
              'product_name': 'Gula Pasir',
              'product_unit': '1 kg',
              'quantity': 1,
              'unit_price': 17000,
              'subtotal': 17000,
            }
          ]
        }
      };
      api.getResponses[ApiConstants.products] = {
        'success': true,
        'data': {
          'items': [
            {
              'id': 'PRD-001',
              'name': 'Minyak Goreng',
              'sell_price': 18000,
              'buy_price': 15000,
              'stock': 20,
            },
            {
              'id': 'PRD-002',
              'name': 'Gula Pasir',
              'sell_price': 17000,
              'buy_price': 14000,
              'stock': 15,
            },
          ]
        }
      };

      final repo = SalesReportRepositoryImpl(apiClient: api);
      final summary = await repo.getSalesReport(
        startDate: DateTime(2026, 11, 25),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      expect(api.requestedEndpoints, contains(ApiConstants.transactions));
      expect(api.requestedEndpoints, contains(ApiConstants.storeOrders));
      expect(api.requestedEndpoints, contains(ApiConstants.products));
      expect(
        api.requestedEndpoints,
        contains(ApiConstants.orderDetail('ord-999')),
      );
      expect(summary.totalRevenue, equals(53000));
      expect(summary.totalCost, equals(44000));
      expect(summary.grossProfit, equals(9000));
      expect(summary.topProducts.length, equals(2));
    });

    test('menolak token kosong dan meneruskan error jaringan tanpa data dummy',
        () async {
      final api = _StubApiClient();
      final repo = SalesReportRepositoryImpl(apiClient: api);

      await expectLater(
        () => repo.getSalesReport(
          startDate: DateTime(2026, 11, 20),
          endDate: DateTime(2026, 11, 26),
          token: null,
        ),
        throwsA(isA<ClientException>()),
      );

      api.errorToThrow = const NetworkException(message: 'Jaringan terputus');
      await expectLater(
        () => repo.getSalesReport(
          startDate: DateTime(2026, 11, 20),
          endDate: DateTime(2026, 11, 26),
          token: 'owner-jwt',
        ),
        throwsA(isA<NetworkException>()),
      );
    });
  });

  group('SalesReportController RBAC & Preset Filtering', () {
    late AuthController authController;
    late _CountingSalesReportRepository fakeRepo;

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      authController.setCurrentUser(null);
      fakeRepo = _CountingSalesReportRepository();
    });

    tearDown(() {
      authController.setCurrentUser(null);
    });

    test(
        'Kasir dan Pembeli diblokir ketat oleh RBAC dan tidak pernah memanggil repositori HPP/laba',
        () async {
      for (final restrictedRole in [UserRole.cashier, UserRole.buyer]) {
        authController.setCurrentUser(
          AuthUser(
            id: 'usr-${restrictedRole.name}',
            email: '${restrictedRole.name}@tomugo.com',
            name: 'Pengguna ${restrictedRole.name}',
            role: restrictedRole,
            isProfileComplete: true,
            token: 'restricted-jwt',
          ),
        );

        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await controller.loadReport();
        expect(controller.isAccessDenied, isTrue);
        expect(controller.summary, isNull);
        expect(fakeRepo.callCount, equals(0));
      }
    });

    test('Owner dapat memuat laporan dan mengganti preset 7 hari / 30 hari',
        () async {
      authController.setCurrentUser(
        const AuthUser(
          id: 'usr-owner',
          email: 'owner@tomugo.com',
          name: 'Pemilik Toko',
          role: UserRole.owner,
          isProfileComplete: true,
          token: 'owner-jwt',
        ),
      );

      final controller = SalesReportController(
        repository: fakeRepo,
        authController: authController,
        nowProvider: () => DateTime(2026, 11, 26),
      );

      await controller.selectPreset(SalesReportPreset.today);
      expect(fakeRepo.lastStart, equals(DateTime(2026, 11, 26)));
      expect(fakeRepo.lastEnd, equals(DateTime(2026, 11, 26)));

      await controller.selectPreset(SalesReportPreset.last30Days);
      expect(fakeRepo.lastStart, equals(DateTime(2026, 10, 28)));
      expect(fakeRepo.lastEnd, equals(DateTime(2026, 11, 26)));
      expect(fakeRepo.callCount, equals(2));
    });

    test(
        'mempaginasi HPP produk lintas halaman dan menandai isTruncated saat batas halaman tercapai',
        () async {
      final pagedApi = _PagedStubApiClient();
      final repo = SalesReportRepositoryImpl(apiClient: pagedApi);

      final summary = await repo.getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      // Produk page 2 (PRD-101) HPP-nya 7000 berhasil dipakai (cost = 7000 x 2 = 14000)
      expect(pagedApi.productPagesRequested, equals([1, 2]));
      expect(summary.totalCost, greaterThanOrEqualTo(14000));
      // Transaksi mencapai batas 5 halaman (500 item) -> wajib ditandai parsial
      expect(summary.isTruncated, isTrue);
      expect(summary.truncationReasons, isNotEmpty);
    });
  });
}

class _PagedStubApiClient implements ApiClient {
  final List<int> productPagesRequested = [];

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final page = int.tryParse(queryParameters?['page'] ?? '1') ?? 1;
    if (endpoint == ApiConstants.transactions) {
      return {
        'success': true,
        'data': {
          'items': List.generate(
            100,
            (i) => {
              'id': 'TRX-$page-$i',
              'total_amount': 10000,
              'paid_amount': 10000,
              'change_amount': 0,
              'created_at': '2026-11-26T10:00:00',
              'items': [
                {
                  'product_id': 'PRD-101',
                  'product_name': 'Produk Halaman Dua',
                  'product_unit': 'pcs',
                  'quantity': page == 1 && i == 0 ? 2 : 1,
                  'unit_price': 10000,
                  'subtotal': 10000,
                }
              ],
            },
          ),
        },
      };
    }
    if (endpoint == ApiConstants.products) {
      productPagesRequested.add(page);
      if (page == 1) {
        return {
          'success': true,
          'data': {
            'items': List.generate(
              100,
              (i) => {
                'id': 'PRD-${i + 1}',
                'name': 'Produk $i',
                'sell_price': 10000,
                'buy_price': 8000,
                'stock': 10,
              },
            ),
          },
        };
      }
      return {
        'success': true,
        'data': {
          'items': [
            {
              'id': 'PRD-101',
              'name': 'Produk Halaman Dua',
              'sell_price': 10000,
              'buy_price': 7000,
              'stock': 10,
            }
          ],
        },
      };
    }
    return {'success': true, 'data': []};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      {'success': true};
}
