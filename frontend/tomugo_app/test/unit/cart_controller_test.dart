import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/order_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/fake_order_repository.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/cart_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';

void main() {
  group('TMG-57 / TMG-54: CartController Unit Test Suite', () {
    late CartController cartController;
    late AuthController authController;
    late ProductController productController;
    late FakeOrderRepository fakeOrderRepository;

    const dummyUserA = AuthUser(
      id: 'USR-BUYER-001',
      name: 'Pembeli Budi',
      email: 'budi@gmail.com',
      phoneNumber: '081234567890',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    const dummyUserB = AuthUser(
      id: 'USR-BUYER-002',
      name: 'Pembeli Siti',
      email: 'siti@gmail.com',
      phoneNumber: '089876543210',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    const productMinyak = ProductModel(
      id: 'PRD-TEST-MINYAK',
      name: 'Minyak Goreng 1L',
      unit: '1 liter',
      sellingPrice: 18000,
      costPrice: 15000,
      stock: 10,
      category: 'Sembako',
    );

    const productGula = ProductModel(
      id: 'PRD-TEST-GULA',
      name: 'Gula Pasir 1kg',
      unit: '1 kg',
      sellingPrice: 17000,
      costPrice: 14000,
      stock: 5,
      category: 'Sembako',
    );

    const productBeras = ProductModel(
      id: 'PRD-TEST-BERAS',
      name: 'Beras Pulen 5kg',
      unit: '5 kg',
      sellingPrice: 72000,
      costPrice: 65000,
      stock: 0, // Habis
      category: 'Sembako',
    );

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      productController = ProductController();
      fakeOrderRepository = FakeOrderRepository();

      cartController = CartController(
        orderRepository: fakeOrderRepository,
        productController: productController,
        authController: authController,
      );

      // Bersihkan state memori
      cartController.clearAll();
      productController.addProduct(productMinyak);
      productController.addProduct(productGula);
      productController.addProduct(productBeras);
      authController.setCurrentUser(dummyUserA);
    });

    tearDown(() {
      cartController.clearAll();
      fakeOrderRepository.clear();
    });

    test('1. Tambah satu item ke keranjang belanja', () {
      final res = cartController.addToCart(productMinyak, quantity: 2);

      expect(res.isSuccess, isTrue);
      expect(cartController.itemCount, equals(2));
      expect(cartController.items.length, equals(1));
      expect(cartController.items.first.product.id, equals('PRD-TEST-MINYAK'));
      expect(cartController.items.first.quantity, equals(2));
      expect(cartController.items.first.subtotal, equals(36000));
    });

    test('2. Tambah item berbeda ke keranjang belanja', () {
      cartController.addToCart(productMinyak, quantity: 1);
      cartController.addToCart(productGula, quantity: 2);

      expect(cartController.items.length, equals(2));
      expect(cartController.itemCount, equals(3));
      expect(
          cartController.getQuantityForProduct('PRD-TEST-MINYAK'), equals(1));
      expect(cartController.getQuantityForProduct('PRD-TEST-GULA'), equals(2));
    });

    test('3. Tambah dan kurangi jumlah item (stepper kuantitas)', () {
      cartController.addToCart(productMinyak, quantity: 2);

      // Tambah kuantitas (increment)
      final incOk = cartController.incrementQuantity('PRD-TEST-MINYAK');
      expect(incOk, isTrue);
      expect(
          cartController.getQuantityForProduct('PRD-TEST-MINYAK'), equals(3));
      expect(cartController.items.first.subtotal, equals(54000));

      // Kurangi kuantitas (decrement)
      cartController.decrementQuantity('PRD-TEST-MINYAK');
      expect(
          cartController.getQuantityForProduct('PRD-TEST-MINYAK'), equals(2));
      expect(cartController.items.first.subtotal, equals(36000));
    });

    test('4. Hapus item dari keranjang belanja secara spesifik', () {
      cartController.addToCart(productMinyak, quantity: 2);
      cartController.addToCart(productGula, quantity: 1);

      expect(cartController.items.length, equals(2));
      cartController.removeItem('PRD-TEST-MINYAK');

      expect(cartController.items.length, equals(1));
      expect(cartController.isInCart('PRD-TEST-MINYAK'), isFalse);
      expect(cartController.isInCart('PRD-TEST-GULA'), isTrue);
    });

    test('5. Keranjang kosong dan empty state getters', () {
      expect(cartController.isEmpty, isTrue);
      expect(cartController.isNotEmpty, isFalse);
      expect(cartController.itemCount, equals(0));
      expect(cartController.totalAmount, equals(0));
      expect(cartController.formattedTotalAmount, equals('Rp0'));

      cartController.addToCart(productMinyak, quantity: 1);
      expect(cartController.isEmpty, isFalse);

      cartController.clearCart();
      expect(cartController.isEmpty, isTrue);
    });

    test(
        '6. Total belanja dihitung otomatis berbasis integer Rupiah tanpa desimal',
        () {
      cartController.addToCart(productMinyak,
          quantity: 3); // 3 x 18.000 = 54.000
      cartController.addToCart(productGula, quantity: 2); // 2 x 17.000 = 34.000

      // Subtotal = 54.000 + 34.000 = 88.000
      expect(cartController.totalAmount, equals(88000));
      expect(cartController.formattedTotalAmount, equals('Rp88.000'));
    });

    test('7. Stok habis: penolakan produk out-of-stock (stock <= 0)', () {
      final res = cartController.addToCart(productBeras, quantity: 1);

      expect(res.isSuccess, isFalse);
      expect(res.status, equals(AddToCartStatus.outOfStock));
      expect(res.message, contains('stok produk ini sedang habis'));
      expect(cartController.isEmpty, isTrue);
    });

    test(
        '8. Jumlah melebihi stok: kuantitas disesuaikan dan dibatasi maksimal stok',
        () {
      // productGula stok = 5
      final res = cartController.addToCart(productGula, quantity: 10);

      expect(res.status, equals(AddToCartStatus.exceedsStock));
      expect(cartController.getQuantityForProduct('PRD-TEST-GULA'), equals(5));
      expect(
          res.message, contains('Kuantitas disesuaikan dengan sisa stok (5)'));

      // Mencoba menambah lagi saat sudah 5
      final incOk = cartController.incrementQuantity('PRD-TEST-GULA');
      expect(incOk, isFalse);
      expect(cartController.getQuantityForProduct('PRD-TEST-GULA'), equals(5));
    });

    test(
        '9. Guest boleh mengisi keranjang lokal, checkout tanpa login tetap ditolak, lalu merge bersih ke Pembeli (REQ-ORD-02 / TMG-88)',
        () async {
      authController.setCurrentUser(null);
      expect(authController.isAuthenticated, isFalse);

      // Guest dapat menambahkan produk ke keranjang lokal tanpa memanggil API
      final addRes = cartController.addToCart(productMinyak);
      expect(addRes.isSuccess, isTrue);
      expect(
          cartController.activeUserId, equals(CartController.guestCartUserId));
      expect(cartController.itemCount, equals(1));

      // Checkout tetap ditolak selama belum login
      expect(
        () async => await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: 'Alamat Test',
        ),
        throwsA(isA<Exception>()),
      );
      expect(cartController.errorMessage, contains('belum masuk'));

      // Saat Pembeli A masuk, keranjang Guest berpindah ke Pembeli A tanpa bocor ke Pembeli B
      authController.setCurrentUser(dummyUserA);
      expect(cartController.activeUserId, equals(dummyUserA.id));
      expect(cartController.itemCount, equals(1));

      authController.setCurrentUser(dummyUserB);
      expect(cartController.activeUserId, equals(dummyUserB.id));
      expect(cartController.itemCount, equals(0));
    });

    test('10. Login kembali ke flow: setelah login keranjang dapat digunakan',
        () {
      authController.setCurrentUser(null);
      expect(cartController.items, isEmpty);

      // Login kembali sebagai User A
      authController.setCurrentUser(dummyUserA);
      cartController.addToCart(productMinyak, quantity: 2);

      expect(cartController.itemCount, equals(2));
      expect(cartController.items.first.product.id, equals('PRD-TEST-MINYAK'));
    });

    test('11. Checkout berhasil dari fake repository (TMG-54)', () async {
      cartController.addToCart(productMinyak, quantity: 2); // 36.000
      cartController.addToCart(productGula, quantity: 1); // 17.000
      // Total 53.000

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'Ambil di Toko',
        paymentMethod: 'qris',
      );

      expect(order, isNotNull);
      expect(order.orderNumber, startsWith('TMG-ORD-'));
      expect(order.buyerId, equals(dummyUserA.id));
      expect(order.buyerName, equals(dummyUserA.name));
      expect(order.totalAmount, equals(53000));
      expect(order.deliveryType, equals('pickup'));
      expect(order.status, equals(OrderStatus.pendingPayment));
      expect(order.status.label, equals('Menunggu Pembayaran'));

      // Keranjang belanja kosong setelah checkout sukses
      expect(cartController.isEmpty, isTrue);
    });

    test('12. Checkout berhasil dengan biaya pengantaran kurir', () async {
      cartController.addToCart(productMinyak, quantity: 1); // 18.000

      final order = await cartController.checkout(
        deliveryType: 'store_delivery',
        shippingAddress: 'Dusun Krajan RT 02 RW 01',
        shippingCost: 0, // Kurir Toko radius <= 3km gratis Rp0 (SRS Q20)
        notes: 'Pintu gerbang hitam',
      );

      expect(order.deliveryType, equals('store_delivery'));
      expect(order.shippingCost, equals(0));
      expect(order.totalAmount, equals(18000));
      expect(order.notes, equals('Pintu gerbang hitam'));
    });

    test('13. Status pesanan resmi wajib "Menunggu Pembayaran" (TMG-54 AC #3)',
        () async {
      cartController.addToCart(productGula, quantity: 1);

      final order = await cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'Ambil Sendiri',
      );

      expect(order.status, equals(OrderStatus.pendingPayment));
      expect(order.status.label, equals('Menunggu Pembayaran'));
    });

    test(
        '14. Error simulasi jaringan (simulateNetworkError) tertangani anggun tanpa data korup',
        () async {
      cartController.addToCart(productMinyak, quantity: 1);
      fakeOrderRepository.simulateNetworkError = true;

      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: 'Ambil di Toko',
        );
        fail('Seharusnya melempar Exception');
      } catch (e) {
        expect(e, isA<Exception>());
      }

      expect(cartController.errorMessage, isNotNull);
      expect(
          cartController.errorMessage, contains('Koneksi internet terputus'));
      // Keranjang TIDAK dihapus saat transaksi gagal agar pembeli tidak kehilangan data belanja
      expect(cartController.items.isNotEmpty, isTrue);
      expect(cartController.isCheckingOut, isFalse);
    });

    test(
        '15. Tombol checkout tidak menghasilkan duplicate submission (_isCheckingOut guard)',
        () async {
      cartController.addToCart(productMinyak, quantity: 1);
      fakeOrderRepository.simulatedDelay = const Duration(milliseconds: 50);

      // Panggil checkout pertama
      final future1 = cartController.checkout(
        deliveryType: 'pickup',
        shippingAddress: 'Ambil di Toko',
      );

      // Panggilan kedua saat masih berlangsung harus ditolak
      try {
        await cartController.checkout(
          deliveryType: 'pickup',
          shippingAddress: 'Ambil di Toko',
        );
        fail('Seharusnya ditolak karena sedang proses');
      } catch (e) {
        expect(e.toString(), contains('sedang berlangsung'));
      }

      final order = await future1;
      expect(order, isNotNull);
    });

    test(
        '16. Isolasi data: Akun A tidak dapat mengakses keranjang belanja Akun B',
        () {
      // User A berbelanja Minyak
      authController.setCurrentUser(dummyUserA);
      cartController.addToCart(productMinyak, quantity: 3);
      expect(cartController.itemCount, equals(3));
      expect(
          cartController.items.first.product.name, equals('Minyak Goreng 1L'));

      // Pindah ke User B
      authController.setCurrentUser(dummyUserB);
      expect(cartController.isEmpty, isTrue);

      // User B belanja Gula
      cartController.addToCart(productGula, quantity: 1);
      expect(cartController.itemCount, equals(1));
      expect(cartController.items.first.product.name, equals('Gula Pasir 1kg'));

      // Kembali ke User A, keranjang minyak tetap utuh
      authController.setCurrentUser(dummyUserA);
      expect(cartController.itemCount, equals(3));
      expect(
          cartController.items.first.product.name, equals('Minyak Goreng 1L'));
    });

    test('17. Logout dan login akun berbeda tidak membocorkan cart sebelumnya',
        () {
      // User A isi keranjang
      authController.setCurrentUser(dummyUserA);
      cartController.addToCart(productMinyak, quantity: 2);
      expect(cartController.itemCount, equals(2));

      // User A logout
      authController.setCurrentUser(null);
      expect(cartController.items, isEmpty);

      // User B login
      authController.setCurrentUser(dummyUserB);
      expect(cartController.items, isEmpty);
    });
  });
}
