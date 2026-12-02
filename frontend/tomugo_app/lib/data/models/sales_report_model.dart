import 'order_model.dart';
import 'product_model.dart';
import 'transaction_model.dart';

/// Titik data penjualan harian untuk grafik tren pendapatan & jumlah transaksi Owner.
class DailySalesPoint {
  final DateTime date;
  final int revenue;
  final int transactionCount;
  final int costOfGoods;

  const DailySalesPoint({
    required this.date,
    required this.revenue,
    required this.transactionCount,
    required this.costOfGoods,
  });

  int get grossProfit => revenue - costOfGoods;
}

/// Agregasi produk terlaris berdasarkan data penjualan nyata dalam periode laporan.
class TopSellingProduct {
  final String productId;
  final String productName;
  final String unit;
  final int quantitySold;
  final int revenue;

  const TopSellingProduct({
    required this.productId,
    required this.productName,
    this.unit = '',
    required this.quantitySold,
    required this.revenue,
  });

  String get displayName =>
      unit.trim().isEmpty ? productName : '$productName ($unit)';

  String get formattedRevenue => SalesReportSummary.formatRupiah(revenue);
}

/// Produk terjual yang belum memiliki harga modal (HPP) valid pada periode laporan.
class MissingCostProduct {
  final String productId;
  final String productName;
  final int quantitySold;

  const MissingCostProduct({
    required this.productId,
    required this.productName,
    required this.quantitySold,
  });

