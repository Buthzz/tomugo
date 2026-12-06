import 'package:flutter/foundation.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/transaction_repository.dart';
import 'product_controller.dart';

/// State Controller untuk Kasir (POS) TOMUGO
class PosController extends ChangeNotifier {
  static final PosController _instance = PosController._internal();
  factory PosController() => _instance;

  TransactionRepository _txRepo = TransactionRepositoryImpl();

  PosController._internal();

  /// Memungkinkan injeksi repository untuk pengujian unit atau integrasi API
  void setTransactionRepository(TransactionRepository repo) {
    _txRepo = repo;
  }

  final List<CartItemModel> _cart = [];
  final List<TransactionModel> _transactions = [];
  bool _isLoadingTransactions = false;
  bool _hasLoadedTransactions = false;
  String? _lastErrorMessage;
  int _checkoutRevision = 0;

  List<CartItemModel> get cartItems => List.unmodifiable(_cart);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  bool get isLoadingTransactions => _isLoadingTransactions;
  bool get hasLoadedTransactions => _hasLoadedTransactions;
  String? get lastErrorMessage => _lastErrorMessage;
  int get checkoutRevision => _checkoutRevision;

  int get totalCartPrice => _cart.fold(0, (sum, item) => sum + item.subtotal);

  int get totalCartItemCount =>
      _cart.fold(0, (sum, item) => sum + item.quantity);

  String get formattedTotalCartPrice =>
      ProductModel.formatRupiah(totalCartPrice);

  /// Daftar transaksi POS sah (non-cancelled) yang terjadi pada tanggal hari ini (waktu lokal).
  List<TransactionModel> get todayTransactions {
    final now = DateTime.now();
    return _transactions.where((tx) {
      if (!tx.isRecognizedSale) return false;
      final local = tx.timestamp.toLocal();
      return local.year == now.year &&
          local.month == now.month &&
          local.day == now.day;
    }).toList(growable: false);
  }

  int get todayTotalSales =>
      todayTransactions.fold(0, (sum, tx) => sum + tx.totalAmount);

  int get todayTransactionCount => todayTransactions.length;

  // BACKEND TODO (Fajar / @hexfjr) [BE-08]:
  // `GET /api/v1/transactions` (`transaction_repo.go:294-315`) saat ini belum
  // menyertakan array `items` atau `total_items_count` pada daftar transaksi,
  // dan belum tersedia endpoint ringkasan harian khusus Kasir
  // (`GET /api/v1/transactions/summary?date=YYYY-MM-DD`) tanpa HPP/laba.
  // Nilai `todayItemsSold` di bawah dihitung dari item yang tersedia pada
  // transaksi yang termuat di klien tanpa angka dummy.
  int get todayItemsSold => todayTransactions.fold(
        0,
        (sum, tx) => sum + tx.items.fold(0, (s, item) => s + item.quantity),
      );

  String get formattedTodayTotalSales =>
      ProductModel.formatRupiah(todayTotalSales);

  /// Tambah produk ke keranjang kasir
  bool addToCart(ProductModel product) {
    if (product.isOutOfStock) return false;

    final index = _cart.indexWhere((item) => item.product.id == product.id);
    final currentQty = index != -1 ? _cart[index].quantity : 0;

    // Periksa ketersediaan stok
    final latestProduct =
        ProductController().getProductById(product.id) ?? product;
    if (currentQty >= latestProduct.stock) {
      return false; // Stok tidak mencukupi
    }

    if (index != -1) {
      _cart[index] = _cart[index].copyWith(quantity: currentQty + 1);
    } else {
      _cart.add(CartItemModel(product: latestProduct, quantity: 1));
    }

    notifyListeners();
    return true;
  }

  /// Ubah kuantitas produk dalam keranjang (+1 atau -1)
  bool updateQuantity(String productId, int delta) {
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index == -1) return false;

    final currentItem = _cart[index];
    final newQty = currentItem.quantity + delta;

    if (newQty <= 0) {
      _cart.removeAt(index);
      notifyListeners();
      return true;
    }

    // Periksa stok jika menambah
    if (delta > 0) {
      final latestProduct =
          ProductController().getProductById(productId) ?? currentItem.product;
      if (newQty > latestProduct.stock) {
        return false;
      }
    }

