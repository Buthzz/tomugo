import 'package:flutter/material.dart';
import '../../data/models/auth_user_model.dart';
import '../../presentation/controllers/auth_controller.dart';
import '../../presentation/pages/auth/access_denied_page.dart';
import '../../presentation/pages/auth/login_page.dart';

/// Penjaga rute berbasis peran (Role-Based Access Control) TOMUGO
class RouteGuard {
  // Matriks Izin Rute Resmi TOMUGO (Phase 4 RBAC Matrix)
  static const Map<String, List<UserRole>> _routePermissions = {
    // Rute Pemilik Toko (Hanya Owner)
    '/owner/dashboard': [UserRole.owner],
    '/owner/report': [UserRole.owner],
    '/owner/cashier_settings': [UserRole.owner],

    // Rute Inventaris / Katalog Barang (Owner dan Kasir berizin)
    '/owner/products': [UserRole.owner, UserRole.cashier],
    '/owner/products/edit': [UserRole.owner],

    // Rute Pesanan Toko Masuk (Owner dan Kasir berizin - TMG-59)
    '/store-orders': [UserRole.owner, UserRole.cashier, UserRole.admin],

    // Rute Kasir / POS
    '/pos': [UserRole.owner, UserRole.cashier],

    // Rute Profil Pengguna
    '/profile': [UserRole.owner, UserRole.cashier, UserRole.buyer],

    // Rute Pembeli
    '/buyer/home': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/buyer/cart': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/buyer/orders': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/cart': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/checkout': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/orders': [UserRole.buyer, UserRole.owner, UserRole.admin],
    '/order-detail': [
      UserRole.buyer,
      UserRole.owner,
      UserRole.cashier,
      UserRole.admin
    ],
    '/payment-instruction': [UserRole.buyer, UserRole.owner, UserRole.admin],
  };

  /// Memeriksa apakah suatu peran diizinkan mengakses rute tertentu
  static bool hasPermission(UserRole? role, String routeKey) {
    if (role == null) return false;
    final allowedRoles = _routePermissions[routeKey];
    if (allowedRoles == null) return true; // Rute publik jika tidak terdaftar
    return allowedRoles.contains(role);
  }

  /// Memeriksa apakah peran saat ini boleh melihat harga beli / HPP (TMG-15)
  static bool canViewBuyPrice(UserRole? role) {
    return role == UserRole.owner || role == UserRole.admin;
  }

  /// Memeriksa apakah peran saat ini boleh mengelola akun kasir (TMG-15)
  static bool canManageCashiers(UserRole? role) {
    return role == UserRole.owner || role == UserRole.admin;
  }

  /// Memeriksa apakah peran saat ini boleh melihat laporan laba (TMG-15)
  static bool canViewFinancialReports(UserRole? role) {
    return role == UserRole.owner || role == UserRole.admin;
  }

  /// Widget wrapper pelindung layar berdasarkan RBAC
  static Widget protect({
    required BuildContext context,
    required String routeKey,
    required Widget child,
    String? featureName,
    String? requiredRoleName,
  }) {
    final authController = AuthController();
    final user = authController.currentUser;

    // Jika belum login, arahkan ke Login
    if (user == null || !authController.isAuthenticated) {
      return const LoginPage();
    }

    // Jika peran tidak diizinkan, tampilkan AccessDeniedPage
    if (!hasPermission(user.role, routeKey)) {
      return AccessDeniedPage(
        featureName: featureName ?? routeKey,
        requiredRole: requiredRoleName ?? 'Pemilik Toko',
      );
    }

    return child;
  }

  /// Memverifikasi hak akses sebelum melakukan navigasi manual
  static bool checkAccessOrDeny(
    BuildContext context, {
    required String routeKey,
    required Widget destination,
    String? featureName,
    String? requiredRoleName,
  }) {
    final authController = AuthController();
    final user = authController.currentUser;

    if (user == null || !authController.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      return false;
    }

    if (!hasPermission(user.role, routeKey)) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AccessDeniedPage(
            featureName: featureName ?? routeKey,
            requiredRole: requiredRoleName ?? 'Pemilik Toko',
          ),
        ),
      );
      return false;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => destination),
    );
    return true;
  }
}
