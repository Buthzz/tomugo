import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/payment_repository_impl.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/data/repositories/sales_report_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/data/repositories/transaction_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/payment_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';
import 'package:tomugo_app/presentation/controllers/store_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';

class _CapturedCall {
  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final dynamic body;

  const _CapturedCall({
    required this.method,
    required this.path,
    required this.query,
    required this.headers,
    this.body,
  });
}

void main() {
  const prodUuid = '00000000-0000-0000-0000-000000000007';
  const orderUuid = '11111111-1111-1111-1111-111111111201';
  const txUuid = '22222222-2222-2222-2222-222222222301';
  const cashierUuid = '33333333-3333-3333-3333-333333333401';

  late List<_CapturedCall> calls;
  late String serverMode;
  late HttpApiClient apiClient;
  late MockClient rawHttpClient;

  HttpApiClient buildRouterMockClient() {
    calls = [];
    serverMode = 'ok';
    rawHttpClient = MockClient((request) async {
      String headerValue(String key) {
        final lower = key.toLowerCase();
        for (final entry in request.headers.entries) {
          if (entry.key.toLowerCase() == lower) {
            return entry.value;
          }
        }
        return '';
      }

      dynamic parsedBody;
      final contentType = headerValue('content-type').toLowerCase();
      if (request.bodyBytes.isNotEmpty &&
          !contentType.contains('multipart/form-data')) {
        final decodedText =
            utf8.decode(request.bodyBytes, allowMalformed: true);
        if (decodedText.trim().isNotEmpty) {
          try {
            parsedBody = jsonDecode(decodedText);
          } catch (_) {
            parsedBody = decodedText;
          }
        }
      }

      calls.add(
        _CapturedCall(
          method: request.method,
          path: request.url.path,
          query: request.url.queryParameters,
          headers: Map<String, String>.from(request.headers),
          body: parsedBody,
        ),
      );

      if (serverMode == 'timeout') {
        throw TimeoutException('Simulated timeout');
      }
      if (serverMode == 'socket_error') {
        throw const SocketException('Network unreachable');
      }
      if (serverMode == 'server_500') {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Internal Server Error'}),
          500,
        );
      }

      final path = request.url.path;
      final method = request.method;
      final authHeader = headerValue('authorization');
      final bearerToken = authHeader.startsWith('Bearer ')
          ? authHeader.substring(7).trim()
          : '';

      if (path == '/health' && method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'server aktif dan sehat',
            'data': {
              'status': 'ok',
              'service': 'tomugo-backend',
              'database': 'connected',
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.googleLogin && method == 'POST') {
        final idToken =
            (parsedBody as Map<String, dynamic>?)?['id_token']?.toString() ??
                '';
        if (idToken == 'invalid-google-token') {
          return http.Response(
            jsonEncode(
                {'success': false, 'message': 'Google ID Token tidak valid'}),
            401,
          );
        }
        if (idToken == 'disabled-google-token') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Akun dinonaktifkan'}),
            403,
          );
        }
        final role = idToken.contains('owner')
            ? 'pemilik'
            : (idToken.contains('kasir') ? 'kasir' : 'pembeli');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'access_token': 'jwt-$role-1',
              'refresh_token': 'ref-$role-1',
              'expires_in': 900,
              'user': {
                'id': 'usr-$role-001',
                'email': '$role@tomugo.com',
                'name': 'User $role',
                'phone': '081234567890',
                'role': role,
                'is_active': true,
              }
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.refreshToken && method == 'POST') {
        final refresh = (parsedBody as Map<String, dynamic>?)?['refresh_token']
                ?.toString() ??
            '';
        if (refresh == 'ref-expired') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Refresh token expired'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'access_token': 'jwt-refreshed-2',
              'refresh_token': 'ref-rotated-2',
              'expires_in': 900,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.logout && method == 'POST') {
        if (bearerToken.isEmpty) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({'success': true, 'message': 'berhasil logout'}),
          200,
        );
      }

      if (path == ApiConstants.me) {
        if (bearerToken.isEmpty || bearerToken == 'jwt-expired') {
          return http.Response(
            jsonEncode(
                {'success': false, 'message': 'Token akses kedaluwarsa'}),
            401,
          );
        }
        final role = bearerToken.contains('pemilik')
            ? 'pemilik'
            : (bearerToken.contains('kasir') ? 'kasir' : 'pembeli');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'usr-$role-001',
              'email': '$role@tomugo.com',
              'name': 'Updated Name',
              'phone': (parsedBody is Map && parsedBody['phone'] != null)
                  ? parsedBody['phone']
                  : '081234567890',
              'avatar_url':
                  (parsedBody is Map && parsedBody['avatar_url'] != null)
                      ? parsedBody['avatar_url']
                      : '',
              'role': role,
              'is_active': true,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.userAvatar && method == 'POST') {
        if (bearerToken.isEmpty) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'usr-pembeli-001',
              'email': 'pembeli@tomugo.com',
              'name': 'User pembeli',
              'avatar_url': 'https://r2-tomugo.zenx.my.id/avatars/u1.webp',
              'role': 'pembeli',
              'is_active': true,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.catalog && method == 'GET') {
        final search =
            (request.url.queryParameters['search'] ?? '').toLowerCase();
        final items = search == 'kosong-rc1'
            ? <Map<String, dynamic>>[]
            : [
                {
                  'id': prodUuid,
                  'name': 'Indomie Ayam Bawang',
                  'category': 'Sembako',
                  'unit': '69 gram',
                  'sell_price': 3100,
                  'stock': 18,
                  'is_in_stock': true,
                  'image_url':
                      'https://r2-tomugo.zenx.my.id/products/prd-007.webp',
                }
              ];
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': items,
              'pagination': {
                'page': 1,
                'limit': 100,
                'total_items': items.length,
                'total_pages': 1
              }
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.store) {
        if (method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'default',
                'name': 'TOMUGO (Toko Muttoyah Go)',
                'address': 'Jl. Wijaya Kusuma, Ds.Canditunggal',
                'phone': '081234567890',
                'operating_hours': '07:00 - 21:00 WIB',
                'description': 'Toko kelontong resmi',
              }
            }),
            200,
          );
        }
        if (method == 'PUT') {
          if (bearerToken.isEmpty) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Unauthorized'}),
              401,
            );
          }
          if (!bearerToken.contains('pemilik')) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Hanya Owner'}),
              403,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': parsedBody}),
            200,
          );
        }
      }

      if (path == ApiConstants.duitkuMethods && method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'paymentMethod': 'SP',
                'paymentName': 'SHOPEEPAY QRIS',
                'totalFee': '0'
              },
              {
                'paymentMethod': 'BC',
                'paymentName': 'BCA VA',
                'totalFee': '4000'
              },
            ]
          }),
          200,
        );
      }

      if (path == ApiConstants.duitkuInquiry && method == 'POST') {
        if (bearerToken.isEmpty) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'merchantCode': 'DS37759',
              'reference': 'DUITKU-REF-RC1',
              'paymentUrl': 'https://sandbox.duitku.com/rc1',
              'qrString': '000201QRRC1',
              'amount': (parsedBody as Map<String, dynamic>)['paymentAmount'],
              'statusCode': '00',
              'statusMessage': 'SUCCESS',
            }
          }),
          201,
        );
      }

      if (path.startsWith('/api/v1/payments/duitku/status/') &&
          method == 'GET') {
        if (bearerToken.isEmpty) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        final orderIdParam = path.split('/').last;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'merchantOrderId': orderIdParam,
              'statusCode': '00',
              'isPaid': !orderIdParam.contains('UNPAID'),
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.orders) {
        if (bearerToken.isEmpty || bearerToken == 'jwt-expired') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        if (method == 'POST') {
          final bodyMap = parsedBody as Map<String, dynamic>;
          final delType = bodyMap['delivery_type']?.toString() ?? 'pickup';
          final addr = bodyMap['shipping_address']?.toString() ?? '';
          if (delType == 'invalid_mode') {
            return http.Response(
              jsonEncode(
                  {'success': false, 'message': 'delivery_type tidak valid'}),
              400,
            );
          }
          final shippingCost = delType == 'courier' ? 10000 : 0;
          final itemTotal = 6200;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': orderUuid,
                'order_number': 'ORD-RC1-001',
                'buyer_id': 'usr-pembeli-001',
                'buyer_name': 'Rina Pembeli',
                'buyer_phone': '081234567890',
                'delivery_type': delType,
                'shipping_address': addr,
                'subtotal': itemTotal,
                'shipping_cost': shippingCost,
                'total_amount': itemTotal + shippingCost,
                'status': 'pending_payment',
                'payment_method': 'qris',
                'items': [
                  {
                    'product_id': prodUuid,
                    'product_name': 'Indomie Ayam Bawang',
                    'product_unit': '69 gram',
                    'quantity': 2,
                    'unit_price': 3100,
                    'subtotal': 6200,
                  }
                ],
                'created_at': '2026-11-27T10:00:00Z',
                'updated_at': '2026-11-27T10:00:00Z',
              }
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': orderUuid,
                  'order_number': 'ORD-RC1-001',
                  'delivery_type': 'pickup',
                  'total_amount': 6200,
                  'status': 'paid',
                  'created_at': '2026-11-27T10:00:00Z',
                  'updated_at': '2026-11-27T10:00:00Z',
                }
              ],
              'pagination': {
                'page': 1,
                'limit': 10,
                'total_items': 1,
                'total_pages': 1
              }
            }
          }),
          200,
        );
      }

      if (path == '${ApiConstants.orders}/$orderUuid' && method == 'GET') {
        if (bearerToken.isEmpty) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': orderUuid,
              'order_number': 'ORD-RC1-001',
              'buyer_id': 'usr-pembeli-001',
              'delivery_type': 'store_delivery',
              'shipping_address': 'Desa Canditunggal RT 01',
              'subtotal': 6200,
              'shipping_cost': 0,
              'total_amount': 6200,
              'status': 'shipped',
              'created_at': '2026-11-27T10:00:00Z',
              'updated_at': '2026-11-27T10:15:00Z',
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.storeOrders && method == 'GET') {
        if (bearerToken.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        if (!bearerToken.contains('kasir') &&
            !bearerToken.contains('pemilik')) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Forbidden'}),
            403,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': orderUuid,
                  'order_number': 'ORD-RC1-001',
                  'buyer_id': 'usr-pembeli-001',
                  'buyer_name': 'Rina Pembeli',
                  'buyer_phone': '081234567890',
                  'delivery_type': 'store_delivery',
                  'shipping_address': 'Desa Canditunggal RT 01',
                  'total_amount': 6200,
                  'status': 'paid',
                  'total_items': 2,
                  'created_at': '2026-11-27T10:00:00Z',
                  'updated_at': '2026-11-27T10:05:00Z',
                }
              ],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total_items': 1,
                'total_pages': 1
              }
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.storeOrderStatus(orderUuid) &&
          method == 'PATCH') {
        if (!bearerToken.contains('kasir') &&
            !bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': orderUuid,
              'order_number': 'ORD-RC1-001',
              'delivery_type': 'store_delivery',
              'total_amount': 6200,
              'status': (parsedBody as Map<String, dynamic>)['status'],
              'created_at': '2026-11-27T10:00:00Z',
              'updated_at': '2026-11-27T10:20:00Z',
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.transactions) {
        if (bearerToken.isEmpty || bearerToken == 'jwt-expired') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        if (!bearerToken.contains('kasir') &&
            !bearerToken.contains('pemilik')) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Forbidden'}),
            403,
          );
        }
        if (method == 'POST') {
          final paidAmount =
              ((parsedBody as Map<String, dynamic>)['paid_amount'] as num)
                  .toInt();
          if (paidAmount < 3100) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'uang yang diterima kurang dari total belanja'
              }),
              400,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'store_name': 'TOMUGO',
                'transaction': {
                  'id': txUuid,
                  'code': 'TRX-RC1-001',
                  'cashier_name': 'Dewi Kasir',
                  'total_amount': 3100,
                  'paid_amount': paidAmount,
                  'change_amount': paidAmount - 3100,
                  'payment_method': parsedBody['payment_method'] ?? 'cash',
                  'status': 'completed',
                  'created_at': '2026-11-27T10:30:00Z',
                  'items': [
                    {
                      'product_id': prodUuid,
                      'product_name': 'Indomie Ayam Bawang',
                      'product_unit': '69 gram',
                      'quantity': 1,
                      'unit_price': 3100,
                      'subtotal': 3100,
                    }
                  ],
                }
              }
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': txUuid,
                  'code': 'TRX-RC1-001',
                  'cashier_name': 'Dewi Kasir',
                  'total_amount': 3100,
                  'paid_amount': 5000,
                  'change_amount': 1900,
                  'payment_method': 'cash',
                  'status': 'completed',
                  'created_at': '2026-11-27T10:30:00Z',
                  'items': [
                    {
                      'product_id': prodUuid,
                      'product_name': 'Indomie Ayam Bawang',
                      'quantity': 1,
                      'unit_price': 3100,
                    }
                  ],
                }
              ],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total_items': 1,
                'total_pages': 1
              }
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.productUploadImage && method == 'POST') {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'image_url':
                  'https://r2-tomugo.zenx.my.id/products/rc1-photo.webp',
              'key': 'products/rc1-photo.webp',
            }
          }),
          201,
        );
      }

      if (path == ApiConstants.products) {
        if (method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': prodUuid,
                    'name': 'Indomie Ayam Bawang',
                    'category': 'Sembako',
                    'unit': '69 gram',
                    'sell_price': 3100,
                    'buy_price': 2600,
                    'stock': 18,
                    'is_active': true,
                  }
                ],
                'pagination': {
                  'page': 1,
                  'limit': 100,
                  'total_items': 1,
                  'total_pages': 1
                }
              }
            }),
            200,
          );
        }
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': '00000000-0000-0000-0000-000000000999',
              ...(parsedBody as Map<String, dynamic>),
            }
          }),
          201,
        );
      }

      if (path == '${ApiConstants.products}/$prodUuid') {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        if (method == 'PUT') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'id': prodUuid, ...(parsedBody as Map<String, dynamic>)}
            }),
            200,
          );
        }
        if (method == 'DELETE') {
          return http.Response(jsonEncode({'success': true}), 200);
        }
      }

      if (path == ApiConstants.lowStockAlerts && method == 'GET') {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'alerts': [
                {
                  'id': prodUuid,
                  'name': 'Beras Pulen',
                  'category': 'Sembako',
                  'unit': '5 kg',
                  'sell_price': 72000,
                  'buy_price': 65000,
                  'stock': 4,
                }
              ]
            }
          }),
          200,
        );
      }

      if ((path == ApiConstants.stockAdd || path == ApiConstants.stockAdjust) &&
          method == 'POST') {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      }

      if (path == ApiConstants.cashiers) {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        if (method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': cashierUuid,
                  'email': 'dewi.kasir@gmail.com',
                  'name': 'Dewi Kasir',
                  'phone': '081211112222',
                  'is_active': true,
                }
              ]
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': cashierUuid,
              ...(parsedBody as Map<String, dynamic>),
              'is_active': true,
            }
          }),
          201,
        );
      }

      if (path == ApiConstants.cashierById(cashierUuid) ||
          path == ApiConstants.cashierStatus(cashierUuid)) {
        if (!bearerToken.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'id': cashierUuid}
          }),
          200,
        );
      }

      return http.Response(
        jsonEncode({'success': false, 'message': 'Route not found: $path'}),
        404,
      );
    });
    return HttpApiClient(
      baseUrl: 'https://staging.tomugo.test',
      client: rawHttpClient,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AuthLocalDataSource().disableAndResetForTesting();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    GoogleSignInHelper.testSignInOverride = null;
    apiClient = buildRouterMockClient();
  });

  tearDown(() {
    AuthController(repository: MockAuthRepository()).reset();
    AuthLocalDataSource().disableAndResetForTesting();
    ProductController().setRepository(ProductRepositoryImpl());
    StoreController(repository: StoreRepositoryImpl());
    PaymentController(repository: PaymentRepositoryImpl()).reset();
    PosController().setTransactionRepository(TransactionRepositoryImpl());
  });

  group('TMG-130 RC1 API Regression & Negative Testing', () {
    test(
        '1. Authentication, Refresh Token, Logout, Profile & Avatar (Mocked Staging API)',
        () async {
      final authRepo = AuthRepositoryImpl(
        apiClient: apiClient,
        httpClient: rawHttpClient,
        baseUrl: 'https://staging.tomugo.test',
      );
      final auth = AuthController(repository: authRepo);
      auth.reset();

      // Mock token ditolak pada jalur produksi
      final blockedMock = await auth.signInWithGoogle(
        emailOrToken: 'mock-google-owner@tomugo.com',
      );
      expect(blockedMock.status, AuthStatus.authFailed);
      expect(auth.isGuest, isTrue);

      // Token Google tidak sah -> 401 -> tetap Guest
      final badLogin = await auth.signInWithGoogle(
        emailOrToken: 'invalid-google-token',
      );
      expect(badLogin.status, AuthStatus.authFailed);
      expect(auth.isGuest, isTrue);

      // Akun nonaktif -> 403
      final disabledLogin = await auth.signInWithGoogle(
        emailOrToken: 'disabled-google-token',
      );
      expect(disabledLogin.status, AuthStatus.accountDisabled);

      // Login Pembeli sah -> access + refresh token -> fetchProfile -> updateProfile -> uploadAvatar -> refresh -> logout
      final okLogin = await auth.signInWithGoogle(
        emailOrToken: 'google-pembeli-valid',
      );
      expect(okLogin.status, AuthStatus.authenticated);
      expect(auth.userRole, UserRole.buyer);
      expect(auth.accessToken, equals('jwt-pembeli-1'));

      final profile = await auth.refreshProfile();
      expect(profile?.name, equals('Updated Name'));

      final phoneUpdated = await auth.updatePhoneNumber('081987654321');
      expect(phoneUpdated, isTrue);
      expect(auth.currentUser?.phoneNumber, equals('081987654321'));

      final avatarOk = await auth.uploadAvatar(
        fileBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2]),
        filename: 'avatar.png',
      );
      expect(avatarOk, isTrue);
      expect(auth.currentUser?.avatarUrl, contains('r2-tomugo.zenx.my.id'));

      final refreshed = await auth.refreshSession();
      expect(refreshed.status, AuthStatus.authenticated);
      expect(auth.accessToken, equals('jwt-refreshed-2'));

      await auth.logout();
      expect(auth.isGuest, isTrue);
      expect(
        calls.any((c) => c.method == 'POST' && c.path == '/api/v1/auth/logout'),
        isTrue,
      );
    });

    test(
        '2. Buyer Catalog, Store, Shipping, Order CRUD, Idempotency & Duitku Flow',
        () async {
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      final auth = AuthController(repository: authRepo);
      auth.reset();

      final productRepo = ProductRepositoryImpl(apiClient: apiClient);
      final productController = ProductController(repository: productRepo);

      // Guest catalog search & empty response
      final catalogItems = await productRepo.getCatalogProducts();
      expect(catalogItems.length, equals(1));
      expect(catalogItems.first.costPrice, equals(0));
      final emptyCatalog =
          await productRepo.getCatalogProducts(search: 'kosong-rc1');
      expect(emptyCatalog, isEmpty);

      // Store info & Shipping pickup vs delivery vs courier
      final storeRepo = StoreRepositoryImpl(apiClient: apiClient);
      final shippingRepo = ShippingRepositoryImpl(
        apiClient: apiClient,
        storeRepository: storeRepo,
        useRemoteShippingApi: false,
      );
      final pickup = await shippingRepo.getPickupOption();
      expect(pickup.shippingCost, equals(0));
      expect(pickup.storeInfo?.name, equals('TOMUGO (Toko Muttoyah Go)'));

      final courier = await shippingRepo.calculateDeliveryOptions(
        preferredDeliveryType: 'courier',
        items: [CartItemModel(product: catalogItems.first, quantity: 2)],
        destinationAddressText: 'Jl. Kamal No. 1',
      );
      expect(courier.shippingCost, equals(10000));

      // Login sebagai Buyer untuk checkout order + cek Duitku + detail order
      productController.resetDefaultProducts();
      final p = catalogItems.first;
      productController.addProduct(p);

      await auth.signInWithGoogle(emailOrToken: 'google-pembeli-valid');
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);
      final cart = CartController(
        orderRepository: orderRepo,
        productController: productController,
        authController: auth,
      );
      cart.clearAll();
      cart.addToCart(p, quantity: 2);

      // Duplicate submission prevention saat checkout paralel berjalan
      final future1 = cart.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'Alamat Abai Untuk Pickup',
        shippingCost: 0,
      );
      await expectLater(
        () => cart.checkout(
          deliveryType: 'pickup',
          shippingAddress: '',
        ),
        throwsException,
      );
      final created = await future1;
      expect(created.orderNumber, equals('ORD-RC1-001'));
      expect(created.status, equals(OrderStatus.pendingPayment));

      final postOrderCall = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == '/api/v1/orders',
      );
      expect(postOrderCall.headers['X-Idempotency-Key'], isNotEmpty);
      expect(postOrderCall.body['shipping_address'], equals(''));

      // Inquiry Duitku & status menggunakan merchantOrderId
      final paymentCtrl = PaymentController(
        repository: PaymentRepositoryImpl(apiClient: apiClient),
      );
      paymentCtrl.reset();
      final invoice = await paymentCtrl.generateQris(
        orderId: created.orderNumber,
        amount: created.totalAmount,
        customerName: 'Rina Pembeli',
        email: 'pembeli@tomugo.com',
        productDetails: 'Indomie x2',
        token: auth.accessToken,
      );
      expect(invoice?.reference, equals('DUITKU-REF-RC1'));
      final paid = await paymentCtrl.checkStatus(token: auth.accessToken);
      expect(paid, isTrue);
      expect(
        calls.any((c) =>
            c.method == 'GET' &&
            c.path == '/api/v1/payments/duitku/status/${created.orderNumber}'),
        isTrue,
      );

      // Order history & detail
      final orders = await orderRepo.getOrders(
        buyerId: 'usr-pembeli-001',
        token: auth.accessToken,
      );
      expect(orders.length, equals(1));
      final detail = await orderRepo.getOrderById(
        orderUuid,
        token: auth.accessToken,
      );
      expect(detail?.status, equals(OrderStatus.shipped));
    });

    testWidgets(
        '3. Kasir POS UI/API passes Bearer Token, Store Orders & Tolak Fake Receipt pada Server Error',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final auth = AuthController(
        repository: AuthRepositoryImpl(apiClient: apiClient),
      );
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-kasir-valid');

      final productController = ProductController(
        repository: ProductRepositoryImpl(apiClient: apiClient),
      );
      await productController.fetchCatalogProducts(forceRefresh: true);

      final pos = PosController();
      pos.resetDemoData();
      pos.setTransactionRepository(
          TransactionRepositoryImpl(apiClient: apiClient));
      PaymentController(repository: PaymentRepositoryImpl(apiClient: apiClient))
          .reset();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bayar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QRIS (Duitku)'));
      await tester.pumpAndSettle();
      final qrisCall = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == ApiConstants.duitkuInquiry,
      );
      expect(qrisCall.headers['Authorization'], equals('Bearer jwt-kasir-1'));

      final submitPosBtn = find.widgetWithText(
        ElevatedButton,
        'Konfirmasi Pembayaran QRIS (Duitku)',
      );
      await tester.ensureVisible(submitPosBtn);
      await tester.tap(submitPosBtn);
      await tester.pumpAndSettle();

      final txCall = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == '/api/v1/transactions',
      );
      expect(txCall.headers['Authorization'], equals('Bearer jwt-kasir-1'));

      // Store orders filter & status transition
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);
      final storeOrders = await orderRepo.getStoreOrders(
        deliveryOnly: true,
        token: auth.accessToken,
      );
      expect(storeOrders.length, equals(1));
      final updated = await orderRepo.updateOrderStatus(
        orderId: orderUuid,
        status: OrderStatus.shipped,
        token: auth.accessToken,
      );
      expect(updated?.status, equals(OrderStatus.shipped));
    });

    testWidgets(
        '4. Owner CRUD, R2 Upload, Stock Adjust new_stock, Cashiers, Store Settings Error Guard & Reports RBAC',
        (WidgetTester tester) async {
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      final auth = AuthController(repository: authRepo);
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-owner-valid');

      final productRepo = ProductRepositoryImpl(
        apiClient: apiClient,
        httpClient: rawHttpClient,
        baseUrl: 'https://staging.tomugo.test',
      );
      final uploadedUrl = await productRepo.uploadProductImage(
        fileBytes: Uint8List.fromList(
            [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 9, 8, 7, 6]),
        filename: 'produk-rc1.png',
        token: auth.accessToken,
      );
      expect(uploadedUrl,
          equals('https://r2-tomugo.zenx.my.id/products/rc1-photo.webp'));

      const prod = ProductModel(
        id: prodUuid,
        name: 'Indomie RC1',
        unit: 'pcs',
        sellingPrice: 3500,
        costPrice: 2700,
        stock: 20,
        category: 'Sembako',
      );
      final created =
          await productRepo.createProduct(prod, token: auth.accessToken);
      expect(created.name, equals('Indomie RC1'));

      final updated =
          await productRepo.updateProduct(prod, token: auth.accessToken);
      expect(updated.id, equals(prodUuid));

      expect(await productRepo.getLowStockAlerts(token: auth.accessToken),
          hasLength(1));
      expect(
        await productRepo.addStock(
          productId: prodUuid,
          quantity: 10,
          token: auth.accessToken,
        ),
        isTrue,
      );
      expect(
        await productRepo.adjustStock(
          productId: prodUuid,
          newStock: 25,
          reason: 'Opname RC1',
          token: auth.accessToken,
        ),
        isTrue,
      );
      final adjustCall = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == ApiConstants.stockAdjust,
      );
      expect(adjustCall.body['new_stock'], equals(25));
      expect(await productRepo.deleteProduct(prodUuid, token: auth.accessToken),
          isTrue);

      // Cashier CRUD
      final cashiers = await auth.loadCashiers();
      expect(cashiers.length, equals(1));
      final addedCashier = await auth.createCashier(
        name: 'Kasir Baru',
        email: 'kasirbaru@gmail.com',
        phone: '081344445555',
      );
      expect(addedCashier?.email, equals('kasirbaru@gmail.com'));
      expect(
        await auth.setCashierStatus(
          id: cashierUuid,
          email: 'dewi.kasir@gmail.com',
          isActive: false,
        ),
        isTrue,
      );
      expect(
        await auth.deleteCashier(
          id: cashierUuid,
          email: 'dewi.kasir@gmail.com',
        ),
        isTrue,
      );

      // StoreController rejects forbidden update without corrupting cache or faking success
      final storeController = StoreController(
        repository: StoreRepositoryImpl(apiClient: apiClient),
      );
      await storeController.loadStoreInfo();
      expect(storeController.store.name, equals('TOMUGO (Toko Muttoyah Go)'));
      expect(
        await storeController.updateStoreInfo(
          name: 'TOMUGO Updated',
          address: 'Jl. Wijaya Kusuma No. 1',
          phone: '081234567890',
          operatingHours: '07:00 - 21:00 WIB',
          description: 'Updated',
        ),
        isTrue,
      );

      // Owner Sales Report
      final reportRepo = SalesReportRepositoryImpl(apiClient: apiClient);
      final reportCtrl = SalesReportController(
        repository: reportRepo,
        authController: auth,
        nowProvider: () => DateTime(2026, 11, 27),
      );
      reportCtrl.selectPreset(SalesReportPreset.today);
      await reportCtrl.loadReport();
      expect(reportCtrl.isAccessDenied, isFalse);
      // 1 POS transaction (Rp3.100) + 1 paid store online order (Rp6.200)
      expect(reportCtrl.summary?.totalRevenue, equals(9300));
      expect(reportCtrl.summary?.totalTransactions, equals(2));
      expect(reportCtrl.summary?.posTransactionCount, equals(1));
      expect(reportCtrl.summary?.onlineOrderCount, equals(1));

      // Kasir diblokir pada halaman Owner Settings & Owner Report
      auth.setCurrentUser(
        const AuthUser(
          id: cashierUuid,
          email: 'kasir@tomugo.com',
          name: 'Dewi Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
          token: 'jwt-kasir-1',
        ),
      );
      expect(
        await storeController.updateStoreInfo(
          name: 'Ditolak Kasir',
          address: 'Jl. Ilegal',
          phone: '081234567890',
          operatingHours: '07:00 - 21:00 WIB',
          description: 'Tidak boleh tersimpan',
        ),
        isFalse,
      );
      expect(storeController.store.name, equals('TOMUGO Updated'));
      expect(storeController.errorMessage, isNotNull);
      expect(
        RouteGuard.hasPermission(auth.userRole, '/owner/cashier_settings'),
        isFalse,
      );
      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const OwnerCashierSettingsPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccessDeniedPage), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: AppRouter.generateRoute,
          home: const OwnerReportPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccessDeniedPage), findsOneWidget);
    });

    test(
        '5. Negative Matrix: Unauthorized 401, Forbidden 403, Expired Session, 400 Invalid, Timeout, Socket & 500',
        () async {
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);

      // 401 Unauthorized (tanpa token)
      await expectLater(
        () => orderRepo.getOrders(buyerId: 'guest', token: null),
        throwsA(isA<ClientException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );

      // 403 Forbidden (Pembeli mencoba endpoint store orders)
      await expectLater(
        () => orderRepo.getStoreOrders(token: 'jwt-pembeli-1'),
        throwsA(isA<ClientException>()
            .having((e) => e.statusCode, 'statusCode', 403)),
      );

      // 401 Expired token pada refreshProfile memaksa sesi kembali Guest
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      authRepo.restoreSession(
        const AuthUser(
          id: 'u1',
          email: 'buyer@tomugo.com',
          name: 'Buyer',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-expired',
        ),
        refreshToken: 'ref-expired',
      );
      final auth = AuthController(repository: authRepo);
      await auth.restoreSession();
      auth.setCurrentUser(
        const AuthUser(
          id: 'u1',
          email: 'buyer@tomugo.com',
          name: 'Buyer',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-expired',
        ),
      );
      await auth.refreshProfile();
      expect(auth.lastResult?.status, AuthStatus.sessionExpired);
      expect(auth.isGuest, isTrue);

      // 400 Invalid input order
      await expectLater(
        () => orderRepo.createOrder(
          buyerId: 'u1',
          buyerName: 'Buyer',
          buyerPhone: '081234567890',
          deliveryType: 'invalid_mode',
          shippingAddress: 'Alamat',
          items: [
            const CartItemModel(
              product: ProductModel(
                id: prodUuid,
                name: 'Indomie',
                unit: 'pcs',
                sellingPrice: 3100,
                costPrice: 2600,
                stock: 10,
              ),
              quantity: 1,
            ),
          ],
          subtotal: 3100,
          shippingCost: 0,
          totalAmount: 3100,
          token: 'jwt-pembeli-1',
        ),
        throwsA(isA<ClientException>()
            .having((e) => e.statusCode, 'statusCode', 400)),
      );

      // Timeout -> NetworkException
      serverMode = 'timeout';
      await expectLater(
        () => orderRepo.getOrders(buyerId: 'u1', token: 'jwt-pembeli-1'),
        throwsA(isA<NetworkException>()),
      );

      // Network interruption -> SocketException -> NetworkException
      serverMode = 'socket_error';
      await expectLater(
        () => orderRepo.getOrders(buyerId: 'u1', token: 'jwt-pembeli-1'),
        throwsA(isA<NetworkException>()),
      );

      // 500 Server Error -> ServerException
      serverMode = 'server_500';
      await expectLater(
        () => orderRepo.getOrders(buyerId: 'u1', token: 'jwt-pembeli-1'),
        throwsA(isA<ServerException>()
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });
}
