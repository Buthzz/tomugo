import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/errors/app_exception.dart';
import '../../data/datasources/local/auth_local_datasource.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/order_model.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/order_repository_impl.dart';
import '../../domain/repositories/order_repository.dart';
import 'auth_controller.dart';
import 'product_controller.dart';

enum AddToCartStatus {
  success,
  unauthenticated,
  outOfStock,
  exceedsStock,
  invalidProduct,
}

class AddToCartResult {
  final AddToCartStatus status;
  final String message;
  final int currentQuantity;

  const AddToCartResult({
    required this.status,
    required this.message,
    this.currentQuantity = 0,
  });

  bool get isSuccess => status == AddToCartStatus.success;
}

/// Controller reaktif tunggal (Single Source of Truth) untuk Keranjang Belanja Pembeli
/// Menegakkan isolasi data antar-pengguna dan sinkronisasi stok atomik (TMG-54 / TMG-56).
class CartController extends ChangeNotifier {
  static final CartController _instance = CartController._internal();

  factory CartController({
    OrderRepository? orderRepository,
    ProductController? productController,
    AuthController? authController,
  }) {
    if (orderRepository != null) {
      _instance._orderRepository = orderRepository;
    }
    if (productController != null) {
      _instance._productController = productController;
    }
    if (authController != null) {
      _instance._authController = authController;
    }
    return _instance;
  }

  CartController._internal()
      : _orderRepository = OrderRepositoryImpl(),
        _productController = ProductController(),
        _authController = AuthController() {
    _lastAuthenticatedUserId = _resolveAuthenticatedUserId();
    _authController.addListener(_onAuthChanged);
  }

  static const String guestCartUserId = '__guest_local__';

  OrderRepository _orderRepository;
  ProductController _productController;
  AuthController _authController;
  final AuthLocalDataSource _localDataSource = AuthLocalDataSource();
  String? _lastAuthenticatedUserId;

  /// Penyimpanan keranjang belanja terisolasi berbasis user ID
  /// (`__guest_local__` khusus keranjang lokal Guest sebelum Login Gate checkout).
  final Map<String, List<CartItemModel>> _userCarts = {};
  final Set<String> _hydratedUserCarts = {};
  final Set<String> _persistedInCurrentRun = {};
  final Map<String, Future<void>> _activeRestores = {};

  String? _resolveAuthenticatedUserId() {
    if (!_authController.isAuthenticated ||
        _authController.currentUser == null) {
      return null;
    }
    final id = _authController.currentUser!.id.trim();
    return id.isEmpty ? null : id;
  }

  void _onAuthChanged() {
    final currentAuthId = _resolveAuthenticatedUserId();
    if (currentAuthId == _lastAuthenticatedUserId) return;
    _lastAuthenticatedUserId = currentAuthId;

    if (currentAuthId != null && _authController.userRole != UserRole.cashier) {
      mergeGuestCartToActiveUser(notify: false);
      if (_localDataSource.isEnabled) {
        unawaited(restoreFromStorage());
      }
    }
    notifyListeners();
  }

  Future<void> _persistChain = Future<void>.value();

  void _persistCart(String uid) {
    if (uid.trim().isEmpty) return;
    _persistedInCurrentRun.add(uid);
    final list = List<CartItemModel>.from(_userCarts[uid] ?? const []);
    _persistChain = _persistChain.then(
      (_) => _localDataSource.saveCartItems(userId: uid, items: list),
    );
    unawaited(_persistChain);
  }

  /// Memulihkan keranjang tersimpan milik pengguna aktif (atau keranjang lokal Guest) saat app restart.
  Future<void> restoreFromStorage() async {
    final uid = activeUserId;
    if (uid.trim().isEmpty) return;

    final inFlight = _activeRestores[uid];
    if (inFlight != null) {
      return inFlight;
    }

    final future = _restoreFromStorageInternal(uid);
    _activeRestores[uid] = future;
    try {
      await future;
    } finally {
      if (identical(_activeRestores[uid], future)) {
        _activeRestores.remove(uid);
      }
    }
  }

