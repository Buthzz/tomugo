import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/sales_report_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/domain/repositories/sales_report_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/sales_report_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_report_page.dart';

class _ControllableSalesReportRepository implements SalesReportRepository {
  Completer<SalesReportSummary>? pendingCompleter;
  SalesReportSummary? summaryToReturn;
  Exception? errorToThrow;
  int fetchCount = 0;

  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    fetchCount++;
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return summaryToReturn ??
        SalesReportSummary(
          startDate: startDate,
          endDate: endDate,
          totalRevenue: 0,
          totalCost: 0,
          totalTransactions: 0,
          posTransactionCount: 0,
          onlineOrderCount: 0,
          dailyPoints: [
            DailySalesPoint(
              date: startDate,
              revenue: 0,
              transactionCount: 0,
              costOfGoods: 0,
            ),
          ],
          topProducts: const [],
        );
  }
}

void main() {
  late AuthController authController;
  late _ControllableSalesReportRepository fakeRepo;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    fakeRepo = _ControllableSalesReportRepository();
  });

  tearDown(() async {
    await authController.logout();
  });

  void setOwnerSession() {
    authController.setCurrentUser(
      const AuthUser(
        id: 'usr-owner-001',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
        token: 'owner-live-jwt',
      ),
    );
  }

  Widget buildApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('Owner Sales Analytics Charts & States', () {
    testWidgets(
      '1. Menampilkan loading state, lalu success state dengan 3 grafik, angka konsisten, tanpa data dummy, dan tanpa overflow di layar 360x640',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        setOwnerSession();
        final completer = Completer<SalesReportSummary>();
        fakeRepo.pendingCompleter = completer;

        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: controller)),
        );
        await tester.pump();

        // Loading state tampil saat menunggu respon API
        expect(
          find.byKey(const ValueKey('report_loading_state')),
          findsOneWidget,
        );

        // Selesaikan respon dengan data nyata konsisten
        completer.complete(
          SalesReportSummary(
            startDate: DateTime(2026, 11, 24),
            endDate: DateTime(2026, 11, 26),
            totalRevenue: 415000,
            totalCost: 327000,
            totalTransactions: 9,
            posTransactionCount: 6,
            onlineOrderCount: 3,
            dailyPoints: [
              DailySalesPoint(
                date: DateTime(2026, 11, 24),
                revenue: 90000,
                transactionCount: 2,
                costOfGoods: 72000,
              ),
              DailySalesPoint(
                date: DateTime(2026, 11, 25),
                revenue: 140000,
                transactionCount: 3,
                costOfGoods: 110000,
              ),
              DailySalesPoint(
                date: DateTime(2026, 11, 26),
                revenue: 185000,
                transactionCount: 4,
                costOfGoods: 145000,
              ),
            ],
            topProducts: const [
              TopSellingProduct(
                productId: 'PRD-001',
                productName: 'Minyak Goreng',
                unit: '1 liter',
                quantitySold: 8,
                revenue: 144000,
              ),
              TopSellingProduct(
                productId: 'PRD-003',
                productName: 'Beras Pulen',
                unit: '5 kg',
                quantitySold: 3,
                revenue: 216000,
              ),
            ],
          ),
        );
        fakeRepo.pendingCompleter = null;
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('report_success_state')),
          findsOneWidget,
        );

        // Nilai KPI konsisten dengan penjumlahan dailyPoints (415.000, 327.000, 88.000, 9 transaksi)
        expect(find.text('Rp415.000'), findsWidgets);
        expect(find.text('Rp327.000'), findsOneWidget);
        expect(find.text('Rp88.000'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('kpi_total_revenue')),
            matching: find.textContaining('9 transaksi selesai'),
          ),
          findsOneWidget,
        );

        // Pastikan seluruh teks dummy lama benar-benar sudah dihapus
        expect(find.text('Rp530.000'), findsNothing);
        expect(
          find.textContaining('Semua angka adalah data contoh'),
          findsNothing,
        );
        expect(find.textContaining('1 Juni 2026'), findsNothing);

        // Pastikan ketiga grafik tampil dengan key yang benar
        expect(
          find.byKey(const ValueKey('chart_revenue_trend')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('chart_top_products')),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const ValueKey('chart_transaction_count')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('chart_top_products')),
          findsOneWidget,
        );
        expect(find.text('Minyak Goreng (1 liter)'), findsOneWidget);
        expect(find.text('8 terjual'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. Menampilkan empty state saat tidak ada transaksi dan tidak menampilkan grafik/angka palsu',
      (WidgetTester tester) async {
        setOwnerSession();
        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('report_empty_state')),
          findsOneWidget,
        );
        expect(
          find.text('Belum ada transaksi pada periode ini'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('chart_revenue_trend')), findsNothing);
        expect(find.text('Rp530.000'), findsNothing);
      },
    );

    testWidgets(
      '3. Menampilkan error state saat API gagal dan mendukung tombol Coba lagi serta filter periode',
      (WidgetTester tester) async {
        setOwnerSession();
        fakeRepo.errorToThrow =
            const NetworkException(message: 'Jaringan internet sedang offline');

        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('report_error_state')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Jaringan internet sedang offline'),
          findsOneWidget,
        );

        // Pulihkan server lalu tekan Coba lagi
        fakeRepo.errorToThrow = null;
        fakeRepo.summaryToReturn = SalesReportSummary(
          startDate: DateTime(2026, 11, 26),
          endDate: DateTime(2026, 11, 26),
          totalRevenue: 55000,
          totalCost: 45000,
          totalTransactions: 1,
          posTransactionCount: 1,
          onlineOrderCount: 0,
          dailyPoints: [
            DailySalesPoint(
              date: DateTime(2026, 11, 26),
              revenue: 55000,
              transactionCount: 1,
              costOfGoods: 45000,
            ),
          ],
          topProducts: const [],
        );

        await tester.tap(find.byKey(const ValueKey('btn_retry_sales_report')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('report_success_state')),
          findsOneWidget,
        );
        expect(find.text('Rp55.000'), findsWidgets);

        // Uji filter preset chip "Hari ini" memicu muat ulang
        final countBefore = fakeRepo.fetchCount;
        await tester.tap(find.byKey(const ValueKey('chip_period_today')));
        await tester.pumpAndSettle();
        expect(fakeRepo.fetchCount, greaterThan(countBefore));
      },
    );

    testWidgets(
      '4. Proteksi RBAC: Kasir dan Pembeli tidak pernah dapat melihat harga beli, modal, atau grafik laporan Owner',
      (WidgetTester tester) async {
        for (final restrictedRole in [UserRole.cashier, UserRole.buyer]) {
          authController.setCurrentUser(
            AuthUser(
              id: 'usr-${restrictedRole.name}-001',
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

          await tester.pumpWidget(
            buildApp(OwnerReportPage(controller: controller)),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AccessDeniedPage), findsOneWidget);
          expect(find.text('Modal barang terjual'), findsNothing);
          expect(find.text('Laba kotor'), findsNothing);
          expect(fakeRepo.fetchCount, equals(0));
        }
      },
    );

    testWidgets(
      '5. Menampilkan banner peringatan data parsial saat isTruncated == true agar batas paginasi klien transparan ke Owner',
      (WidgetTester tester) async {
        setOwnerSession();
        fakeRepo.summaryToReturn = SalesReportSummary(
          startDate: DateTime(2026, 11, 26),
          endDate: DateTime(2026, 11, 26),
          totalRevenue: 120000,
          totalCost: 90000,
          totalTransactions: 500,
          posTransactionCount: 500,
          onlineOrderCount: 0,
          isTruncated: true,
          truncationReasons: const [
            'Transaksi POS mencapai batas 5 halaman (500 item)',
          ],
          dailyPoints: [
            DailySalesPoint(
              date: DateTime(2026, 11, 26),
              revenue: 120000,
              transactionCount: 500,
              costOfGoods: 90000,
            ),
          ],
          topProducts: const [],
        );

        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('report_truncation_warning')),
          findsOneWidget,
        );
        expect(find.textContaining('Data parsial'), findsOneWidget);
        expect(
            find.textContaining('persempit rentang tanggal'), findsOneWidget);
      },
    );

    testWidgets(
      '6. Rentang 30 hari tidak menampilkan label sumbu-X bertabrakan tepat sebelum hari terakhir',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        setOwnerSession();
        final start = DateTime(2026, 11, 2);
        final points = List<DailySalesPoint>.generate(30, (index) {
          final date = start.add(Duration(days: index));
          return DailySalesPoint(
            date: date,
            revenue: index == 29 ? 10500 : 0,
            transactionCount: index == 29 ? 1 : 0,
            costOfGoods: index == 29 ? 8600 : 0,
          );
        });

        fakeRepo.summaryToReturn = SalesReportSummary(
          startDate: start,
          endDate: DateTime(2026, 12, 1),
          totalRevenue: 10500,
          totalCost: 8600,
          totalTransactions: 1,
          posTransactionCount: 1,
          onlineOrderCount: 0,
          dailyPoints: points,
          topProducts: const [],
        );

        final controller = SalesReportController(
          repository: fakeRepo,
          authController: authController,
          nowProvider: () => DateTime(2026, 12, 1),
        );

        await tester.pumpWidget(
          buildApp(OwnerReportPage(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 Nov'), findsNWidgets(2));
        expect(find.text('1 Des'), findsNWidgets(2));
        expect(find.text('30 Nov'), findsNothing);
      },
    );
  });
}
