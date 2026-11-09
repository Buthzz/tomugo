// Kontrak interface repositori produk untuk lapisan Domain TOMUGO
import '../../data/models/product_model.dart';

/// Kontrak repositori produk untuk membaca dan mengelola katalog
abstract class ProductRepository {
  /// Mengambil daftar katalog produk untuk publik / pembeli dari backend API
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    int page = 1,
    int limit = 100,
  });

  /// Mengambil detail satu produk berdasarkan ID
  Future<ProductModel?> getProductById(String id);
}
