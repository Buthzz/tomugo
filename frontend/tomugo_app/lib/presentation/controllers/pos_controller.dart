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
  String? _lastErrorMessage;

  List<CartItemModel> get cartItems => List.unmodifiable(_cart);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  String? get lastErrorMessage => _lastErrorMessage;

  int get totalCartPrice => _cart.fold(0, (sum, item) => sum + item.subtotal);

  int get totalCartItemCount =>
      _cart.fold(0, (sum, item) => sum + item.quantity);

  String get formattedTotalCartPrice =>
      ProductModel.formatRupiah(totalCartPrice);

  int get todayTotalSales =>
      _transactions.fold(0, (sum, tx) => sum + tx.totalAmount);

  int get todayTransactionCount => _transactions.length;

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

      _transactions.insert(0, tx);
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
    _cart.clear();
    notifyListeners();
    return tx;
  }

  /// Memuat riwayat transaksi dari backend API
  Future<List<TransactionModel>> loadTransactions({String? token}) async {
    _lastErrorMessage = null;
    try {
      final list = await _txRepo.getTransactions(token: token);
      _transactions
        ..clear()
        ..addAll(list);
      notifyListeners();
    } catch (e) {
      _lastErrorMessage = e.toString().replaceFirst('Exception: ', '').trim();
      if (_lastErrorMessage!.isEmpty) {
        _lastErrorMessage = 'Gagal memuat riwayat transaksi dari server.';
      }
      notifyListeners();
    }
    return List.unmodifiable(_transactions);
  }

  /// Reset data transaksi demo
  void resetDemoData() {
    _cart.clear();
    _transactions.clear();
    _initDefaultTransactions();
    notifyListeners();
  }

  /// Data transaksi awal agar dashboard konsisten dengan baseline desain Figma
  void _initDefaultTransactions() {
    _transactions.addAll([
      TransactionModel(
        id: 'TRX-1001',
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        items: const [
          CartItemModel(
            product: ProductModel(
              id: 'PRD-001',
              name: 'Minyak Goreng',
              unit: '1 liter',
              sellingPrice: 18000,
              costPrice: 15000,
              stock: 24,
            ),
            quantity: 2,
          ),
          CartItemModel(
            product: ProductModel(
              id: 'PRD-003',
              name: 'Beras Pulen',
              unit: '5 kg',
              sellingPrice: 72000,
              costPrice: 65000,
              stock: 4,
            ),
            quantity: 1,
          ),
        ],
        totalAmount: 108000,
        paidAmount: 110000,
        changeAmount: 2000,
        cashierName: 'Ibu Ratna',
      ),
      TransactionModel(
        id: 'TRX-1002',
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
        items: const [
          CartItemModel(
            product: ProductModel(
              id: 'PRD-002',
              name: 'Gula Pasir',
              unit: '1 kg',
              sellingPrice: 17000,
              costPrice: 14000,
              stock: 18,
            ),
            quantity: 1,
          ),
        ],
        totalAmount: 17000,
        paidAmount: 20000,
        changeAmount: 3000,
        cashierName: 'Ibu Ratna',
      ),
    ]);
  }
}
