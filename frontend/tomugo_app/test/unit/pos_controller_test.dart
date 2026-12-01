import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';

void main() {
  late ProductController productController;
  late PosController posController;

  setUp(() {
    productController = ProductController();
    posController = PosController();
    productController.resetDefaultProducts();
    posController.resetDemoData();
  });

  group('PosController & In-Memory State Tests', () {
    test('Tambah produk ke keranjang kasir dan hitung subtotal', () {
      final product =
          productController.allProducts.first; // Minyak Goreng (18.000)
      final success = posController.addToCart(product);

      expect(success, isTrue);
      expect(posController.cartItems.length, 1);
      expect(posController.totalCartItemCount, 1);
      expect(posController.totalCartPrice, 18000);
    });

    test('Ubah kuantitas produk dalam keranjang (+1 dan -1)', () {
      final product = productController.allProducts.first;
      posController.addToCart(product);

      posController.updateQuantity(product.id, 1);
      expect(posController.totalCartItemCount, 2);
      expect(posController.totalCartPrice, 36000);

      posController.updateQuantity(product.id, -1);
      expect(posController.totalCartItemCount, 1);
      expect(posController.totalCartPrice, 18000);

      // Kurang sampai 0 otomatis menghapus dari keranjang
      posController.updateQuantity(product.id, -1);
      expect(posController.cartItems, isEmpty);
      expect(posController.totalCartPrice, 0);
    });

    test('Tidak boleh menjual produk melebihi batas stok tersedia', () {
      // PRD-003 Beras Pulen stoknya 4
      final beras = productController.getProductById('PRD-003')!;
      expect(beras.stock, 4);

      // Tambah 4 kali berhasil
      for (int i = 0; i < 4; i++) {
        expect(posController.addToCart(beras), isTrue);
      }

      // Tambah ke-5 gagal karena stok habis
      expect(posController.addToCart(beras), isFalse);
      expect(posController.cartItems.first.quantity, 4);
    });

    test(
        'Checkout kasir berhasil memotong stok produk dan menambah riwayat transaksi',
        () {
      final product =
          productController.getProductById('PRD-001')!; // Minyak stok 24
      final initialStock = product.stock;

      posController.addToCart(product);
      posController.addToCart(product); // Qty: 2, Total: 36.000

      final initialSales = posController.todayTotalSales;
      final initialTxCount = posController.todayTransactionCount;

      // Bayar dengan Rp50.000 (Kembalian: Rp14.000)
      final tx =
          posController.checkout(paidAmount: 50000, cashierName: 'Kasir Uji');

      expect(tx, isNotNull);
      expect(tx!.totalAmount, 36000);
      expect(tx.paidAmount, 50000);
      expect(tx.changeAmount, 14000);
      expect(tx.cashierName, 'Kasir Uji');

      // Keranjang harus kembali kosong
      expect(posController.cartItems, isEmpty);

      // Stok produk harus berkurang 2 di ProductController
      final updatedProduct = productController.getProductById('PRD-001')!;
      expect(updatedProduct.stock, initialStock - 2);

      // Penjualan hari ini harus bertambah
      expect(posController.todayTotalSales, initialSales + 36000);
      expect(posController.todayTransactionCount, initialTxCount + 1);
    });

    test('Checkout gagal jika nominal uang bayar kurang dari total belanja',
        () {
      final product = productController.allProducts.first; // 18.000
      posController.addToCart(product);

      final tx =
          posController.checkout(paidAmount: 10000); // Kurang dari 18.000
      expect(tx, isNull);
      expect(posController.cartItems, isNotEmpty); // Keranjang tidak dihapus
    });

    test(
        'Reset state lokal mengembalikan produk ke awal dan membersihkan transaksi lokal tanpa data dummy',
        () {
      // Ubah data
      productController.reduceStock('PRD-001', 10);
      posController.clearCart();

      // Reset
      productController.resetDefaultProducts();
      posController.resetDemoData();

      final resetProduct = productController.getProductById('PRD-001')!;
      expect(resetProduct.stock, 24);
      expect(posController.todayTransactionCount, 0);
      expect(posController.todayTotalSales, 0);
    });
  });
}
