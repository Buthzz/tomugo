// Unit test integrasi model dan repository transaksi kasir POS (PPL-09, PPL-10, PPL-11)
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/data/repositories/transaction_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';

class MockApiClient implements ApiClient {
  Map<String, dynamic>? nextResponse;
  Exception? errorToThrow;
  String? lastEndpoint;
  dynamic lastBody;
  Map<String, String>? lastHeaders;

  @override
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastHeaders = headers;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastBody = body;
    lastHeaders = headers;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastBody = body;
    lastHeaders = headers;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastBody = body;
    lastHeaders = headers;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    lastEndpoint = endpoint;
    lastHeaders = headers;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResponse ?? {'success': true};
  }
}

void main() {
  group('TransactionModel & JSON Serialization (PPL-09, PPL-10, PPL-11)', () {
    test('TransactionModel.fromJson membaca respons JSON backend dengan tepat',
        () {
      final json = {
        'id': 'TRX-20261113-ABCDEF',
        'code': 'TRX-20261113-ABCDEF',
        'cashier_name': 'Ibu Ratna',
        'total_amount': 72000,
        'paid_amount': 100000,
        'change_amount': 28000,
        'created_at': '2026-11-13T10:00:00Z',
        'items': [
          {
            'product_id': 'PRD-001',
            'product_name': 'Minyak Goreng',
            'product_unit': '1 liter',
            'quantity': 2,
            'unit_price': 36000,
            'subtotal': 72000,
          }
        ],
      };

      final tx = TransactionModel.fromJson(json);

      expect(tx.id, equals('TRX-20261113-ABCDEF'));
      expect(tx.cashierName, equals('Ibu Ratna'));
      expect(tx.totalAmount, equals(72000));
      expect(tx.paidAmount, equals(100000));
      expect(tx.changeAmount, equals(28000));
      expect(tx.items.length, equals(1));
      expect(tx.items.first.quantity, equals(2));
      expect(tx.formattedTotal, equals('Rp72.000'));
      expect(tx.formattedPaid, equals('Rp100.000'));
      expect(tx.formattedChange, equals('Rp28.000'));
    });

    test('TransactionModel.toJson menghasilkan struktur serialisasi valid', () {
      final tx = TransactionModel(
        id: 'TRX-TEST',
        timestamp: DateTime(2026, 11, 13, 10, 0, 0),
        items: const [
          CartItemModel(
            product: ProductModel(
              id: 'P1',
              name: 'Gula',
              unit: '1 kg',
              sellingPrice: 15000,
              costPrice: 12000,
              stock: 10,
            ),
            quantity: 1,
          )
        ],
        totalAmount: 15000,
        paidAmount: 20000,
        changeAmount: 5000,
      );

      final json = tx.toJson();
      expect(json['id'], equals('TRX-TEST'));
      expect(json['total_amount'], equals(15000));
      expect(json['paid_amount'], equals(20000));
      expect(json['change_amount'], equals(5000));
    });
  });

  group('TransactionRepositoryImpl & API Client Integration', () {
    late MockApiClient mockApiClient;
    late TransactionRepositoryImpl repository;

    setUp(() {
      mockApiClient = MockApiClient();
      repository = TransactionRepositoryImpl(apiClient: mockApiClient);
    });

    test(
        'createTransaction mengirim payload ke /api/v1/transactions dan mengembalikan TransactionModel',
        () async {
      mockApiClient.nextResponse = {
        'success': true,
        'message': 'transaksi kasir berhasil diproses',
        'data': {
          'store_name': 'TOMUGO',
          'transaction': {
            'id': 'TRX-ONLINE-001',
            'code': 'TRX-ONLINE-001',
            'cashier_name': 'Kasir Toko',
            'total_amount': 50000,
            'paid_amount': 50000,
            'change_amount': 0,
            'created_at': '2026-11-13T10:15:00Z',
            'items': [
              {
                'product_id': 'PRD-001',
                'product_name': 'Beras',
                'quantity': 1,
                'unit_price': 50000,
              }
            ],
          }
        }
      };

      const testCart = [
        CartItemModel(
          product: ProductModel(
            id: 'PRD-001',
            name: 'Beras',
            unit: '5 kg',
            sellingPrice: 50000,
            costPrice: 45000,
            stock: 20,
          ),
          quantity: 1,
        )
      ];

      final result = await repository.createTransaction(
        items: testCart,
        paidAmount: 50000,
        token: 'test-jwt-token',
      );

      expect(mockApiClient.lastEndpoint, equals('/api/v1/transactions'));
      expect(mockApiClient.lastHeaders?['Authorization'],
          equals('Bearer test-jwt-token'));
      expect(result.id, equals('TRX-ONLINE-001'));
      expect(result.totalAmount, equals(50000));
      expect(result.changeAmount, equals(0));
    });

    test(
        'PosController.checkoutOnline berhasil memproses transaksi terintegrasi',
        () async {
      final posController = PosController();
      posController.resetDemoData();
      posController.setTransactionRepository(repository);

      mockApiClient.nextResponse = {
        'success': true,
        'data': {
          'transaction': {
            'id': 'TRX-POS-API-101',
            'code': 'TRX-POS-API-101',
            'cashier_name': 'Kasir Uji',
            'total_amount': 18000,
            'paid_amount': 20000,
            'change_amount': 2000,
            'items': [],
          }
        }
      };

      // Tambahkan item ke keranjang
      const prod = ProductModel(
        id: 'PRD-001',
        name: 'Minyak Goreng',
        unit: '1 liter',
        sellingPrice: 18000,
        costPrice: 15000,
        stock: 24,
      );
      posController.addToCart(prod);
      expect(posController.cartItems.length, equals(1));

      final tx = await posController.checkoutOnline(
        paidAmount: 20000,
        cashierName: 'Kasir Uji',
      );

      expect(tx, isNotNull);
      expect(tx?.id, equals('TRX-POS-API-101'));
      expect(posController.cartItems, isEmpty);
      expect(posController.transactions.first.id, equals('TRX-POS-API-101'));
    });
  });
}
