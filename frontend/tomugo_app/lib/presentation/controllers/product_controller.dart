import 'package:flutter/foundation.dart';
import '../../core/errors/app_exception.dart';
import '../../core/router/route_guard.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/repositories/product_repository.dart';
import 'auth_controller.dart';

enum ProductStockFilter { all, lowStock, outOfStock }

/// State Controller untuk mengelola data produk & stok Tomugo (TMG-23, TMG-45, TMG-46)
class ProductController extends ChangeNotifier {
  static final ProductController _instance = ProductController._internal();
  factory ProductController({ProductRepository? repository}) {
    if (repository != null) {
      _instance._repository = repository;
    }
    return _instance;
  }

  ProductController._internal() {
    // Memuat katalog langsung dari backend RESTful API tanpa seed produk palsu
    fetchCatalogProducts();
  }

  ProductRepository _repository = ProductRepositoryImpl();
  bool _isLoading = false;
  String? _errorMessage;
  bool _isFromApi = false;

  final List<ProductModel> _products = [];
  String _searchQuery = '';
  ProductStockFilter _currentFilter = ProductStockFilter.all;
  String _selectedCategory = 'Semua';

  List<ProductModel> get allProducts => List.unmodifiable(_products);
  String get searchQuery => _searchQuery;
  ProductStockFilter get currentFilter => _currentFilter;
  String get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isFromApi => _isFromApi;

  void setRepository(ProductRepository repository) {
    _repository = repository;
  }

  List<String> get availableCategories => const [
        'Semua',
        'Sembako',
        'Kebersihan',
        'Minuman & Susu',
        'Makanan & Camilan',
      ];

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

      // Filter kategori produk (TMG-45)
      if (_selectedCategory != 'Semua' &&
          product.category != _selectedCategory) {
        return false;
      }

      // Filter pencarian teks
      if (_searchQuery.trim().isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      return product.name.toLowerCase().contains(query) ||
          product.unit.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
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

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _currentFilter = ProductStockFilter.all;
    _selectedCategory = 'Semua';
    notifyListeners();
  }

  /// Ambil produk berdasarkan ID
  ProductModel? getProductById(String id) {
    final normalizedId = id.trim();
    if (normalizedId.isEmpty) return null;
    try {
      return _products.firstWhere((p) => p.id.trim() == normalizedId);
    } catch (_) {
      return null;
    }
  }

  /// Ambil produk resmi dari katalog API berdasarkan exact ID (tanpa pencocokan nama).
  ProductModel? findLiveProductById(String id) {
    if (!_isFromApi) return null;
    return getProductById(id);
  }

  /// Menjalankan operasi CRUD/upload terautentikasi dengan 1x auto-refresh sesi bila JWT kedaluwarsa (HTTP 401).
  Future<T> _runWithFreshToken<T>(
    Future<T> Function(String? token) action,
  ) async {
    final auth = AuthController();
    try {
      return await action(auth.accessToken);
    } on ClientException catch (e) {
      if (e.statusCode == 401) {
        final refreshed = await auth.refreshSession();
        final newToken = auth.accessToken?.trim();
        if (refreshed.isSuccess && newToken != null && newToken.isNotEmpty) {
          return await action(newToken);
        }
      }
      rethrow;
    }
  }

