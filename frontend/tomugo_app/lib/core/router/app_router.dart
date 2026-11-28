import 'package:flutter/material.dart';
import '../../data/models/order_model.dart';
import '../../presentation/pages/auth/access_denied_page.dart';
import '../../presentation/pages/auth/complete_profile_page.dart';
import '../../presentation/pages/auth/login_page.dart';
import '../../presentation/pages/cart/cart_page.dart';
import '../../presentation/pages/checkout/checkout_page.dart';
import '../../presentation/pages/checkout/payment_instruction_page.dart';
import '../../presentation/pages/home/buyer_main_screen.dart';
import '../../presentation/pages/onboarding/onboarding_page.dart';
import '../../presentation/pages/orders/order_detail_page.dart';
import '../../presentation/pages/orders/order_history_page.dart';
import '../../presentation/pages/owner/owner_cashier_settings_page.dart';
import '../../presentation/pages/owner/owner_main_screen.dart';
import '../../presentation/pages/owner/owner_report_page.dart';
import '../../presentation/pages/owner/pos_cashier_page.dart';
import '../../presentation/pages/owner/store_orders_page.dart';
import '../../presentation/pages/profile/profile_page.dart';
import '../../presentation/pages/splash/splash_page.dart';
import 'route_guard.dart';

/// Definisi rute dan navigator utama aplikasi TOMUGO
class AppRouter {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String completeProfile = '/complete-profile';
  static const String buyerHome = '/buyer/home';
  static const String ownerDashboard = '/owner/dashboard';
  static const String ownerReport = '/owner/report';
  static const String ownerCashiers = '/owner/cashier_settings';
  static const String accessDenied = '/access-denied';
  static const String cashierPos = '/pos';
  static const String profile = '/profile';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orders = '/orders';
  static const String storeOrders = '/store-orders';
  static const String orderDetail = '/order-detail';
  static const String paymentInstruction = '/payment-instruction';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashPage());

      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingPage());

      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());

      case completeProfile:
        return MaterialPageRoute(builder: (_) => const CompleteProfilePage());

      case buyerHome:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/buyer/home',
            featureName: 'Beranda Belanja Pembeli',
            requiredRoleName: 'Pembeli / Pemilik',
            allowGuest: true,
            child: const BuyerMainScreen(),
          ),
        );

      case ownerDashboard:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/owner/dashboard',
            featureName: 'Dashboard Pemilik Toko',
            requiredRoleName: 'Pemilik Toko',
            child: const OwnerMainScreen(initialIndex: 0),
          ),
        );

      case ownerReport:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/owner/report',
            featureName: 'Laporan Usaha & Laba',
            requiredRoleName: 'Pemilik Toko',
            child: const OwnerReportPage(),
          ),
        );

      case ownerCashiers:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/owner/cashier_settings',
            featureName: 'Manajemen Akun Kasir',
            requiredRoleName: 'Pemilik Toko',
            child: const OwnerCashierSettingsPage(),
          ),
        );

      case cashierPos:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/pos',
            featureName: 'Kasir Toko (POS)',
            requiredRoleName: 'Kasir / Pemilik',
            child: const PosCashierPage(showBackButton: true),
          ),
        );

      case profile:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/profile',
            featureName: 'Profil Pengguna',
            requiredRoleName: 'Pengguna Terdaftar',
            child: const ProfilePage(showBackButton: true),
          ),
        );

      case cart:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/cart',
            featureName: 'Keranjang Belanja',
            requiredRoleName: 'Pembeli / Pemilik',
            allowGuest: true,
            child: const CartPage(),
          ),
        );

      case checkout:
        return MaterialPageRoute(
          builder: (_) => RouteGuard.protectWithLoginGate(
            routeKey: '/checkout',
            featureName: 'Checkout Belanja',
            requiredRoleName: 'Pembeli / Pemilik',
            child: const CheckoutPage(),
          ),
        );

      case orders:
        return MaterialPageRoute(
          builder: (_) => RouteGuard.protectWithLoginGate(
            routeKey: '/orders',
            featureName: 'Riwayat Pesanan',
            requiredRoleName: 'Pembeli / Pemilik',
            child: const OrderHistoryPage(),
          ),
        );

      case storeOrders:
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/store-orders',
            featureName: 'Pesanan Toko',
            requiredRoleName: 'Kasir / Pemilik Toko',
            child: const StoreOrdersPage(showBackButton: true),
          ),
        );

      case orderDetail:
        final order = settings.arguments as OrderModel?;
        if (order == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Data pesanan tidak valid.')),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (ctx) => RouteGuard.protect(
            context: ctx,
            routeKey: '/order-detail',
            featureName: 'Detail Pesanan',
            requiredRoleName: 'Pembeli / Pemilik',
            child: OrderDetailPage(order: order),
          ),
        );

      case paymentInstruction:
        final order = settings.arguments as OrderModel?;
        if (order == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Data pesanan tidak valid.')),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => RouteGuard.protectWithLoginGate(
            routeKey: '/payment-instruction',
            featureName: 'Instruksi Pembayaran',
            requiredRoleName: 'Pembeli / Pemilik',
            child: PaymentInstructionPage(order: order),
          ),
        );

      case accessDenied:
        return MaterialPageRoute(
          builder: (_) => const AccessDeniedPage(
            featureName: 'Halaman Terproteksi',
          ),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('Rute ${settings.name} tidak ditemukan.'),
            ),
          ),
        );
    }
  }
}
