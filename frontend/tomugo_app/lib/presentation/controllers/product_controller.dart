import 'package:flutter/foundation.dart';
import '../../data/models/product_model.dart';

enum ProductStockFilter { all, lowStock, outOfStock }

/// State Controller untuk mengelola data produk & stok Tomugo (PPL-05)
class ProductController extends ChangeNotifier {
  static final ProductController _instance = ProductController._internal();
  factory ProductController() => _instance;

  ProductController._internal() {
    _initDefaultProducts();
  }

  final List<ProductModel> _products = [];
  String _searchQuery = '';
  ProductStockFilter _currentFilter = ProductStockFilter.all;

  List<ProductModel> get allProducts => List.unmodifiable(_products);
  String get searchQuery => _searchQuery;
  ProductStockFilter get currentFilter => _currentFilter;

  int get totalProductCount => _products.length;
  int get lowStockCount => _products.where((p) => p.isLowStock).length;
  int get outOfStockCount => _products.where((p) => p.isOutOfStock).length;

  /// Daftar produk yang sudah difilter dan dicari
  List<ProductModel> get filteredProducts {
    return _products.where((product) {
      // Filter kategori stok
      final matchesFilter = switch (_currentFilter) {
        ProductStockFilter.all => true,
        ProductStockFilter.lowStock => product.isLowStock,
        ProductStockFilter.outOfStock => product.isOutOfStock,
      };

      if (!matchesFilter) return false;

      // Filter pencarian teks
      if (_searchQuery.trim().isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      return product.name.toLowerCase().contains(query) ||
          product.unit.toLowerCase().contains(query);
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  void setFilter(ProductStockFilter filter) {
    _currentFilter = filter;
    notifyListeners();
  }

  /// Tambah barang baru
  void addProduct(ProductModel product) {
    _products.insert(0, product);
    notifyListeners();
  }

  /// Ubah data barang
  void updateProduct(ProductModel updatedProduct) {
    final index = _products.indexWhere((p) => p.id == updatedProduct.id);
    if (index != -1) {
      _products[index] = updatedProduct;
      notifyListeners();
    }
  }

  /// Hapus barang
  void deleteProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  /// Ambil produk berdasarkan ID
  ProductModel? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Kurangi stok barang saat transaksi kasir berhasil diselesaikan
  bool reduceStock(String id, int quantity) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) return false;

    final current = _products[index];
    if (current.stock < quantity) return false;

    _products[index] = current.copyWith(stock: current.stock - quantity);
    notifyListeners();
    return true;
  }

  /// Reset data demo ke kondisi awal
  void resetDefaultProducts() {
    _products.clear();
    _initDefaultProducts();
    _searchQuery = '';
    _currentFilter = ProductStockFilter.all;
    notifyListeners();
  }

  /// Data awal sesuai mockups desain Figma
  void _initDefaultProducts() {
    _products.addAll([
      const ProductModel(
        id: 'PRD-001',
        name: 'Minyak Goreng',
        unit: '1 liter',
        sellingPrice: 18000,
        costPrice: 15000,
        stock: 24,
        iconName: 'oil',
      ),
      const ProductModel(
        id: 'PRD-002',
        name: 'Gula Pasir',
        unit: '1 kg',
        sellingPrice: 17000,
        costPrice: 14000,
        stock: 18,
        iconName: 'sugar',
      ),
      const ProductModel(
        id: 'PRD-003',
        name: 'Beras Pulen',
        unit: '5 kg',
        sellingPrice: 72000,
        costPrice: 65000,
        stock: 4, // Menipis (<= 5)
        iconName: 'rice',
      ),
      const ProductModel(
        id: 'PRD-004',
        name: 'Sabun Mandi',
        unit: '80 gram',
        sellingPrice: 4500,
        costPrice: 3500,
        stock: 0, // Habis
        iconName: 'soap',
      ),
      const ProductModel(
        id: 'PRD-005',
        name: 'Telur Ayam',
        unit: '1 kg',
        sellingPrice: 28000,
        costPrice: 24000,
        stock: 12,
        iconName: 'egg',
      ),
    ]);
  }
}