  factory MissingCostProduct.fromJson(Map<String, dynamic> json) {
    return MissingCostProduct(
      productId: json['product_id']?.toString() ?? '',
      productName: json['name']?.toString() ?? 'Produk Toko',
      quantitySold: (json['qty_sold'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Ringkasan laporan penjualan Owner yang menjadi satu sumber kebenaran
/// bagi kartu metrik ringkasan dan seluruh grafik analitik.
class SalesReportSummary {
  final DateTime startDate;
  final DateTime endDate;
  final int totalRevenue;
  final int totalCost;
  final int totalTransactions;
  final int posTransactionCount;
  final int onlineOrderCount;
  final int posCashRevenue;
  final int posNonCashRevenue;
  final int onlineOrderRevenue;
  final List<DailySalesPoint> dailyPoints;
  final List<TopSellingProduct> topProducts;
  final List<MissingCostProduct> missingCostProducts;
  final bool isTruncated;
  final List<String> truncationReasons;

  const SalesReportSummary({
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalCost,
    required this.totalTransactions,
    required this.posTransactionCount,
    required this.onlineOrderCount,
    this.posCashRevenue = 0,
    this.posNonCashRevenue = 0,
    this.onlineOrderRevenue = 0,
    required this.dailyPoints,
    required this.topProducts,
    this.missingCostProducts = const [],
    this.isTruncated = false,
    this.truncationReasons = const [],
  });

  /// Parsing respons agregasi resmi backend `GET /api/v1/reports/sales` (TMG-80, TMG-81, TMG-84).
  factory SalesReportSummary.fromApiJson(
    Map<String, dynamic> json, {
    required DateTime fallbackStartDate,
    required DateTime fallbackEndDate,
  }) {
    DateTime parseDateOr(dynamic raw, DateTime fallback) {
      if (raw == null) return normalizeDate(fallback);
      final parsed = DateTime.tryParse(raw.toString());
      return parsed == null ? normalizeDate(fallback) : normalizeDate(parsed);
    }

    final parsedStart = parseDateOr(json['start_date'], fallbackStartDate);
    final parsedEnd = parseDateOr(json['end_date'], fallbackEndDate);
    final effectiveStart =
        parsedStart.isAfter(parsedEnd) ? parsedEnd : parsedStart;
    final effectiveEnd =
        parsedStart.isAfter(parsedEnd) ? parsedStart : parsedEnd;

    final dayCount = effectiveEnd.difference(effectiveStart).inDays + 1;
    final pointByDay = <DateTime, DailySalesPoint>{};
    for (int i = 0; i < dayCount; i++) {
      final day = DateTime(
        effectiveStart.year,
        effectiveStart.month,
        effectiveStart.day + i,
      );
      pointByDay[day] = DailySalesPoint(
        date: day,
        revenue: 0,
        transactionCount: 0,
        costOfGoods: 0,
      );
    }

    final rawDaily = json['daily_points'];
    if (rawDaily is List) {
      for (final item in rawDaily.whereType<Map<String, dynamic>>()) {
        final rawDate = item['date']?.toString() ?? '';
        final parsed = DateTime.tryParse(rawDate);
        if (parsed == null) continue;
        final day = DateTime(parsed.year, parsed.month, parsed.day);
        pointByDay[day] = DailySalesPoint(
          date: day,
          revenue: (item['revenue'] as num?)?.toInt() ?? 0,
          transactionCount: (item['transaction_count'] as num?)?.toInt() ?? 0,
          costOfGoods: (item['cost_of_goods'] as num?)?.toInt() ?? 0,
        );
      }
    }

    final sortedDates = pointByDay.keys.toList()..sort();
    final dailyPoints =
        sortedDates.map((d) => pointByDay[d]!).toList(growable: false);

    final rawTop = json['top_products'];
    final topProducts = rawTop is List
        ? rawTop
            .whereType<Map<String, dynamic>>()
            .map(
              (item) => TopSellingProduct(
                productId: item['product_id']?.toString() ?? '',
                productName: item['name']?.toString().trim().isNotEmpty == true
                    ? item['name'].toString().trim()
                    : 'Produk Toko',
                unit: item['unit']?.toString() ?? '',
                quantitySold: (item['total_sold'] as num?)?.toInt() ?? 0,
                revenue: (item['total_revenue'] as num?)?.toInt() ?? 0,
              ),
            )
            .toList(growable: false)
        : const <TopSellingProduct>[];

    final rawMissing = json['missing_cost_products'];
    final missingCostProducts = rawMissing is List
        ? rawMissing
            .whereType<Map<String, dynamic>>()
            .map(MissingCostProduct.fromJson)
            .toList(growable: false)
        : const <MissingCostProduct>[];

    final posCount = (json['pos_transaction_count'] as num?)?.toInt() ?? 0;
    final onlineCount = (json['online_order_count'] as num?)?.toInt() ?? 0;
    final totalTx =
        (json['total_transactions'] as num?)?.toInt() ?? posCount + onlineCount;

    return SalesReportSummary(
      startDate: effectiveStart,
      endDate: effectiveEnd,
      totalRevenue: (json['total_revenue'] as num?)?.toInt() ?? 0,
      totalCost: (json['total_cost'] as num?)?.toInt() ?? 0,
      totalTransactions: totalTx,
      posTransactionCount: posCount,
      onlineOrderCount: onlineCount,
      posCashRevenue: (json['pos_cash_revenue'] as num?)?.toInt() ?? 0,
      posNonCashRevenue: (json['pos_non_cash_revenue'] as num?)?.toInt() ?? 0,
      onlineOrderRevenue: (json['online_order_revenue'] as num?)?.toInt() ?? 0,
      dailyPoints: List.unmodifiable(dailyPoints),
      topProducts: List.unmodifiable(topProducts),
      missingCostProducts: List.unmodifiable(missingCostProducts),
    );
  }

  int get grossProfit => totalRevenue - totalCost;
  bool get isEmpty => totalTransactions == 0;

  String get formattedTotalRevenue => formatRupiah(totalRevenue);
  String get formattedTotalCost => formatRupiah(totalCost);
  String get formattedGrossProfit => formatRupiah(grossProfit);

  String get periodLabel {
    final start = formatDateFull(startDate);
    final end = formatDateFull(endDate);
    return start == end ? start : '$start – $end';
  }

  String get transactionBreakdownLabel {
    if (totalTransactions == 0) return 'Belum ada transaksi selesai';
    if (posTransactionCount > 0 && onlineOrderCount > 0) {
      return '$totalTransactions transaksi selesai ($posTransactionCount POS · $onlineOrderCount online)';
    }
    if (onlineOrderCount > 0) {
      return '$totalTransactions pesanan online selesai';
    }
    return '$totalTransactions transaksi POS selesai';
  }

  /// Status transaksi kasir POS yang sah diakui sebagai penjualan selesai.
  static bool isRevenueRecognizedTransactionStatus(String status) {
    final normalized = status.trim().toLowerCase();
    return normalized.isEmpty || normalized == 'completed';
  }

  /// Status pesanan online yang sah diakui sebagai penjualan selesai/dibayar.
  static bool isRevenueRecognizedOrderStatus(OrderStatus status) {
    return status == OrderStatus.paid ||
        status == OrderStatus.processing ||
        status == OrderStatus.shipped ||
        status == OrderStatus.delivered;
  }

  /// Normalisasi DateTime ke tanggal kalender lokal (00:00:00).
  static DateTime normalizeDate(DateTime dt) {
    final local = dt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Agregasi deterministik transaksi POS dan pesanan online nyata menjadi laporan harian & produk terlaris.
  factory SalesReportSummary.aggregate({
    required DateTime startDate,
    required DateTime endDate,
    required List<TransactionModel> transactions,
    required List<OrderModel> orders,
    Map<String, int> productCostById = const {},
    int maxTopProducts = 5,
    bool isTruncated = false,
    List<String> truncationReasons = const [],
  }) {
    final normalizedStart = normalizeDate(startDate);
    final normalizedEnd = normalizeDate(endDate);
    final effectiveStart = normalizedStart.isAfter(normalizedEnd)
        ? normalizedEnd
        : normalizedStart;
    final effectiveEnd = normalizedStart.isAfter(normalizedEnd)
        ? normalizedStart
        : normalizedEnd;

    final dayCount = effectiveEnd.difference(effectiveStart).inDays + 1;
    final dailyRevenue = <DateTime, int>{};
    final dailyCount = <DateTime, int>{};
    final dailyCost = <DateTime, int>{};

    for (int i = 0; i < dayCount; i++) {
      final day = DateTime(
        effectiveStart.year,
        effectiveStart.month,
        effectiveStart.day + i,
      );
      dailyRevenue[day] = 0;
      dailyCount[day] = 0;
      dailyCost[day] = 0;
    }

    final productSales = <String, _MutableProductSales>{};
    int posCount = 0;
    int onlineCount = 0;
    int posCashRevenue = 0;
    int posNonCashRevenue = 0;
    int onlineOrderRevenue = 0;

    void recordItems(
      DateTime day,
      List<dynamic> items,
      int fallbackRevenue,
    ) {
      int itemsCost = 0;
      for (final item in items) {
        final product = item.product as ProductModel;
        final qty = item.quantity as int;
        if (qty <= 0) continue;

        final unitCost = productCostById[product.id] ?? product.costPrice;
        itemsCost += unitCost * qty;

        final key = product.id.trim().isNotEmpty
            ? product.id.trim()
            : product.name.trim().toLowerCase();
        if (key.isEmpty) continue;

        final entry = productSales.putIfAbsent(
          key,
          () => _MutableProductSales(
            productId: product.id,
            productName:
                product.name.trim().isEmpty ? 'Produk Toko' : product.name,
            unit: product.unit,
          ),
        );
        entry.quantitySold += qty;
        entry.revenue += product.sellingPrice * qty;
      }
      dailyRevenue[day] = (dailyRevenue[day] ?? 0) + fallbackRevenue;
      dailyCost[day] = (dailyCost[day] ?? 0) + itemsCost;
    }

    // 1. Agregasi Transaksi POS Kasir (abaikan transaksi pending/dibatalkan)
    for (final tx in transactions) {
      if (!isRevenueRecognizedTransactionStatus(tx.status)) continue;
      final day = normalizeDate(tx.timestamp);
      if (day.isBefore(effectiveStart) || day.isAfter(effectiveEnd)) {
        continue;
      }
      posCount++;
      if (tx.paymentMethod.trim().toLowerCase() == 'cash') {
        posCashRevenue += tx.totalAmount;
      } else {
        posNonCashRevenue += tx.totalAmount;
      }
      dailyCount[day] = (dailyCount[day] ?? 0) + 1;
      recordItems(day, tx.items, tx.totalAmount);
    }

    // 2. Agregasi Pesanan Online Toko (hanya status dibayar / diproses / dikirim / selesai)
    for (final order in orders) {
      if (!isRevenueRecognizedOrderStatus(order.status)) continue;
      final day = normalizeDate(order.createdAt);
      if (day.isBefore(effectiveStart) || day.isAfter(effectiveEnd)) {
        continue;
      }
      onlineCount++;
      dailyCount[day] = (dailyCount[day] ?? 0) + 1;
      final orderRevenue =
          order.subtotal > 0 ? order.subtotal : order.totalAmount;
      onlineOrderRevenue += orderRevenue;
      recordItems(day, order.items, orderRevenue);
    }

    final points = <DailySalesPoint>[];
    int totalRevenue = 0;
    int totalCost = 0;
    int totalTx = 0;

    for (int i = 0; i < dayCount; i++) {
      final day = DateTime(
        effectiveStart.year,
        effectiveStart.month,
        effectiveStart.day + i,
      );
      final rev = dailyRevenue[day] ?? 0;
      final cnt = dailyCount[day] ?? 0;
      final cost = dailyCost[day] ?? 0;
      totalRevenue += rev;
      totalCost += cost;
      totalTx += cnt;
      points.add(
        DailySalesPoint(
          date: day,
          revenue: rev,
          transactionCount: cnt,
          costOfGoods: cost,
        ),
      );
    }

    final sortedTopProducts = productSales.values.toList()
      ..sort((a, b) {
        final byQty = b.quantitySold.compareTo(a.quantitySold);
        if (byQty != 0) return byQty;
        final byRev = b.revenue.compareTo(a.revenue);
        if (byRev != 0) return byRev;
        return a.productName.compareTo(b.productName);
      });

    final topProducts = sortedTopProducts
        .take(maxTopProducts)
        .map(
          (e) => TopSellingProduct(
            productId: e.productId,
            productName: e.productName,
            unit: e.unit,
            quantitySold: e.quantitySold,
            revenue: e.revenue,
          ),
        )
        .toList(growable: false);

    return SalesReportSummary(
      startDate: effectiveStart,
      endDate: effectiveEnd,
      totalRevenue: totalRevenue,
      totalCost: totalCost,
      totalTransactions: totalTx,
      posTransactionCount: posCount,
      onlineOrderCount: onlineCount,
      posCashRevenue: posCashRevenue,
      posNonCashRevenue: posNonCashRevenue,
      onlineOrderRevenue: onlineOrderRevenue,
      dailyPoints: List.unmodifiable(points),
      topProducts: List.unmodifiable(topProducts),
      isTruncated: isTruncated || truncationReasons.isNotEmpty,
      truncationReasons: List.unmodifiable(truncationReasons),
    );
  }

  static const List<String> _monthShortNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatDateFull(DateTime dt) {
    final d = dt.toLocal();
    return '${d.day} ${_monthShortNames[d.month - 1]} ${d.year}';
  }

  static String formatDateShort(DateTime dt) {
    final d = dt.toLocal();
    return '${d.day} ${_monthShortNames[d.month - 1]}';
  }

  static String formatRupiah(int amount) {
    if (amount < 0) {
      return '-${ProductModel.formatRupiah(amount.abs())}';
    }
    return ProductModel.formatRupiah(amount);
  }

  /// Format ringkas sumbu Y Rupiah agar rapi di layar smartphone (mis. Rp0, Rp50rb, Rp1,5jt).
  static String formatCompactRupiah(double value) {
    if (value == 0) return 'Rp0';
    final absVal = value.abs();
    final sign = value < 0 ? '-' : '';
    if (absVal >= 1000000) {
      final jt = absVal / 1000000;
      final formatted = jt == jt.roundToDouble()
          ? jt.toStringAsFixed(0)
          : jt.toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp${formatted}jt';
    }
    if (absVal >= 1000) {
      final rb = absVal / 1000;
      final formatted = rb == rb.roundToDouble()
          ? rb.toStringAsFixed(0)
          : rb.toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp${formatted}rb';
    }
    return '${sign}Rp${absVal.round()}';
  }
}

class _MutableProductSales {
  final String productId;
  final String productName;
  final String unit;
  int quantitySold = 0;
  int revenue = 0;

  _MutableProductSales({
    required this.productId,
    required this.productName,
    required this.unit,
  });
}