    _cart[index] = currentItem.copyWith(quantity: newQty);
    notifyListeners();
    return true;
  }

  /// Hapus produk dari keranjang
  void removeFromCart(String productId) {
    _cart.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  /// Kosongkan keranjang kasir
  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  /// Selesaikan transaksi pembayaran kasir terhubung ke Backend API (TMG-38, TMG-39)
  Future<TransactionModel?> checkoutOnline({
    required int paidAmount,
    String? token,
    String cashierName = 'Kasir Toko',
    String paymentMethod = 'cash',
  }) async {
    _lastErrorMessage = null;
    if (_cart.isEmpty || paidAmount < totalCartPrice) {
      _lastErrorMessage = _cart.isEmpty
          ? 'Keranjang kasir masih kosong.'
          : 'Nominal pembayaran kurang dari total belanja.';
      return null;
    }

    final hasRemoteToken = token != null && token.trim().isNotEmpty;
    try {
      final tx = await _txRepo.createTransaction(
        items: List.unmodifiable(_cart),
        paidAmount: paidAmount,
        paymentMethod: paymentMethod,
        token: token,
      );

      final productController = ProductController();
      for (final item in _cart) {
        productController.reduceStock(item.product.id, item.quantity);
      }

      _transactions.removeWhere((existing) => existing.id == tx.id);
      _transactions.insert(0, tx);
      _hasLoadedTransactions = true;
      _checkoutRevision++;
      _cart.clear();
      notifyListeners();
      return tx;
    } catch (e) {
      if (hasRemoteToken) {
        _lastErrorMessage = e.toString().replaceFirst('Exception: ', '').trim();
        if (_lastErrorMessage!.isEmpty) {
          _lastErrorMessage = 'Gagal memproses transaksi kasir ke server.';
        }
        notifyListeners();
        return null;
      }
      return checkout(
        paidAmount: paidAmount,
        cashierName: cashierName,
        paymentMethod: paymentMethod,
      );
    }
  }

  /// Selesaikan transaksi pembayaran kasir
  TransactionModel? checkout({
    required int paidAmount,
    String cashierName = 'Kasir Toko',
    String paymentMethod = 'cash',
  }) {
    if (_cart.isEmpty) return null;
    if (paidAmount < totalCartPrice) return null;

    final productController = ProductController();

    // Validasi stok seluruh item sebelum memotong
    for (final item in _cart) {
      final p = productController.getProductById(item.product.id);
      if (p == null || p.stock < item.quantity) {
        return null; // Ada barang yang stoknya kurang
      }
    }

    // Potong stok produk di ProductController
    for (final item in _cart) {
      productController.reduceStock(item.product.id, item.quantity);
    }

    // Buat nota transaksi
    final total = totalCartPrice;
    final change = paidAmount - total;
    final tx = TransactionModel(
      id: 'TRX-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
      timestamp: DateTime.now(),
      items: List.from(_cart),
      totalAmount: total,
      paidAmount: paidAmount,
      changeAmount: change,
      cashierName: cashierName,
      paymentMethod: paymentMethod,
    );

    _transactions.insert(0, tx);
    _checkoutRevision++;
    _cart.clear();
    notifyListeners();
    return tx;
  }

  /// Mengambil detail lengkap nota transaksi (termasuk daftar item) dari backend API.
  Future<TransactionModel> getTransactionDetail(
    TransactionModel tx, {
    String? token,
  }) async {
    if (tx.items.isNotEmpty || token == null || token.trim().isEmpty) {
      return tx;
    }

    final lookupKey = (tx.backendId != null && tx.backendId!.trim().isNotEmpty)
        ? tx.backendId!.trim()
        : tx.id.trim();
    if (lookupKey.isEmpty) return tx;

    try {
      final detailed = await _txRepo.getTransactionById(
        lookupKey,
        token: token,
      );
      if (detailed != null) {
        final idx = _transactions.indexWhere((e) => e.id == tx.id);
        if (idx != -1) {
          _transactions[idx] = detailed;
          notifyListeners();
        }
        return detailed;
      }
    } catch (_) {
      // Tetap tampilkan ringkasan transaksi yang tersedia jika detail gagal dimuat.
    }
    return tx;
  }

  /// Memuat riwayat transaksi dari backend API dengan paginasi aman untuk transaksi hari ini.
  Future<List<TransactionModel>> loadTransactions({
    String? token,
    int limit = 100,
    int maxPages = 5,
  }) async {
    _isLoadingTransactions = true;
    _lastErrorMessage = null;
    notifyListeners();
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final seen = <String>{};
      final fetched = <TransactionModel>[];

      for (int page = 1; page <= maxPages; page++) {
        final list = await _txRepo.getTransactions(
          page: page,
          limit: limit,
          token: token,
        );
        int addedInPage = 0;
        for (final tx in list) {
          if (seen.add(tx.id)) {
            fetched.add(tx);
            addedInPage++;
          }
        }

        if (list.length < limit || addedInPage == 0) {
          break;
        }

        // Hentikan paginasi bila transaksi terakhir pada halaman ini sudah lebih lama dari hari ini.
        final oldestInPage = list.last.timestamp.toLocal();
        if (oldestInPage.isBefore(todayStart)) {
          break;
        }
      }

      _transactions
        ..clear()
        ..addAll(fetched);
      _hasLoadedTransactions = true;
    } catch (e) {
      _lastErrorMessage = e.toString().replaceFirst('Exception: ', '').trim();
      if (_lastErrorMessage!.isEmpty) {
        _lastErrorMessage = 'Gagal memuat riwayat transaksi dari server.';
      }
    } finally {
      _isLoadingTransactions = false;
      notifyListeners();
    }
    return List.unmodifiable(_transactions);
  }

  /// Membersihkan state keranjang dan cache transaksi lokal (tanpa menyuntikkan data dummy).
  void resetDemoData() {
    _cart.clear();
    _transactions.clear();
    _hasLoadedTransactions = false;
    _lastErrorMessage = null;
    notifyListeners();
  }
}
