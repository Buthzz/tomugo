import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/product_thumbnail.dart';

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
      expect(product.imagePath, isNull);
      expect(product.hasImage, isFalse);
    });

    test(
        'ProductModel.toJson, fromJson, dan copyWith mempertahankan nilai category dan imagePath baru (TMG-44)',
        () {
      const product = ProductModel(
        id: 'PRD-TEST-002',
        name: 'Deterjen Bubuk',
        unit: '500 gram',
        sellingPrice: 12000,
        costPrice: 9000,
        stock: 8,
        category: 'Kebersihan',
        imagePath: 'assets/images/products/prd-006-indomie.webp',
      );

      expect(product.hasImage, isTrue);

      final json = product.toJson();
      expect(json['category'], 'Kebersihan');
      expect(json['image_path'], 'assets/images/products/prd-006-indomie.webp');

      final restored = ProductModel.fromJson(json);
      expect(restored.imagePath, 'assets/images/products/prd-006-indomie.webp');
      expect(restored.hasImage, isTrue);

      final updated = product.copyWith(stock: 10);
      expect(updated.category, 'Kebersihan');
      expect(updated.imagePath, 'assets/images/products/prd-006-indomie.webp');
      expect(updated.stock, 10);
      expect(updated.sellingPrice, 12000);
      expect(updated.grossProfit, 3000);
      expect(updated.formattedGrossProfit, 'Rp3.000');

      // Verifikasi penghapusan foto produk via clearImagePath (TMG-23)
      final cleared = updated.copyWith(clearImagePath: true);
      expect(cleared.imagePath, isNull);
      expect(cleared.hasImage, isFalse);
      expect(cleared.name, 'Deterjen Bubuk');
    });

    test(
        'ProductThumbnail.validateImageFile dan isValidNetworkImageUrl memvalidasi tipe file, ukuran, dan skema URL (TMG-23)',
        () {
      // Tipe file valid & ukuran di bawah 2 MB
      expect(
        ProductThumbnail.validateImageFile(
          fileNameOrPath: 'assets/images/products/prd-006-indomie.webp',
          fileSizeBytes: 512 * 1024,
        ),
        isNull,
      );
      expect(
        ProductThumbnail.validateImageFile(
          fileNameOrPath: 'foto_barang.jpg',
          fileSizeBytes: 1024 * 1024,
        ),
        isNull,
      );

      // Tipe file tidak didukung (.exe / .pdf)
      expect(
        ProductThumbnail.validateImageFile(fileNameOrPath: 'malware.exe'),
        contains('Format file tidak didukung'),
      );
      expect(
        ProductThumbnail.validateImageFile(fileNameOrPath: 'katalog.pdf'),
        contains('Format file tidak didukung'),
      );

      // Ukuran file melebihi batas 2 MB
      expect(
        ProductThumbnail.validateImageFile(
          fileNameOrPath: 'foto_resolusi_tinggi.png',
          fileSizeBytes: 3 * 1024 * 1024,
        ),
        contains('Ukuran gambar melebihi batas maksimal 2 MB'),
      );

      // Validasi URL gambar API
      expect(
        ProductThumbnail.isValidNetworkImageUrl(
          'https://cdn.tomugo.id/products/prd-006.webp',
        ),
        isTrue,
      );
      expect(
        ProductThumbnail.isValidNetworkImageUrl('ftp://invalid-host/img.webp'),
        isFalse,
      );
      expect(
        ProductThumbnail.isValidNetworkImageUrl('javascript:alert(1)'),
        isFalse,
      );
    });

    test(
        'ProductController backward compatibility: 125 produk (5 baseline + 120 foto WebP) serta CRUD tetap utuh',
        () {
      final controller = ProductController();
      controller.resetDefaultProducts();

      // Verifikasi 125 produk (5 produk pokok baseline + 120 produk dengan foto WebP)
      expect(controller.totalProductCount, 125);
      // PRD-001 menggunakan foto sembako asli (TMG-23), sedangkan PRD-004 tetap tanpa foto sebagai fallback
      expect(controller.getProductById('PRD-001')!.hasImage, isTrue);
      expect(controller.getProductById('PRD-004')!.hasImage, isFalse);

      // Pastikan seluruh 120 produk berfoto (PRD-006 s/d PRD-125) memiliki file .webp fisik di disk
      for (int i = 6; i <= 125; i++) {
        final pid = 'PRD-${i.toString().padLeft(3, '0')}';
        final prod = controller.getProductById(pid);
        expect(prod, isNotNull, reason: 'Produk $pid harus terdaftar');
        expect(prod!.hasImage, isTrue,
            reason: 'Produk $pid wajib memiliki foto');
        expect(
          prod.imagePath,
          contains('prd-${i.toString().padLeft(3, '0')}-'),
          reason: 'Nama file/URL .webp harus 1-to-1 dengan ID $pid',
        );
        if (prod.imagePath!.startsWith('assets/')) {
          expect(
            File(prod.imagePath!).existsSync(),
            isTrue,
            reason: 'File aset ${prod.imagePath} harus ada di disk',
          );
        } else {
          expect(prod.imagePath!.startsWith('http'), isTrue);
        }
      }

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
      expect(controller.totalProductCount, 126);
      expect(controller.getProductById('PRD-NEW-001'), isNotNull);

      // Verifikasi hapus barang
      controller.deleteProduct('PRD-NEW-001');
      expect(controller.totalProductCount, 125);
      expect(controller.getProductById('PRD-NEW-001'), isNull);
    });
  });
}
