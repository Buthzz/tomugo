import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';

void main() {
  group('RouteGuard RBAC Matrix Test Suite (Phase 4 / PPL-02 / PPL-03)', () {
    test('1. Owner memiliki hak akses penuh ke seluruh rute pemilik', () {
      expect(
          RouteGuard.hasPermission(UserRole.owner, '/owner/dashboard'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.owner, '/owner/report'), isTrue);
      expect(
          RouteGuard.hasPermission(UserRole.owner, '/owner/cashier_settings'),
          isTrue);
      expect(
          RouteGuard.hasPermission(UserRole.owner, '/owner/products'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.owner, '/pos'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.owner, '/buyer/home'), isTrue);
      expect(RouteGuard.canViewBuyPrice(UserRole.owner), isTrue);
      expect(RouteGuard.canManageCashiers(UserRole.owner), isTrue);
      expect(RouteGuard.canViewFinancialReports(UserRole.owner), isTrue);
    });

    test(
        '2. Kasir hanya memiliki akses kasir & katalog, dilarang buka laporan & harga beli',
        () {
      // Akses yang diizinkan untuk Kasir
      expect(RouteGuard.hasPermission(UserRole.cashier, '/pos'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.cashier, '/owner/products'),
          isTrue);

      // Akses yang DITOLAK untuk Kasir (PPL-02)
      expect(RouteGuard.hasPermission(UserRole.cashier, '/owner/dashboard'),
          isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.cashier, '/owner/report'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.cashier, '/owner/cashier_settings'),
          isFalse);
      expect(RouteGuard.hasPermission(UserRole.cashier, '/owner/products/edit'),
          isFalse);

      // Pembatasan data sensitif
      expect(RouteGuard.canViewBuyPrice(UserRole.cashier), isFalse);
      expect(RouteGuard.canManageCashiers(UserRole.cashier), isFalse);
      expect(RouteGuard.canViewFinancialReports(UserRole.cashier), isFalse);
    });

    test(
        '3. Pembeli hanya dapat mengakses halaman belanja pembeli, dilarang ke modul Owner & Kasir',
        () {
      // Akses yang diizinkan untuk Pembeli (PPL-03)
      expect(RouteGuard.hasPermission(UserRole.buyer, '/buyer/home'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/buyer/cart'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/buyer/orders'), isTrue);

      // Akses yang DITOLAK untuk Pembeli
      expect(RouteGuard.hasPermission(UserRole.buyer, '/owner/dashboard'),
          isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.buyer, '/owner/report'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.buyer, '/owner/cashier_settings'),
          isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.buyer, '/owner/products'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/pos'), isFalse);

      // Pembatasan data sensitif
      expect(RouteGuard.canViewBuyPrice(UserRole.buyer), isFalse);
      expect(RouteGuard.canManageCashiers(UserRole.buyer), isFalse);
      expect(RouteGuard.canViewFinancialReports(UserRole.buyer), isFalse);
    });

    test(
        '4. Pengguna tanpa role (null / belum login) ditolak di semua rute terproteksi',
        () {
      expect(RouteGuard.hasPermission(null, '/owner/dashboard'), isFalse);
      expect(RouteGuard.hasPermission(null, '/owner/report'), isFalse);
      expect(RouteGuard.hasPermission(null, '/pos'), isFalse);
      expect(RouteGuard.hasPermission(null, '/buyer/home'), isFalse);
      expect(RouteGuard.canViewBuyPrice(null), isFalse);
    });
  });
}