  Future<void> _restoreFromStorageInternal(String uid) async {
    var changed = false;
    if (!_hydratedUserCarts.contains(uid)) {
      _hydratedUserCarts.add(uid);
      final items = await _localDataSource.loadCartItems(uid);
      if (items.isNotEmpty) {
        _mergeItemsIntoBucket(uid, items);
        _persistCart(uid);
        changed = true;
      }
    }

    if (_authController.isAuthenticated &&
        _authController.userRole != UserRole.cashier &&
        !_persistedInCurrentRun.contains(guestCartUserId)) {
      final persistedGuest =
          await _localDataSource.loadCartItems(guestCartUserId);
      if (persistedGuest.isNotEmpty) {
        _mergeItemsIntoBucket(uid, persistedGuest);
        _persistedInCurrentRun.add(guestCartUserId);
        await _localDataSource.saveCartItems(
          userId: guestCartUserId,
          items: const [],
        );
        _persistCart(uid);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void _mergeItemsIntoBucket(String targetUid, List<CartItemModel> incoming) {
    final bucket = _userCarts.putIfAbsent(targetUid, () => []);
    for (final item in incoming) {
      final currentProd = _productController.allProducts.firstWhere(
        (p) => p.id == item.product.id,
        orElse: () => item.product,
      );
      if (currentProd.stock <= 0) continue;
      final existingIdx = bucket
          .indexWhere((existing) => existing.product.id == currentProd.id);
      if (existingIdx >= 0) {
        final combined = bucket[existingIdx].quantity + item.quantity;
        final capped =
            combined > currentProd.stock ? currentProd.stock : combined;
        bucket[existingIdx] = bucket[existingIdx].copyWith(
          product: currentProd,
          quantity: capped,
        );
      } else {
        final capped = item.quantity > currentProd.stock
            ? currentProd.stock
            : item.quantity;
        if (capped > 0) {
          bucket.add(CartItemModel(product: currentProd, quantity: capped));
        }
      }
    }
  }

  /// Memindahkan item keranjang lokal Guest ke akun Pembeli setelah Login Gate berhasil.
  void mergeGuestCartToActiveUser({bool notify = true}) {
    final uid = _resolveAuthenticatedUserId();
    if (uid == null || _authController.userRole == UserRole.cashier) return;
    final guestItems = _userCarts.remove(guestCartUserId);
    if (guestItems == null || guestItems.isEmpty) {
      unawaited(
        _localDataSource.saveCartItems(
          userId: guestCartUserId,
          items: const [],
        ),
      );
      return;
    }
    _mergeItemsIntoBucket(uid, guestItems);
    _persistCart(uid);
    unawaited(
      _localDataSource.saveCartItems(
        userId: guestCartUserId,
        items: const [],
      ),
    );
    if (notify) notifyListeners();
  }

  bool _isCheckingOut = false;
  String? _errorMessage;
  OrderModel? _lastCreatedOrder;

  // Getters
  bool get isCheckingOut => _isCheckingOut;
  String? get errorMessage => _errorMessage;
  OrderModel? get lastCreatedOrder => _lastCreatedOrder;
  OrderRepository get orderRepository => _orderRepository;

  void setOrderRepository(OrderRepository repo) {
    _orderRepository = repo;
    notifyListeners();
  }

  void setProductController(ProductController controller) {
    _productController = controller;
    notifyListeners();
  }

  void setAuthController(AuthController controller) {
    if (!identical(_authController, controller)) {
      _authController.removeListener(_onAuthChanged);
      _authController = controller;
      _authController.addListener(_onAuthChanged);
    }
    _lastAuthenticatedUserId = _resolveAuthenticatedUserId();
    notifyListeners();
  }

  /// User ID aktif dari sesi autentikasi, atau keranjang lokal Guest sebelum login.
  String get activeUserId => _resolveAuthenticatedUserId() ?? guestCartUserId;

  /// Daftar item keranjang khusus untuk pengguna yang sedang aktif
  List<CartItemModel> get items {
    final uid = activeUserId;
    if (uid.isEmpty) return const [];
    return List.unmodifiable(_userCarts[uid] ?? []);
  }

  /// Total kuantitas seluruh item di keranjang aktif
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// Total belanja dalam integer Rupiah
  int get totalAmount => items.fold(0, (sum, item) => sum + item.subtotal);

  /// Format Rupiah baku untuk total belanja
  String get formattedTotalAmount => ProductModel.formatRupiah(totalAmount);

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;

  /// Memeriksa kuantitas produk tertentu di keranjang pengguna
  int getQuantityForProduct(String productId) {
    final uid = activeUserId;
    if (uid.isEmpty) return 0;
    final list = _userCarts[uid] ?? [];
    final match = list.where((item) => item.product.id == productId);
    return match.isEmpty ? 0 : match.first.quantity;
  }

  bool isInCart(String productId) => getQuantityForProduct(productId) > 0;

  /// Tambah produk ke keranjang belanja lokal (Guest maupun Pembeli terautentikasi)
  AddToCartResult addToCart(ProductModel product, {int quantity = 1}) {
    if (product.id.trim().isEmpty) {
      return const AddToCartResult(
        status: AddToCartStatus.invalidProduct,
        message:
            'Produk tidak memiliki identitas yang valid. Muat ulang katalog sebelum melanjutkan.',
      );
    }

    if (_productController.isFromApi &&
        ProductModel.isLocalMockId(product.id)) {
      return AddToCartResult(
        status: AddToCartStatus.invalidProduct,
        message:
            '${product.name} belum tersinkronisasi dengan katalog server. Muat ulang katalog sebelum menambahkan ke keranjang.',
      );
    }

    // Ambil data stok terkini dari ProductController berdasarkan exact ID
    final currentProduct = _productController.allProducts.firstWhere(
      (p) => p.id == product.id,
      orElse: () => product,
    );

    if (currentProduct.isOutOfStock || currentProduct.stock <= 0) {
      return const AddToCartResult(
        status: AddToCartStatus.outOfStock,
        message: 'Maaf, stok produk ini sedang habis.',
      );
    }

    final uid = activeUserId;
    _userCarts.putIfAbsent(uid, () => []);
    final cartList = _userCarts[uid]!;

    final existingIndex =
        cartList.indexWhere((i) => i.product.id == currentProduct.id);

    if (existingIndex >= 0) {
      final existingItem = cartList[existingIndex];
      final targetQty = existingItem.quantity + quantity;

      if (existingItem.quantity >= currentProduct.stock) {
        return AddToCartResult(
          status: AddToCartStatus.exceedsStock,
          message:
              'Kuantitas keranjang telah mencapai batas stok maksimal (${currentProduct.stock}).',
          currentQuantity: existingItem.quantity,
        );
      }

      final safeQty =
          targetQty > currentProduct.stock ? currentProduct.stock : targetQty;
      cartList[existingIndex] = existingItem.copyWith(
        product: currentProduct,
        quantity: safeQty,
      );

      _persistCart(uid);
      notifyListeners();

      if (targetQty > currentProduct.stock) {
        return AddToCartResult(
          status: AddToCartStatus.exceedsStock,
          message:
              'Kuantitas disesuaikan dengan sisa stok (${currentProduct.stock}).',
          currentQuantity: safeQty,
        );
      }

      return AddToCartResult(
        status: AddToCartStatus.success,
        message: 'Berhasil menambahkan barang ke keranjang.',
        currentQuantity: safeQty,
      );
    } else {
      final safeQty =
          quantity > currentProduct.stock ? currentProduct.stock : quantity;
      cartList.add(CartItemModel(
        product: currentProduct,
        quantity: safeQty,
      ));

      _persistCart(uid);
      notifyListeners();

      if (quantity > currentProduct.stock) {
        return AddToCartResult(
          status: AddToCartStatus.exceedsStock,
          message:
              'Kuantitas disesuaikan dengan sisa stok (${currentProduct.stock}).',
          currentQuantity: safeQty,
        );
      }

      return AddToCartResult(
        status: AddToCartStatus.success,
        message: 'Berhasil menambahkan barang ke keranjang.',
        currentQuantity: safeQty,
      );
    }
  }

  /// Perbarui kuantitas item di keranjang
  bool updateQuantity(String productId, int newQuantity) {
    final uid = activeUserId;
    if (uid.isEmpty) return false;

    final cartList = _userCarts[uid];
    if (cartList == null) return false;

    final index = cartList.indexWhere((i) => i.product.id == productId);
    if (index == -1) return false;

    if (newQuantity <= 0) {
      cartList.removeAt(index);
      _persistCart(uid);
      notifyListeners();
      return true;
    }

    final currentProduct = _productController.allProducts.firstWhere(
      (p) => p.id == productId,
      orElse: () => cartList[index].product,
    );

    if (newQuantity > currentProduct.stock) {
      cartList[index] = cartList[index].copyWith(
        product: currentProduct,
        quantity: currentProduct.stock,
      );
      _persistCart(uid);
      notifyListeners();
      return false; // Ditahan pada batas maksimal
    }

    cartList[index] = cartList[index].copyWith(
      product: currentProduct,
      quantity: newQuantity,
    );
    _persistCart(uid);
    notifyListeners();
    return true;
  }

  /// Tambah 1 kuantitas item
  bool incrementQuantity(String productId) {
    final currentQty = getQuantityForProduct(productId);
    return updateQuantity(productId, currentQty + 1);
  }

  /// Kurangi 1 kuantitas item (hapus jika sisa 0)
  void decrementQuantity(String productId) {
    final currentQty = getQuantityForProduct(productId);
    updateQuantity(productId, currentQty - 1);
  }

  /// Hapus satu item dari keranjang
  void removeItem(String productId) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    _userCarts[uid]?.removeWhere((i) => i.product.id == productId);
    _persistCart(uid);
    notifyListeners();
  }

  /// Kosongkan keranjang belanja pengguna aktif
  void clearCart() {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    _userCarts[uid]?.clear();
    _persistCart(uid);
    notifyListeners();
  }

  /// Bersihkan state transien checkout/order saat pergantian peran tanpa
  /// menghapus bucket keranjang terisolasi milik masing-masing pengguna.
  void clearTransientState() {
    _isCheckingOut = false;
    _errorMessage = null;
    _lastCreatedOrder = null;
    _lastAuthenticatedUserId = _resolveAuthenticatedUserId();
    notifyListeners();
  }

  /// Bersihkan seluruh data memori keranjang (untuk teardown pengujian)
  void clearAll() {
    _userCarts.clear();
    _hydratedUserCarts.clear();
    _persistedInCurrentRun.clear();
    _activeRestores.clear();
    _persistChain = Future<void>.value();
    _isCheckingOut = false;
    _errorMessage = null;
    _lastCreatedOrder = null;
    _lastAuthenticatedUserId = _resolveAuthenticatedUserId();
    notifyListeners();
  }

  static const Set<String> _supportedDeliveryTypes = {
    'pickup',
    'store_delivery',
    'courier',
  };

  static final RegExp _productNotFoundIdPattern = RegExp(
    r'produk dengan ID\s+([0-9a-fA-F-]+|[^\s]+)\s+tidak ditemukan',
    caseSensitive: false,
  );
  static final RegExp _rawUuidPattern = RegExp(
    r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
  );

  /// Menerjemahkan error mentah server/UUID menjadi pesan ramah pengguna berbahasa Indonesia
  /// tanpa mengekspos UUID atau stack trace mentah, menggunakan nama produk sah di keranjang.
  static String formatCheckoutError(
    Object error,
    List<CartItemModel> cartItems,
  ) {
    if (error is NetworkException) {
      return error.message;
    }

    if (error is ServerException) {
      return 'Pesanan belum dapat diproses karena gangguan server. Silakan coba lagi beberapa saat.';
    }

    final raw = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('ClientException: ', '')
        .trim();

    final notFoundMatch = _productNotFoundIdPattern.firstMatch(raw);
    if (notFoundMatch != null) {
      final missingId = (notFoundMatch.group(1) ?? '').trim().toLowerCase();
      for (final item in cartItems) {
        if (item.product.id.trim().toLowerCase() == missingId) {
          return '${item.product.name} tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.';
        }
      }
      return 'Salah satu produk di keranjang tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.';
    }

    final lower = raw.toLowerCase();
    if (error is ClientException &&
        error.statusCode == 404 &&
        (lower.contains('produk') || lower.contains('product'))) {
      return 'Salah satu produk di keranjang tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.';
    }

    if (lower.contains('product_id') &&
        (lower.contains('uuid') ||
            lower.contains('valid') ||
            lower.contains('invalid'))) {
      return 'Salah satu produk di keranjang belum tersinkronisasi dengan katalog server. Perbarui keranjang sebelum melanjutkan.';
    }

    if (_rawUuidPattern.hasMatch(raw)) {
      return 'Pesanan tidak dapat diproses karena data produk di keranjang perlu diperbarui. Periksa kembali keranjang Anda.';
    }

    if (raw.isEmpty) {
      return 'Pesanan belum dapat diproses. Silakan coba lagi.';
    }

    return raw;
  }

  /// Proses Checkout Keranjang Belanja Menjadi Pesanan (TMG-54 / TMG-75 / TMG-88)
  Future<OrderModel> checkout({
    required String deliveryType, // 'pickup', 'store_delivery', 'courier'
    required String shippingAddress,
    int shippingCost = 0,
    int discount = 0,
    int otherFee = 0,
    String? courierCode,
    String? courierServiceCode,
    String? destinationPostalCode,
    String? destinationDistrict,
    double? destinationLatitude,
    double? destinationLongitude,
    String? rateQuoteId,
    String? paymentMethod = 'qris',
    String? notes,
    String? buyerName,
    String? buyerPhone,
  }) async {
    _errorMessage = null;

    if (!_authController.isAuthenticated) {
      const msg = 'Pengguna belum masuk. Silakan masuk terlebih dahulu.';
      _errorMessage = msg;
      notifyListeners();
      throw Exception(msg);
    }

    final isLiveOrderApi = _orderRepository is OrderRepositoryImpl &&
        !(_orderRepository as OrderRepositoryImpl).useFakeOnly;

    if (isLiveOrderApi &&
        (_authController.accessToken == null ||
            _authController.accessToken!.trim().isEmpty)) {
      const msg =
          'Sesi login Anda tidak valid atau kedaluwarsa. Silakan masuk ulang.';
      _errorMessage = msg;
      notifyListeners();
      throw const ClientException(message: msg, statusCode: 401);
    }

    if (!_supportedDeliveryTypes.contains(deliveryType)) {
      const msg =
          'Metode pengiriman tidak valid. Silakan pilih metode pengiriman yang tersedia.';
      _errorMessage = msg;
      notifyListeners();
      throw Exception(msg);
    }

    final uid = activeUserId;
    final currentItems = List<CartItemModel>.from(_userCarts[uid] ?? []);

    if (currentItems.isEmpty) {
      const msg = 'Keranjang belanja masih kosong.';
      _errorMessage = msg;
      notifyListeners();
      throw Exception(msg);
    }

    if (isLiveOrderApi) {
      for (final item in currentItems) {
        final rawId = item.product.id.trim();
        if (!ProductModel.isValidBackendUuid(rawId) ||
            ProductModel.isLocalMockId(rawId)) {
          final msg =
              '${item.product.name} belum tersinkronisasi dengan katalog server. Muat ulang katalog dan perbarui keranjang sebelum melanjutkan.';
          _errorMessage = msg;
          notifyListeners();
          throw ClientException(message: msg, statusCode: 400);
        }
      }
    }

    final user = _authController.currentUser!;
    final resolvedName = (buyerName != null && buyerName.trim().isNotEmpty)
        ? buyerName.trim()
        : user.name.trim();
    final resolvedPhone = (buyerPhone != null && buyerPhone.trim().isNotEmpty)
        ? buyerPhone.trim()
        : (user.phoneNumber?.trim() ?? '');

    final digits = resolvedPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.length < 10 || digits.length > 15) {
      const msg =
          'Nomor telepon / WhatsApp aktif wajib diisi dengan benar (10-15 digit) sebelum checkout.';
      _errorMessage = msg;
      notifyListeners();
      throw Exception(msg);
    }

    if (deliveryType != 'pickup') {
      if (shippingAddress.trim().isEmpty) {
        const msg = 'Alamat pengantaran wajib diisi.';
        _errorMessage = msg;
        notifyListeners();
        throw Exception(msg);
      }
    }

    // Mencegah submit ganda saat tombol ditekan berulang
    if (_isCheckingOut) {
      throw Exception('Proses pesanan sedang berlangsung. Mohon tunggu.');
    }

    _isCheckingOut = true;
    notifyListeners();

    try {
      if (isLiveOrderApi) {
        await _productController.fetchCatalogProducts(forceRefresh: true);
      }

      final syncedItems = <CartItemModel>[];
      final bucket = _userCarts[uid];
      var cartSnapshotChanged = false;

      for (final item in currentItems) {
        ProductModel resolvedProd;
        if (isLiveOrderApi && _productController.isFromApi) {
          final liveProd =
              _productController.findLiveProductById(item.product.id);
          if (liveProd == null) {
            throw ClientException(
              statusCode: 404,
              message:
                  '${item.product.name} tidak tersedia lagi. Perbarui keranjang sebelum melanjutkan.',
            );
          }
          resolvedProd = liveProd;
        } else {
          resolvedProd = _productController.allProducts.firstWhere(
            (p) => p.id == item.product.id,
            orElse: () => item.product,
          );
        }

        if (bucket != null) {
          final idx = bucket.indexWhere((b) => b.product.id == item.product.id);
          if (idx >= 0 &&
              (bucket[idx].product.sellingPrice != resolvedProd.sellingPrice ||
                  bucket[idx].product.stock != resolvedProd.stock ||
                  bucket[idx].product.name != resolvedProd.name)) {
            bucket[idx] = bucket[idx].copyWith(product: resolvedProd);
            cartSnapshotChanged = true;
          }
        }

        if (item.quantity <= 0 ||
            resolvedProd.isOutOfStock ||
            item.quantity > resolvedProd.stock) {
          final msg = isLiveOrderApi
              ? 'Stok ${resolvedProd.name} tidak mencukupi (tersisa ${resolvedProd.stock}). Perbarui keranjang sebelum melanjutkan.'
              : 'Stok produk ${resolvedProd.name} tidak mencukupi (sisa ${resolvedProd.stock}).';
          throw ClientException(statusCode: 400, message: msg);
        }

        syncedItems.add(item.copyWith(product: resolvedProd));
      }

      if (cartSnapshotChanged) {
        _persistCart(uid);
      }

      final subtotal = syncedItems.fold(0, (sum, i) => sum + i.subtotal);
      final rawTotal = subtotal - discount + otherFee + shippingCost;
      final total = rawTotal < 0 ? 0 : rawTotal;
      final idempotencyKey =
          'idemp-$uid-${DateTime.now().millisecondsSinceEpoch}';

      final order = await _orderRepository.createOrder(
        buyerId: uid,
        buyerName: resolvedName,
        buyerPhone: resolvedPhone,
        deliveryType: deliveryType,
        shippingAddress: shippingAddress,
        items: syncedItems,
        subtotal: subtotal,
        shippingCost: shippingCost,
        totalAmount: total,
        discount: discount,
        otherFee: otherFee,
        courierCode: courierCode,
        courierServiceCode: courierServiceCode,
        destinationPostalCode: destinationPostalCode,
        destinationDistrict: destinationDistrict,
        destinationLatitude: destinationLatitude,
        destinationLongitude: destinationLongitude,
        rateQuoteId: rateQuoteId,
        paymentMethod: paymentMethod,
        notes: notes,
        idempotencyKey: idempotencyKey,
        token: _authController.accessToken,
      );

      // Pengurangan stok otomatis di sisi client (menjaga konsistensi data)
      for (final item in syncedItems) {
        _productController.reduceStock(item.product.id, item.quantity);
      }

      // Kosongkan keranjang belanja hanya jika pesanan benar-benar berhasil dibuat
      _userCarts[uid]?.clear();
      _persistCart(uid);
      _lastCreatedOrder = order;
      _isCheckingOut = false;
      notifyListeners();

      return order;
    } catch (e) {
      _isCheckingOut = false;
      final friendlyMessage = formatCheckoutError(e, currentItems);
      _errorMessage = friendlyMessage;
      notifyListeners();
      if (e is ClientException) {
        throw ClientException(
          message: friendlyMessage,
          statusCode: e.statusCode,
        );
      }
      if (e is ServerException) {
        throw ServerException(
          message: friendlyMessage,
          statusCode: e.statusCode,
        );
      }
      if (e is NetworkException) {
        rethrow;
      }
      throw Exception(friendlyMessage);
    }
  }

  /// Memperbarui status pesanan aktif oleh Kasir/Owner/Sistem (TMG-59)
  Future<OrderModel?> updateOrderStatus(
    String orderId,
    OrderStatus newStatus, {
    String? notes,
  }) async {
    final updated = await _orderRepository.updateOrderStatus(
      orderId: orderId,
      status: newStatus,
      notes: notes,
      token: _authController.accessToken,
    );
    if (updated != null && _lastCreatedOrder?.id == orderId) {
      _lastCreatedOrder = updated;
    }
    if (updated != null && newStatus == OrderStatus.cancelled) {
      unawaited(_productController.fetchCatalogProducts(forceRefresh: true));
    }
    notifyListeners();
    return updated;
  }

  /// Mencatat atau mengubah nomor resi pengiriman kurir oleh Kasir/Owner (TMG-77, TMG-78)
  Future<OrderModel?> updateOrderWaybill({
    required String orderId,
    required String waybillNumber,
    String? courierName,
    String? courierCode,
    String? notes,
  }) async {
    final updated = await _orderRepository.updateOrderWaybill(
      orderId: orderId,
      waybillNumber: waybillNumber,
      courierName: courierName,
      courierCode: courierCode,
      notes: notes,
      token: _authController.accessToken,
    );
    if (updated != null && _lastCreatedOrder?.id == orderId) {
      _lastCreatedOrder = updated;
    }
    notifyListeners();
    return updated;
  }

  /// Mengambil daftar riwayat pesanan pembeli aktif
  Future<List<OrderModel>> getBuyerOrders() async {
    final uid = activeUserId;
    if (uid.isEmpty) return const [];
    return _orderRepository.getOrders(
      buyerId: uid,
      token: _authController.accessToken,
    );
  }

  /// Mengambil daftar pesanan toko bagi Kasir & Owner (TMG-59)
  Future<List<OrderModel>> getStoreOrders({
    String? status,
    String? deliveryType,
    bool? deliveryOnly,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    return _orderRepository.getStoreOrders(
      status: status,
      deliveryType: deliveryType,
      deliveryOnly: deliveryOnly,
      search: search,
      page: page,
      limit: limit,
      token: _authController.accessToken,
    );
  }

  /// Mengambil detail pesanan tunggal berdasarkan ID pesanan
  Future<OrderModel?> getOrderById(String orderId) async {
    return _orderRepository.getOrderById(
      orderId,
      token: _authController.accessToken,
    );
  }

  /// Mem-booking kurir dan menerbitkan nomor resi Biteship pasca-pembayaran lunas oleh Kasir/Owner.
  Future<OrderModel?> bookCourierShipment({
    required String orderId,
    String? courierCode,
    String? courierServiceCode,
    String? notes,
  }) async {
    final repo = _orderRepository;
    if (repo is! OrderRepositoryImpl) {
      throw Exception(
          'Booking resi Biteship hanya tersedia pada mode server live.');
    }
    final updated = await repo.bookCourierShipment(
      orderId: orderId,
      courierCode: courierCode,
      courierServiceCode: courierServiceCode,
      notes: notes,
      token: _authController.accessToken,
    );
    if (updated != null && _lastCreatedOrder?.id == orderId) {
      _lastCreatedOrder = updated;
    }
    notifyListeners();
    return updated;
  }
}
