import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../../../data/models/sales_report_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/sales_report_controller.dart';
import '../../widgets/guided_tour_scope.dart';
import '../auth/access_denied_page.dart';
import 'widgets/owner_header.dart';
import 'widgets/owner_sales_charts.dart';

/// Halaman Laporan Penjualan & Analitik Grafik khusus Pemilik Toko (Owner).
///
/// Seluruh angka dan grafik bersumber langsung dari API transaksi & pesanan resmi
/// tanpa dataset dummy, mendukung keadaan loading / empty / error / success,
/// serta dilindungi proteksi RBAC berlapis agar harga beli & laba tidak terekspos
/// ke peran Kasir atau Pembeli.
class OwnerReportPage extends StatefulWidget {
  final SalesReportController? controller;
  final Listenable? refreshTrigger;

  const OwnerReportPage({
    super.key,
    this.controller,
    this.refreshTrigger,
  });

  @override
  State<OwnerReportPage> createState() => _OwnerReportPageState();
}

class _OwnerReportPageState extends State<OwnerReportPage> {
  final PosController _posController = PosController();
  late final SalesReportController _controller;
  late final bool _ownsController;
  bool _hasTriggeredInitialLoad = false;
  int _lastObservedPosRevision = 0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? SalesReportController();
    _lastObservedPosRevision = _posController.checkoutRevision;
    _controller.addListener(_onControllerChanged);
    _posController.addListener(_onPosControllerChanged);
    widget.refreshTrigger?.addListener(_onExternalRefreshRequested);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredInitialLoad) {
        _hasTriggeredInitialLoad = true;
        _controller.loadReport();
      }
    });
  }

  @override
  void didUpdateWidget(covariant OwnerReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_onExternalRefreshRequested);
      widget.refreshTrigger?.addListener(_onExternalRefreshRequested);
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onPosControllerChanged() {
    if (!mounted) return;
    if (_posController.checkoutRevision != _lastObservedPosRevision) {
      _lastObservedPosRevision = _posController.checkoutRevision;
      final today = SalesReportSummary.normalizeDate(DateTime.now());
      if (!_controller.endDate.isBefore(today) &&
          _controller.canAccessReport &&
          !_controller.isLoading) {
        unawaited(_controller.loadReport());
      }
    }
  }

  void _onExternalRefreshRequested() {
    if (!mounted) return;
    if (_controller.canAccessReport && !_controller.isLoading) {
      unawaited(_controller.loadReport());
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _posController.removeListener(_onPosControllerChanged);
    widget.refreshTrigger?.removeListener(_onExternalRefreshRequested);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialStart =
        _controller.startDate.isAfter(today) ? today : _controller.startDate;
    final initialEnd =
        _controller.endDate.isAfter(today) ? today : _controller.endDate;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024, 1, 1),
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(initialEnd) ? initialEnd : initialStart,
        end: initialEnd,
      ),
      helpText: 'Pilih periode laporan penjualan',
      saveText: 'Terapkan',
      cancelText: 'Batal',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      _controller.setDateRange(picked.start, picked.end);
      await _controller.loadReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final role = authController.userRole;
    final canViewOwnerAnalytics = authController.isAuthenticated &&
        RouteGuard.hasPermission(role, '/owner/report') &&
        RouteGuard.canViewFinancialReports(role) &&
        RouteGuard.canViewBuyPrice(role);

    if (!canViewOwnerAnalytics || _controller.isAccessDenied) {
      return const AccessDeniedPage(
        featureName: 'Laporan Penjualan & Laba Usaha',
        requiredRole: 'Pemilik Toko',
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _controller.loadReport,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header Laporan
              const OwnerHeader(
                title: 'Laporan penjualan',
                subtitle:
                    'Analitik pendapatan, transaksi, dan laba khusus pemilik',
              ),

              // Konten Laporan
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPeriodFilterCard(),
                    const SizedBox(height: 16),
                    KeyedSubtree(
                      key: GuidedTourScope.keyOf(
                        context,
                        TourTargetId.ownerReportSection,
                      ),
                      child: _buildReportBody(),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Periode laporan',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildPresetChip(
                key: const ValueKey('chip_period_today'),
                label: 'Hari ini',
                preset: SalesReportPreset.today,
              ),
              _buildPresetChip(
                key: const ValueKey('chip_period_7days'),
                label: '7 Hari',
                preset: SalesReportPreset.last7Days,
              ),
              _buildPresetChip(
                key: const ValueKey('chip_period_30days'),
                label: '30 Hari',
                preset: SalesReportPreset.last30Days,
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            key: const ValueKey('btn_select_report_period'),
            onTap: _controller.isLoading ? null : _pickDateRange,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _controller.selectedPeriodLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const ValueKey('btn_load_sales_report'),
            onPressed: _controller.isLoading ? null : _controller.loadReport,
            icon: _controller.isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.analytics_outlined, size: 18),
            label: Text(
              _controller.isLoading ? 'Memuat laporan...' : 'Tampilkan laporan',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip({
    required Key key,
    required String label,
    required SalesReportPreset preset,
  }) {
    final isSelected = _controller.activePreset == preset;
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: isSelected,
      onSelected: _controller.isLoading
          ? null
          : (_) => _controller.selectPreset(preset),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.backgroundLight,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: isSelected ? Colors.white : AppColors.primaryDark,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildReportBody() {
    if (_controller.isLoading ||
        (!_controller.hasError && _controller.summary == null)) {
      return _buildLoadingState();
    }
    if (_controller.hasError) {
      return _buildErrorState();
    }
    final summary = _controller.summary;
    if (summary == null || summary.isEmpty) {
      return _buildEmptyState();
    }
    return _buildSuccessState(summary);
  }

  Widget _buildLoadingState() {
    return Container(
      key: const ValueKey('report_loading_state'),
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
          SizedBox(height: 14),
          Text(
            'Memuat data laporan penjualan...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Mengambil transaksi kasir POS dan pesanan online dari server.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      key: const ValueKey('report_error_state'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.dangerLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              size: 28,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Gagal memuat laporan penjualan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _controller.errorMessage ??
                'Terjadi gangguan koneksi saat mengambil data dari server.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('btn_retry_sales_report'),
            onPressed: _controller.loadReport,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      key: const ValueKey('report_empty_state'),
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.insert_chart_outlined_rounded,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada transaksi pada periode ini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Periode ${_controller.selectedPeriodLabel} belum memiliki transaksi POS maupun pesanan online selesai.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState(SalesReportSummary summary) {
    final double grossMarginPercent = summary.totalRevenue > 0
        ? (summary.grossProfit / summary.totalRevenue) * 100.0
        : 0.0;

    return Column(
      key: const ValueKey('report_success_state'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.isTruncated) ...[
          Container(
            key: const ValueKey('report_truncation_warning'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: Color(0xFFD97706),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Data parsial: batas paginasi klien tercapai',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${summary.truncationReasons.join('; ')}. Silakan persempit rentang tanggal atau perbarui sinkronisasi server.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF92400E),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Keterangan Periode & Sumber Transaksi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Periode ${summary.periodLabel} · ${summary.transactionBreakdownLabel}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // KPI Card 1: Pendapatan Penjualan
        _buildStatCard(
          key: const ValueKey('kpi_total_revenue'),
          title: 'Pendapatan penjualan',
          amount: summary.formattedTotalRevenue,
          subtitle: summary.posCashRevenue > 0 ||
                  summary.posNonCashRevenue > 0 ||
                  summary.onlineOrderRevenue > 0
              ? 'Tunai POS ${SalesReportSummary.formatRupiah(summary.posCashRevenue)} · Non-Tunai ${SalesReportSummary.formatRupiah(summary.posNonCashRevenue)} · Online ${SalesReportSummary.formatRupiah(summary.onlineOrderRevenue)}'
              : '${summary.totalTransactions} transaksi selesai',
        ),
        if (summary.missingCostProducts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: Color(0xFFD97706),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${summary.missingCostProducts.length} produk terjual belum memiliki harga modal (HPP), sehingga laba kotor bisa lebih tinggi dari aktual: ${summary.missingCostProducts.take(3).map((p) => p.productName).join(', ')}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF92400E),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),

        // KPI Card 2: Modal Barang Terjual (Khusus Owner)
        _buildStatCard(
          key: const ValueKey('kpi_total_cogs'),
          title: 'Modal barang terjual',
          amount: summary.formattedTotalCost,
          subtitle: 'Dari harga beli produk (khusus pemilik)',
        ),
        const SizedBox(height: 12),

        // KPI Card 3: Laba Kotor
        Container(
          key: const ValueKey('kpi_gross_profit'),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.successLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Laba kotor',
                      style: TextStyle(
                        color: AppColors.successText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Margin ${grossMarginPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                summary.formattedGrossProfit,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.successText,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Belum termasuk biaya operasional',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Grafik 1: Tren Pendapatan Penjualan
        RevenueTrendLineChartCard(summary: summary),
        const SizedBox(height: 14),

        // Grafik 2: Jumlah Transaksi per Tanggal
        TransactionCountBarChartCard(summary: summary),
        const SizedBox(height: 14),

        // Grafik 3: Produk Terlaris
        TopProductsBarChartCard(summary: summary),
      ],
    );
  }

  Widget _buildStatCard({
    Key? key,
    required String title,
    required String amount,
    required String subtitle,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
