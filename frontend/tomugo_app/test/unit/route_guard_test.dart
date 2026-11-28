import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/router/route_guard.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';

void main() {
  group('RouteGuard RBAC Matrix Test Suite (TMG-18 / TMG-19)', () {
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

      // Akses yang DITOLAK untuk Kasir (TMG-18)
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
      // Akses yang diizinkan untuk Pembeli (TMG-19)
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

    test(
        '5. Role unknown & rute tidak terdaftar bersifat fail-closed (tidak dianggap Owner/Pembeli)',
        () {
      expect(UserRole.fromString(null), UserRole.unknown);
      expect(UserRole.fromString(''), UserRole.unknown);
      expect(UserRole.fromString('superuser'), UserRole.unknown);
      expect(UserRole.fromString('owner_bypass'), UserRole.unknown);

      expect(RouteGuard.hasPermission(UserRole.unknown, '/owner/dashboard'),
          isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.unknown, '/owner/report'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.unknown, '/owner/cashier_settings'),
          isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/owner/products'),
          isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/owner/products/add'),
          isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/owner/products/edit'),
          isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.unknown, '/store-orders'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/pos'), isFalse);
      expect(RouteGuard.hasPermission(UserRole.unknown, '/profile'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.unknown, '/buyer/home'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.unknown, '/order-detail'), isFalse);

      expect(RouteGuard.canOperatePos(UserRole.unknown), isFalse);
      expect(RouteGuard.canViewBuyPrice(UserRole.unknown), isFalse);
      expect(RouteGuard.canManageCashiers(UserRole.unknown), isFalse);
      expect(RouteGuard.canViewFinancialReports(UserRole.unknown), isFalse);

      // Rute tidak terdaftar harus ditolak bahkan untuk Owner/Admin
      expect(
          RouteGuard.hasPermission(UserRole.owner, '/unregistered'), isFalse);
      expect(
          RouteGuard.hasPermission(UserRole.admin, '/unregistered'), isFalse);
    });

    test(
        '6. Matriks izin add/edit produk, store-orders, order-detail, dan canOperatePos',
        () {
      expect(RouteGuard.hasPermission(UserRole.owner, '/owner/products/add'),
          isTrue);
      expect(RouteGuard.hasPermission(UserRole.owner, '/owner/products/edit'),
          isTrue);
      expect(RouteGuard.hasPermission(UserRole.admin, '/owner/products/add'),
          isTrue);
      expect(RouteGuard.hasPermission(UserRole.cashier, '/owner/products/add'),
          isFalse);
      expect(RouteGuard.hasPermission(UserRole.buyer, '/owner/products/add'),
          isFalse);

      expect(
          RouteGuard.hasPermission(UserRole.cashier, '/store-orders'), isTrue);
      expect(
          RouteGuard.hasPermission(UserRole.buyer, '/store-orders'), isFalse);

      expect(RouteGuard.hasPermission(UserRole.buyer, '/order-detail'), isTrue);
      expect(
          RouteGuard.hasPermission(UserRole.cashier, '/order-detail'), isTrue);
      expect(RouteGuard.hasPermission(UserRole.owner, '/order-detail'), isTrue);

      expect(RouteGuard.canOperatePos(UserRole.owner), isTrue);
      expect(RouteGuard.canOperatePos(UserRole.cashier), isTrue);
      expect(RouteGuard.canOperatePos(UserRole.admin), isTrue);
      expect(RouteGuard.canOperatePos(UserRole.buyer), isFalse);
      expect(RouteGuard.canOperatePos(null), isFalse);
    });
  });
}
