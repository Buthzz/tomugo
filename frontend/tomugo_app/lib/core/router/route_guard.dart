import 'package:flutter/material.dart';
import '../../data/models/auth_user_model.dart';
import '../../presentation/controllers/auth_controller.dart';
import '../../presentation/pages/auth/access_denied_page.dart';
import '../../presentation/pages/auth/login_page.dart';
import '../../presentation/pages/home/buyer_main_screen.dart';
import '../../presentation/widgets/login_gate_bottom_sheet.dart';

/// Penjaga rute berbasis peran (Role-Based Access Control) TOMUGO
class RouteGuard {
  static const Set<String> _guestAllowedRoutes = {
    '/buyer/home',
    '/buyer/cart',
    '/cart',
  };

  // Matriks Izin Rute Resmi TOMUGO (Phase 4 RBAC Matrix)
  static const Map<String, List<UserRole>> _routePermissions = {
    // Rute Pemilik Toko (Hanya Owner / Admin)
    '/owner/dashboard': [UserRole.owner, UserRole.admin],
    '/owner/report': [UserRole.owner, UserRole.admin],
    '/owner/cashier_settings': [UserRole.owner, UserRole.admin],

    // Rute Inventaris / Katalog Barang (Owner dan Kasir berizin)
    '/owner/products': [UserRole.owner, UserRole.cashier, UserRole.admin],
    '/owner/products/add': [UserRole.owner, UserRole.admin],
    '/owner/products/edit': [UserRole.owner, UserRole.admin],

    // Rute Pesanan Toko Masuk (Owner dan Kasir berizin - TMG-59)
    '/store-orders': [UserRole.owner, UserRole.cashier, UserRole.admin],

    // Rute Kasir / POS
    '/pos': [UserRole.owner, UserRole.cashier, UserRole.admin],

    // Rute Profil Pengguna
    '/profile': [
      UserRole.owner,
      UserRole.cashier,
      UserRole.buyer,
      UserRole.admin,
    ],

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

  /// Memeriksa apakah suatu peran diizinkan mengakses rute tertentu (fail-closed).
  /// Role `null`, [UserRole.unknown], dan rute yang tidak terdaftar selalu ditolak.
  static bool hasPermission(UserRole? role, String routeKey) {
    if (role == null || role == UserRole.unknown) return false;
    final allowedRoles = _routePermissions[routeKey];
    if (allowedRoles == null) return false;
    return allowedRoles.contains(role);
  }

  /// Memeriksa apakah peran saat ini boleh mengoperasikan Kasir POS & pesanan toko
  static bool canOperatePos(UserRole? role) {
    return role == UserRole.owner ||
        role == UserRole.cashier ||
        role == UserRole.admin;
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

  /// Widget wrapper pelindung layar berdasarkan RBAC.
  /// Jika [allowGuest] bernilai true dan [routeKey] termasuk rute publik katalog/keranjang,
  /// tamu tanpa login tetap dapat mengakses layar tanpa paksaan login.
  static Widget protect({
    required BuildContext context,
    required String routeKey,
    required Widget child,
    String? featureName,
    String? requiredRoleName,
    bool allowGuest = false,
  }) {
    final authController = AuthController();
    final user = authController.currentUser;

    // Izinkan akses tamu hanya untuk rute publik yang terdaftar di whitelist
    if (user == null || !authController.isAuthenticated) {
      if (allowGuest && _guestAllowedRoutes.contains(routeKey)) {
        return child;
      }
      if (user != null && user.role == UserRole.unknown) {
        return AccessDeniedPage(
          featureName: featureName ?? routeKey,
          requiredRole: requiredRoleName ?? 'Pengguna Terdaftar',
        );
      }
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

  /// Pelindung khusus Checkout / Pembayaran yang menampilkan Login Gate bagi Guest
  /// dan otomatis melanjutkan ke tujuan asli setelah login berhasil.
  static Widget protectWithLoginGate({
    required String routeKey,
    required Widget child,
    String? featureName,
    String? requiredRoleName,
  }) {
    return _LoginGateProtectedRoute(
      routeKey: routeKey,
      featureName: featureName,
      requiredRoleName: requiredRoleName,
      child: child,
    );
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

/// Wrapper internal yang menahan akses Guest ke rute Checkout / Pembayaran dengan Login Gate
/// dan meneruskan langsung ke tujuan asli begitu autentikasi berhasil.
class _LoginGateProtectedRoute extends StatefulWidget {
  final String routeKey;
  final Widget child;
  final String? featureName;
  final String? requiredRoleName;

  const _LoginGateProtectedRoute({
    required this.routeKey,
    required this.child,
    this.featureName,
    this.requiredRoleName,
  });

  @override
  State<_LoginGateProtectedRoute> createState() =>
      _LoginGateProtectedRouteState();
}

class _LoginGateProtectedRouteState extends State<_LoginGateProtectedRoute> {
  final AuthController _authController = AuthController();
  bool _gateTriggered = false;

  @override
  void initState() {
    super.initState();
    if (!_authController.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openLoginGate();
      });
    }
  }

  Future<void> _openLoginGate() async {
    if (_gateTriggered || !mounted || _authController.isAuthenticated) return;
    _gateTriggered = true;

    final loggedIn = await LoginGateBottomSheet.show(context);
    if (!mounted) return;

    if (loggedIn && _authController.isAuthenticated) {
      setState(() {});
      return;
    }

    // Jika dibatalkan, kembali ke halaman sebelumnya tanpa kehilangan konteks belanja
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const BuyerMainScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null || !_authController.isAuthenticated) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: SizedBox.shrink(),
      );
    }

    if (!RouteGuard.hasPermission(user.role, widget.routeKey)) {
      return AccessDeniedPage(
        featureName: widget.featureName ?? widget.routeKey,
        requiredRole: widget.requiredRoleName ?? 'Pembeli',
      );
    }

    return widget.child;
  }
}
