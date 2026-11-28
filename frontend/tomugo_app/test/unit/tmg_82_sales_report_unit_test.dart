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
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';

class _ConfigurableReportApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String endpoint,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  ) onGet;

  final List<String> calls = [];

  _ConfigurableReportApiClient(this.onGet);

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final page = queryParameters?['page'];
    calls.add(page != null ? '$endpoint?page=$page' : endpoint);
    return onGet(endpoint, queryParameters, headers);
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

void main() {
  group('TMG-82 Tahap 2 — Unit Test Formula, Status Bisnis, Periode & Rupiah',
      () {
    const minyak = ProductModel(
      id: 'PRD-OIL',
      name: 'Minyak Goreng Sania',
      unit: '2 liter',
      sellingPrice: 36500,
      costPrice: 31250,
      stock: 40,
    );
    const beras = ProductModel(
      id: 'PRD-RICE',
      name: 'Beras Pulen Cap Jago',
      unit: '5 kg',
      sellingPrice: 72000,
      costPrice: 65500,
      stock: 20,
    );
    const kopi = ProductModel(
      id: 'PRD-COFFEE',
      name: 'Kopi Sachet Kapal',
      unit: '1 renceng',
      sellingPrice: 12000,
      costPrice: 14000, // Rugi untuk menguji skenario laba negatif
      stock: 50,
    );

    test(
        '1. Perhitungan independen Pendapatan, HPP, Laba, Jumlah Transaksi & mengecualikan ongkir online serta transaksi batal/pending',
        () {
      // Fixture independen:
      // Periode target: 2026-11-20 s.d. 2026-11-22 (3 hari)
      //
      // Transaksi yang SAH masuk hitungan:
      // - POS-1 (20 Nov 00:00:01, status completed):
      //   2x Minyak (sell=36500, cost=31250 -> rev=73000, cost=62500)
      //   1x Kopi   (sell=12000, cost=14000 -> rev=12000, cost=14000)
      //   POS-1 rev = 85.000, POS-1 cost = 76.500
      // - POS-2 (22 Nov 23:59:59, status completed):
      //   1x Beras  (sell=72000, cost=65500 -> rev=72000, cost=65500)
      //   POS-2 rev = 72.000, POS-2 cost = 65.500
      // - ORD-PAID (20 Nov 11:00, paid, subtotal=36500, shipping=10000 -> total=46500):
      //   1x Minyak (rev=36500, cost=31250; ongkir 10000 TIDAK masuk pendapatan barang)
      // - ORD-PROCESSING (21 Nov 12:00, processing, subtotal=72000, shipping=0):
      //   1x Beras (rev=72000, cost=65500)
      // - ORD-SHIPPED (21 Nov 15:00, shipped, subtotal=12000, shipping=10000 -> total=22000):
      //   1x Kopi (rev=12000, cost=14000)
      // - ORD-DELIVERED (22 Nov 18:00, delivered, subtotal=108500, shipping=0):
      //   1x Minyak (36500 / 31250) + 1x Beras (72000 / 65500)
      //
      // Transaksi yang WAJIB DIKECUALIKAN:
      // - POS-CANCELLED (status: cancelled)
      // - POS-CANCELED (status: canceled)
      // - POS-PENDING (status: pending)
      // - POS-BEFORE (19 Nov 23:59:59 -> luar periode)
      // - POS-AFTER (23 Nov 00:00:00 -> luar periode)
      // - ORD-PENDING (OrderStatus.pendingPayment)
      // - ORD-CANCEL (OrderStatus.cancelled)
      //
      // Hitungan independen:
      // Revenue = 85.000 + 72.000 + 36.500 + 72.000 + 12.000 + 108.500 = 386.000
      // COGS/HPP = (4 * 31.250) + (3 * 65.500) + (2 * 14.000)
      //          = 125.000 + 196.500 + 28.000 = 349.500
      // Laba Kotor = 386.000 - 349.500 = 36.500
      // Jumlah transaksi = 2 POS + 4 Online = 6 transaksi
      const expectedRevenue = 85000 + 72000 + 36500 + 72000 + 12000 + 108500;
      const expectedCost = (4 * 31250) + (3 * 65500) + (2 * 14000);
      const expectedProfit = expectedRevenue - expectedCost;
      expect(expectedRevenue, equals(386000));
      expect(expectedCost, equals(349500));
      expect(expectedProfit, equals(36500));

      final transactions = [
        TransactionModel(
          id: 'POS-1',
          timestamp: DateTime(2026, 11, 20, 0, 0, 1),
          items: const [
            CartItemModel(product: minyak, quantity: 2),
            CartItemModel(product: kopi, quantity: 1),
          ],
          totalAmount: 85000,
          paidAmount: 90000,
          changeAmount: 5000,
          status: 'completed',
        ),
        TransactionModel(
          id: 'POS-2',
          timestamp: DateTime(2026, 11, 22, 23, 59, 59),
          items: const [CartItemModel(product: beras, quantity: 1)],
          totalAmount: 72000,
          paidAmount: 72000,
          changeAmount: 0,
          status: 'completed',
        ),
        TransactionModel(
          id: 'POS-CANCELLED',
          timestamp: DateTime(2026, 11, 21, 9, 0),
          items: const [CartItemModel(product: beras, quantity: 5)],
          totalAmount: 360000,
          paidAmount: 360000,
          changeAmount: 0,
          status: 'cancelled',
        ),
        TransactionModel(
          id: 'POS-CANCELED',
          timestamp: DateTime(2026, 11, 21, 9, 30),
          items: const [CartItemModel(product: beras, quantity: 2)],
          totalAmount: 144000,
          paidAmount: 144000,
          changeAmount: 0,
          status: 'canceled',
        ),
        TransactionModel(
          id: 'POS-PENDING',
          timestamp: DateTime(2026, 11, 21, 10, 0),
          items: const [CartItemModel(product: minyak, quantity: 10)],
          totalAmount: 365000,
          paidAmount: 0,
          changeAmount: 0,
          status: 'pending',
        ),
        TransactionModel(
          id: 'POS-BEFORE',
          timestamp: DateTime(2026, 11, 19, 23, 59, 59),
          items: const [CartItemModel(product: beras, quantity: 1)],
          totalAmount: 72000,
          paidAmount: 72000,
          changeAmount: 0,
        ),
        TransactionModel(
          id: 'POS-AFTER',
          timestamp: DateTime(2026, 11, 23, 0, 0, 0),
          items: const [CartItemModel(product: beras, quantity: 1)],
          totalAmount: 72000,
          paidAmount: 72000,
          changeAmount: 0,
        ),
      ];

      final orders = [
        OrderModel(
          id: 'ORD-PAID',
          orderNumber: 'ORD-01',
          buyerId: 'B1',
          buyerName: 'Buyer 1',
          buyerPhone: '081',
          deliveryType: 'courier',
          shippingAddress: 'Alamat A',
          items: const [CartItemModel(product: minyak, quantity: 1)],
          subtotal: 36500,
          shippingCost: 10000,
          totalAmount: 46500,
          status: OrderStatus.paid,
          createdAt: DateTime(2026, 11, 20, 11, 0),
          updatedAt: DateTime(2026, 11, 20, 11, 5),
        ),
        OrderModel(
          id: 'ORD-PROCESSING',
          orderNumber: 'ORD-02',
          buyerId: 'B2',
          buyerName: 'Buyer 2',
          buyerPhone: '082',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: beras, quantity: 1)],
          subtotal: 72000,
          shippingCost: 0,
          totalAmount: 72000,
          status: OrderStatus.processing,
          createdAt: DateTime(2026, 11, 21, 12, 0),
          updatedAt: DateTime(2026, 11, 21, 12, 5),
        ),
        OrderModel(
          id: 'ORD-SHIPPED',
          orderNumber: 'ORD-03',
          buyerId: 'B3',
          buyerName: 'Buyer 3',
          buyerPhone: '083',
          deliveryType: 'courier',
          shippingAddress: 'Alamat C',
          items: const [CartItemModel(product: kopi, quantity: 1)],
          subtotal: 12000,
          shippingCost: 10000,
          totalAmount: 22000,
          status: OrderStatus.shipped,
          createdAt: DateTime(2026, 11, 21, 15, 0),
          updatedAt: DateTime(2026, 11, 21, 15, 5),
        ),
        OrderModel(
          id: 'ORD-DELIVERED',
          orderNumber: 'ORD-04',
          buyerId: 'B4',
          buyerName: 'Buyer 4',
          buyerPhone: '084',
          deliveryType: 'store_delivery',
          shippingAddress: 'Alamat D',
          items: const [
            CartItemModel(product: minyak, quantity: 1),
            CartItemModel(product: beras, quantity: 1),
          ],
          subtotal: 108500,
          shippingCost: 0,
          totalAmount: 108500,
          status: OrderStatus.delivered,
          createdAt: DateTime(2026, 11, 22, 18, 0),
          updatedAt: DateTime(2026, 11, 22, 18, 30),
        ),
        OrderModel(
          id: 'ORD-PENDING',
          orderNumber: 'ORD-05',
          buyerId: 'B5',
          buyerName: 'Buyer 5',
          buyerPhone: '085',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: beras, quantity: 4)],
          subtotal: 288000,
          shippingCost: 0,
          totalAmount: 288000,
          status: OrderStatus.pendingPayment,
          createdAt: DateTime(2026, 11, 21, 8, 0),
          updatedAt: DateTime(2026, 11, 21, 8, 0),
        ),
        OrderModel(
          id: 'ORD-CANCEL',
          orderNumber: 'ORD-06',
          buyerId: 'B6',
          buyerName: 'Buyer 6',
          buyerPhone: '086',
          deliveryType: 'pickup',
          shippingAddress: '',
          items: const [CartItemModel(product: minyak, quantity: 3)],
          subtotal: 109500,
          shippingCost: 0,
          totalAmount: 109500,
          status: OrderStatus.cancelled,
          createdAt: DateTime(2026, 11, 22, 10, 0),
          updatedAt: DateTime(2026, 11, 22, 10, 0),
        ),
      ];

      final summary = SalesReportSummary.aggregate(
        startDate: DateTime(2026, 11, 20),
        endDate: DateTime(2026, 11, 22),
        transactions: transactions,
        orders: orders,
        productCostById: const {
          'PRD-OIL': 31250,
          'PRD-RICE': 65500,
          'PRD-COFFEE': 14000,
        },
      );

      expect(summary.totalRevenue, equals(expectedRevenue));
      expect(summary.totalCost, equals(expectedCost));
      expect(summary.grossProfit, equals(expectedProfit));
      expect(summary.totalTransactions, equals(6));
      expect(summary.posTransactionCount, equals(2));
      expect(summary.onlineOrderCount, equals(4));

      // Verifikasi harian:
      // 20 Nov: POS-1 (85.000, cost 76.500) + ORD-PAID (36.500, cost 31.250) = rev 121.500, cost 107.750, count 2
      // 21 Nov: ORD-PROC (72.000, cost 65.500) + ORD-SHIP (12.000, cost 14.000) = rev 84.000, cost 79.500, count 2
      // 22 Nov: POS-2 (72.000, cost 65.500) + ORD-DELIV (108.500, cost 96.750) = rev 180.500, cost 162.250, count 2
      expect(summary.dailyPoints[0].revenue, equals(121500));
      expect(summary.dailyPoints[0].costOfGoods, equals(107750));
      expect(summary.dailyPoints[0].grossProfit, equals(13750));
      expect(summary.dailyPoints[0].transactionCount, equals(2));

      expect(summary.dailyPoints[1].revenue, equals(84000));
      expect(summary.dailyPoints[1].costOfGoods, equals(79500));
      expect(summary.dailyPoints[1].grossProfit, equals(4500));
      expect(summary.dailyPoints[1].transactionCount, equals(2));

      expect(summary.dailyPoints[2].revenue, equals(180500));
      expect(summary.dailyPoints[2].costOfGoods, equals(162250));
      expect(summary.dailyPoints[2].grossProfit, equals(18250));
      expect(summary.dailyPoints[2].transactionCount, equals(2));

      // Top produk: Minyak (4 terjual), Beras (3 terjual), Kopi (2 terjual)
      expect(summary.topProducts.map((p) => p.productId).toList(),
          equals(['PRD-OIL', 'PRD-RICE', 'PRD-COFFEE']));
      expect(summary.topProducts[0].quantitySold, equals(4));
      expect(summary.topProducts[0].revenue, equals(4 * 36500));
      expect(summary.topProducts[1].quantitySold, equals(3));
      expect(summary.topProducts[2].quantitySold, equals(2));
    });

    test(
        '2. TransactionModel.fromJson mem-parsing status POS dan skenario rugi (laba negatif) diformat benar',
        () {
      final cancelledTx = TransactionModel.fromJson({
        'id': 'TX-CAN',
        'total_amount': 50000,
        'paid_amount': 50000,
        'change_amount': 0,
        'status': 'CANCELLED',
        'created_at': '2026-11-26T10:00:00',
        'items': [
          {
            'product_id': 'PRD-COFFEE',
            'product_name': 'Kopi Sachet',
            'quantity': 1,
            'unit_price': 12000,
          }
        ],
      });
      final completedTx = TransactionModel.fromJson({
        'id': 'TX-OK',
        'total_amount': 24000,
        'paid_amount': 30000,
        'change_amount': 6000,
        'status': 'completed',
        'created_at': '2026-11-26T11:00:00',
        'items': [
          {
            'product_id': 'PRD-COFFEE',
            'product_name': 'Kopi Sachet',
            'quantity': 2,
            'unit_price': 12000,
          }
        ],
      });

      final summary = SalesReportSummary.aggregate(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        transactions: [cancelledTx, completedTx],
        orders: const [],
        productCostById: const {'PRD-COFFEE': 14000},
      );

      expect(cancelledTx.status, equals('cancelled'));
      expect(completedTx.status, equals('completed'));
      expect(summary.totalTransactions, equals(1));
      expect(summary.totalRevenue, equals(24000));
      expect(summary.totalCost, equals(28000));
      expect(summary.grossProfit, equals(-4000));
      expect(summary.formattedGrossProfit, equals('-Rp4.000'));
    });

    test(
        '3. Pembulatan & pemformatan Rupiah konsisten serta data kosong bersih',
        () {
      expect(SalesReportSummary.formatRupiah(0), equals('Rp0'));
      expect(SalesReportSummary.formatRupiah(1250000), equals('Rp1.250.000'));
      expect(SalesReportSummary.formatRupiah(-750), equals('-Rp750'));

      expect(SalesReportSummary.formatCompactRupiah(0), equals('Rp0'));
      expect(SalesReportSummary.formatCompactRupiah(999.4), equals('Rp999'));
      expect(SalesReportSummary.formatCompactRupiah(999.6), equals('Rp1000'));
      expect(SalesReportSummary.formatCompactRupiah(1000), equals('Rp1rb'));
      expect(SalesReportSummary.formatCompactRupiah(1550), equals('Rp1,6rb'));
      expect(
          SalesReportSummary.formatCompactRupiah(1550000), equals('Rp1,6jt'));
      expect(
          SalesReportSummary.formatCompactRupiah(-1550000), equals('-Rp1,6jt'));

      // Rentang tanggal terbalik tetap dinormalisasi & menghasilkan empty state deterministik
      final emptySummary = SalesReportSummary.aggregate(
        startDate: DateTime(2026, 11, 25),
        endDate: DateTime(2026, 11, 23),
        transactions: const [],
        orders: const [],
      );
      expect(emptySummary.isEmpty, isTrue);
      expect(emptySummary.totalRevenue, equals(0));
      expect(emptySummary.totalCost, equals(0));
      expect(emptySummary.grossProfit, equals(0));
      expect(emptySummary.dailyPoints.length, equals(3));
      expect(
          emptySummary.dailyPoints.first.date, equals(DateTime(2026, 11, 23)));
      expect(
          emptySummary.dailyPoints.last.date, equals(DateTime(2026, 11, 25)));
      expect(emptySummary.topProducts, isEmpty);
    });

    test(
        '4. Filter periode preset (Hari ini, 7 Hari, 30 Hari, Custom terbalik) meneruskan rentang tanggal tepat ke repository',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final auth = AuthController(repository: MockAuthRepository());
      auth.setCurrentUser(
        const AuthUser(
          id: 'owner-1',
          email: 'owner@tomugo.com',
          name: 'Pemilik',
          role: UserRole.owner,
          isProfileComplete: true,
          token: 'owner-jwt',
        ),
      );

      final api = _ConfigurableReportApiClient((ep, qp, h) async => {
            'success': true,
            'data': {'items': []},
          });
      final controller = SalesReportController(
        repository: SalesReportRepositoryImpl(apiClient: api),
        authController: auth,
        nowProvider: () => DateTime(2026, 11, 27, 14, 30),
      );

      // Default last7Days: 21 Nov .. 27 Nov (7 hari inklusif)
      expect(controller.startDate, equals(DateTime(2026, 11, 21)));
      expect(controller.endDate, equals(DateTime(2026, 11, 27)));

      await controller.selectPreset(SalesReportPreset.today);
      expect(controller.startDate, equals(DateTime(2026, 11, 27)));
      expect(controller.endDate, equals(DateTime(2026, 11, 27)));
      expect(controller.isEmpty, isTrue);

      await controller.selectPreset(SalesReportPreset.last30Days);
      expect(controller.startDate, equals(DateTime(2026, 10, 29)));
      expect(controller.endDate, equals(DateTime(2026, 11, 27)));
      expect(controller.summary!.dailyPoints.length, equals(30));

      controller.setDateRange(DateTime(2026, 11, 26), DateTime(2026, 11, 20));
      expect(controller.activePreset, equals(SalesReportPreset.custom));
      expect(controller.startDate, equals(DateTime(2026, 11, 20)));
      expect(controller.endDate, equals(DateTime(2026, 11, 26)));
    });
  });

  group(
      'TMG-82 Tahap 3 — Audit Batas Agregasi (_maxPages=5 / 500 entri / >150 produk / _maxOrderDetailFetches=40)',
      () {
    test(
        '1. Dataset > 500 transaksi POS dan > 500 pesanan online berhenti pada 5 halaman (500 entri) dan wajib menandai isTruncated == true',
        () async {
      final api = _ConfigurableReportApiClient((endpoint, qp, headers) async {
        final page = int.tryParse(qp?['page'] ?? '1') ?? 1;
        if (endpoint == ApiConstants.transactions) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                100,
                (i) => {
                  'id': 'TX-$page-$i',
                  'total_amount': 10000,
                  'paid_amount': 10000,
                  'change_amount': 0,
                  'status': 'completed',
                  'created_at': '2026-11-26T10:00:00',
                  'items': [
                    {
                      'product_id': 'PRD-A',
                      'product_name': 'Item A',
                      'quantity': 1,
                      'unit_price': 10000,
                    }
                  ],
                },
              ),
              'total': 620,
              'page': page,
              'limit': 100,
            },
          };
        }
        if (endpoint == ApiConstants.storeOrders) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                100,
                (i) => {
                  'id': 'ORD-$page-$i',
                  'order_number': 'ORD-$page-$i',
                  'status': 'delivered',
                  'subtotal': 20000,
                  'total_amount': 20000,
                  'created_at': '2026-11-26T12:00:00',
                  'items': [
                    {
                      'product_id': 'PRD-A',
                      'product_name': 'Item A',
                      'quantity': 2,
                      'unit_price': 10000,
                    }
                  ],
                },
              ),
              'pagination': {
                'page': page,
                'limit': 100,
                'total_items': 540,
                'total_pages': 6,
              },
            },
          };
        }
        if (endpoint == ApiConstants.products) {
          return {
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'PRD-A',
                  'name': 'Item A',
                  'sell_price': 10000,
                  'buy_price': 7000,
                  'stock': 99,
                }
              ],
              'pagination': {
                'page': 1,
                'limit': 100,
                'total_items': 1,
                'total_pages': 1,
              },
            },
          };
        }
        return {'success': true, 'data': {}};
      });

      final repo = SalesReportRepositoryImpl(apiClient: api);
      final summary = await repo.getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      // 500 POS x 10.000 + 500 Online x 20.000 = 15.000.000 (parsial dari 620 POS + 540 Online)
      expect(summary.posTransactionCount, equals(500));
      expect(summary.onlineOrderCount, equals(500));
      expect(summary.totalTransactions, equals(1000));
      expect(summary.totalRevenue, equals(15000000));
      expect(summary.totalCost, equals(1500 * 7000));
      expect(summary.isTruncated, isTrue);
      expect(
        summary.truncationReasons.any((r) => r.contains('Transaksi POS')),
        isTrue,
      );
      expect(
        summary.truncationReasons.any((r) => r.contains('Pesanan online')),
        isTrue,
      );
      expect(
          api.calls.where((c) => c.startsWith('/api/v1/transactions')).length,
          equals(5));
      expect(
          api.calls.where((c) => c.startsWith('/api/v1/orders/store')).length,
          equals(5));
    });

    test(
        '2. Server membatasi page size < 100 (mis. 40 item/halaman dengan total=250) tetap terdeteksi parsial dan tidak berhenti diam-diam sebagai data utuh',
        () async {
      final api = _ConfigurableReportApiClient((endpoint, qp, headers) async {
        final page = int.tryParse(qp?['page'] ?? '1') ?? 1;
        if (endpoint == ApiConstants.transactions) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                40,
                (i) => {
                  'id': 'TX-C-$page-$i',
                  'total_amount': 10000,
                  'paid_amount': 10000,
                  'change_amount': 0,
                  'status': 'completed',
                  'created_at': '2026-11-26T10:00:00',
                  'items': const [],
                },
              ),
              'total': 250,
              'page': page,
              'limit': 40,
            },
          };
        }
        return {
          'success': true,
          'data': {'items': []}
        };
      });

      final repo = SalesReportRepositoryImpl(apiClient: api);
      final summary = await repo.getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      // Hanya 5 halaman x 40 = 200 termuat dari total server 250 -> wajib ditandai parsial
      expect(summary.posTransactionCount, equals(200));
      expect(summary.isTruncated, isTrue);
      expect(
        summary.truncationReasons.any((r) => r.contains('200 item')),
        isTrue,
      );
    });

    test(
        '3. Dataset tepat 500 entri dengan total_items=500 diakui lengkap tanpa false warning, dan >150 s.d. >1000 produk dipaginasi akurat',
        () async {
      // Bagian A: 220 produk (> batas lama 150) terambil utuh lewat 3 halaman; 500 transaksi tepat sesuai total=500 -> isTruncated = false
      final apiComplete =
          _ConfigurableReportApiClient((endpoint, qp, headers) async {
        final page = int.tryParse(qp?['page'] ?? '1') ?? 1;
        if (endpoint == ApiConstants.transactions) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                100,
                (i) => {
                  'id': 'TX-$page-$i',
                  'total_amount': 20000,
                  'paid_amount': 20000,
                  'change_amount': 0,
                  'status': 'completed',
                  'created_at': '2026-11-26T10:00:00',
                  'items': [
                    {
                      'product_id': 'PRD-220',
                      'product_name': 'Produk Ke-220',
                      'quantity': 1,
                      'unit_price': 20000,
                    }
                  ],
                },
              ),
              'total': 500,
              'page': page,
              'limit': 100,
            },
          };
        }
        if (endpoint == ApiConstants.products) {
          final count = page < 3 ? 100 : (page == 3 ? 20 : 0);
          return {
            'success': true,
            'data': {
              'items': List.generate(
                count,
                (i) {
                  final idx = ((page - 1) * 100) + i + 1;
                  return {
                    'id': 'PRD-$idx',
                    'name': 'Produk Ke-$idx',
                    'sell_price': 20000,
                    'buy_price': idx == 220 ? 15000 : 12000,
                    'stock': 10,
                  };
                },
              ),
              'pagination': {
                'page': page,
                'limit': 100,
                'total_items': 220,
                'total_pages': 3,
              },
            },
          };
        }
        return {
          'success': true,
          'data': {'items': []}
        };
      });

      final repoComplete = SalesReportRepositoryImpl(apiClient: apiComplete);
      final completeSummary = await repoComplete.getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      expect(completeSummary.isTruncated, isFalse);
      expect(completeSummary.totalCost, equals(500 * 15000));

      // Bagian B: > 1000 produk (total_items: 1050) menyentuh batas _maxProductPages=10 -> wajib isTruncated = true
      final apiProductCap =
          _ConfigurableReportApiClient((endpoint, qp, headers) async {
        final page = int.tryParse(qp?['page'] ?? '1') ?? 1;
        if (endpoint == ApiConstants.products) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                100,
                (i) => {
                  'id': 'PRD-$page-$i',
                  'name': 'P $page-$i',
                  'sell_price': 5000,
                  'buy_price': 4000,
                  'stock': 5,
                },
              ),
              'pagination': {
                'page': page,
                'limit': 100,
                'total_items': 1050,
                'total_pages': 11,
              },
            },
          };
        }
        return {
          'success': true,
          'data': {'items': []}
        };
      });

      final summaryProductCap =
          await SalesReportRepositoryImpl(apiClient: apiProductCap)
              .getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );
      expect(summaryProductCap.isTruncated, isTrue);
      expect(
        summaryProductCap.truncationReasons
            .any((r) => r.contains('10 halaman (1000 produk)')),
        isTrue,
      );
    });

    test(
        '4. Batas hidrasi _maxOrderDetailFetches = 40 (45 pesanan online -> 5 dilewati) dan kegagalan detail pesanan menandai isTruncated = true',
        () async {
      // 45 pesanan dalam periode tanpa items di list -> 40 dihidrasi, 5 dilewati;
      // selain itu detail ORD-1 dibuat gagal melempar error -> total 6 tidak terhidrasi utuh!
      int detailCalls = 0;
      final api = _ConfigurableReportApiClient((endpoint, qp, headers) async {
        if (endpoint == ApiConstants.storeOrders) {
          return {
            'success': true,
            'data': {
              'items': List.generate(
                45,
                (i) => {
                  'id': 'ord-${i + 1}',
                  'order_number': 'ORD-${i + 1}',
                  'status': 'paid',
                  'total_amount': 30000,
                  'created_at': '2026-11-26T10:00:00',
                },
              ),
              'pagination': {
                'page': 1,
                'limit': 100,
                'total_items': 45,
                'total_pages': 1,
              },
            },
          };
        }
        if (endpoint == ApiConstants.products) {
          return {
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'PRD-X',
                  'name': 'Produk X',
                  'sell_price': 25000,
                  'buy_price': 19000,
                  'stock': 10,
                }
              ],
            },
          };
        }
        if (endpoint.startsWith('${ApiConstants.orders}/')) {
          detailCalls++;
          if (endpoint == ApiConstants.orderDetail('ord-1')) {
            throw const ServerException(
              message: 'Detail pesanan timeout',
              statusCode: 500,
            );
          }
          return {
            'success': true,
            'data': {
              'id': endpoint.split('/').last,
              'order_number': 'ORD-DET',
              'status': 'paid',
              'subtotal': 25000,
              'shipping_cost': 5000,
              'total_amount': 30000,
              'created_at': '2026-11-26T10:00:00',
              'items': [
                {
                  'product_id': 'PRD-X',
                  'product_name': 'Produk X',
                  'quantity': 1,
                  'unit_price': 25000,
                }
              ],
            },
          };
        }
        return {
          'success': true,
          'data': {'items': []}
        };
      });

      final summary =
          await SalesReportRepositoryImpl(apiClient: api).getSalesReport(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 26),
        token: 'owner-jwt',
      );

      expect(detailCalls, equals(40));
      expect(summary.onlineOrderCount, equals(45));
      // 39 terhidrasi x 19.000 HPP = 741.000; 6 belum terhidrasi (1 gagal + 5 melewati batas 40) -> wajib parsial!
      expect(summary.totalCost, equals(39 * 19000));
      expect(summary.isTruncated, isTrue);
      expect(
        summary.truncationReasons.any((r) => r.contains('6 pesanan online')),
        isTrue,
      );
    });
  });
}
