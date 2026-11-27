import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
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

class _WidgetStubSalesReportRepository implements SalesReportRepository {
  Completer<SalesReportSummary>? pendingCompleter;
  SalesReportSummary? Function(DateTime start, DateTime end)? builder;
  Exception? errorToThrow;
  int callCount = 0;

  @override
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  }) async {
    callCount++;
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    if (builder != null) {
      final res = builder!(startDate, endDate);
      if (res != null) return res;
    }
    return SalesReportSummary.aggregate(
      startDate: startDate,
      endDate: endDate,
      transactions: const [],
      orders: const [],
    );
  }
}

void main() {
  late AuthController authController;
  late _WidgetStubSalesReportRepository repo;

  setUp(() {
    authController = AuthController(repository: MockAuthRepository());
    authController.setCurrentUser(
      const AuthUser(
        id: 'usr-owner-w82',
        email: 'owner@tomugo.com',
        name: 'Ibu Muttayah',
        role: UserRole.owner,
        isProfileComplete: true,
        token: 'owner-widget-jwt',
      ),
    );
    repo = _WidgetStubSalesReportRepository();
  });

  tearDown(() async {
    await authController.logout();
  });

  SalesReportSummary buildFixtureSummary({bool isTruncated = false}) {
    return SalesReportSummary(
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
          productName: 'Minyak Goreng Sania',
          unit: '2 liter',
          quantitySold: 8,
          revenue: 292000,
        ),
        TopSellingProduct(
          productId: 'PRD-003',
          productName: 'Beras Pulen',
          unit: '5 kg',
          quantitySold: 2,
          revenue: 123000,
        ),
      ],
      isTruncated: isTruncated,
      truncationReasons: isTruncated
          ? const ['Transaksi POS mencapai batas 5 halaman (500 item)']
          : const [],
    );
  }

  Widget wrapPage(Widget child, {double textScale = 1.0}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (ctx, c) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: c ?? const SizedBox.shrink(),
      ),
      home: child,
    );
  }

  group('TMG-82 Tahap 4 — Verifikasi Grafik, Tooltip, States & Responsiveness',
      () {
    testWidgets(
      '1. Konsistensi penuh titik LineChart, batang BarChart & TopProductsBarChartCard dengan kartu KPI tanpa angka dummy',
      (WidgetTester tester) async {
        final summary = buildFixtureSummary();
        repo.builder = (_, __) => summary;

        final controller = SalesReportController(
          repository: repo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester
            .pumpWidget(wrapPage(OwnerReportPage(controller: controller)));
        await tester.pumpAndSettle();

        // Kartu KPI + Margin (88.000 / 415.000 * 100 = 21.2%)
        expect(find.text('Rp415.000'), findsWidgets);
        expect(find.text('Rp327.000'), findsOneWidget);
        expect(find.text('Rp88.000'), findsOneWidget);
        expect(find.text('Margin 21.2%'), findsOneWidget);

        // Tidak ada dataset dummy pada jalur produksi
        expect(find.text('Rp530.000'), findsNothing);
        expect(find.text('Rp440.000'), findsNothing);
        expect(find.text('Rp90.000'), findsNothing);
        expect(find.text('10 transaksi selesai'), findsNothing);
        expect(find.textContaining('Semua angka adalah data contoh'),
            findsNothing);

        // Verifikasi LineChart spots == dailyPoints revenue
        final lineChart = tester.widget<LineChart>(find.byType(LineChart));
        final spots = lineChart.data.lineBarsData.first.spots;
        expect(spots.length, equals(3));
        expect(spots.map((s) => s.y.toInt()).toList(),
            equals([90000, 140000, 185000]));

        // Verifikasi BarChart rods == dailyPoints transactionCount
        await tester.scrollUntilVisible(
          find.byType(BarChart),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final barChart = tester.widget<BarChart>(find.byType(BarChart));
        expect(
          barChart.data.barGroups.map((g) => g.barRods.first.toY.toInt()),
          equals([2, 3, 4]),
        );

        // Verifikasi Produk Terlaris & progres proporsional (8/8 = 1.0, 2/8 = 0.25)
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('chart_top_products')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final topCard = find.byKey(const ValueKey('chart_top_products'));
        expect(topCard, findsOneWidget);
        expect(
          find.descendant(
            of: topCard,
            matching: find.text('Minyak Goreng Sania (2 liter)'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topCard, matching: find.text('Rp292.000')),
          findsOneWidget,
        );
        final progressBars = tester
            .widgetList<LinearProgressIndicator>(
              find.descendant(
                of: topCard,
                matching: find.byType(LinearProgressIndicator),
              ),
            )
            .toList();
        expect(progressBars.length, equals(2));
        expect(progressBars[0].value, closeTo(1.0, 0.001));
        expect(progressBars[1].value, closeTo(0.25, 0.001));
      },
    );

    testWidgets(
      '2. Tooltip LineChart & BarChart menampilkan tanggal & nilai akurat serta mendukung interaksi sentuh tanpa error',
      (WidgetTester tester) async {
        final summary = buildFixtureSummary();
        repo.builder = (_, __) => summary;

        final controller = SalesReportController(
          repository: repo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester
            .pumpWidget(wrapPage(OwnerReportPage(controller: controller)));
        await tester.pumpAndSettle();

        final lineChart = tester.widget<LineChart>(find.byType(LineChart));
        final lineBar = lineChart.data.lineBarsData.first;
        final tooltipItems =
            lineChart.data.lineTouchData.touchTooltipData.getTooltipItems([
          LineBarSpot(lineBar, 0, lineBar.spots[1]),
        ]);
        expect(tooltipItems.single, isNotNull);
        expect(tooltipItems.single!.text, contains('25 Nov 2026'));
        expect(tooltipItems.single!.children?.first.text, equals('Rp140.000'));

        // Uji interaksi tap di area grafik LineChart
        await tester.ensureVisible(find.byType(LineChart));
        await tester.tap(find.byType(LineChart));
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byType(BarChart),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final barChart = tester.widget<BarChart>(find.byType(BarChart));
        final barTooltip =
            barChart.data.barTouchData.touchTooltipData.getTooltipItem(
          barChart.data.barGroups[2],
          2,
          barChart.data.barGroups[2].barRods.first,
          0,
        );
        expect(barTooltip, isNotNull);
        expect(barTooltip!.text, contains('26 Nov 2026'));
        expect(barTooltip.children?.first.text, equals('4 transaksi'));

        await tester.tap(find.byType(BarChart));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Perubahan periode preset (Hari ini, 7 Hari, 30 Hari), loading, empty, error+retry & banner parsial',
      (WidgetTester tester) async {
        final completer = Completer<SalesReportSummary>();
        repo.pendingCompleter = completer;

        final controller = SalesReportController(
          repository: repo,
          authController: authController,
          nowProvider: () => DateTime(2026, 11, 26),
        );

        await tester
            .pumpWidget(wrapPage(OwnerReportPage(controller: controller)));
        await tester.pump();

        // State Loading
        expect(
            find.byKey(const ValueKey('report_loading_state')), findsOneWidget);

        // Selesai sebagai Empty
        repo.pendingCompleter = null;
        completer.complete(
          SalesReportSummary.aggregate(
            startDate: DateTime(2026, 11, 20),
            endDate: DateTime(2026, 11, 26),
            transactions: const [],
            orders: const [],
          ),
        );
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('report_empty_state')), findsOneWidget);
        expect(find.byKey(const ValueKey('chart_revenue_trend')), findsNothing);

        // Ganti preset ke "Hari ini" -> Error API
        repo.errorToThrow =
            const NetworkException(message: 'Koneksi staging terputus');
        await tester.tap(find.byKey(const ValueKey('chip_period_today')));
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('report_error_state')), findsOneWidget);
        expect(find.textContaining('Koneksi staging terputus'), findsOneWidget);

        // Retry -> Sukses dengan banner parsial
        repo.errorToThrow = null;
        repo.builder = (start, end) => buildFixtureSummary(isTruncated: true);
        await tester.tap(find.byKey(const ValueKey('btn_retry_sales_report')));
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('report_success_state')), findsOneWidget);
        expect(find.byKey(const ValueKey('report_truncation_warning')),
            findsOneWidget);

        // Ganti preset ke "30 Hari"
        final callsBefore30 = repo.callCount;
        await tester.tap(find.byKey(const ValueKey('chip_period_30days')));
        await tester.pumpAndSettle();
        expect(repo.callCount, greaterThan(callsBefore30));
        expect(controller.activePreset, equals(SalesReportPreset.last30Days));
      },
    );

    testWidgets(
      '4. Responsiveness layar sempit (320x568, textScale 1.5) & standar (412x915) bebas RenderFlex overflow untuk Success, Grafik, Empty, Error & AccessDenied',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final size in [const Size(320, 568), const Size(412, 915)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          final textScale = size.width <= 320 ? 1.5 : 1.0;

          repo.builder = (_, __) => buildFixtureSummary(isTruncated: true);
          final controller = SalesReportController(
            repository: repo,
            authController: authController,
            nowProvider: () => DateTime(2026, 11, 26),
          );

          final recordedErrors = <FlutterErrorDetails>[];
          final previousOnError = FlutterError.onError;
          FlutterError.onError = (details) {
            recordedErrors.add(details);
            previousOnError?.call(details);
          };
          try {
            await tester.pumpWidget(
              wrapPage(
                OwnerReportPage(key: UniqueKey(), controller: controller),
                textScale: textScale,
              ),
            );
            await tester.pumpAndSettle();
          } finally {
            FlutterError.onError = previousOnError;
          }
          expect(
            recordedErrors.map((e) => e.toString()).join('\n---\n'),
            isEmpty,
          );
          expect(tester.takeException(), isNull);

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('chart_top_products')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(tester.takeException(), isNull);
        }

        // Empty & Error states di layar sempit (320x568, textScale 1.5)
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        repo.builder = (start, end) => SalesReportSummary.aggregate(
              startDate: start,
              endDate: end,
              transactions: const [],
              orders: const [],
            );
        final emptyCtrl = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await tester.pumpWidget(
          wrapPage(
            OwnerReportPage(key: UniqueKey(), controller: emptyCtrl),
            textScale: 1.5,
          ),
        );
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('report_empty_state')), findsOneWidget);
        expect(tester.takeException(), isNull);

        repo.errorToThrow = const NetworkException(message: 'Offline');
        final errCtrl = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await tester.pumpWidget(
          wrapPage(
            OwnerReportPage(key: UniqueKey(), controller: errCtrl),
            textScale: 1.5,
          ),
        );
        await tester.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('report_error_state')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Non-Owner langsung ditolak UI
        authController.setCurrentUser(
          const AuthUser(
            id: 'usr-cashier',
            email: 'kasir@tomugo.com',
            name: 'Kasir',
            role: UserRole.cashier,
            isProfileComplete: true,
            token: 'cashier-jwt',
          ),
        );
        final cashierController = SalesReportController(
          repository: repo,
          authController: authController,
        );
        await tester.pumpWidget(
          wrapPage(
            OwnerReportPage(key: UniqueKey(), controller: cashierController),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccessDeniedPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
