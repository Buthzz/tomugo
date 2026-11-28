import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';

void main() {
  group('HttpApiClient & Repository Contract Tests [TMG-130]', () {
    test(
        'GET mengirim queryParameters & headers serta mendukung root List JSON',
        () async {
      late Uri capturedUri;
      late Map<String, String> capturedHeaders;

      final client = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          capturedUri = request.url;
          capturedHeaders = Map<String, String>.from(request.headers);
          return http.Response(
            jsonEncode([
              {'id': 'p1', 'name': 'Beras'}
            ]),
            200,
          );
        }),
      );

      final res = await client.get(
        ApiConstants.catalog,
        queryParameters: {'page': '2', 'limit': '25', 'category': 'Sembako'},
        headers: {'Authorization': 'Bearer jwt-repo-test'},
      );

      expect(capturedUri.path, equals('/api/v1/catalog'));
      expect(capturedUri.queryParameters['page'], equals('2'));
      expect(capturedUri.queryParameters['limit'], equals('25'));
      expect(capturedUri.queryParameters['category'], equals('Sembako'));
      expect(capturedHeaders['Authorization'], equals('Bearer jwt-repo-test'));
      expect(capturedHeaders['Accept'], equals('application/json'));
      expect(res['success'], isTrue);
      expect(res['data'], isA<List>());
      expect((res['data'] as List).length, equals(1));
    });

    test(
        'POST/PUT/PATCH/DELETE memproses 200 kosong, 4xx ClientException, dan 5xx ServerException',
        () async {
      final client = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.url.path == '/empty') {
            return http.Response('   ', 204);
          }
          if (request.url.path == '/bad-request') {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Payload tidak sah'}),
              400,
            );
          }
          if (request.url.path == '/forbidden') {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Akses ditolak'}),
              403,
            );
          }
          if (request.url.path == '/server-down') {
            return http.Response('Internal Server Error', 502);
          }
          return http.Response('12345', 200);
        }),
      );

      final emptyRes = await client.delete('/empty');
      expect(emptyRes, equals({'success': true}));

      await expectLater(
        () => client.post('/bad-request', body: {'x': 1}),
        throwsA(
          isA<ClientException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', 'Payload tidak sah'),
        ),
      );

      await expectLater(
        () => client.put('/forbidden', body: {'x': 1}),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      await expectLater(
        () => client.patch('/server-down', body: {'x': 1}),
        throwsA(
          isA<ServerException>().having((e) => e.statusCode, 'statusCode', 502),
        ),
      );

      await expectLater(
        () => client.get('/scalar-body'),
        throwsA(isA<ServerException>()),
      );
    });

    test(
        'GET melakukan retry 1x saat TimeoutException/SocketException, POST tidak retry duplikat',
        () async {
      int getAttempts = 0;
      final retryClient = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.method == 'GET') {
            getAttempts++;
            if (getAttempts == 1) {
              throw const SocketException('Temporary reset');
            }
            return http.Response(
              jsonEncode({'success': true, 'data': {}}),
              200,
            );
          }
          throw TimeoutException('POST slow');
        }),
      );

      final getRes = await retryClient.get('/api/v1/store');
      expect(getAttempts, equals(2));
      expect(getRes['success'], isTrue);

      int postAttempts = 0;
      final postClient = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          postAttempts++;
          throw TimeoutException('POST timeout');
        }),
      );

      await expectLater(
        () => postClient.post('/api/v1/orders', body: {'items': []}),
        throwsA(isA<NetworkException>()),
      );
      expect(postAttempts, equals(1));
    });

    test(
        'StoreRepositoryImpl.updateStoreInfo menolak error server tanpa merusak cache',
        () async {
      bool failNextPut = true;
      final api = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.method == 'GET' && request.url.path == '/api/v1/store') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'default',
                  'name': 'TOMUGO Asli',
                  'address': 'Jl. Canditunggal No. 1',
                  'phone': '081234567890',
                  'operating_hours': '07:00 - 21:00 WIB',
                  'description': 'Toko resmi',
                }
              }),
              200,
            );
          }
          if (request.method == 'PUT' && request.url.path == '/api/v1/store') {
            if (failNextPut) {
              return http.Response(
                jsonEncode({'success': false, 'message': 'Hanya pemilik toko'}),
                403,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': jsonDecode(request.body),
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final repo = StoreRepositoryImpl(apiClient: api);
      final initial = await repo.getStoreInfo();
      expect(initial.name, equals('TOMUGO Asli'));

      await expectLater(
        () => repo.updateStoreInfo(
          store: initial.copyWith(name: 'Nama Ilegal'),
          token: 'kasir-jwt',
        ),
        throwsA(isA<ClientException>()
            .having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(repo.cachedStore.name, equals('TOMUGO Asli'));

      failNextPut = false;
      final updated = await repo.updateStoreInfo(
        store: initial.copyWith(name: 'TOMUGO Baru'),
        token: 'owner-jwt',
      );
      expect(updated.name, equals('TOMUGO Baru'));
      expect(repo.cachedStore.name, equals('TOMUGO Baru'));
    });

    test(
        'ProductRepositoryImpl.adjustStock mengirim key new_stock sesuai kontrak AdjustStockRequest Go',
        () async {
      late Map<String, dynamic> capturedBody;
      final api = HttpApiClient(
        baseUrl: 'https://staging.tomugo.test',
        client: MockClient((request) async {
          if (request.url.path == ApiConstants.stockAdjust) {
            capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({'success': true, 'data': {}}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final repo = ProductRepositoryImpl(apiClient: api);
      final ok = await repo.adjustStock(
        productId: '00000000-0000-0000-0000-000000000007',
        newStock: 42,
        reason: 'Opname RC1',
        token: 'owner-jwt',
      );

      expect(ok, isTrue);
      expect(capturedBody['product_id'],
          equals('00000000-0000-0000-0000-000000000007'));
      expect(capturedBody['new_stock'], equals(42));
      expect(capturedBody.containsKey('stock'), isFalse);
      expect(capturedBody['reason'], equals('Opname RC1'));
    });
  });
}
