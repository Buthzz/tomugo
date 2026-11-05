---
name: flutter-reactive-state
description: Arsitektur pengelolaan state in-memory reaktif Flutter untuk prototipe interaktif TOMUGO tanpa backend/database. Mengatur manipulasi CRUD produk, sinkronisasi state Owner & Kasir POS, keranjang transaksi, validasi formulir, dan MockAuthRepository.
---

# Flutter Reactive State Management Skill — TOMUGO

Skill resmi untuk mengimplementasikan antarmuka interaktif yang dinamis menggunakan arsitektur **in-memory reactive state** bawaan Flutter tanpa ketergantungan pada backend API atau database eksternal.

---

## 1. Kapan Menggunakan Skill Ini

Gunakan skill ini setiap kali:
- Mengimplementasikan fitur CRUD barang (tambah, lihat, ubah harga/stok, hapus produk).
- Membangun transaksi Point of Sale (POS) kasir interaktif (tambah item ke keranjang, ubah kuantitas, hitung subtotal & kembalian uang tunai, cetak nota).
- Menghubungkan sinkronisasi data antar-halaman secara instan (misal: perubahan stok di katalog langsung ter-update di layar kasir dan dashboard omzet owner).
- Mengelola state autentikasi demo (Login Email/Password, Google Sign-In decision flow Case A, B, C, D).
- Menyediakan status komprehensif pada UI: loading spinner, empty state list, error banner, dan success feedback.

---

## 2. Batasan & Prinsip Arsitektur Baku (Strict Constraints)

1. **Frontend-Only Interactive Prototype**:
   - DILARANG memanggil endpoint REST API jaringan sungguhan atau menyambungkan database PostgreSQL/SQLite dalam mode demo ini.
   - Seluruh mutasi data disimpan secara in-memory selama lifecycle aplikasi aktif.
2. **Native Flutter State Management (No Heavy Overhead)**:
   - Gunakan pendekatan bawaan Flutter yang sudah diadopsi proyek TOMUGO:
     - **`setState`**: Khusus untuk local widget state sederhana (misal: visibilitas password, tab index aktif, pemilihan filter kategori lokal).
     - **`ChangeNotifier`** (Singleton Controller Pattern): Untuk state global/modul yang dibagikan antarlayar (`ProductController`, `PosController`, `AuthController`).
     - **`ValueNotifier`**: Untuk reactive value tunggal (misal: counter kuantitas sederhana).
   - JANGAN menambahkan library state management pihak ketiga (seperti Riverpod, Bloc, MobX, GetX) hanya untuk prototype mock in-memory, kecuali disetujui secara eksplisit oleh Codeowner (`@ZekkCode`).
3. **Pemisahan Lapisan yang Jelas (Clean Separation)**:
   - Lapisan Data: Model data `@immutable` dengan metode `copyWith`, `toJson`, dan `fromJson`.
   - Lapisan Logic/Controller: Class turunan `ChangeNotifier` yang memegang list state, getter unmodifiable, dan metode mutasi data (`notifyListeners()`).
   - Lapisan Tampilan (Presentation): Widget murni yang me-listen controller via `ListenableBuilder` atau `addListener`.
   - Pola ini menjamin bahwa saat tim Backend Go Gin menyelesaikan REST API nanti, controller dapat dimigrasikan ke HTTP repository tanpa merombak satu baris pun kode tampilan UI.
4. **Validasi Bisnis yang Ketat**:
   - Produk dengan stok 0 tidak boleh ditambahkan ke keranjang kasir.
   - Kuantitas pesanan kasir tidak boleh melebihi stok yang tersedia.
   - Uang tunai yang dibayarkan kasir tidak boleh lebih kecil dari total belanjaan.
   - Penghapusan produk WAJIB melalui dialog konfirmasi persetujuan pengguna.
5. **ID Unik untuk Data**:
   - Setiap dummy product atau item transaksi wajib memiliki identifier unik (string UUID atau timestamp) agar mutasi edit dan delete tidak salah sasaran.

---

## 3. Langkah Kerja & Pola Desain State

### Langkah 1: Deklarasi Model Data Imutable
Selalu buat model data yang tidak dapat diubah langsung (*immutable*):
```dart
@immutable
class ProductModel {
  final String id;
  final String name;
  final String category;
  final int sellPrice;
  final int buyPrice;
  final int stock;

  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.sellPrice,
    required this.buyPrice,
    required this.stock,
  });

  ProductModel copyWith({
    String? id,
    String? name,
    String? category,
    int? sellPrice,
    int? buyPrice,
    int? stock,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      sellPrice: sellPrice ?? this.sellPrice,
      buyPrice: buyPrice ?? this.buyPrice,
      stock: stock ?? this.stock,
    );
  }
}
```

### Langkah 2: Pembuatan Singleton State Controller
Gunakan pola `ChangeNotifier` dengan singleton constructor:
```dart
class ProductController extends ChangeNotifier {
  static final ProductController _instance = ProductController._internal();
  factory ProductController() => _instance;
  ProductController._internal() {
    _loadInitialDummyProducts();
  }

  final List<ProductModel> _products = [];
  List<ProductModel> get products => List.unmodifiable(_products);

  void addProduct(ProductModel product) {
    _products.insert(0, product);
    notifyListeners();
  }

  void updateProduct(ProductModel updated) {
    final index = _products.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      _products[index] = updated;
      notifyListeners();
    }
  }

  void deleteProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  void reduceStock(String productId, int quantity) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final current = _products[index];
      final newStock = (current.stock - quantity).clamp(0, 999999);
      _products[index] = current.copyWith(stock: newStock);
      notifyListeners();
    }
  }
}
```

### Langkah 3: Integrasi Reactive UI
Gunakan `ListenableBuilder` bawaan Flutter modern untuk me-rebuild widget saat data berubah:
```dart
class ProductListScreen extends StatelessWidget {
  final ProductController controller = ProductController();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.products;
        if (items.isEmpty) {
          return const EmptyProductView();
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (ctx, i) => ProductCard(product: items[i]),
        );
      },
    );
  }
}
```

### Langkah 4: Sinkronisasi Transaksi POS Kasir dengan Stok
Saat kasir menekan tombol *Selesaikan Transaksi*:
1. Potong stok tiap item pada `ProductController.reduceStock()`.
2. Simpan transaksi ke riwayat transaksi in-memory di `PosController`.
3. Tampilkan dialog bukti nota transaksi (`ReceiptDialog`).
4. Bersihkan keranjang kasir (`clearCart()`).
5. Dashboard Owner (`OwnerSummaryPage`) otomatis merefleksikan penambahan omzet dan pengurangan sisa stok secara real-time.

---

## 4. Acceptance Criteria

- [ ] Penambahan, pengeditan, dan penghapusan produk langsung terlihat pada UI seketika tanpa jeda reload.
- [ ] Transaksi kasir memotong stok barang secara akurat di seluruh layar aplikasi.
- [ ] Dashboard owner menghitung total jenis produk, peringatan stok menipis, dan omzet secara dinamis dari controller.
- [ ] Tersedia MockAuthRepository yang mendukung pengujian 12+ skenario login, Google OAuth, penautan akun, dan lengkapi profil.
- [ ] Zero crash atau out-of-index error saat manipulasi data dilakukan secara berulang-ulang.
