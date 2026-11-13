// Kontrak interface repositori produk untuk lapisan Domain TOMUGO (TMG-23, TMG-33, TMG-33, TMG-37, TMG-45)
import '../../data/models/product_model.dart';

/// Kontrak repositori produk untuk membaca dan mengelola katalog dan inventaris
abstract class ProductRepository {
  /// Mengambil daftar katalog produk untuk publik / pembeli dari backend API
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  });

  /// Mengambil seluruh produk internal untuk Owner / Kasir
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
    String? token,
  });

  /// Mengambil detail satu produk berdasarkan ID
  Future<ProductModel?> getProductById(String id, {String? token});

  /// Membuat produk baru ke backend (Khusus Owner)
  Future<ProductModel> createProduct(ProductModel product, {String? token});

  /// Memperbarui data produk ke backend (Khusus Owner)
  Future<ProductModel> updateProduct(ProductModel product, {String? token});

  /// Menghapus produk dari backend (Khusus Owner)
  Future<bool> deleteProduct(String id, {String? token});

  /// Mengambil daftar peringatan stok menipis (Khusus Owner)
  Future<List<ProductModel>> getLowStockAlerts({String? token});

  /// Menambah stok produk (Restock barang masuk)
  Future<bool> addStock({
    required String productId,
    required int quantity,
    String? notes,
    String? token,
  });

  /// Menyesuaikan stok produk (Opname / koreksi)
  Future<bool> adjustStock({
    required String productId,
    required int newStock,
    String? reason,
    String? token,
  });
}
