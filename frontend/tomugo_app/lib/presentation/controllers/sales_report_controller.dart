import 'package:flutter/foundation.dart';

import '../../core/router/route_guard.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/models/sales_report_model.dart';
import '../../data/repositories/sales_report_repository_impl.dart';
import '../../domain/repositories/sales_report_repository.dart';
import 'auth_controller.dart';

enum SalesReportPreset { today, last7Days, last30Days, custom }

/// Controller analitik & grafik laporan penjualan khusus Pemilik Toko TOMUGO.
///
/// Menjamin:
/// - Hanya peran Owner/Admin (`RouteGuard.canViewFinancialReports`) yang dapat
///   memuat dan menghitung modal/laba kotor.
/// - Mendukung status `loading`, `empty`, `error`, dan `success`.
/// - Menyediakan filter rentang tanggal nyata & preset cepat (`Hari Ini`, `7 Hari`, `30 Hari`).
class SalesReportController extends ChangeNotifier {
  final SalesReportRepository _repository;
  final AuthController _authController;
  final DateTime Function() _nowProvider;

  late DateTime _startDate;
  late DateTime _endDate;
  SalesReportPreset _activePreset = SalesReportPreset.last7Days;

  bool _isLoading = false;
  bool _isAccessDenied = false;
  String? _errorMessage;
  SalesReportSummary? _summary;
  int _loadSequence = 0;

  SalesReportController({
    SalesReportRepository? repository,
    AuthController? authController,
    DateTime Function()? nowProvider,
  })  : _repository = repository ?? SalesReportRepositoryImpl(),
        _authController = authController ?? AuthController(),
        _nowProvider = nowProvider ?? DateTime.now {
    final today = SalesReportSummary.normalizeDate(_nowProvider());
    _endDate = today;
    _startDate = DateTime(today.year, today.month, today.day - 6);
  }

  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  SalesReportPreset get activePreset => _activePreset;
  bool get isLoading => _isLoading;
  bool get isAccessDenied => _isAccessDenied;
  String? get errorMessage => _errorMessage;
  SalesReportSummary? get summary => _summary;

  bool get hasError =>
      _errorMessage != null && _errorMessage!.trim().isNotEmpty;
  bool get isEmpty => !_isLoading && !hasError && (_summary?.isEmpty ?? false);

  String get selectedPeriodLabel {
    final s = SalesReportSummary.formatDateFull(_startDate);
    final e = SalesReportSummary.formatDateFull(_endDate);
    return s == e ? s : '$s – $e';
  }

  bool get canAccessReport {
    final user = _authController.currentUser;
    if (user == null || !_authController.isAuthenticated) return false;
    return RouteGuard.canViewFinancialReports(user.role);
  }

  /// Memilih preset periode laporan cepat (`Hari Ini`, `7 Hari`, `30 Hari`).
  Future<void> selectPreset(SalesReportPreset preset) async {
    final today = SalesReportSummary.normalizeDate(_nowProvider());
    switch (preset) {
      case SalesReportPreset.today:
        _startDate = today;
        _endDate = today;
        break;
      case SalesReportPreset.last7Days:
        _startDate = DateTime(today.year, today.month, today.day - 6);
        _endDate = today;
        break;
      case SalesReportPreset.last30Days:
        _startDate = DateTime(today.year, today.month, today.day - 29);
        _endDate = today;
        break;
      case SalesReportPreset.custom:
        break;
    }
    _activePreset = preset;
    notifyListeners();
    await loadReport();
  }

  /// Memperbarui rentang tanggal kustom dari date picker.
  void setDateRange(DateTime start, DateTime end) {
    final s = SalesReportSummary.normalizeDate(start);
    final e = SalesReportSummary.normalizeDate(end);
    if (s.isAfter(e)) {
      _startDate = e;
      _endDate = s;
    } else {
      _startDate = s;
      _endDate = e;
    }
    _activePreset = SalesReportPreset.custom;
    notifyListeners();
  }

  /// Memuat data laporan penjualan dari backend API sesuai periode terpilih.
  Future<void> loadReport() async {
    final requestSeq = ++_loadSequence;
    final UserRole? role = _authController.userRole;

    // RBAC strict guard: Kasir & Pembeli tidak pernah diizinkan memuat data HPP / laba Owner
    if (!_authController.isAuthenticated ||
        !RouteGuard.canViewFinancialReports(role)) {
      _isAccessDenied = true;
      _isLoading = false;
      _summary = null;
      _errorMessage =
          'Akses dibatasi. Laporan penjualan dan laba hanya tersedia untuk Pemilik Toko.';
      notifyListeners();
      return;
    }

    _isAccessDenied = false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getSalesReport(
        startDate: _startDate,
        endDate: _endDate,
        token: _authController.accessToken,
      );

      if (requestSeq != _loadSequence) return;
      _summary = result;
      _errorMessage = null;
    } catch (e) {
      if (requestSeq != _loadSequence) return;
      _summary = null;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (requestSeq == _loadSequence) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }
}
