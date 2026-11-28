import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/auth/google_sign_in_helper.dart';
import 'package:tomugo_app/core/config/app_config.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/shipping_option_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/order_repository_impl.dart';
import 'package:tomugo_app/data/repositories/payment_repository_impl.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/data/repositories/sales_report_repository_impl.dart';
import 'package:tomugo_app/data/repositories/shipping_repository_impl.dart';
import 'package:tomugo_app/data/repositories/store_repository_impl.dart';
import 'package:tomugo_app/data/repositories/transaction_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/payment_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';
import 'package:tomugo_app/presentation/controllers/shipping_checkout_controller.dart';
import 'package:tomugo_app/presentation/controllers/store_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/profile/profile_page.dart';

class _CapturedRequest {
  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final dynamic body;

  const _CapturedRequest({
    required this.method,
    required this.path,
    required this.query,
    required this.headers,
    this.body,
  });
}

void main() {
  const prodUuid = '00000000-0000-0000-0000-000000000007';
  const prodUuid2 = '00000000-0000-0000-0000-000000000008';
  const orderUuid = '11111111-1111-1111-1111-111111111301';
  const cancelledOrderUuid = '11111111-1111-1111-1111-111111111302';
  const txUuid = '22222222-2222-2222-2222-222222222401';

  late List<_CapturedRequest> calls;
  late bool failTransactionServer;
  late bool failStoreUpdateServer;
  late int shippingDelayMs;
  late MockClient rawHttpClient;
  late HttpApiClient apiClient;

  String headerValue(Map<String, String> headers, String key) {
    final lower = key.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return '';
  }

  HttpApiClient createMockReleaseServer() {
    calls = [];
    failTransactionServer = false;
    failStoreUpdateServer = false;
    shippingDelayMs = 0;

    rawHttpClient = MockClient((request) async {
      dynamic parsedBody;
      final ct = headerValue(request.headers, 'content-type').toLowerCase();
      if (request.bodyBytes.isNotEmpty && !ct.contains('multipart/form-data')) {
        final raw = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (raw.trim().isNotEmpty) {
          try {
            parsedBody = jsonDecode(raw);
          } catch (_) {
            parsedBody = raw;
          }
        }
      }

      calls.add(
        _CapturedRequest(
          method: request.method,
          path: request.url.path,
          query: Map<String, String>.from(request.url.queryParameters),
          headers: Map<String, String>.from(request.headers),
          body: parsedBody,
        ),
      );

      final path = request.url.path;
      final method = request.method;
      final authHeader = headerValue(request.headers, 'authorization');
      final token = authHeader.startsWith('Bearer ')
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
        if (idToken.startsWith('mock-google-') || idToken == 'invalid') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Invalid ID token'}),
            401,
          );
        }
        final role = idToken.contains('owner')
            ? 'pemilik'
            : (idToken.contains('kasir') ? 'kasir' : 'pembeli');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'access_token': 'jwt-$role-v100',
              'refresh_token': 'ref-$role-v100',
              'expires_in': 900,
              'user': {
                'id': 'usr-$role-v100',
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
        final rt = (parsedBody as Map<String, dynamic>?)?['refresh_token']
                ?.toString() ??
            '';
        if (rt == 'ref-expired') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Refresh token expired'}),
            401,
          );
        }
        if (rt == 'ref-disabled') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Account disabled'}),
            403,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'access_token': 'jwt-rotated-v100',
              'refresh_token': 'ref-rotated-v100',
              'expires_in': 900,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.logout && method == 'POST') {
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        return http.Response(jsonEncode({'success': true}), 200);
      }

      if (path == ApiConstants.me) {
        if (token.isEmpty || token == 'jwt-expired') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        final role = token.contains('pemilik')
            ? 'pemilik'
            : (token.contains('kasir') ? 'kasir' : 'pembeli');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'usr-$role-v100',
              'email': '$role@tomugo.com',
              'name': 'User $role',
              'phone': '081234567890',
              'role': role,
              'is_active': true,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.catalog && method == 'GET') {
        final cat = request.url.queryParameters['category'] ?? '';
        final allItems = [
          {
            'id': prodUuid,
            'name': 'Indomie Ayam Bawang',
            'category': 'Sembako',
            'unit': '69 gram',
            'sell_price': 3100,
            'stock': 20,
            'is_in_stock': true,
            'image_url': 'https://r2-tomugo.zenx.my.id/products/prd-007.webp',
          },
          {
            'id': prodUuid2,
            'name': 'Teh Pucuk Harum',
            'category': 'Minuman',
            'unit': '350 ml',
            'sell_price': 4000,
            'stock': 15,
            'is_in_stock': true,
            'image_url': 'https://r2-tomugo.zenx.my.id/products/prd-008.webp',
          },
        ];
        final filtered = cat.isEmpty
            ? allItems
            : allItems.where((i) => i['category'] == cat).toList();
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': filtered,
              'pagination': {
                'page': 1,
                'limit': 100,
                'total_items': filtered.length,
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
          if (failStoreUpdateServer) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Server Error'}),
              500,
            );
          }
          if (token.isEmpty) {
            return http.Response(jsonEncode({'success': false}), 401);
          }
          if (!token.contains('pemilik')) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Forbidden Owner only'}),
              403,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': parsedBody}),
            200,
          );
        }
      }

      if (path == ApiConstants.shippingRates && method == 'POST') {
        if (shippingDelayMs > 0) {
          final currentDelay = shippingDelayMs;
          await Future.delayed(Duration(milliseconds: currentDelay));
        }
        final delType = (parsedBody as Map<String, dynamic>)['delivery_type'];
        final postal = parsedBody['destination_postal_code']?.toString() ?? '';
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'delivery_type': delType,
              'options': [
                {
                  'id': 'jne_reg',
                  'delivery_type': 'courier',
                  'title': 'JNE Reguler',
                  'courier_code': 'jne',
                  'courier_name': 'JNE',
                  'service': 'REG',
                  'rate_quote_id': 'quote-$postal',
                  'estimated_duration': '1-2 hari',
                  'cost': postal == '69162' ? 12000 : 18000,
                  'is_reachable': true,
                },
                {
                  'id': 'jnt_ez',
                  'delivery_type': 'courier',
                  'title': 'J&T Express EZ',
                  'courier_code': 'jnt',
                  'courier_name': 'J&T',
                  'service': 'EZ',
                  'rate_quote_id': 'quote-jnt-$postal',
                  'estimated_duration': '1 hari',
                  'cost': 15000,
                  'is_reachable': true,
                },
              ]
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.orders) {
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        if (method == 'POST') {
          final bodyMap = parsedBody as Map<String, dynamic>;
          final delType = bodyMap['delivery_type']?.toString() ?? 'pickup';
          final addr = bodyMap['shipping_address']?.toString() ?? '';
          final cost = (bodyMap['shipping_cost'] as num?)?.toInt() ?? 0;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': orderUuid,
                'order_number': 'ORD-V100-77',
                'buyer_id': 'usr-pembeli-v100',
                'buyer_name': bodyMap['buyer_name'] ?? 'Rina',
                'buyer_phone': bodyMap['buyer_phone'] ?? '081234567890',
                'delivery_type': delType,
                'shipping_address': addr,
                'subtotal': 6200,
                'shipping_cost': cost,
                'total_amount': 6200 + cost,
                'status': 'pending_payment',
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
      }

      if (path == '${ApiConstants.orders}/$orderUuid' && method == 'GET') {
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': orderUuid,
              'order_number': 'ORD-V100-77',
              'buyer_id': 'usr-pembeli-v100',
              'delivery_type': 'courier',
              'shipping_address': 'Jl. Raya Kamal No. 10',
              'subtotal': 6200,
              'shipping_cost': 12000,
              'total_amount': 18200,
              'status': 'paid',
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
              'updated_at': '2026-11-27T10:05:00Z',
            }
          }),
          200,
        );
      }

      if (path == '${ApiConstants.orders}/$cancelledOrderUuid' &&
          method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': cancelledOrderUuid,
              'order_number': 'ORD-V100-CANCEL',
              'buyer_id': 'usr-pembeli-v100',
              'delivery_type': 'pickup',
              'subtotal': 3100,
              'shipping_cost': 0,
              'total_amount': 3100,
              'status': 'cancelled',
              'items': [
                {
                  'product_id': prodUuid,
                  'product_name': 'Indomie Ayam Bawang',
                  'quantity': 1,
                  'unit_price': 3100,
                  'subtotal': 3100,
                }
              ],
              'created_at': '2026-11-27T10:00:00Z',
              'updated_at': '2026-11-27T10:05:00Z',
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.storeOrders && method == 'GET') {
        if (!token.contains('kasir') && !token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': orderUuid,
                  'order_number': 'ORD-V100-77',
                  'buyer_id': 'usr-pembeli-v100',
                  'delivery_type': 'courier',
                  'total_amount': 18200,
                  'status': 'paid',
                  'created_at': '2026-11-27T10:00:00Z',
                  'updated_at': '2026-11-27T10:05:00Z',
                },
                {
                  'id': cancelledOrderUuid,
                  'order_number': 'ORD-V100-CANCEL',
                  'buyer_id': 'usr-pembeli-v100',
                  'delivery_type': 'pickup',
                  'total_amount': 3100,
                  'status': 'cancelled',
                  'created_at': '2026-11-27T10:00:00Z',
                  'updated_at': '2026-11-27T10:05:00Z',
                },
              ],
              'pagination': {
                'page': 1,
                'limit': 100,
                'total_items': 2,
                'total_pages': 1
              }
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.storeOrderStatus(orderUuid) &&
          method == 'PATCH') {
        if (!token.contains('kasir') && !token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': orderUuid,
              'order_number': 'ORD-V100-77',
              'delivery_type': 'courier',
              'total_amount': 18200,
              'status': (parsedBody as Map<String, dynamic>)['status'],
              'created_at': '2026-11-27T10:00:00Z',
              'updated_at': '2026-11-27T10:20:00Z',
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.duitkuInquiry && method == 'POST') {
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'merchantCode': 'DS37759',
              'reference': 'DUITKU-REF-XYZ',
              'paymentUrl': 'https://sandbox.duitku.com/v100',
              'qrString': '000201QRV100',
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
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        final oid = path.split('/').last;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'merchantOrderId': oid,
              'statusCode': '00',
              'isPaid': true,
            }
          }),
          200,
        );
      }

      if (path == ApiConstants.transactions) {
        if (failTransactionServer) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'DB timeout'}),
            500,
          );
        }
        if (token.isEmpty) {
          return http.Response(jsonEncode({'success': false}), 401);
        }
        if (!token.contains('kasir') && !token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        if (method == 'POST') {
          final paid =
              ((parsedBody as Map<String, dynamic>)['paid_amount'] as num)
                  .toInt();
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'store_name': 'TOMUGO',
                'transaction': {
                  'id': txUuid,
                  'code': 'TRX-V100-01',
                  'cashier_name': 'Dewi Kasir',
                  'total_amount': 6200,
                  'paid_amount': paid,
                  'change_amount': paid - 6200,
                  'payment_method': parsedBody['payment_method'] ?? 'cash',
                  'status': 'completed',
                  'created_at': '2026-11-27T10:30:00Z',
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
                  'code': 'TRX-V100-01',
                  'cashier_name': 'Dewi Kasir',
                  'total_amount': 6200,
                  'paid_amount': 10000,
                  'change_amount': 3800,
                  'payment_method': 'cash',
                  'status': 'completed',
                  'created_at': '2026-11-27T10:30:00Z',
                  'items': [
                    {
                      'product_id': prodUuid,
                      'product_name': 'Indomie Ayam Bawang',
                      'quantity': 2,
                      'unit_price': 3100,
                      'subtotal': 6200,
                    }
                  ],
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

      if (path == ApiConstants.productUploadImage && method == 'POST') {
        if (!token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'image_url': 'https://r2-tomugo.zenx.my.id/products/v100.webp',
              'key': 'products/v100.webp',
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
                    'stock': 20,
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
        if (!token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'id': prodUuid2, ...(parsedBody as Map<String, dynamic>)}
          }),
          201,
        );
      }

      if (path == '${ApiConstants.products}/$prodUuid2') {
        if (!token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        if (method == 'PUT') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'id': prodUuid2, ...(parsedBody as Map<String, dynamic>)}
            }),
            200,
          );
        }
        if (method == 'DELETE') {
          return http.Response(jsonEncode({'success': true}), 200);
        }
      }

      if ((path == ApiConstants.stockAdd || path == ApiConstants.stockAdjust) &&
          method == 'POST') {
        if (!token.contains('pemilik')) {
          return http.Response(jsonEncode({'success': false}), 403);
        }
        if (path == ApiConstants.stockAdjust) {
          final bodyMap = parsedBody as Map<String, dynamic>;
          if (!bodyMap.containsKey('new_stock') ||
              bodyMap.containsKey('stock')) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'new_stock required'}),
              400,
            );
          }
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      }

      return http.Response(
        jsonEncode({'success': false, 'message': 'Not found: $path'}),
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
    apiClient = createMockReleaseServer();
  });

  tearDown(() {
    GoogleSignInHelper.testSignInOverride = null;
    AuthController(repository: MockAuthRepository()).reset();
    AddressController().clearAll();
    CartController().clearAll();
    AuthLocalDataSource().disableAndResetForTesting();
    ProductController().setRepository(ProductRepositoryImpl());
    StoreController(repository: StoreRepositoryImpl());
    PaymentController(repository: PaymentRepositoryImpl()).reset();
    PosController().setTransactionRepository(TransactionRepositoryImpl());
  });

  group('TMG-132 Final Release v1.0.0 Candidate Regression (Tahap 2)', () {
    testWidgets(
        '1. Auth Cancel Keeps Guest, Debug Switcher Hidden When Release Flag False & Full RBAC Matrix',
        (WidgetTester tester) async {
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      final auth = AuthController(repository: authRepo);
      auth.reset();

      // Cancel Google picker mempertahankan status Guest
      GoogleSignInHelper.testSignInOverride =
          () async => const GoogleSignInOutcome(
                status: GoogleSignInOutcomeStatus.cancelled,
                errorMessage: 'Dibatalkan oleh pengguna.',
              );
      final cancelled = await auth.signInWithNativeGoogle();
      expect(cancelled.status, AuthStatus.cancelled);
      expect(auth.isGuest, isTrue);

      // Debug role switcher diblokir pada repository produksi
      final blockedSwitch = await auth.debugSwitchRole(
        email: 'owner@tomugo.com',
      );
      expect(blockedSwitch.status, equals(AuthStatus.authFailed));
      expect(auth.isGuest, isTrue);

      // Widget debug role switcher tersembunyi bila debugModeOverride: false
      await auth.signInWithGoogle(emailOrToken: 'google-pembeli-v100');
      expect(auth.userRole, UserRole.buyer);
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfilePage(debugModeOverride: false),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile_debug_role_switcher')),
        findsNothing,
      );

      // Verifikasi RBAC antar peran
      expect(RouteGuard.hasPermission(UserRole.unknown, '/checkout'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/pos'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/orders'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/pos'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.cashier, '/pos'), isTrue);
      expect(
          RouteGuard.hasPermission(UserRole.cashier, '/owner/report'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.owner, '/owner/report'), isTrue);
    });

    test(
        '2. Guest Catalog, Local Cart Isolation & Cold-Restart Session Persistence (Fail-Closed)',
        () async {
      AuthLocalDataSource().enable();
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      final auth = AuthController(repository: authRepo);
      auth.reset();

      final productRepo = ProductRepositoryImpl(apiClient: apiClient);
      final productCtrl = ProductController(repository: productRepo);
      final catalog = await productRepo.getCatalogProducts(category: 'Minuman');
      expect(catalog.length, equals(1));
      expect(catalog.first.name, equals('Teh Pucuk Harum'));
      expect(
        calls.last.headers.containsKey('Authorization'),
        isFalse,
      );

      productCtrl.addProduct(catalog.first);
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);
      final cart = CartController(
        orderRepository: orderRepo,
        productController: productCtrl,
        authController: auth,
      );
      cart.clearAll();
      final guestAdd = cart.addToCart(catalog.first, quantity: 2);
      expect(guestAdd.isSuccess, isTrue);
      expect(cart.activeUserId, equals(CartController.guestCartUserId));
      expect(cart.items, hasLength(1));

      // Login Buyer -> guest cart otomatis tergabung & alamat terisolasi tersimpan
      await auth.signInWithGoogle(emailOrToken: 'google-pembeli-v100');
      expect(cart.itemCount, equals(2));

      final addressCtrl = AddressController(authController: auth);
      addressCtrl.clearAll();
      addressCtrl.addAddress(
        const AddressModel(
          id: 'addr-v100',
          userId: 'usr-pembeli-v100',
          label: 'Rumah',
          recipientName: 'Rina',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Raya Kamal No. 10',
          postalCode: '69162',
          isDefault: true,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Simulasi cold restart dengan membersihkan memori in-memory sebelum restoreSession()
      auth.reset();
      await AuthLocalDataSource().saveSession(
        user: const AuthUser(
          id: 'usr-pembeli-v100',
          email: 'pembeli@tomugo.com',
          name: 'User pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-pembeli-v100', // gitleaks:allow
        ),
        refreshToken: 'ref-pembeli-v100',
      );
      await auth.restoreSession();
      expect(auth.currentUser?.id, equals('usr-pembeli-v100'));
      expect(auth.isAuthenticated, isTrue);

      addressCtrl.clearAll();
      await addressCtrl.restoreFromStorage();
      expect(addressCtrl.addresses, hasLength(1));
      expect(addressCtrl.selectedAddress?.postalCode, equals('69162'));

      // Sesi nonaktif (is_active: false) di penyimpanan lokal ditolak fail-closed
      await AuthLocalDataSource().saveSession(
        user: const AuthUser(
          id: 'usr-suspended',
          email: 'blocked@tomugo.com',
          name: 'Blocked',
          role: UserRole.buyer,
          isActive: false,
          isProfileComplete: true,
          token: 'jwt-suspended',
        ),
      );
      final rejectedSession = await AuthLocalDataSource().loadSession();
      expect(rejectedSession, isNull);
    });

    test(
        '3. Checkout, Dynamic & Fallback Shipping, Sequence Guard, Duitku Sandbox & Full Order Lifecycle',
        () async {
      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      final auth = AuthController(repository: authRepo);
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-pembeli-v100');

      final storeRepo = StoreRepositoryImpl(apiClient: apiClient);
      final dynamicShipping = ShippingCheckoutController(
        repository: ShippingRepositoryImpl(
          apiClient: apiClient,
          storeRepository: storeRepo,
          useRemoteShippingApi: true,
        ),
      );

      final item = const CartItemModel(
        product: ProductModel(
          id: prodUuid,
          name: 'Indomie Ayam Bawang',
          unit: '69 gram',
          sellingPrice: 3100,
          costPrice: 2600,
          stock: 20,
        ),
        quantity: 2,
      );

      // Race condition guard: request lambat sebelumnya (courier) dikalahkan pickup
      shippingDelayMs = 60;
      final slowDelivery = dynamicShipping.refreshShipping(
        items: [item],
        address: const AddressModel(
          id: 'addr-1',
          userId: 'usr-pembeli-v100',
          label: 'Rumah',
          recipientName: 'Rina',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Kamal',
          postalCode: '69162',
        ),
        destinationAddressText: 'Jl. Kamal, 69162',
        preferredDeliveryType: 'courier',
        token: auth.accessToken,
      );
      shippingDelayMs = 0;
      await dynamicShipping.refreshShipping(
        items: [item],
        address: null,
        destinationAddressText: '',
        preferredDeliveryType: 'pickup',
        token: auth.accessToken,
      );
      await slowDelivery;
      expect(dynamicShipping.selectedDeliveryType, equals('pickup'));
      expect(dynamicShipping.shippingCost, equals(0));

      // Hitung ongkir dinamis courier -> 12.000 + subtotal 6.200 = 18.200
      await dynamicShipping.refreshShipping(
        items: [item],
        address: const AddressModel(
          id: 'addr-1',
          userId: 'usr-pembeli-v100',
          label: 'Rumah',
          recipientName: 'Rina',
          phoneNumber: '081234567890',
          fullAddress: 'Jl. Raya Kamal No. 10',
          postalCode: '69162',
        ),
        destinationAddressText: 'Jl. Raya Kamal No. 10, 69162',
        preferredDeliveryType: 'courier',
        token: auth.accessToken,
      );
      expect(dynamicShipping.status, equals(ShippingCalculationStatus.ready));
      expect(dynamicShipping.shippingCost, equals(12000));
      expect(dynamicShipping.calculateTotal(6200), equals(18200));

      // Buat order dengan idempotency key -> bayar Duitku -> transisi status lengkap
      final orderRepo = OrderRepositoryImpl(apiClient: apiClient);
      final order = await orderRepo.createOrder(
        buyerId: 'usr-pembeli-v100',
        buyerName: 'Rina',
        buyerPhone: '081234567890',
        deliveryType: 'courier',
        shippingAddress: 'Jl. Raya Kamal No. 10',
        items: [item],
        subtotal: 6200,
        shippingCost: 12000,
        totalAmount: 18200,
        idempotencyKey: 'idem-v100-77',
        token: auth.accessToken,
      );
      expect(order.orderNumber, equals('ORD-V100-77'));
      final orderReq = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == ApiConstants.orders,
      );
      expect(orderReq.headers['X-Idempotency-Key'], isNotEmpty);

      final paymentCtrl = PaymentController(
        repository: PaymentRepositoryImpl(apiClient: apiClient),
      );
      paymentCtrl.reset();
      await paymentCtrl.generateQris(
        orderId: order.orderNumber,
        amount: order.totalAmount,
        customerName: 'Rina',
        email: 'pembeli@tomugo.com',
        productDetails: 'Indomie x2',
        token: auth.accessToken,
      );
      expect(await paymentCtrl.checkStatus(token: auth.accessToken), isTrue);

      for (final nextStatus in [
        OrderStatus.paid,
        OrderStatus.processing,
        OrderStatus.shipped,
        OrderStatus.delivered,
      ]) {
        final transitioned = await orderRepo.updateOrderStatus(
          orderId: orderUuid,
          status: nextStatus,
          token: 'jwt-kasir-v100', // gitleaks:allow
        );
        expect(transitioned?.status, equals(nextStatus));
      }
    });

    test(
        '4. Owner Product CRUD, R2 Upload, Stock, Sales & Profit Report Math (Cancelled Excluded) & POS Kasir Change',
        () async {
      final auth = AuthController(
        repository: AuthRepositoryImpl(apiClient: apiClient),
      );
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-owner-v100');

      final productRepo = ProductRepositoryImpl(
        apiClient: apiClient,
        httpClient: rawHttpClient,
        baseUrl: 'https://staging.tomugo.test',
      );
      final imageUrl = await productRepo.uploadProductImage(
        fileBytes: Uint8List.fromList(
            [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 9, 8, 7, 6]),
        filename: 'v100.png',
        token: auth.accessToken,
      );
      expect(imageUrl, contains('r2-tomugo.zenx.my.id/products/v100.webp'));

      const newProduct = ProductModel(
        id: prodUuid2,
        name: 'Gula Pasir V100',
        unit: '1 kg',
        sellingPrice: 17500,
        costPrice: 15000,
        stock: 15,
        category: 'Sembako',
      );
      final created =
          await productRepo.createProduct(newProduct, token: auth.accessToken);
      expect(created.id, equals(prodUuid2));
      expect(
        (await productRepo.updateProduct(newProduct, token: auth.accessToken))
            .name,
        equals('Gula Pasir V100'),
      );
      expect(
        await productRepo.addStock(
          productId: prodUuid2,
          quantity: 5,
          token: auth.accessToken,
        ),
        isTrue,
      );
      expect(
        await productRepo.adjustStock(
          productId: prodUuid2,
          newStock: 18,
          token: auth.accessToken,
        ),
        isTrue,
      );
      expect(
          await productRepo.deleteProduct(prodUuid2, token: auth.accessToken),
          isTrue);

      // POS Kasir cash payment & kembalian (10.000 - 6.200 = 3.800)
      final pos = PosController();
      pos.resetDemoData();
      pos.setTransactionRepository(
          TransactionRepositoryImpl(apiClient: apiClient));
      final prodCtrl = ProductController(repository: productRepo);
      await prodCtrl.fetchCatalogProducts(forceRefresh: true);
      final targetProduct = prodCtrl.getProductById(prodUuid);
      expect(targetProduct, isNotNull);
      expect(pos.addToCart(targetProduct!), isTrue);
      expect(pos.addToCart(targetProduct), isTrue);
      final tx = await pos.checkoutOnline(
        paidAmount: 10000,
        token: 'jwt-kasir-v100', // gitleaks:allow
        paymentMethod: 'cash',
      );
      expect(tx?.totalAmount, equals(6200));
      expect(tx?.changeAmount, equals(3800));

      // Owner sales report: 1 POS completed (rev 6200, qty 2*2600=5200) +
      // 1 paid order (rev 6200, qty 2*2600=5200) + 1 cancelled order (excluded!).
      // Total revenue = 12400, Total cost = 10400, Gross profit = 2000.
      final reportCtrl = SalesReportController(
        repository: SalesReportRepositoryImpl(apiClient: apiClient),
        authController: auth,
        nowProvider: () => DateTime(2026, 11, 27),
      );
      reportCtrl.selectPreset(SalesReportPreset.today);
      await reportCtrl.loadReport();
      expect(reportCtrl.isAccessDenied, isFalse);
      expect(reportCtrl.summary?.totalTransactions, equals(2));
      expect(reportCtrl.summary?.totalRevenue, equals(12400));
      expect(reportCtrl.summary?.totalCost, equals(10400));
      expect(reportCtrl.summary?.grossProfit, equals(2000));
    });
  });

  group('TMG-132 RC1 Defect Resolution Verification (Tahap 3)', () {
    test('DEF-RC1-01 [Resolved]: adjustStock sends new_stock (never stock)',
        () async {
      final productRepo = ProductRepositoryImpl(apiClient: apiClient);
      final ok = await productRepo.adjustStock(
        productId: prodUuid,
        newStock: 33,
        reason: 'Retest DEF-RC1-01',
        token: 'jwt-pemilik-v100', // gitleaks:allow
      );
      expect(ok, isTrue);
      final adjustCall = calls.lastWhere(
        (c) => c.method == 'POST' && c.path == ApiConstants.stockAdjust,
      );
      final body = adjustCall.body as Map<String, dynamic>;
      expect(body['new_stock'], equals(33));
      expect(body.containsKey('stock'), isFalse);
    });

    testWidgets(
        'DEF-RC1-02 [Resolved]: PosCashierPage fits 360px at 1.3x text scale without overflow, passes Bearer & blocks fake receipt on 500',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final auth = AuthController(
        repository: AuthRepositoryImpl(apiClient: apiClient),
      );
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-kasir-v100');

      final prodCtrl = ProductController(
        repository: ProductRepositoryImpl(apiClient: apiClient),
      );
      await prodCtrl.fetchCatalogProducts(forceRefresh: true);

      final pos = PosController();
      pos.resetDemoData();
      pos.setTransactionRepository(
          TransactionRepositoryImpl(apiClient: apiClient));
      PaymentController(repository: PaymentRepositoryImpl(apiClient: apiClient))
          .reset();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final addBtn = find.widgetWithText(ElevatedButton, 'Tambah').first;
      await tester.ensureVisible(addBtn);
      await tester.pumpAndSettle();
      await tester.tap(addBtn);
      await tester.pumpAndSettle();
      final payBtn = find.text('Bayar');
      await tester.ensureVisible(payBtn);
      await tester.pumpAndSettle();
      await tester.tap(payBtn);
      await tester.pumpAndSettle();
      final qrisBtn = find.text('QRIS (Duitku)');
      await tester.ensureVisible(qrisBtn);
      await tester.pumpAndSettle();
      await tester.tap(qrisBtn);
      await tester.pumpAndSettle();
      final overflowErr = tester.takeException();
      expect(
        overflowErr,
        isNull,
        reason: overflowErr?.toString(),
      );

      final qrisReq = calls.firstWhere(
        (c) => c.method == 'POST' && c.path == ApiConstants.duitkuInquiry,
      );
      expect(qrisReq.headers['Authorization'], equals('Bearer jwt-kasir-v100'));

      // Saat server mengembalikan 500, tidak boleh membuat struk lokal palsu
      failTransactionServer = true;
      final beforeCount = pos.transactions.length;
      final failedTx = await pos.checkoutOnline(
        paidAmount: 5000,
        token: auth.accessToken,
        paymentMethod: 'cash',
      );
      expect(failedTx, isNull);
      expect(pos.transactions.length, equals(beforeCount));
      expect(pos.lastErrorMessage, isNotEmpty);
    });

    testWidgets(
        'DEF-RC1-03 [Resolved]: StoreController keeps valid cache on 403/500 & Owner pages enforce RBAC',
        (WidgetTester tester) async {
      final auth = AuthController(
        repository: AuthRepositoryImpl(apiClient: apiClient),
      );
      auth.reset();
      await auth.signInWithGoogle(emailOrToken: 'google-kasir-v100');

      final storeCtrl = StoreController(
        repository: StoreRepositoryImpl(apiClient: apiClient),
      );
      await storeCtrl.loadStoreInfo();
      expect(storeCtrl.store.name, equals('TOMUGO (Toko Muttoyah Go)'));

      // 403 Kasir ditolak tanpa meracuni cache
      final deniedUpdate = await storeCtrl.updateStoreInfo(
        name: 'Toko Bajakan',
        address: 'Jl. Salah',
        phone: '0812000000',
        operatingHours: '00:00',
        description: 'Harus ditolak',
      );
      expect(deniedUpdate, isFalse);
      expect(storeCtrl.store.name, equals('TOMUGO (Toko Muttoyah Go)'));

      // 500 Owner tetap ditolak jujur tanpa meracuni cache
      await auth.signInWithGoogle(emailOrToken: 'google-owner-v100');
      failStoreUpdateServer = true;
      final failedServerUpdate = await storeCtrl.updateStoreInfo(
        name: 'Toko Gagal 500',
        address: 'Jl. Gagal',
        phone: '0812000000',
        operatingHours: '07:00 - 21:00 WIB',
        description: 'Error 500',
      );
      expect(failedServerUpdate, isFalse);
      expect(storeCtrl.store.name, equals('TOMUGO (Toko Muttoyah Go)'));

      // Kasir terblokir UI ke Settings & Report
      await auth.signInWithGoogle(emailOrToken: 'google-kasir-v100');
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
        'DEF-RC1-04 [Resolved]: PaymentController.checkStatus queries merchantOrderId (not reference)',
        () async {
      final paymentCtrl = PaymentController(
        repository: PaymentRepositoryImpl(apiClient: apiClient),
      );
      paymentCtrl.reset();
      final inv = await paymentCtrl.generateQris(
        orderId: 'ORD-V100-FINAL-77',
        amount: 25000,
        customerName: 'Rina',
        email: 'pembeli@tomugo.com',
        productDetails: 'Order Final',
        token: 'jwt-pembeli-v100', // gitleaks:allow
      );
      expect(inv?.reference, equals('DUITKU-REF-XYZ'));

      final paid = await paymentCtrl.checkStatus(
        token: 'jwt-pembeli-v100', // gitleaks:allow
      );
      expect(paid, isTrue);
      expect(
        calls.any((c) =>
            c.method == 'GET' &&
            c.path == '/api/v1/payments/duitku/status/ORD-V100-FINAL-77'),
        isTrue,
      );
      expect(
        calls.any((c) => c.path.contains('DUITKU-REF-XYZ')),
        isFalse,
      );
    });

    test(
        'DEF-RC1-05 [Resolved]: ApiConstants.me, AppConfig.apiBaseUrl & refreshSession fail-closed',
        () async {
      expect(ApiConstants.me, equals('/api/v1/users/me'));
      expect(ApiConstants.baseUrl, equals(AppConfig.apiBaseUrl));

      final authRepo = AuthRepositoryImpl(apiClient: apiClient);
      authRepo.restoreSession(
        const AuthUser(
          id: 'u1',
          email: 'pembeli@tomugo.com',
          name: 'User pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-pembeli-v100', // gitleaks:allow
        ),
        refreshToken: 'ref-valid',
      );
      final auth = AuthController(repository: authRepo);
      await auth.restoreSession();
      auth.setCurrentUser(
        const AuthUser(
          id: 'u1',
          email: 'pembeli@tomugo.com',
          name: 'User pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'jwt-pembeli-v100', // gitleaks:allow
        ),
      );

      final rotated = await auth.refreshSession();
      expect(rotated.status, equals(AuthStatus.authenticated));
      expect(auth.accessToken, equals('jwt-rotated-v100'));

      // Jika refresh token dicabut/ditolak server (401/403), sesi wajib dibersihkan
      authRepo.restoreSession(
        auth.currentUser!,
        refreshToken: 'ref-disabled',
      );
      final revoked = await auth.refreshSession();
      expect(revoked.status, equals(AuthStatus.sessionExpired));
      expect(auth.isGuest, isTrue);
    });

    test(
        'DEF-RC1-06 [Backend Open Parity Check]: Public catalog omits buy_price (costPrice == 0)',
        () async {
      final productRepo = ProductRepositoryImpl(apiClient: apiClient);
      final publicItems = await productRepo.getCatalogProducts();
      expect(publicItems, isNotEmpty);
      for (final item in publicItems) {
        expect(item.costPrice, equals(0));
      }
    });
  });
}
