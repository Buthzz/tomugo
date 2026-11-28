# Spesifikasi UI/UX — Perbaikan Snackbar Pembeli & Role-Based Guided Tour TOMUGO

- **Pengembang / UI/UX Owner**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Identitas Brand**: TOMUGO (Toko Muttoyah Go) · Primary `#019FDE` · Material 3 · Mobile-First Android (Bahasa Indonesia)
- **Lingkup**: `frontend/tomugo_app` & `docs/ui-ux`

---

## 1. Perbaikan Snackbar Umpan Balik Keranjang Pembeli

### Akar Masalah Sebelumnya
1. Pada Flutter 3.47.9 Material 3, konstruktor `SnackBar` menetapkan `persist = persist ?? action != null`. Akibatnya, `SnackBar` yang memiliki `SnackBarAction(label: 'Lihat Keranjang', ...)` **tidak pernah hilang otomatis** jika `persist: false` tidak ditentukan secara eksplisit.
2. Penggunaan `Scaffold` bersarang antara `BuyerMainScreen` dan `HomePage` serta `behavior` default `SnackBarBehavior.fixed` membuat banner gelap terlalu besar dan terasa menutupi area navigasi bawah.
3. `ProductDetailBottomSheet` sebelumnya tetap menampilkan tombol `Lihat Keranjang` meskipun penambahan ke keranjang gagal, tidak menghapus antrean snackbar saat tombol ditekan berulang, dan tidak menutup snackbar saat berpindah halaman/tab.

### Standar Perilaku Resmi (`CartFeedbackSnackBar`)
- **Hanya tampil pada keberhasilan nyata**: `CartFeedbackSnackBar.showAddedToCart(context)` dipanggil eksklusif saat `CartController.addToCart` mengembalikan `isSuccess == true`.
- **Pesan & Aksi**: `"Barang ditambahkan ke keranjang"` dengan aksi `"Lihat Keranjang"` menuju `/cart`.
- **Durasi & Auto-Dismiss**: `Duration(milliseconds: 2500)` dengan `persist: false` dan `dismissDirection: DismissDirection.horizontal`.
- **Tata Letak & Visual**: `SnackBarBehavior.floating`, `backgroundColor: AppColors.primaryDark` (`#0077A8`), `BorderRadius.circular(12)`, `margin: EdgeInsets.fromLTRB(16, 0, 16, 12)`, tinggi ringkas satu baris, melayang di atas `BottomNavigationBar` tanpa menutupi navigasi utama.
- **Anti-Stacking & Lifecycle Navigasi**: Memanggil `clearSnackBars()` sebelum menampilkan snackbar baru, serta menutup snackbar otomatis ketika berpindah tab atau route melalui `SnackBarRouteDismissObserver` pada `MaterialApp`.

---

## 2. Role-Based Guided Tour (Onboarding Interaktif)

### Prinsip Desain & Keamanan Peran
- **Material 3 Minimalis TOMUGO**: Kartu putih (`#FFFFFF`) berbingkai tipis `AppColors.border`, progress bar & tombol utama `#019FDE`, scrim backdrop lembut (`#850F172A`) dengan cutout presisi 2px `#019FDE` tanpa efek neon atau animasi berlebih.
- **Berbasis Peran Terverifikasi**: Peran panduan diturunkan langsung dari sesi `AuthController`. Panduan **bukan role switcher** dan tidak pernah menampilkan panduan Owner kepada Pembeli/Kasir.
- **Persistensi Terisolasi**: Status penyelesaian disimpan persisten via `SharedPreferences` dengan kunci `tomugo_tour_<version>_<userId>_<role>`.
- **Non-Blocking**: Auto-start dilewati otomatis bila pengguna sedang melakukan transaksi aktif (keranjang POS terisi atau checkout sedang berlangsung).
- **Aksesibilitas & Reduced Motion**: Mematuhi `MediaQuery.disableAnimations`, menyediakan `Semantics(liveRegion: true)` serta label tombol ramah screen reader, dan tombol aksi berdimensi sentuh besar ($\ge$ 44–48 dp).
- **Putar Ulang**: Tersedia bagi seluruh peran melalui **Profil → Panduan Penggunaan**.

### Matriks Langkah Panduan per Peran (`v1`)

| Peran | Jumlah Langkah | Daftar Langkah | Isolasi Privasi |
| :--- | :---: | :--- | :--- |
| **Tamu (Guest)** | 3 | 1. Cari Produk Lebih Cepat<br>2. Saring Berdasarkan Kategori<br>3. Cek Harga & Ketersediaan Stok | Katalog publik saja; tidak membuka fitur privat dan tidak meminta autentikasi. |
| **Pembeli (Buyer)** | 7 | 1. Cari Produk<br>2. Pilih Kategori<br>3. Tambahkan ke Keranjang<br>4. Lihat Keranjang<br>5. Checkout & Pembayaran<br>6. Pantau Pesanan Saya<br>7. Kelola Profil & Alamat | Hanya fitur konsumen; tidak ada menu Owner/Kasir. |
| **Kasir (Cashier)** | 6 | 1. Beranda Kasir<br>2. Cari & Pilih Produk POS<br>3. Tambahkan ke Keranjang POS<br>4. Hitung Total & Kembalian<br>5. Proses Transaksi<br>6. Konfirmasi Pesanan Online | Tidak menampilkan Laporan Penjualan maupun Pengaturan Kasir/Owner. |
| **Pemilik Toko (Owner)** | 6 | 1. Dashboard Ringkasan<br>2. Kelola Produk<br>3. Kelola Stok<br>4. Pantau Transaksi & Pesanan<br>5. Laporan Penjualan<br>6. Pengaturan Kasir | Mencakup seluruh 5 tab Owner + tombol Pengaturan header. |
