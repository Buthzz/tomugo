import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/utils/r2_url_helper.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/sales_report_model.dart';
import 'package:tomugo_app/data/models/store_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/transaction_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/sales_report_repository.dart';
import 'package:tomugo_app/domain/repositories/transaction_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_summary_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';

class _StubSalesReportRepository implements SalesReportRepository {
  SalesReportSummary summary;
  int callCount = 0;

  _StubSalesReportRepository(this.summary);

  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    callCount++;
    return summary;
  }
}

class _StubPosTxRepo implements TransactionRepository {
  final List<TransactionModel> listData;
  final Map<String, TransactionModel> detailByKey;
  int listCallCount = 0;
  int detailCallCount = 0;

  _StubPosTxRepo({
    required this.listData,
    this.detailByKey = const {},
  });

  @override
  Future<TransactionModel> createTransaction({
    required List<CartItemModel> items,
    required int paidAmount,
    String paymentMethod = 'cash',
    String? token,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<TransactionModel?> getTransactionById(
    String id, {
    String? token,
  }) async {
    detailCallCount++;
    return detailByKey[id];
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    int page = 1,
    int limit = 20,
    String? token,
  }) async {
    listCallCount++;
    return List<TransactionModel>.from(listData);
  }
}

class _CapturingApiClient implements ApiClient {
  final List<String> requestedPaths = [];
  final Map<String, dynamic> nextResponse;

  _CapturingApiClient(this.nextResponse);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
    Duration? timeout,
  }) async {
    requestedPaths.add(path);
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    Duration? timeout,
  }) async =>
      nextResponse;

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    Duration? timeout,
  }) async =>
      nextResponse;

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    Duration? timeout,
  }) async =>
      nextResponse;

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      nextResponse;
}

