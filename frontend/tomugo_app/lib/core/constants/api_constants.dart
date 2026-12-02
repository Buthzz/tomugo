// Konstanta URL dan endpoint API backend Tomugo
import '../config/app_config.dart';

/// Konfigurasi URL dan path endpoint resmi Tomugo RESTful API.
class ApiConstants {
  ApiConstants._();

  /// URL dasar API backend lingkungan produksi (Arcane)
  static const String baseUrlProduction = 'https://api-tomugo.zenx.my.id';

  /// URL dasar API backend lingkungan lokal (Android Emulator ke Host)
  static const String baseUrlDevelopment = 'http://10.0.2.2:8080';

  /// URL dasar API aktif yang dapat dikonfigurasi via --dart-define=API_BASE_URL
  static const String baseUrl = AppConfig.apiBaseUrl;

  // Endpoint Autentikasi & Profil Pengguna (Only Google OAuth + JWT)
  static const String googleLogin = '/api/v1/auth/google';
  @Deprecated(
      'Only Google OAuth aktif di backend router.go; registrasi terpisah tidak tersedia.')
  static const String register = '/api/v1/auth/register';
  static const String refreshToken = '/api/v1/auth/refresh';
  static const String logout = '/api/v1/auth/logout';
  static const String me = '/api/v1/users/me';
  static const String userAvatar = '/api/v1/users/me/avatar';

  // Endpoint Manajemen Kasir & Semua Akun (Khusus Owner)
  static const String cashiers = '/api/v1/cashiers';
  static String cashierById(String id) => '/api/v1/cashiers/$id';
  static String cashierStatus(String id) => '/api/v1/cashiers/$id/status';
  static const String users = '/api/v1/users';
  static String userRole(String id) => '/api/v1/users/$id/role';

  // Endpoint Manajemen Produk & Stok (TMG-23, TMG-33, TMG-37, TMG-135)
  static const String products = '/api/v1/products';
  static const String productUploadImage = '/api/v1/products/upload-image';
  static const String lowStockAlerts = '/api/v1/products/low-stock';
  static const String stockAdd = '/api/v1/stocks/add';
  static const String stockDeduct = '/api/v1/stocks/deduct';
  static const String stockAdjust = '/api/v1/stocks/adjust';
  static String productStockMovements(String productId) =>
      '/api/v1/stocks/movements/$productId';

  // Endpoint Transaksi Kasir POS (TMG-38, TMG-39, TMG-43 / TMG-38, TMG-39, TMG-43)
  static const String transactions = '/api/v1/transactions';
  static String transactionReceipt(String id) => '/api/v1/transactions/$id';
  static String transactionReceiptByCode(String code) =>
      '/api/v1/transactions/code/$code';

  // Endpoint Katalog Publik (TMG-45 / TMG-44, TMG-45)
  static const String catalog = '/api/v1/catalog';
  static String catalogDetail(String id) => '/api/v1/catalog/$id';

  // Endpoint Pembayaran Online Duitku (TMG-64, TMG-64, TMG-120 / TMG-64, TMG-120)
  static const String duitkuInquiry = '/api/v1/payments/duitku/inquiry';
  static const String duitkuCallback = '/api/v1/payments/duitku/callback';
  static const String duitkuMethods = '/api/v1/payments/duitku/methods';
  static String duitkuStatus(String orderId) =>
      '/api/v1/payments/duitku/status/$orderId';
  static String verifyOrderPayment(String orderId) =>
      '/api/v1/orders/$orderId/verify-payment';

  // Endpoint Laporan & Analitik Owner (TMG-80, TMG-84)
  static const String salesReport = '/api/v1/reports/sales';
  static const String topProducts = '/api/v1/reports/top-products';

  // Endpoint Toko & Pengiriman (TMG-20, TMG-74 / TMG-75)
  static const String store = '/api/v1/store';
  static const String shippingRates = '/api/v1/shipping/rates';

  // Endpoint Pemesanan Online (TMG-54, TMG-55, TMG-56, TMG-59)
  static const String orders = '/api/v1/orders';
  static String orderDetail(String id) => '/api/v1/orders/$id';
  static const String storeOrders = '/api/v1/orders/store';
  static String storeOrderStatus(String id) =>
      '/api/v1/orders/store/$id/status';
  static String storeOrderWaybill(String id) =>
      '/api/v1/orders/store/$id/waybill';
  static String bookCourier(String id) => '/api/v1/orders/$id/book-courier';

  // Endpoint Server Health & Dokumentasi Scalar
  static const String health = '/health';
  static const String docs = '/docs';
  static const String openapiYaml = '/openapi.yaml';
}
