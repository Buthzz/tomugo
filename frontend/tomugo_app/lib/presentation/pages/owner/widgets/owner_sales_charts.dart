import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/sales_report_model.dart';

/// Kartu grafik tren pendapatan penjualan per tanggal (LineChart TOMUGO #019FDE).
class RevenueTrendLineChartCard extends StatelessWidget {
  final SalesReportSummary summary;

  const RevenueTrendLineChartCard({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final points = summary.dailyPoints;
    final maxRevenue = points.fold<int>(
      0,
      (prev, item) => math.max(prev, item.revenue),
    );
    final double chartMaxY = _computeNiceMaxY(maxRevenue.toDouble(), 50000);
    final double yInterval = chartMaxY / 4;
    final int xLabelStep = _computeLabelStep(points.length);

    final spots = List<FlSpot>.generate(
      points.length,
      (index) => FlSpot(index.toDouble(), points[index].revenue.toDouble()),
      growable: false,
    );

    final bool isSinglePoint = points.length == 1;
    final double minX = isSinglePoint ? -0.5 : 0;
    final double maxX =
        isSinglePoint ? 0.5 : math.max(0, points.length - 1).toDouble();

    return _AnalyticsChartContainer(
      cardKey: const ValueKey('chart_revenue_trend'),
      title: 'Tren pendapatan penjualan',
      periodLabel: summary.periodLabel,
      unitLabel: 'Satuan: Rupiah (Rp)',
      summaryBadge: summary.formattedTotalRevenue,
      child: SizedBox(
        height: 210,
        child: LineChart(
          LineChartData(
            minX: minX,
            maxX: maxX,
            minY: 0,
            maxY: chartMaxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yInterval,
              getDrawingHorizontalLine: (_) => const FlLine(
                color: AppColors.border,
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            borderData: FlBorderData(
              show: true,
              border: const Border(
                left: BorderSide(color: AppColors.border),
                bottom: BorderSide(color: AppColors.border),
                top: BorderSide.none,
                right: BorderSide.none,
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 58,
                  interval: yInterval,
                  getTitlesWidget: (value, meta) {
                    if (value < 0 || value > chartMaxY + 0.01) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      child: Text(
                        SalesReportSummary.formatCompactRupiah(value),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    if ((value - value.roundToDouble()).abs() > 0.001) {
                      return const SizedBox.shrink();
                    }
                    final idx = value.round();
                    if (!_shouldRenderDateTick(
                        idx, points.length, xLabelStep)) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      child: Text(
                        SalesReportSummary.formatDateShort(points[idx].date),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => const Color(0xFF0F172A),
                tooltipBorderRadius: BorderRadius.circular(10),
                tooltipPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    final idx = spot.x.round().clamp(0, points.length - 1);
                    final pt = points[idx];
                    return LineTooltipItem(
                      '${SalesReportSummary.formatDateFull(pt.date)}\n',
                      const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      children: [
                        TextSpan(
                          text: SalesReportSummary.formatRupiah(pt.revenue),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    );
                  }).toList();
                },
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: points.length > 2,
                preventCurveOverShooting: true,
                color: AppColors.primary,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: points.length <= 15,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                    radius: isSinglePoint ? 4.5 : 3.5,
                    color: Colors.white,
                    strokeWidth: 2.2,
                    strokeColor: AppColors.primary,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.20),
                      AppColors.primary.withValues(alpha: 0.01),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu grafik jumlah transaksi harian sesuai periode laporan (BarChart TOMUGO #019FDE).
class TransactionCountBarChartCard extends StatelessWidget {
  final SalesReportSummary summary;

  const TransactionCountBarChartCard({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final points = summary.dailyPoints;
    final maxCount = points.fold<int>(
      0,
      (prev, item) => math.max(prev, item.transactionCount),
    );
    final double chartMaxY = _computeNiceMaxY(maxCount.toDouble(), 4);
    final double yInterval = math.max(1, (chartMaxY / 4).ceilToDouble());
    final int xLabelStep = _computeLabelStep(points.length);
    final double rodWidth =
        points.length <= 7 ? 18 : (points.length <= 15 ? 11 : 6);

    final groups = List<BarChartGroupData>.generate(
      points.length,
      (index) => BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: points[index].transactionCount.toDouble(),
            width: rodWidth,
            color: AppColors.primary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: chartMaxY,
              color: AppColors.primary.withValues(alpha: 0.06),
            ),
          ),
        ],
      ),
      growable: false,
    );

    return _AnalyticsChartContainer(
      cardKey: const ValueKey('chart_transaction_count'),
      title: 'Jumlah transaksi per tanggal',
      periodLabel: summary.periodLabel,
      unitLabel: 'Satuan: Transaksi selesai',
      summaryBadge: '${summary.totalTransactions} transaksi',
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: chartMaxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yInterval,
              getDrawingHorizontalLine: (_) => const FlLine(
                color: AppColors.border,
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            borderData: FlBorderData(
              show: true,
              border: const Border(
                left: BorderSide(color: AppColors.border),
                bottom: BorderSide(color: AppColors.border),
                top: BorderSide.none,
                right: BorderSide.none,
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  interval: yInterval,
                  getTitlesWidget: (value, meta) {
                    if (value < 0 || value > chartMaxY + 0.01) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      child: Text(
                        value.round().toString(),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    final idx = value.round();
                    if (!_shouldRenderDateTick(
                        idx, points.length, xLabelStep)) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      child: Text(
                        SalesReportSummary.formatDateShort(points[idx].date),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => const Color(0xFF0F172A),
                tooltipBorderRadius: BorderRadius.circular(10),
                tooltipPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final idx = group.x.clamp(0, points.length - 1);
                  final pt = points[idx];
                  return BarTooltipItem(
                    '${SalesReportSummary.formatDateFull(pt.date)}\n',
                    const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    children: [
                      TextSpan(
                        text: '${pt.transactionCount} transaksi',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            barGroups: groups,
          ),
        ),
      ),
    );
  }
}

/// Kartu grafik produk terlaris (horizontal bar chart proporsional berbasis data item nyata).
class TopProductsBarChartCard extends StatelessWidget {
  final SalesReportSummary summary;

  const TopProductsBarChartCard({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final topProducts = summary.topProducts;
    final maxQty = topProducts.fold<int>(
      0,
      (prev, item) => math.max(prev, item.quantitySold),
    );

    return _AnalyticsChartContainer(
      cardKey: const ValueKey('chart_top_products'),
      title: 'Produk terlaris',
      periodLabel: summary.periodLabel,
      unitLabel: 'Urutan berdasarkan jumlah unit terjual',
      summaryBadge:
          topProducts.isEmpty ? null : 'Top ${topProducts.length} produk',
      child: topProducts.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Rincian item produk terjual tidak tersedia untuk periode ini.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          : Column(
              children: List.generate(topProducts.length, (index) {
                final item = topProducts[index];
                final double ratio = maxQty > 0
                    ? (item.quantitySold / maxQty).clamp(0.08, 1.0)
                    : 0.0;
                final barColor = index == 0
                    ? AppColors.primary
                    : AppColors.primary.withValues(
                        alpha: math.max(0.45, 0.85 - (index * 0.10)),
                      );

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == topProducts.length - 1 ? 0 : 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: index == 0
                                  ? AppColors.primary
                                  : AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: index == 0
                                    ? Colors.white
                                    : AppColors.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${item.quantitySold} terjual',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.10),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(barColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            item.formattedRevenue,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
    );
  }
}

class _AnalyticsChartContainer extends StatelessWidget {
  final Key cardKey;
  final String title;
  final String periodLabel;
  final String unitLabel;
  final String? summaryBadge;
  final Widget child;

  const _AnalyticsChartContainer({
    required this.cardKey,
    required this.title,
    required this.periodLabel,
    required this.unitLabel,
    this.summaryBadge,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: cardKey,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Periode: $periodLabel',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (summaryBadge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    summaryBadge!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            unitLabel,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

double _computeNiceMaxY(double rawMax, double minFloor) {
  if (rawMax <= 0) return minFloor;
  final padded = rawMax * 1.2;
  final magnitude = math.pow(10, (math.log(padded) / math.ln10).floor());
  final normalized = padded / magnitude;
  double nice;
  if (normalized <= 1.2) {
    nice = 1.2;
  } else if (normalized <= 2.0) {
    nice = 2.0;
  } else if (normalized <= 4.0) {
    nice = 4.0;
  } else if (normalized <= 6.0) {
    nice = 6.0;
  } else if (normalized <= 8.0) {
    nice = 8.0;
  } else {
    nice = 10.0;
  }
  return math.max(minFloor, nice * magnitude);
}

int _computeLabelStep(int totalDays) {
  if (totalDays <= 5) return 1;
  if (totalDays <= 10) return 2;
  if (totalDays <= 21) return 4;
  return 7;
}

/// Menghindari label tanggal terakhir bertumpukan dengan tick interval di dekat tepi kanan.
bool _shouldRenderDateTick(int idx, int totalDays, int step) {
  if (idx < 0 || idx >= totalDays) return false;
  if (totalDays <= 1) return idx == 0;
  final last = totalDays - 1;
  if (idx == 0 || idx == last) return true;
  if (idx % step != 0) return false;
  final minEdgeGap = math.max(2, (step / 2).ceil());
  return (last - idx) >= minEdgeGap;
}