void main() {
  late AuthController authController;
  late PosController posController;
  late CartController cartController;

  const ownerWithSession = AuthUser(
    id: 'usr-owner-sales',
    email: 'owner@tomugo.id',
    name: 'Pemilik Toko',
    role: UserRole.owner,
    token: 'owner-session',
    isProfileComplete: true,
  );

  const cashierWithSession = AuthUser(
    id: 'usr-cashier-sales',
    email: 'kasir@tomugo.id',
    name: 'Kasir Utama',
    role: UserRole.cashier,
    token: 'cashier-session',
    isProfileComplete: true,
  );

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    posController = PosController();
    posController.resetDemoData();
    cartController = CartController();
    cartController.setOrderRepository(FakeOrderRepository());
  });

  tearDown(() {
    posController.resetDemoData();
  });

  group('R2UrlHelper & legacy R2 URL normalization', () {
    test('rewrites legacy pub-*.r2.dev URL to custom r2-tomugo.zenx.my.id', () {
      const legacy =
          'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/products/scaled_287969-f111b6ab.webp';
      const expected =
          'https://r2-tomugo.zenx.my.id/products/scaled_287969-f111b6ab.webp';

      expect(R2UrlHelper.normalizePublicUrl(legacy), expected);

      final product = ProductModel.fromJson({
        'id': '99fc6741-2cea-4d59-992b-ad2dca60a574',
        'name': 'Safri',
        'unit': '1 pcs',
        'sell_price': 10000,
        'stock': 5,
        'image_url': legacy,
      });
      expect(product.imagePath, expected);

      final store = StoreModel.fromJson({
        'name': 'Toko Muttoyah',
        'logo_url':
            'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/store/logo.png',
      });
      expect(store.logoUrl, 'https://r2-tomugo.zenx.my.id/store/logo.png');
    });

    test('preserves production R2 URL, local asset paths, and null values', () {
      expect(
        R2UrlHelper.normalizePublicUrl(
          'https://r2-tomugo.zenx.my.id/products/botol.webp',
        ),
        'https://r2-tomugo.zenx.my.id/products/botol.webp',
      );
      expect(
        R2UrlHelper.normalizePublicUrl('assets/images/products/beras.png'),
        'assets/images/products/beras.png',
      );
      expect(R2UrlHelper.normalizePublicUrl('   '), isNull);
      expect(R2UrlHelper.normalizePublicUrl(null), isNull);
    });
  });

  group('POS daily sales & receipt detail sync', () {
    test('excludes cancelled transactions from todayTotalSales and count',
        () async {
      final now = DateTime.now();
      posController.setTransactionRepository(
        _StubPosTxRepo(
          listData: [
            TransactionModel(
              id: 'TRX-VALID-1',
              timestamp: now,
              items: const [],
              totalAmount: 25000,
              paidAmount: 30000,
              changeAmount: 5000,
              status: 'completed',
            ),
            TransactionModel(
              id: 'TRX-CANCELLED-1',
              timestamp: now,
              items: const [],
              totalAmount: 99000,
              paidAmount: 99000,
              changeAmount: 0,
              status: 'cancelled',
            ),
          ],
        ),
      );

      await posController.loadTransactions(token: 'cashier-session');

      expect(posController.todayTransactionCount, 1);
      expect(posController.todayTotalSales, 25000);
    });

    test('routes getTransactionById to /code/:code for non-UUID receipt codes',
        () async {
      final client = _CapturingApiClient({
        'data': {
          'transaction': {
            'id': '11111111-2222-3333-4444-555555555555',
            'code': 'TRX-20261202-001',
            'total_amount': 15000,
            'paid_amount': 20000,
            'change_amount': 5000,
            'items': [
              {
                'product_id': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
                'product_name': 'Gula Pasir',
                'quantity': 1,
                'unit_price': 15000,
              },
            ],
          },
        },
      });
      final repo = TransactionRepositoryImpl(apiClient: client);

      await repo.getTransactionById('TRX-20261202-001', token: 'session');
      await repo.getTransactionById(
        '11111111-2222-3333-4444-555555555555',
        token: 'session',
      );

      expect(
        client.requestedPaths[0],
        ApiConstants.transactionReceiptByCode('TRX-20261202-001'),
      );
      expect(
        client.requestedPaths[1],
        ApiConstants.transactionReceipt(
          '11111111-2222-3333-4444-555555555555',
        ),
      );
    });

    testWidgets(
        'PosCashierPage hydrates missing receipt items from backend when opening history item',
        (tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(cashierWithSession);
      final now = DateTime.now();
      const uuid = '11111111-2222-3333-4444-555555555555';
      final stubRepo = _StubPosTxRepo(
        listData: [
          TransactionModel(
            id: 'TRX-TODAY-99',
            backendId: uuid,
            timestamp: now,
            items: const [],
            totalAmount: 18000,
            paidAmount: 20000,
            changeAmount: 2000,
            cashierName: 'Kasir Utama',
          ),
        ],
        detailByKey: {
          uuid: TransactionModel(
            id: 'TRX-TODAY-99',
            backendId: uuid,
            timestamp: now,
            items: const [
              CartItemModel(
                product: ProductModel(
                  id: 'prd-1',
                  name: 'Minyak Goreng 1L',
                  unit: '1 liter',
                  sellingPrice: 18000,
                  costPrice: 15000,
                  stock: 10,
                ),
                quantity: 1,
              ),
            ],
            totalAmount: 18000,
            paidAmount: 20000,
            changeAmount: 2000,
            cashierName: 'Kasir Utama',
          ),
        },
      );
      posController.setTransactionRepository(stubRepo);
      await posController.loadTransactions(token: 'cashier-session');

      await tester.pumpWidget(const MaterialApp(home: PosCashierPage()));
      await tester.pumpAndSettle();

      // Tombol refresh cepat tersedia di kartu statistik kasir
      expect(
        find.byKey(const ValueKey('pos_today_sales_refresh_button')),
        findsOneWidget,
      );

      // Buka Riwayat -> ketuk transaksi -> item nota terhidrasi dari backend
      await tester.tap(find.byKey(const ValueKey('pos_tx_history_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TRX-TODAY-99'));
      await tester.pumpAndSettle();

      expect(stubRepo.detailCallCount, 1);
      expect(find.text('Minyak Goreng 1L'), findsOneWidget);
    });
  });

  group('OwnerSummaryPage live today sales sync', () {
    testWidgets(
        'displays combined POS + Online revenue from GET /api/v1/reports/sales and refreshes on trigger',
        (tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      authController.setCurrentUser(ownerWithSession);
      posController
          .setTransactionRepository(_StubPosTxRepo(listData: const []));

      final today = SalesReportSummary.normalizeDate(DateTime.now());
      final reportRepo = _StubSalesReportRepository(
        SalesReportSummary(
          startDate: today,
          endDate: today,
          totalRevenue: 145000,
          totalCost: 110000,
          totalTransactions: 3,
          posTransactionCount: 2,
          onlineOrderCount: 1,
          posCashRevenue: 75000,
          posNonCashRevenue: 20000,
          onlineOrderRevenue: 50000,
          dailyPoints: const [],
          topProducts: const [],
        ),
      );
      final refreshTrigger = ValueNotifier<int>(0);
      addTearDown(refreshTrigger.dispose);

      int? navigatedTab;
      await tester.pumpWidget(
        MaterialApp(
          home: OwnerSummaryPage(
            onNavigateToTab: (idx) => navigatedTab = idx,
            salesReportRepository: reportRepo,
            refreshTrigger: refreshTrigger,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(reportRepo.callCount, 1);
      expect(find.text('Rp145.000'), findsOneWidget);
      expect(
        find.text('3 transaksi selesai (2 POS · 1 online)'),
        findsOneWidget,
      );

      // Update hasil server & picu refreshTrigger (simulasi pindah tab kembali ke Ringkasan)
      reportRepo.summary = SalesReportSummary(
        startDate: today,
        endDate: today,
        totalRevenue: 200000,
        totalCost: 150000,
        totalTransactions: 4,
        posTransactionCount: 3,
        onlineOrderCount: 1,
        dailyPoints: const [],
        topProducts: const [],
      );
      refreshTrigger.value++;
      await tester.pumpAndSettle();

      expect(reportRepo.callCount, 2);
      expect(find.text('Rp200.000'), findsOneWidget);
      expect(
        find.text('4 transaksi selesai (3 POS · 1 online)'),
        findsOneWidget,
      );

      // Ketuk kartu Penjualan hari ini -> navigasi ke tab Laporan (index 3)
      await tester.tap(find.byKey(const ValueKey('owner_today_sales_amount')));
      await tester.pumpAndSettle();
      expect(navigatedTab, 3);
    });
  });
}
