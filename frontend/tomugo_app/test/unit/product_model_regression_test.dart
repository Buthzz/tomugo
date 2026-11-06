import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';

void main() {
  group('ProductModel & ProductController Backward Compatibility Regression',
      () {
    test(
        'ProductModel.fromJson lama tanpa field category menghasilkan default Sembako',
        () {
      // JSON format lama dari backend/sprint sebelumnya
      final oldJson = {
        'id': 'PRD-TEST-001',
        'name': 'Garam Dapur',
        'unit': '250 gram',
        'selling_price': 3000,
        'cost_price': 2000,
        'stock': 15,
        'icon_name': 'salt',
      };

      final product = ProductModel.fromJson(oldJson);

      expect(product.id, 'PRD-TEST-001');
      expect(product.name, 'Garam Dapur');
      expect(product.sellingPrice, 3000);
      expect(product.costPrice, 2000);
      expect(product.stock, 15);
      // Memastikan backward-compatibility terpenuhi
      expect(product.category, 'Sembako');
    });

    test('ProductModel.toJson dan copyWith mempertahankan nilai category baru',
        () {
      const product = ProductModel(
        id: 'PRD-TEST-002',
        name: 'Deterjen Bubuk',
        unit: '500 gram',
        sellingPrice: 12000,
        costPrice: 9000,
        stock: 8,
        category: 'Kebersihan',
      );

      final json = product.toJson();
      expect(json['category'], 'Kebersihan');

      final updated = product.copyWith(stock: 10);
      expect(updated.category, 'Kebersihan');
      expect(updated.stock, 10);
      expect(updated.sellingPrice, 12000);
    });

    test(
        'ProductController backward compatibility: CRUD dan manipulasi stok tetap utuh',
        () {
      final controller = ProductController();
      controller.resetDefaultProducts();

      // Verifikasi 5 produk bawaan tetap utuh
      expect(controller.totalProductCount, 5);

      // Verifikasi reduceStock untuk alur kasir/POS
      final initialStock = controller.getProductById('PRD-001')!.stock;
      controller.reduceStock('PRD-001', 4);
      expect(controller.getProductById('PRD-001')!.stock, initialStock - 4);

      // Verifikasi penambahan barang oleh Owner (CRUD)
      const newProduct = ProductModel(
        id: 'PRD-NEW-001',
        name: 'Kecap Manis',
        unit: '220 ml',
        sellingPrice: 11000,
        costPrice: 8500,
        stock: 20,
        category: 'Sembako',
      );
      controller.addProduct(newProduct);
      expect(controller.totalProductCount, 6);
      expect(controller.getProductById('PRD-NEW-001'), isNotNull);

      // Verifikasi hapus barang
      controller.deleteProduct('PRD-NEW-001');
      expect(controller.totalProductCount, 5);
      expect(controller.getProductById('PRD-NEW-001'), isNull);
    });
  });
}