  /// Mengunggah foto produk dari galeri ke backend API & Cloudflare R2 (TMG-135).
  /// Dilindungi guard RBAC fail-closed (hanya Pemilik Toko) dan tidak pernah membuat URL palsu.
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) async {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/owner/products/add')) {
      throw const ClientException(
        message: 'Hanya Pemilik Toko yang diizinkan mengunggah foto produk.',
        statusCode: 403,
      );
    }

    return _runWithFreshToken(
      (token) => _repository.uploadProductImage(
        fileBytes: fileBytes,
        filename: filename,
        token: token,
        onProgress: onProgress,
      ),
    );
  }

  /// Menyegarkan detail satu produk dari backend API agar data terbaru (termasuk image_url) selalu sinkron.
  Future<ProductModel?> refreshProductById(String id) async {
    final remote = await _runWithFreshToken(
      (token) => _repository.getProductById(id, token: token),
    );
    if (remote != null) {
      final idx = _products.indexWhere((p) => p.id == id);
      if (idx != -1) {
        _products[idx] = remote;
      } else {
        _products.insert(0, remote);
      }
      notifyListeners();
    }
    return remote;
  }

  /// Tambah barang baru terhubung langsung ke backend RESTful API (TMG-23, TMG-135).
  /// Jika sesi autentikasi aktif atau `requireRemoteSuccess == true`, kegagalan backend
  /// dilempar ke pemanggil agar UI tidak pernah mengklaim simpan sukses saat server menolak.
  Future<ProductModel> addProduct(
    ProductModel product, {
    bool requireRemoteSuccess = false,
  }) async {
    final token = AuthController().accessToken;
    final hasSession = token != null && token.trim().isNotEmpty;

    if (hasSession || requireRemoteSuccess) {
      final created = await _runWithFreshToken(
        (freshToken) => _repository.createProduct(product, token: freshToken),
      );
      _products.removeWhere((p) => p.id == product.id || p.id == created.id);
      _products.insert(0, created);
      _isFromApi = true;
      notifyListeners();
      return created;
    }

    _products.insert(0, product);
    notifyListeners();
    return product;
  }

  /// Ubah data barang terhubung langsung ke backend RESTful API (TMG-23, TMG-135).
  /// Jika sesi autentikasi aktif atau `requireRemoteSuccess == true`, kegagalan backend
  /// dilempar ke pemanggil agar UI tidak pernah mengklaim simpan sukses saat server menolak.
  Future<ProductModel> updateProduct(
    ProductModel updatedProduct, {
    bool requireRemoteSuccess = false,
  }) async {
    final token = AuthController().accessToken;
    final hasSession = token != null && token.trim().isNotEmpty;

    if (hasSession || requireRemoteSuccess) {
      final updated = await _runWithFreshToken(
        (freshToken) =>
            _repository.updateProduct(updatedProduct, token: freshToken),
      );
      final idx = _products.indexWhere((p) => p.id == updatedProduct.id);
      if (idx != -1) {
        _products[idx] = updated;
      } else {
        _products.insert(0, updated);
      }
      _isFromApi = true;
      notifyListeners();
      return updated;
    }

    final index = _products.indexWhere((p) => p.id == updatedProduct.id);
    if (index != -1) {
      _products[index] = updatedProduct;
      notifyListeners();
    }
    return updatedProduct;
  }

  /// Hapus barang terhubung langsung ke backend RESTful API (TMG-23).
  /// Jika sesi autentikasi aktif dan server menolak penghapusan, item dipulihkan kembali.
  Future<bool> deleteProduct(String id) async {
    final token = AuthController().accessToken;
    final hasSession = token != null && token.trim().isNotEmpty;
    final idx = _products.indexWhere((p) => p.id == id);
    final removedProduct = idx != -1 ? _products.removeAt(idx) : null;
    _errorMessage = null;
    notifyListeners();

    try {
      final deletedRemote = await _runWithFreshToken(
        (freshToken) => _repository.deleteProduct(id, token: freshToken),
      );
      if (hasSession && !deletedRemote) {
        _errorMessage = 'Server menolak penghapusan barang.';
        if (removedProduct != null) {
          _products.insert(idx.clamp(0, _products.length), removedProduct);
        }
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('Gagal menghapus produk dari backend API: $e');
      if (hasSession) {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        if (removedProduct != null) {
          _products.insert(idx.clamp(0, _products.length), removedProduct);
        }
        notifyListeners();
        return false;
      }
      return true;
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

  /// Mengambil daftar katalog produk dari backend RESTful API secara dinamis (TMG-46 / TMG-88)
  /// Pembeli & Guest wajib menggunakan endpoint publik `/api/v1/catalog` agar tidak
  /// terkena 403 Forbidden dari `/api/v1/products` (RBAC Owner/Kasir).
  Future<void> fetchCatalogProducts({bool forceRefresh = false}) async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final auth = AuthController();
      final token = auth.accessToken;
      final canAccessAdminProducts = auth.isAuthenticated &&
          token != null &&
          token.trim().isNotEmpty &&
          (auth.userRole == UserRole.owner ||
              auth.userRole == UserRole.admin ||
              auth.userRole == UserRole.cashier);

      List<ProductModel> items = [];
      if (canAccessAdminProducts) {
        try {
          items = await _runWithFreshToken(
            (freshToken) => _repository.getProducts(
              limit: 150,
              token: freshToken,
            ),
          );
        } on ClientException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            items = await _repository.getCatalogProducts(limit: 150);
          } else {
            rethrow;
          }
        }
      } else {
        items = await _repository.getCatalogProducts(limit: 150);
      }

      if (items.isNotEmpty) {
        _products.clear();
        _products.addAll(items);
        _isFromApi = true;
      } else if (_isFromApi) {
        // Katalog live berhasil disinkronkan namun semua produk aktif kosong/dihapus.
        _products.clear();
      }
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui katalog dari server: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Kembalikan data produk ke kondisi awal demo
  void resetDefaultProducts() {
    _products.clear();
    _searchQuery = '';
    _currentFilter = ProductStockFilter.all;
    _selectedCategory = 'Semua';
    _isFromApi = false;
    _errorMessage = null;
    _isLoading = false;
    _initDefaultProducts();
    notifyListeners();
  }

  /// Data awal inventaris Toko Muttayah Go (TOMUGO):
  /// - PRD-001 s/d PRD-005: 5 produk pokok baseline (tanpa foto kemasan -> menguji fallback placeholder)
  /// - PRD-006 s/d PRD-125: 120 produk kelontong Indonesia dengan foto asli WebP (TMG-44)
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
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-001-minyak-goreng-1l.webp',
      ),
      const ProductModel(
        id: 'PRD-002',
        name: 'Gula Pasir',
        unit: '1 kg',
        sellingPrice: 17000,
        costPrice: 14000,
        stock: 18,
        iconName: 'sugar',
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-002-gula-pasir-1kg.webp',
      ),
      const ProductModel(
        id: 'PRD-003',
        name: 'Beras Pulen',
        unit: '5 kg',
        sellingPrice: 72000,
        costPrice: 65000,
        stock: 4, // Menipis (<= 5)
        iconName: 'rice',
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-003-beras-pulen-5kg.webp',
      ),
      const ProductModel(
        id: 'PRD-004',
        name: 'Sabun Mandi',
        unit: '80 gram',
        sellingPrice: 4500,
        costPrice: 3500,
        stock: 0, // Habis
        iconName: 'soap',
        category: 'Kebersihan',
      ),
      const ProductModel(
        id: 'PRD-005',
        name: 'Telur Ayam',
        unit: '1 kg',
        sellingPrice: 28000,
        costPrice: 24000,
        stock: 12,
        iconName: 'egg',
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-005-telur-ayam-1kg.webp',
      ),
      const ProductModel(
        id: 'PRD-006',
        name: 'Indomie Mi Goreng Original',
        unit: '85 gram',
        sellingPrice: 3200,
        costPrice: 2700,
        stock: 16,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-006-indomie-mi-goreng-original-86010947.webp',
      ),
      const ProductModel(
        id: 'PRD-007',
        name: 'Indomie Ayam Bawang',
        unit: '69 gram',
        sellingPrice: 3100,
        costPrice: 2600,
        stock: 18,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-007-indomie-ayam-bawang-86010015.webp',
      ),
      const ProductModel(
        id: 'PRD-008',
        name: 'Indomie Kari Ayam',
        unit: '72 gram',
        sellingPrice: 3200,
        costPrice: 2700,
        stock: 20,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-008-indomie-kari-ayam-86010527.webp',
      ),
      const ProductModel(
        id: 'PRD-009',
        name: 'Indomie Mi Goreng Jumbo',
        unit: '129 gram',
        sellingPrice: 4200,
        costPrice: 3600,
        stock: 22,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-009-indomie-mi-goreng-jumbo-86041705.webp',
      ),
      const ProductModel(
        id: 'PRD-010',
        name: 'Mi Sedaap Goreng Original',
        unit: '90 gram',
        sellingPrice: 3100,
        costPrice: 2600,
        stock: 25,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-010-mi-sedaap-goreng-original-66200301.webp',
      ),
      const ProductModel(
        id: 'PRD-011',
        name: 'Saori Saus Tiram Sachet',
        unit: '23 ml',
        sellingPrice: 3000,
        costPrice: 2400,
        stock: 28,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-011-saori-saus-tiram-sachet-70094117.webp',
      ),
      const ProductModel(
        id: 'PRD-012',
        name: 'Saori Saus Tiram Botol',
        unit: '133 ml',
        sellingPrice: 11500,
        costPrice: 9500,
        stock: 30,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-012-saori-saus-tiram-botol-70096128.webp',
      ),
      const ProductModel(
        id: 'PRD-013',
        name: 'Uleg Sambal Pedas Serbaguna',
        unit: '18 gram',
        sellingPrice: 2500,
        costPrice: 1900,
        stock: 3,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-013-uleg-sambal-pedas-serbaguna-18030070.webp',
      ),
      const ProductModel(
        id: 'PRD-014',
        name: 'Bumbu Kuah Bakso Sachet',
        unit: '50 gram',
        sellingPrice: 5000,
        costPrice: 4000,
        stock: 5,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-014-bumbu-kuah-bakso-sachet-02703091.webp',
      ),
      const ProductModel(
        id: 'PRD-015',
        name: 'Del Monte Saus BBQ',
        unit: '250 gram',
        sellingPrice: 12500,
        costPrice: 10000,
        stock: 6,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-015-del-monte-saus-bbq-88712295.webp',
      ),
      const ProductModel(
        id: 'PRD-016',
        name: 'Frisian Flag Kental Manis Putih',
        unit: '535 gram',
        sellingPrice: 16500,
        costPrice: 14200,
        stock: 8,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-016-frisian-flag-kental-manis-putih-53004010.webp',
      ),
      const ProductModel(
        id: 'PRD-017',
        name: 'Frisian Flag SKM Pouch',
        unit: '280 gram',
        sellingPrice: 10500,
        costPrice: 8800,
        stock: 10,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-017-frisian-flag-skm-pouch-53721597.webp',
      ),
      const ProductModel(
        id: 'PRD-018',
        name: 'Aqua Air Mineral Botol Sedang',
        unit: '600 ml',
        sellingPrice: 4000,
        costPrice: 3000,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-018-aqua-air-mineral-botol-sedang-08101053.webp',
      ),
      const ProductModel(
        id: 'PRD-019',
        name: 'Le Minerale Air Mineral Besar',
        unit: '1,5 liter',
        sellingPrice: 6500,
        costPrice: 5000,
        stock: 14,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-019-le-minerale-air-mineral-besar-01600399.webp',
      ),
      const ProductModel(
        id: 'PRD-020',
        name: 'Teh Pucuk Harum Jasmine',
        unit: '350 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 15,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-020-teh-pucuk-harum-jasmine-01600146.webp',
      ),
      const ProductModel(
        id: 'PRD-021',
        name: 'Tehbotol Sosro Original',
        unit: '450 ml',
        sellingPrice: 5500,
        costPrice: 4300,
        stock: 16,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-021-tehbotol-sosro-original-06858016.webp',
      ),
      const ProductModel(
        id: 'PRD-022',
        name: 'Top Coffee Gula Aren',
        unit: '22 gram',
        sellingPrice: 2000,
        costPrice: 1500,
        stock: 18,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-022-top-coffee-gula-aren-66202626.webp',
      ),
      const ProductModel(
        id: 'PRD-023',
        name: 'Luwak White Koffie Original',
        unit: '220 ml',
        sellingPrice: 6000,
        costPrice: 4800,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-023-luwak-white-koffie-original-71101289.webp',
      ),
      const ProductModel(
        id: 'PRD-024',
        name: 'Energen Sereal Coklat',
        unit: '34 gram',
        sellingPrice: 2500,
        costPrice: 1900,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-024-energen-sereal-coklat-01440049.webp',
      ),
      const ProductModel(
        id: 'PRD-025',
        name: 'Milo Activ-Go Sachet',
        unit: '22 gram',
        sellingPrice: 2500,
        costPrice: 1900,
        stock: 25,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-025-milo-activ-go-sachet-96521797.webp',
      ),
      const ProductModel(
        id: 'PRD-026',
        name: 'Sabun Wajah Papaya Mamaya',
        unit: '100 gram',
        sellingPrice: 16000,
        costPrice: 13000,
        stock: 28,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-026-sabun-wajah-papaya-mamaya-14430179.webp',
      ),
      const ProductModel(
        id: 'PRD-027',
        name: 'Sampo Pantene Halus & Lembut',
        unit: '160 ml',
        sellingPrice: 22500,
        costPrice: 19000,
        stock: 30,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-027-sampo-pantene-halus-lembut-30400879.webp',
      ),
      const ProductModel(
        id: 'PRD-028',
        name: 'Soffel Lotion Anti Nyamuk',
        unit: '80 gram',
        sellingPrice: 12000,
        costPrice: 9800,
        stock: 3,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-028-soffel-lotion-anti-nyamuk-72011037.webp',
      ),
      const ProductModel(
        id: 'PRD-029',
        name: 'You C1000 Vitamin Lemon',
        unit: '140 ml',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 5,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-029-you-c1000-vitamin-lemon-09510017.webp',
      ),
      const ProductModel(
        id: 'PRD-030',
        name: 'Oreo Original Vanilla',
        unit: '133 gram',
        sellingPrice: 9500,
        costPrice: 8000,
        stock: 6,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-030-oreo-original-vanilla-60221028.webp',
      ),
      const ProductModel(
        id: 'PRD-031',
        name: 'Energen Champion 3 in 1 Oats Vanilla',
        unit: '30 gram',
        sellingPrice: 3000,
        costPrice: 2300,
        stock: 8,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-031-energen-champion-3-in-1-oats-vanilla-20180961.webp',
      ),
      const ProductModel(
        id: 'PRD-032',
        name: 'ABC Kopi Susu Sachet',
        unit: '31 gram',
        sellingPrice: 2000,
        costPrice: 1500,
        stock: 10,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-032-abc-kopi-susu-sachet-40122117.webp',
      ),
      const ProductModel(
        id: 'PRD-033',
        name: 'Adem Sari Herbal Lemon Kaleng',
        unit: '320 ml',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-033-adem-sari-herbal-lemon-kaleng-72586030.webp',
      ),
      const ProductModel(
        id: 'PRD-034',
        name: 'Roti Panggang Aoka Rasa Susu',
        unit: '65 gram',
        sellingPrice: 3000,
        costPrice: 2300,
        stock: 14,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-034-roti-panggang-aoka-rasa-susu-25840134.webp',
      ),
      const ProductModel(
        id: 'PRD-035',
        name: 'Aqua Air Mineral Botol Besar',
        unit: '1,5 liter',
        sellingPrice: 6500,
        costPrice: 5000,
        stock: 15,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-035-aqua-air-mineral-botol-besar-08101091.webp',
      ),
      const ProductModel(
        id: 'PRD-036',
        name: 'Aqua Air Mineral Botol Mini',
        unit: '330 ml',
        sellingPrice: 3000,
        costPrice: 2200,
        stock: 16,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-036-aqua-air-mineral-botol-mini-08101336.webp',
      ),
      const ProductModel(
        id: 'PRD-037',
        name: 'Aquviva Air Mineral Botol',
        unit: '600 ml',
        sellingPrice: 3200,
        costPrice: 2400,
        stock: 18,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-037-aquviva-air-mineral-botol-66632287.webp',
      ),
      const ProductModel(
        id: 'PRD-038',
        name: 'Arden Tender Bite Cookies Choco',
        unit: '30 gram',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 20,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-038-arden-tender-bite-cookies-choco-01305119.webp',
      ),
      const ProductModel(
        id: 'PRD-039',
        name: 'Bear Brand Susu Steril Kaleng',
        unit: '189 ml',
        sellingPrice: 10500,
        costPrice: 9000,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-039-bear-brand-susu-steril-kaleng-96404441.webp',
      ),
      const ProductModel(
        id: 'PRD-040',
        name: 'Bedak Gatal Salicyl Cap Gajah',
        unit: '60 gram',
        sellingPrice: 8500,
        costPrice: 6800,
        stock: 25,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-040-bedak-gatal-salicyl-cap-gajah-79100717.webp',
      ),
      const ProductModel(
        id: 'PRD-041',
        name: 'Bedak Compact Marina UV White',
        unit: '12 gram',
        sellingPrice: 13500,
        costPrice: 11000,
        stock: 28,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-041-bedak-compact-marina-uv-white-08041104.webp',
      ),
      const ProductModel(
        id: 'PRD-042',
        name: 'Bedak Sariayu Kuning Langsat',
        unit: '20 gram',
        sellingPrice: 13500,
        costPrice: 11000,
        stock: 30,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-042-bedak-sariayu-kuning-langsat-90102383.webp',
      ),
      const ProductModel(
        id: 'PRD-043',
        name: 'Wafer Beng-Beng Extra Coklat Karamel',
        unit: '25 gram',
        sellingPrice: 2500,
        costPrice: 1900,
        stock: 3,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-043-wafer-beng-beng-extra-coklat-karamel-01354124.webp',
      ),
      const ProductModel(
        id: 'PRD-044',
        name: 'Biokul Greek Yogurt Plain',
        unit: '80 gram',
        sellingPrice: 10500,
        costPrice: 8800,
        stock: 5,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-044-biokul-greek-yogurt-plain-98971221.webp',
      ),
      const ProductModel(
        id: 'PRD-045',
        name: 'Biokul Set Yogurt Plain',
        unit: '80 gram',
        sellingPrice: 9500,
        costPrice: 8000,
        stock: 6,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-045-biokul-set-yogurt-plain-98962694.webp',
      ),
      const ProductModel(
        id: 'PRD-046',
        name: 'Buavita Jus Jambu',
        unit: '245 ml',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 8,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-046-buavita-jus-jambu-09020186.webp',
      ),
      const ProductModel(
        id: 'PRD-047',
        name: 'Buavita Jus Leci',
        unit: '245 ml',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 10,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-047-buavita-jus-leci-09020216.webp',
      ),
      const ProductModel(
        id: 'PRD-048',
        name: 'Buavita Mini Jus Jambu',
        unit: '125 ml',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-048-buavita-mini-jus-jambu-09020520.webp',
      ),
      const ProductModel(
        id: 'PRD-049',
        name: 'Biskuit Bola Coklat Chic Choc Mini',
        unit: '36 gram',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 14,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-049-biskuit-bola-coklat-chic-choc-mini-01503664.webp',
      ),
      const ProductModel(
        id: 'PRD-050',
        name: 'Gery Chocolatos Wafer Roll Box',
        unit: '24 pcs',
        sellingPrice: 12500,
        costPrice: 10500,
        stock: 15,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-050-gery-chocolatos-wafer-roll-box-75311615.webp',
      ),
      const ProductModel(
        id: 'PRD-051',
        name: 'Choki-Choki Coklat Cashew',
        unit: '4 pcs',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 16,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-051-choki-choki-coklat-cashew-01370032.webp',
      ),
      const ProductModel(
        id: 'PRD-052',
        name: 'Cleo Air Murni Botol',
        unit: '550 ml',
        sellingPrice: 4000,
        costPrice: 3000,
        stock: 18,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-052-cleo-air-murni-botol-29809131.webp',
      ),
      const ProductModel(
        id: 'PRD-053',
        name: 'Club Air Mineral Botol',
        unit: '600 ml',
        sellingPrice: 3200,
        costPrice: 2400,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-053-club-air-mineral-botol-67700326.webp',
      ),
      const ProductModel(
        id: 'PRD-054',
        name: 'Coca-Cola Original Botol',
        unit: '390 ml',
        sellingPrice: 6000,
        costPrice: 4800,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-054-coca-cola-original-botol-61002015.webp',
      ),
      const ProductModel(
        id: 'PRD-055',
        name: 'Krim Wajah Quina Ginseng',
        unit: '15 gram',
        sellingPrice: 11500,
        costPrice: 9200,
        stock: 25,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-055-krim-wajah-quina-ginseng-24300385.webp',
      ),
      const ProductModel(
        id: 'PRD-056',
        name: 'Oatside Creamy Classic Oat Milk',
        unit: '200 ml',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 28,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-056-oatside-creamy-classic-oat-milk-40602854.webp',
      ),
      const ProductModel(
        id: 'PRD-057',
        name: 'Biskuit Goriorio Vanilla',
        unit: '14 gram',
        sellingPrice: 2000,
        costPrice: 1500,
        stock: 30,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-057-biskuit-goriorio-vanilla-34000218.webp',
      ),
      const ProductModel(
        id: 'PRD-058',
        name: 'Drink Beng-Beng Coklat Sachet',
        unit: '30 gram',
        sellingPrice: 2500,
        costPrice: 1900,
        stock: 3,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-058-drink-beng-beng-coklat-sachet-01431030.webp',
      ),
      const ProductModel(
        id: 'PRD-059',
        name: 'Suplemen Fatigon Multivitamin Strip',
        unit: '6 kaplet',
        sellingPrice: 8000,
        costPrice: 6500,
        stock: 5,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-059-suplemen-fatigon-multivitamin-strip-18627201.webp',
      ),
      const ProductModel(
        id: 'PRD-060',
        name: 'Frisian Flag Susu UHT Full Cream',
        unit: '1 liter',
        sellingPrice: 19500,
        costPrice: 16800,
        stock: 6,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-060-frisian-flag-susu-uht-full-cream-53005499.webp',
      ),
      const ProductModel(
        id: 'PRD-061',
        name: 'Floridina Jeruk Bulir Asli',
        unit: '350 ml',
        sellingPrice: 3200,
        costPrice: 2500,
        stock: 8,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-061-floridina-jeruk-bulir-asli-66500708.webp',
      ),
      const ProductModel(
        id: 'PRD-062',
        name: 'Glad2Glow Tremella Calming Moisturizer',
        unit: '30 gram',
        sellingPrice: 38000,
        costPrice: 32000,
        stock: 10,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-062-glad2glow-tremella-calming-moisturiz-39456750.webp',
      ),
      const ProductModel(
        id: 'PRD-063',
        name: 'Garuda Kacang Atom Original',
        unit: '100 gram',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 12,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-063-garuda-kacang-atom-original-75204054.webp',
      ),
      const ProductModel(
        id: 'PRD-064',
        name: 'Garuda Pilus Rasa Abon Sapi',
        unit: '80 gram',
        sellingPrice: 6500,
        costPrice: 5200,
        stock: 14,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-064-garuda-pilus-rasa-abon-sapi-75211465.webp',
      ),
      const ProductModel(
        id: 'PRD-065',
        name: 'Gimbori Rumput Laut Kering Tabur',
        unit: '20 gram',
        sellingPrice: 8000,
        costPrice: 6500,
        stock: 15,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-065-gimbori-rumput-laut-kering-tabur-02708591.webp',
      ),
      const ProductModel(
        id: 'PRD-066',
        name: 'Glowsophy Soothing Gel Cica Panthenol',
        unit: '100 ml',
        sellingPrice: 25000,
        costPrice: 20500,
        stock: 16,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-066-glowsophy-soothing-gel-cica-pantheno-49106921.webp',
      ),
      const ProductModel(
        id: 'PRD-067',
        name: 'Biskuit Kentang Go Potato',
        unit: '50 gram',
        sellingPrice: 5000,
        costPrice: 3900,
        stock: 18,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-067-biskuit-kentang-go-potato-34000331.webp',
      ),
      const ProductModel(
        id: 'PRD-068',
        name: 'Golda Coffee Cappuccino Botol',
        unit: '200 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-068-golda-coffee-cappuccino-botol-66202893.webp',
      ),
      const ProductModel(
        id: 'PRD-069',
        name: 'Kopi Good Day Coolin Sachet',
        unit: '20 gram',
        sellingPrice: 2000,
        costPrice: 1500,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-069-kopi-good-day-coolin-sachet-02103436.webp',
      ),
      const ProductModel(
        id: 'PRD-070',
        name: 'Greenfields Susu UHT Full Cream',
        unit: '250 ml',
        sellingPrice: 7500,
        costPrice: 6200,
        stock: 25,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-070-greenfields-susu-uht-full-cream-51121307.webp',
      ),
      const ProductModel(
        id: 'PRD-071',
        name: 'Green Sands Lime & Apple Kaleng',
        unit: '250 ml',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 28,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-071-green-sands-lime-apple-kaleng-25200051.webp',
      ),
      const ProductModel(
        id: 'PRD-072',
        name: 'Hydro Coco Air Kelapa Original',
        unit: '250 ml',
        sellingPrice: 7500,
        costPrice: 6200,
        stock: 30,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-072-hydro-coco-air-kelapa-original-58527308.webp',
      ),
      const ProductModel(
        id: 'PRD-073',
        name: 'Hydro Coco Air Kelapa Botol',
        unit: '500 ml',
        sellingPrice: 12500,
        costPrice: 10500,
        stock: 3,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-073-hydro-coco-air-kelapa-botol-09781110.webp',
      ),
      const ProductModel(
        id: 'PRD-074',
        name: 'Indomilk Kids Susu UHT Coklat',
        unit: '115 ml',
        sellingPrice: 3200,
        costPrice: 2500,
        stock: 5,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-074-indomilk-kids-susu-uht-coklat-07000239.webp',
      ),
      const ProductModel(
        id: 'PRD-075',
        name: 'Indomilk Susu UHT Full Cream Plain',
        unit: '190 ml',
        sellingPrice: 5000,
        costPrice: 4000,
        stock: 6,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-075-indomilk-susu-uht-full-cream-plain-07000680.webp',
      ),
      const ProductModel(
        id: 'PRD-076',
        name: 'Quaker Instant Oatmeal Merah',
        unit: '200 gram',
        sellingPrice: 13500,
        costPrice: 11200,
        stock: 8,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-076-quaker-instant-oatmeal-merah-74802236.webp',
      ),
      const ProductModel(
        id: 'PRD-077',
        name: 'Pocari Sweat Ion Supply Botol Besar',
        unit: '900 ml',
        sellingPrice: 13500,
        costPrice: 11200,
        stock: 10,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-077-pocari-sweat-ion-supply-botol-besar-35600546.webp',
      ),
      const ProductModel(
        id: 'PRD-078',
        name: 'Isoplus Minuman Isotonik Original',
        unit: '350 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-078-isoplus-minuman-isotonik-original-66610377.webp',
      ),
      const ProductModel(
        id: 'PRD-079',
        name: 'Isoplus Coco Air Kelapa Isotonik',
        unit: '350 ml',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 14,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-079-isoplus-coco-air-kelapa-isotonik-66203531.webp',
      ),
      const ProductModel(
        id: 'PRD-080',
        name: 'La Fonte Spaghetti Pasta',
        unit: '225 gram',
        sellingPrice: 9500,
        costPrice: 7800,
        stock: 15,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-080-la-fonte-spaghetti-pasta-00415009.webp',
      ),
      const ProductModel(
        id: 'PRD-081',
        name: 'Le Minerale Air Mineral Mini',
        unit: '330 ml',
        sellingPrice: 3000,
        costPrice: 2200,
        stock: 16,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-081-le-minerale-air-mineral-mini-01600375.webp',
      ),
      const ProductModel(
        id: 'PRD-082',
        name: 'Roma Malkist Crackers Original',
        unit: '105 gram',
        sellingPrice: 6500,
        costPrice: 5200,
        stock: 18,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-082-roma-malkist-crackers-original-01302620.webp',
      ),
      const ProductModel(
        id: 'PRD-083',
        name: 'Milku Susu UHT Coklat Botol',
        unit: '200 ml',
        sellingPrice: 3200,
        costPrice: 2500,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-083-milku-susu-uht-coklat-botol-66203920.webp',
      ),
      const ProductModel(
        id: 'PRD-084',
        name: 'Milku Susu UHT Stroberi Botol',
        unit: '200 ml',
        sellingPrice: 3200,
        costPrice: 2500,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-084-milku-susu-uht-stroberi-botol-66202732.webp',
      ),
      const ProductModel(
        id: 'PRD-085',
        name: 'Mizone Isotonik Cranberry',
        unit: '500 ml',
        sellingPrice: 5500,
        costPrice: 4400,
        stock: 25,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-085-mizone-isotonik-cranberry-52112518.webp',
      ),
      const ProductModel(
        id: 'PRD-086',
        name: 'Mizone Activ Lychee Lemon',
        unit: '500 ml',
        sellingPrice: 5500,
        costPrice: 4400,
        stock: 28,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-086-mizone-activ-lychee-lemon-52112013.webp',
      ),
      const ProductModel(
        id: 'PRD-087',
        name: 'Le Minerale Air Mineral Sedang',
        unit: '600 ml',
        sellingPrice: 4000,
        costPrice: 3000,
        stock: 30,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-087-le-minerale-air-mineral-sedang-01600269.webp',
      ),
      const ProductModel(
        id: 'PRD-088',
        name: 'Keripik Kentang Mister Potato Original',
        unit: '85 gram',
        sellingPrice: 13500,
        costPrice: 11200,
        stock: 3,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-088-keripik-kentang-mister-potato-origin-04789083.webp',
      ),
      const ProductModel(
        id: 'PRD-089',
        name: 'Richeese Nabati Wafer Keju',
        unit: '115 gram',
        sellingPrice: 8000,
        costPrice: 6500,
        stock: 5,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-089-richeese-nabati-wafer-keju-75537285.webp',
      ),
      const ProductModel(
        id: 'PRD-090',
        name: 'Nescafe Cappuccino Kaleng',
        unit: '220 ml',
        sellingPrice: 7500,
        costPrice: 6200,
        stock: 6,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-090-nescafe-cappuccino-kaleng-01288547.webp',
      ),
      const ProductModel(
        id: 'PRD-091',
        name: 'Nivea Body Lotion Hijab Fresh Sachet',
        unit: '9 ml',
        sellingPrice: 2500,
        costPrice: 1800,
        stock: 8,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-091-nivea-body-lotion-hijab-fresh-sachet-77018191.webp',
      ),
      const ProductModel(
        id: 'PRD-092',
        name: 'Nivea Men Deo Lotion Cool Kick Sachet',
        unit: '9 ml',
        sellingPrice: 2500,
        costPrice: 1800,
        stock: 10,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-092-nivea-men-deo-lotion-cool-kick-sache-77018351.webp',
      ),
      const ProductModel(
        id: 'PRD-093',
        name: 'Nestle Pure Life Air Mineral Sedang',
        unit: '600 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-093-nestle-pure-life-air-mineral-sedang-82206001.webp',
      ),
      const ProductModel(
        id: 'PRD-094',
        name: 'Oatside Barista Blend Oat Milk',
        unit: '200 ml',
        sellingPrice: 8500,
        costPrice: 7000,
        stock: 14,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-094-oatside-barista-blend-oat-milk-40600010.webp',
      ),
      const ProductModel(
        id: 'PRD-095',
        name: 'You C1000 Orange Water Botol',
        unit: '500 ml',
        sellingPrice: 9500,
        costPrice: 7800,
        stock: 15,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-095-you-c1000-orange-water-botol-09510123.webp',
      ),
      const ProductModel(
        id: 'PRD-096',
        name: 'Pocari Sweat Botol Mini',
        unit: '350 ml',
        sellingPrice: 6000,
        costPrice: 4800,
        stock: 16,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-096-pocari-sweat-botol-mini-35563544.webp',
      ),
      const ProductModel(
        id: 'PRD-097',
        name: 'Pocari Sweat Botol Sedang',
        unit: '500 ml',
        sellingPrice: 8000,
        costPrice: 6500,
        stock: 18,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-097-pocari-sweat-botol-sedang-35563414.webp',
      ),
      const ProductModel(
        id: 'PRD-098',
        name: 'Pristine 8.6+ Air Mineral pH Tinggi',
        unit: '400 ml',
        sellingPrice: 5000,
        costPrice: 3900,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-098-pristine-8-6-air-mineral-ph-tinggi-10785540.webp',
      ),
      const ProductModel(
        id: 'PRD-099',
        name: 'Teh Pucuk Harum Kotak',
        unit: '250 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-099-teh-pucuk-harum-kotak-01601242.webp',
      ),
      const ProductModel(
        id: 'PRD-100',
        name: 'Quaker Instant Oatmeal Besar',
        unit: '800 gram',
        sellingPrice: 38000,
        costPrice: 32000,
        stock: 25,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-100-quaker-instant-oatmeal-besar-74802212.webp',
      ),
      const ProductModel(
        id: 'PRD-101',
        name: 'Deodoran Roll-On Enchanteur Romantic',
        unit: '40 ml',
        sellingPrice: 16000,
        costPrice: 13200,
        stock: 28,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-101-deodoran-roll-on-enchanteur-romantic-56896772.webp',
      ),
      const ProductModel(
        id: 'PRD-102',
        name: 'Sabun Wajah Wardah C-Defense Vit C',
        unit: '50 ml',
        sellingPrice: 21000,
        costPrice: 17500,
        stock: 30,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-102-sabun-wajah-wardah-c-defense-vit-c-37693721.webp',
      ),
      const ProductModel(
        id: 'PRD-103',
        name: 'Biskuit Keju Salcheese Combo',
        unit: '100 gram',
        sellingPrice: 6500,
        costPrice: 5200,
        stock: 3,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-103-biskuit-keju-salcheese-combo-66606395.webp',
      ),
      const ProductModel(
        id: 'PRD-104',
        name: 'Gery Saluut Malkist Sweet Cheese',
        unit: '100 gram',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 5,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-104-gery-saluut-malkist-sweet-cheese-75305034.webp',
      ),
      const ProductModel(
        id: 'PRD-105',
        name: 'Minyak Rambut Happy Kemiriku Vit E',
        unit: '100 ml',
        sellingPrice: 11500,
        costPrice: 9200,
        stock: 6,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-105-minyak-rambut-happy-kemiriku-vit-e-05990745.webp',
      ),
      const ProductModel(
        id: 'PRD-106',
        name: 'Cat Rambut Implora Permanent Coklat',
        unit: '30 ml',
        sellingPrice: 11500,
        costPrice: 9200,
        stock: 8,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-106-cat-rambut-implora-permanent-coklat-40218008.webp',
      ),
      const ProductModel(
        id: 'PRD-107',
        name: 'Sampo Natur Ekstrak Ginseng',
        unit: '140 ml',
        sellingPrice: 25000,
        costPrice: 21000,
        stock: 10,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-107-sampo-natur-ekstrak-ginseng-28121405.webp',
      ),
      const ProductModel(
        id: 'PRD-108',
        name: 'Roma Sari Gandum Biskuit Susu Coklat',
        unit: '115 gram',
        sellingPrice: 9500,
        costPrice: 7800,
        stock: 12,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-108-roma-sari-gandum-biskuit-susu-coklat-01308059.webp',
      ),
      const ProductModel(
        id: 'PRD-109',
        name: 'Teh Celup SariWangi Asli Box',
        unit: '25 kantong',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 14,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-109-teh-celup-sariwangi-asli-box-99195649.webp',
      ),
      const ProductModel(
        id: 'PRD-110',
        name: 'Tehbotol Sosro Kotak Original',
        unit: '300 ml',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 15,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-110-tehbotol-sosro-kotak-original-06000019.webp',
      ),
      const ProductModel(
        id: 'PRD-111',
        name: 'Khong Guan Superco Malkist Coklat',
        unit: '118 gram',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 16,
        category: 'Makanan & Camilan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-111-khong-guan-superco-malkist-coklat-66603431.webp',
      ),
      const ProductModel(
        id: 'PRD-112',
        name: 'Buavita Mini Jus Jeruk',
        unit: '125 ml',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 18,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-112-buavita-mini-jus-jeruk-09020506.webp',
      ),
      const ProductModel(
        id: 'PRD-113',
        name: 'Ultra Milk Susu UHT Coklat',
        unit: '250 ml',
        sellingPrice: 7000,
        costPrice: 5800,
        stock: 20,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-113-ultra-milk-susu-uht-coklat-09010231.webp',
      ),
      const ProductModel(
        id: 'PRD-114',
        name: 'Tehbotol Sosro Less Sugar',
        unit: '300 ml',
        sellingPrice: 4800,
        costPrice: 3800,
        stock: 22,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-114-tehbotol-sosro-less-sugar-06858030.webp',
      ),
      const ProductModel(
        id: 'PRD-115',
        name: 'Teh Celup Cap Poci Vanilla Box',
        unit: '25 kantong',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 25,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-115-teh-celup-cap-poci-vanilla-box-07811113.webp',
      ),
      const ProductModel(
        id: 'PRD-116',
        name: 'Teh Pucuk Harum Botol Besar',
        unit: '1,3 liter',
        sellingPrice: 11500,
        costPrice: 9500,
        stock: 28,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-116-teh-pucuk-harum-botol-besar-47601382.webp',
      ),
      const ProductModel(
        id: 'PRD-117',
        name: 'Teh Pucuk Harum Kotak Less Sugar',
        unit: '250 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 30,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-117-teh-pucuk-harum-kotak-less-sugar-01601259.webp',
      ),
      const ProductModel(
        id: 'PRD-118',
        name: 'Ultra Milk Susu UHT Full Cream',
        unit: '200 ml',
        sellingPrice: 6000,
        costPrice: 4900,
        stock: 3,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-118-ultra-milk-susu-uht-full-cream-09010552.webp',
      ),
      const ProductModel(
        id: 'PRD-119',
        name: 'Ultra Milk Susu UHT Full Cream',
        unit: '250 ml',
        sellingPrice: 7000,
        costPrice: 5800,
        stock: 5,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-119-ultra-milk-susu-uht-full-cream-09010224.webp',
      ),
      const ProductModel(
        id: 'PRD-120',
        name: 'Ultra Milk Susu UHT Full Cream Besar',
        unit: '1 liter',
        sellingPrice: 21000,
        costPrice: 18200,
        stock: 6,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-120-ultra-milk-susu-uht-full-cream-besar-09010613.webp',
      ),
      const ProductModel(
        id: 'PRD-121',
        name: 'Ultra Mimi Kids Susu UHT Coklat',
        unit: '125 ml',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 8,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-121-ultra-mimi-kids-susu-uht-coklat-09010590.webp',
      ),
      const ProductModel(
        id: 'PRD-122',
        name: 'Ultra Milk Susu UHT Karamel',
        unit: '200 ml',
        sellingPrice: 6000,
        costPrice: 4900,
        stock: 10,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-122-ultra-milk-susu-uht-karamel-09011740.webp',
      ),
      const ProductModel(
        id: 'PRD-123',
        name: 'Ultra Milk Susu UHT Stroberi',
        unit: '250 ml',
        sellingPrice: 7000,
        costPrice: 5800,
        stock: 12,
        category: 'Minuman & Susu',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-123-ultra-milk-susu-uht-stroberi-09010248.webp',
      ),
      const ProductModel(
        id: 'PRD-124',
        name: 'Suplemen IPI Vitamin B Complex + B12',
        unit: '45 tablet',
        sellingPrice: 7500,
        costPrice: 6000,
        stock: 14,
        category: 'Kebersihan',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-124-suplemen-ipi-vitamin-b-complex-b12-60119015.webp',
      ),
      const ProductModel(
        id: 'PRD-125',
        name: 'Meja Makan WOW Spaghetti Bolognese',
        unit: '80 gram',
        sellingPrice: 4000,
        costPrice: 3100,
        stock: 15,
        category: 'Sembako',
        imagePath:
            'https://r2-tomugo.zenx.my.id/products/prd-125-meja-makan-wow-spaghetti-bolognese-01526231.webp',
      ),
    ]);
  }
}
