import '../../data/models/sales_report_model.dart';

/// Kontrak repositori analitik & laporan penjualan khusus Pemilik Toko TOMUGO.
abstract class SalesReportRepository {
  /// Mengambil dan mengagregasi data laporan penjualan nyata untuk rentang [startDate]..[endDate].
  Future<SalesReportSummary> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
    required String? token,
  });
}
