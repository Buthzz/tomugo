import 'package:flutter/material.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';

/// Utilitas terpusat untuk menampilkan SnackBar umpan balik keranjang Pembeli.
///
/// Menggunakan `ScaffoldMessenger` bawaan Flutter dengan:
/// - `behavior: SnackBarBehavior.floating` agar tampil melayang di atas bottom navigation
/// - `persist: false` agar tetap hilang otomatis meski memiliki `SnackBarAction`
/// - `clearSnackBars()` sebelum menampilkan pesan baru agar tidak menumpuk
/// - Penutupan otomatis saat navigasi halaman berubah melalui `SnackBarRouteDismissObserver`
class CartFeedbackSnackBar {
  CartFeedbackSnackBar._();

  /// Durasi default snackbar keranjang (2,5 detik — dalam rentang 2–3 detik).
  static const Duration defaultDuration = Duration(milliseconds: 2500);

  /// Key opsional pada `MaterialApp.scaffoldMessengerKey` agar observer navigasi
  /// dapat menutup snackbar lintas route secara deterministik.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static ScaffoldMessengerState? _resolveMessenger(BuildContext context) {
    return ScaffoldMessenger.maybeOf(context) ?? messengerKey.currentState;
  }

  /// Menutup snackbar aktif jika sedang tampil.
  static void dismiss([BuildContext? context]) {
    if (context != null) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
    messengerKey.currentState?.hideCurrentSnackBar();
  }

  /// Menampilkan snackbar ringkas ketika produk BERHASIL ditambahkan ke keranjang.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>?
      showAddedToCart(
    BuildContext context, {
    String message = 'Barang ditambahkan ke keranjang',
    VoidCallback? onViewCart,
    Duration duration = defaultDuration,
  }) {
    final messenger = _resolveMessenger(context);
    if (messenger == null) return null;

    final navigator = Navigator.maybeOf(context);
    messenger.clearSnackBars();

    return messenger.showSnackBar(
      SnackBar(
        key: const ValueKey('buyer_cart_added_snackbar'),
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: duration,
        dismissDirection: DismissDirection.horizontal,
        actionOverflowThreshold: 0.65,
        elevation: 4,
        backgroundColor: AppColors.primaryDark,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Lihat Keranjang',
          textColor: Colors.white,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            if (onViewCart != null) {
              onViewCart();
            } else {
              navigator?.pushNamed(AppRouter.cart);
            }
          },
        ),
      ),
    );
  }

  /// Menampilkan snackbar error ringkas ketika penambahan ke keranjang gagal
  /// (misalnya stok habis atau melebihi batas stok).
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? showError(
    BuildContext context,
    String message, {
    Duration duration = defaultDuration,
  }) {
    final messenger = _resolveMessenger(context);
    if (messenger == null) return null;

    messenger.clearSnackBars();

    return messenger.showSnackBar(
      SnackBar(
        key: const ValueKey('buyer_cart_error_snackbar'),
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: duration,
        dismissDirection: DismissDirection.horizontal,
        elevation: 4,
        backgroundColor: AppColors.danger,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan snackbar ajakan masuk yang ringkas dan hilang otomatis
  /// ketika pengguna belum login mencoba menambah produk ke keranjang.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>?
      showAuthRequired(
    BuildContext context, {
    String message = 'Silakan masuk terlebih dahulu untuk belanja.',
    VoidCallback? onLogin,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = _resolveMessenger(context);
    if (messenger == null) return null;

    final navigator = Navigator.maybeOf(context);
    messenger.clearSnackBars();

    return messenger.showSnackBar(
      SnackBar(
        key: const ValueKey('buyer_cart_auth_snackbar'),
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: duration,
        dismissDirection: DismissDirection.horizontal,
        actionOverflowThreshold: 0.5,
        elevation: 4,
        backgroundColor: AppColors.textPrimary,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Text(
          message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        action: SnackBarAction(
          label: 'Masuk',
          textColor: AppColors.secondary,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            if (onLogin != null) {
              onLogin();
            } else {
              navigator?.pushNamed(AppRouter.login);
            }
          },
        ),
      ),
    );
  }
}

/// NavigatorObserver yang memastikan SnackBar tidak pernah tertinggal
/// ketika pengguna berpindah halaman melalui Navigator.
class SnackBarRouteDismissObserver extends NavigatorObserver {
  void _dismissForRouteChange(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    final context = navigator?.context;
    if (context != null) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
    CartFeedbackSnackBar.messengerKey.currentState?.hideCurrentSnackBar();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) {
      _dismissForRouteChange(route);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _dismissForRouteChange(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _dismissForRouteChange(newRoute);
  }
}
