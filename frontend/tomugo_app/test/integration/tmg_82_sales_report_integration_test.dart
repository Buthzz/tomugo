import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/router/app_router.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/sales_report_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/home/buyer_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';

void main() {
  late AuthController authController;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
  });

  tearDown(() async {
    await authController.logout();
  });

  group('TMG-82 Tahap 5 — Mocked Staging API Parity & Cross-Role RBAC', () {
    testWidgets(
      '1. Angka UI (Pendapatan, HPP, Laba, Margin & Grafik) konsisten 100% dengan payload API staging Go DTO',
      (WidgetTester tester) async {
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-owner-int',
            email: 'owner@tomugo.com',
            name: 'Ibu Muttayah',
            role: UserRole.owner,
            isProfileComplete: true,
            token: 'owner-staging-jwt',
          ),
        );

        final capturedAuthHeaders = <String>[];
        final requestedPaths = <String>[];

        // Fixture skema JSON aktual Go backend (`TransactionHandler`, `OrderHandler`, `ProductHandler`):
        // - PRD-007: sell_price 3100, buy_price 2600 (sama seperti payload API live)
        // - PRD-006: sell_price 3200, buy_price 2700
        //
        // Penjualan SAH pada periode 2026-11-26 (Preset "Hari ini"):
        // - POS-STG-1 (completed): 10x PRD-007 -> rev = 31.000, cost = 26.000
        // - POS-STG-CANCEL (cancelled): 5x PRD-006 -> DIABAIKAN
        // - ORD-STG-1 (delivered, subtotal 32.000, shipping 10.000 -> total 42.000):
        //   10x PRD-006 -> rev = 32.000, cost = 27.000
        // - ORD-STG-CANCEL (cancelled): 3x PRD-007 -> DIABAIKAN
        //
        // Expected independen:
        // - Total Revenue = 31.000 + 32.000 = Rp63.000
        // - Total Cost/HPP = 26.000 + 27.000 = Rp53.000
        // - Gross Profit   = 63.000 - 53.000 = Rp10.000
        // - Margin         = 10.000 / 63.000 * 100 = 15.9%
        // - Transaksi      = 2 transaksi selesai (1 POS · 1 online)
        final mockHttp = MockClient((http.Request req) async {
          requestedPaths.add('${req.url.path}?${req.url.query}');
          if (req.headers['Authorization'] != null) {
            capturedAuthHeaders.add(req.headers['Authorization']!);
          }

          if (req.url.path == ApiConstants.transactions) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'tx-stg-1',
                      'code': 'TRX-20261126-001',
                      'total_amount': 31000,
                      'paid_amount': 50000,
                      'change_amount': 19000,
                      'status': 'completed',
                      'created_at': '2026-11-26T09:15:00',
                      'items': [
                        {
                          'product_id': '00000000-0000-0000-0000-000000000007',
                          'product_name': 'Indomie Ayam Bawang',
                          'product_unit': '69 gram',
                          'quantity': 10,
                          'unit_price': 3100,
                          'subtotal': 31000,
                        }
                      ],
                    },
                    {
                      'id': 'tx-stg-cancel',
                      'code': 'TRX-20261126-CAN',
                      'total_amount': 16000,
                      'paid_amount': 16000,
                      'change_amount': 0,
                      'status': 'cancelled',
                      'created_at': '2026-11-26T09:30:00',
                      'items': [
                        {
                          'product_id': '00000000-0000-0000-0000-000000000006',
                          'product_name': 'Indomie Mi Goreng Original',
                          'quantity': 5,
                          'unit_price': 3200,
                          'subtotal': 16000,
                        }
                      ],
                    },
                  ],
                  'total': 2,
                  'page': 1,
                  'limit': 100,
                },
              }),
              200,
            );
          }

          if (req.url.path == ApiConstants.storeOrders) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'ord-stg-1',
                      'order_number': 'ORD-20261126-001',
                      'buyer_id': 'b-1',
                      'buyer_name': 'Budi',
                      'delivery_type': 'courier',
                      'status': 'delivered',
                      'total_amount': 42000,
                      'total_items': 10,
                      'created_at': '2026-11-26T11:00:00',
                    },
                    {
                      'id': 'ord-stg-cancel',
                      'order_number': 'ORD-20261126-002',
                      'buyer_id': 'b-2',
                      'buyer_name': 'Siti',
                      'delivery_type': 'pickup',
                      'status': 'cancelled',
                      'total_amount': 9300,
                      'total_items': 3,
                      'created_at': '2026-11-26T12:00:00',
                    },
                  ],
                  'pagination': {
                    'page': 1,
                    'limit': 100,
                    'total_items': 2,
                    'total_pages': 1,
                  },
                },
              }),
              200,
            );
          }

          if (req.url.path == ApiConstants.orderDetail('ord-stg-1')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'ord-stg-1',
                  'order_number': 'ORD-20261126-001',
                  'buyer_id': 'b-1',
                  'buyer_name': 'Budi',
                  'delivery_type': 'courier',
                  'status': 'delivered',
                  'subtotal': 32000,
                  'shipping_cost': 10000,
                  'total_amount': 42000,
                  'created_at': '2026-11-26T11:00:00',
                  'items': [
                    {
                      'product_id': '00000000-0000-0000-0000-000000000006',
                      'product_name': 'Indomie Mi Goreng Original',
                      'product_unit': '85 gram',
                      'quantity': 10,
                      'unit_price': 3200,
                      'subtotal': 32000,
                    }
                  ],
                },
              }),
              200,
            );
          }

          if (req.url.path == ApiConstants.products) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': '00000000-0000-0000-0000-000000000007',
                      'name': 'Indomie Ayam Bawang',
                      'sell_price': 3100,
                      'buy_price': 2600,
                      'stock': 18,
                      'unit': '69 gram',
                    },
                    {
                      'id': '00000000-0000-0000-0000-000000000006',
                      'name': 'Indomie Mi Goreng Original',
                      'sell_price': 3200,
                      'buy_price': 2700,
                      'stock': 16,
                      'unit': '85 gram',
                    },
                  ],
                  'pagination': {
                    'page': 1,
                    'limit': 100,
                    'total_items': 2,
                    'total_pages': 1,
                  },
                },
              }),
              200,
            );
          }

          return http.Response('{}', 404);
        });

        final controller = SalesReportController(
          repository: SalesReportRepositoryImpl(
            apiClient: HttpApiClient(client: mockHttp),
          ),
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OwnerReportPage(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(capturedAuthHeaders, isNotEmpty);
        expect(
          capturedAuthHeaders.every((h) => h == 'Bearer owner-staging-jwt'),
          isTrue,
        );
        expect(requestedPaths.any((p) => p.contains('/transactions')), isTrue);
        expect(requestedPaths.any((p) => p.contains('/orders/store')), isTrue);
        expect(
          requestedPaths.any((p) => p.contains('/orders/ord-stg-1')),
          isTrue,
        );
        expect(requestedPaths.any((p) => p.contains('/products')), isTrue);

        // Cocokkan angka UI dengan hitungan independen
        expect(find.text('Rp63.000'), findsWidgets);
        expect(find.text('Rp53.000'), findsOneWidget);
        expect(find.text('Rp10.000'), findsOneWidget);
        expect(find.text('Margin 15.9%'), findsOneWidget);
        expect(find.textContaining('2 transaksi selesai (1 POS · 1 online)'),
            findsOneWidget);
        expect(find.byKey(const ValueKey('report_truncation_warning')),
            findsNothing);

        final lineChart = tester.widget<LineChart>(find.byType(LineChart));
        final lastDayRevenue = lineChart.data.lineBarsData.first.spots.last.y;
        expect(lastDayRevenue.toInt(), equals(63000));
      },
    );

    testWidgets(
      '2. RBAC Fail-Closed: Guest, Pembeli & Kasir ditolak mengakses laporan & HPP via Rute, UI & Controller tanpa panggilan API',
      (WidgetTester tester) async {
        int networkCallCount = 0;
        final spyHttp = MockClient((req) async {
          networkCallCount++;
          return http.Response('{}', 500);
        });
        final repo = SalesReportRepositoryImpl(
          apiClient: HttpApiClient(client: spyHttp),
        );

        // 2a. Guest: Router ke /owner/report memblokir (LoginPage), Controller memblokir, BuyerMainScreen tanpa tab Laporan
        authController.reset();
        expect(RouteGuard.canViewFinancialReports(authController.userRole),
            isFalse);
        final guestCtrl = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await guestCtrl.loadReport();
        expect(guestCtrl.isAccessDenied, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OwnerReportPage(controller: guestCtrl),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            onGenerateRoute: AppRouter.generateRoute,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRouter.ownerReport),
                  child: const Text('Buka Laporan'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka Laporan'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(OwnerReportPage), findsNothing);

        // 2b. Pembeli: Router & OwnerReportPage -> AccessDeniedPage, BuyerMainScreen tanpa tab Laporan
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-buyer-rbac',
            email: 'buyer@tomugo.com',
            name: 'Pembeli',
            role: UserRole.buyer,
            isProfileComplete: true,
            token: 'buyer-jwt',
          ),
        );
        expect(
            RouteGuard.hasPermission(UserRole.buyer, '/owner/report'), isFalse);
        final buyerCtrl = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await buyerCtrl.loadReport();
        expect(buyerCtrl.isAccessDenied, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: OwnerReportPage(controller: buyerCtrl),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const BuyerMainScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Laporan'), findsNothing);

        // 2c. Kasir: OwnerMainScreen hanya 3 tab (tanpa Laporan & Ringkasan), OwnerReportPage & Router -> AccessDeniedPage
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-cashier-rbac',
            email: 'kasir@tomugo.com',
            name: 'Kasir',
            role: UserRole.cashier,
            isProfileComplete: true,
            token: 'cashier-jwt',
          ),
        );
        expect(RouteGuard.hasPermission(UserRole.cashier, '/owner/report'),
            isFalse);
        expect(RouteGuard.canViewFinancialReports(UserRole.cashier), isFalse);
        expect(RouteGuard.canViewBuyPrice(UserRole.cashier), isFalse);

        final cashierCtrl = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await cashierCtrl.loadReport();
        expect(cashierCtrl.isAccessDenied, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const OwnerMainScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Laporan'), findsNothing);
        expect(find.text('Ringkasan'), findsNothing);
        expect(find.text('Kasir (POS)'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: OwnerReportPage(controller: cashierCtrl),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);
        expect(find.text('Modal barang terjual'), findsNothing);
        expect(find.text('Laba kotor'), findsNothing);
        expect(networkCallCount, equals(0));
      },
    );
  });
}
