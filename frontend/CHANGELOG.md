# Changelog Frontend TOMUGO (Flutter)

Catatan riwayat perubahan antarmuka (UI/UX) dan modul mobile aplikasi TOMUGO di bawah pengelolaan Primary Codeowner Zakaria Mujur Prasetyo (`@ZekkCode`).

Format pencatatan mengikuti standar Conventional Commits Bahasa Indonesia.

---

## [Unreleased]

### Fixed
- **fix(ui)**: Pindahkan kontrol pengujian role mock dari halaman Auth ke header debug kanan atas (`TMG-18` / `PPL-02` / `PPL-03`).
  - Menghilangkan panel accordion "Skenario Pengujian Mock" dari antarmuka login aktif (`LoginPage`), memulihkan tampilan login dua langkah resmi yang bersih dan fokus pengguna tanpa mengorbankan parameter testing `initialMockCase`.
  - Memperkenalkan komponen `DebugTestModeButton` berikon flask (`Icons.science_outlined`) dengan tooltip "Mode Uji" pada sudut kanan atas header shell aplikasi (`OwnerHeader` dan `HomePage.appBar`).
  - Menyediakan modal bottom sheet `Mode Pengujian` untuk beralih cepat antar skenario peran mock: Pemilik Toko (`owner@tomugo.com`), Kasir (`kasir@tomugo.com`), dan Pembeli (`buyer@tomugo.com`).
  - **Keamanan Produksi Mutlak (Security & Zero-Backdoor)**: Kontrol dibungkus ketat dengan `kDebugMode` (pada release build menghasilkan `SizedBox.shrink()` tanpa backdoor URL/deep-link). Pergantian role hanya diizinkan jika runtime menggunakan `MockAuthRepository`. Jika dijalankan pada production repository, switching dinonaktifkan dengan peringatan informatif.
  - Alur pergantian role mengakhiri sesi lama secara higienis via `authController.logout()` lalu melakukan autentikasi ulang dengan akun fixture resmi dan navigasi `pushAndRemoveUntil((route) => false)`.
  - Penambahan suite pengujian widget komprehensif `test/widget/debug_role_switcher_test.dart` (9 skenario pengujian) dengan total 118/118 tests lulus 100%.
- **fix(ui)**: Perbaikan bilah navigasi bawah pembeli dan pengetatan RBAC header (`TMG-15` / `PPL-02` / `PPL-03` / `TMG-44`).
  - **Shell Navigasi Pembeli (`BuyerMainScreen`)**: Menyediakan bilah navigasi bawah resmi khusus Pembeli dengan tepat 2 tab: `Beranda` (katalog belanja dan toggle Grid/List) dan `Profil` (akun & preferensi), membungkus rute resmi `/buyer/home` dengan state `IndexedStack`.
  - **Pembersihan Header Pembeli dari Tombol Admin (`HomePage`)**: Menghilangkan pintasan `Mode Pemilik (PPL-05)` dari header pembeli (menerapkan prinsip least privilege); memfungsikan ikon toko sebagai dialog informasi resmi Toko Muttoyah; menambahkan shortcut profil pengguna ke `ProfilePage`.
  - **Penyempurnaan Profil Pembeli (`ProfilePage`)**: Memperbaiki subtitle header akun pembeli, menambahkan lencana peran `Pembeli`, menyajikan menu Bantuan & Layanan Pelanggan serta Ketentuan Layanan & Privasi (PPL-03 isolasi data), serta aksi keluar sesi dengan dialog konfirmasi aman.
  - **Pengetatan RBAC**: Rute internal Owner (`/owner/*`) dan Kasir (`/pos`) ditolak ketat oleh `RouteGuard` bagi akun Pembeli dan dialihkan ke `AccessDeniedPage`.
  - Penambahan suite pengujian widget komprehensif `buyer_navigation_test.dart` (6 skenario pengujian) serta pembaruan skenario pengujian `rbac_navigation_test.dart` (total 115/115 tests lulus 100%).

### Added
- **feat(cart)**: Implementasi modul Keranjang Belanja dan Checkout Pembeli daring (`TMG-54` / `TMG-56` / `PPL-13`).
  - **Halaman Keranjang (`CartPage`)**: Menampilkan daftar belanja pengguna, thumbnail produk, nama barang, harga satuan, tombol kontrol kuantitas `[-]` dan `[+]`, tombol hapus item, serta total belanja otomatis dalam integer Rupiah.
  - **Halaman Checkout (`CheckoutPage`)**: Rangkuman pesanan lengkap dengan pilihan opsi pengiriman:
    1. Ambil Mandiri di Toko (`pickup`) — Rp0.
    2. Kurir Toko (`store_delivery`) — Rp0 untuk area dalam desa $\le$ 3 km (Gratis Ongkir Desa, sesuai SRS Appendix C / Q20).
    3. Kurir Reguler / Ekspedisi (`courier`) — flat Rp10.000 untuk pengiriman luar desa.
  - **Single Source of Truth State (`CartController`)**: Pengelolaan state in-memory reaktif keranjang belanja dengan proteksi stok fisik (tidak dapat menambahkan produk habis dan membatasi kuantitas tidak melebihi stok tersedia), perhitungan subtotal/total otomatis, serta pengosongan otomatis setelah checkout berhasil.
  - **Komponen Lencana Keranjang (`CartBadgeButton`)**: Menampilkan badge merah jumlah item aktif di sudut kanan atas header katalog pembeli (`HomePage`) dan bottom sheet detail produk (`ProductDetailBottomSheet`), dengan navigasi langsung ke halaman keranjang (`/cart`).
  - **Abstraksi Repositori Pesanan**: Kontrak antarmuka `OrderRepository` dengan implementasi `OrderRepositoryImpl` (koneksi REST API `POST /api/v1/orders` berpenanganan error terstruktur) serta `FakeOrderRepository` untuk pengujian dan development terisolasi tanpa backend live.
  - **Status Pesanan Resmi PPL-13**: Setiap pesanan baru diterbitkan dengan status resmi **"Menunggu Pembayaran"** (`pending_payment`) dan kode pesanan unik `ORD-YYYYMMDD-XXXXXX`.
- **test(api)**: Otomasi pengujian integrasi & unit API Keranjang Belanja & Checkout (`TMG-57` / `PPL-13`).
  - **Koleksi API Bruno Git-Native**: 14 skenario request `.bru` pada `docs/api/bruno/Orders/` mencakup CRUD keranjang, checkout pickup, checkout kurir desa, validasi auth (401), validasi keranjang kosong (400), validasi stok (400), anti-tampering harga server-side, idempotency key, dan isolasi data pesanan antar-pengguna (403).
  - **Koleksi Ekspor Postman v2.1.0**: File koleksi `docs/api/postman/tomugo-orders-checkout.postman_collection.json` lengkap dengan JavaScript test assertions (`pm.test`), validasi status code, penanganan variabel dinamis aman (`baseUrl`, token autentikasi, ID produk).
  - **Suite Pengujian Unit Flutter**: 17 unit test cases pada `test/unit/cart_controller_test.dart` menguji seluruh invariant logika belanja tanpa network call eksternal.
  - **Suite Pengujian Widget Flutter**: 4 widget test cases pada `test/widget/buyer_cart_checkout_test.dart` memvalidasi rendering keranjang, interaksi tombol, empty state, dan dialog konfirmasi checkout.
  - **Hasil Pengujian**: Seluruh pengujian Flutter lulus 100% (**168/168 tests PASS**). Pengujian integrasi live backend ditandai **BLOCKED** secara transparan menunggu penyelesaian backend handler `TMG-55` (`@Buthzz`).
- **docs(ui-ux)**: Spesifikasi Desain Figma Alur Pemesanan Online (`TMG-118`).
  - Penyusunan dokumen spesifikasi frame 01 s/d 04, token desain Material Design 3, komponen, spacing, dan palet warna `#019FDE` di `docs/ui-ux/specs-tmg-118-online-ordering.md` serta pencatatan tautan Figma di `docs/ui-ux/figma-links.md`.
- **feat(pos)**: Tambah pilihan tampilan produk Grid (2 kolom) & List dan integrasi foto katalog pada POS Kasir (`TMG-38` / `TMG-20` / `TMG-23`).
  - **Product View Organizer POS**: Kasir dapat mengubah mode tampilan produk antara Grid (default 2 kolom) dan List view via kontrol toggle `[Grid]` dan `[List]` di subheader produk kasir.
  - **Kartu Produk Grid Kasir (`PosProductGridCard`)**: Menampilkan thumbnail foto produk resmi (`ProductThumbnail`, `BoxFit.contain`), lencana status stok (Habis, Sisa N, Stok: N), nama produk maksimal 2 baris, harga jual resmi, serta tombol Tambah atau counter kuantitas interaktif.
  - **Kartu Produk List Kasir (`PosProductListCard`)**: Menampilkan foto produk di sisi kiri, nama barang, harga jual, status stok, serta tombol aksi cepat di sisi kanan.
  - **Preservasi Transaksi & Keranjang Aktif**: Mengganti mode tampilan antara Grid dan List mempertahankan seluruh state transaksi aktif (keranjang belanja, kuantitas item, pencarian teks, subtotal, dan total pembayaran) tanpa reset state.
  - **Integrasi Foto Katalog Tunggal (Single Source of Truth)**: Menghubungkan aset foto resmi yang sama dengan katalog Owner dan Pembeli berdasarkan `product.id` dan `product.imagePath` (`PRD-001`, `PRD-002`, `PRD-003`, `PRD-005`), serta fallback placeholder resmi untuk produk tanpa foto (`PRD-004`).
  - **Proteksi Logika Bisnis & RBAC**: Kasir tidak pernah melihat harga beli/modal (`costPrice`), margin laba, atau tombol manajemen barang. Barang dengan stok 0 dinonaktifkan secara otomatis. Identitas toko pada nota transaksi tetap terverifikasi sebagai **Toko Muttoyah**.
  - Penambahan suite pengujian widget komprehensif `pos_grid_list_test.dart` (14 skenario pengujian) dengan total 123/123 tests lulus 100%.
- **feat(ui)**: Pilihan tampilan barang Grid (2 kolom) & List serta integrasi foto sembako asli (`TMG-23` / `TMG-44` / `TMG-117`).
  - **Tampilan Grid & List (Product View Organizer)**: Mendukung pengalihan tampilan Grid (default 2 kolom, susunan awal 2×3 kartu) dan List pada antarmuka Owner (`ProductListPage`) dan antarmuka Pembeli (`HomePage`).
  - **Kartu Produk Grid Owner (`OwnerProductGridCard`)**: Menampilkan thumbnail berfokus visual (`BoxFit.contain`), badge stok, nama produk 2 baris, harga jual, harga beli (khusus pemilik), serta tombol aksi Ubah dan Hapus.
  - **Kartu Produk List Pembeli (`BuyerProductListCard`)**: Menampilkan thumbnail, nama barang, kategori, satuan, badge stok, dan harga jual tanpa membocorkan harga modal/beli pemilik.
  - **Preservasi State**: Pencarian teks (`TextField`) dan filter kategori stok tetap bertahan saat beralih antara tampilan Grid dan List tanpa reset state.
  - **Integrasi Foto Sembako Asli**: Menghubungkan aset foto sembako WebP teroptimasi (`.webp`) ke data default `ProductController` (`PRD-001`, `PRD-002`, `PRD-003`, `PRD-005`), dengan mempertahankan fallback placeholder pada `PRD-004`.
  - Penambahan pengujian widget komprehensif `product_view_organizer_test.dart` (4 skenario pengujian) dengan total 108/108 tests lulus 100%.
- **feat(ui)**: Refinement navigasi berbasis peran Owner/Kasir dan halaman Profil V2 (`TMG-20-15` / `TMG-20` / `TMG-15` / `TMG-117`).
  - **Navbar Pemilik (Owner)** disederhanakan menjadi tepat 5 tab utama: `Ringkasan`, `Barang`, `Pesanan`, `Laporan`, dan `Profil`.
  - Tombol **Pengaturan** dipindahkan dari bottom navigation ke ikon roda gigi di sudut kanan atas header (`OwnerHeader`), lengkap dengan menu pintas pengaturan akun kasir dan toko.
  - Akses POS (Kasir) oleh Pemilik dilakukan melalui shortcut interaktif *"Buka Kasir"* di `OwnerSummaryPage` dengan tombol navigasi kembali (`showBackButton: true`) yang mulus.
  - **Navbar Kasir (Cashier)** disederhanakan menjadi tepat 3 tab operasional terfokus: `Beranda` (katalog produk tanpa harga beli/aksi manajemen), `Kasir (POS)` (halaman transaksi penjualan), dan `Profil`.
  - Halaman **Profil (`ProfilePage`)** terpadu berbasis peran (mengadopsi hierarki visual Alfagift berpadu identitas desain TOMUGO): kartu identitas toko/pengguna dengan lencana peran (`Pemilik Toko` / `Kasir`), ringkasan akun, menu pengaturan operasional sesuai peran, serta aksi keluar akun aman dengan dialog konfirmasi.
  - Penegakan **RBAC & Privasi Bisnis UMKM**: kasir dan pembeli dibatasi dari akses Laporan Usaha, harga beli/modal (`costPrice`), keuntungan kotor (`grossProfit`), dan tombol ubah/hapus barang (`ProductCard`, `OwnerProductDetailSheet`).
  - Penambahan rute baru `/pos` dan `/profile` pada `AppRouter` dan proteksi `RouteGuard`.
  - Penambahan pengujian widget komprehensif `navbar_v2_navigation_test.dart` (5 skenario navigasi peran) dan pembaruan `rbac_navigation_test.dart` dengan total 104/104 tests lulus 100%.
- **feat(ui)**: Integrasi katalog online pembeli ke REST API backend (`TMG-46` / `TMG-45` / `TMG-113`).
  - Koneksi live ke endpoint backend `GET /api/v1/products` dan `GET /api/v1/products/:id` via `HttpApiClient` dan `ProductRepositoryImpl`.
  - Pemetaan model `ProductModel.fromJson` aman dan adaptif terhadap field API v1 (`sell_price`, `buy_price`, `image_url`) dengan tetap menjaga kompatibilitas penuh model internal (`selling_price`, `cost_price`, `image_path`).
  - Penanganan status UI komprehensif pada `HomePage`: loading spinner inisial, offline warning banner saat server down dengan cache lokal, error state terpusat dengan tombol "Coba Lagi", serta empty state pencarian & filter kategori.
  - Dukungan pull-to-refresh (`RefreshIndicator`) pada katalog pembeli untuk pembaruan instan.
  - Penegakan akses publik katalog tanpa login sesuai keputusan arsitektur `TMG-113`.
  - Penambahan unit test `catalog_api_test.dart` (13 skenario) dan widget test `catalog_api_widget_test.dart` (4 skenario) dengan total 99/99 tests lulus 100%.
- **docs(anti-halusinasi)**: Buat dokumen kebenaran tunggal (`frontend/FRONTEND_STATE_OF_TRUTH.md`) sebagai panduan anti-halusinasi dan anti-regresi bagi seluruh AI agent dan developer.
  - Membakukan larangan pengembalian alur OTP dan login nomor HP.
  - Membakukan hirarki dua tombol masuk (`Masuk dengan Email` dan `Masuk dengan Google`).
  - Mendokumentasikan akun mock resmi (Ibu Muttoyah / `Toko Muttoyah`) dan status percabangan git.
- **feat(auth)**: Penyempurnaan UI login dua langkah dan penanganan status Google Sign-In (`TMG-18`).
  - Judul "Selamat Datang!" dan deskripsi "Pilih cara masuk ke akun TOMUGO".
  - Tombol utama "Masuk dengan Email" membuka formulir email & password secara interaktif.
  - Tombol sekunder "Masuk dengan Google" dengan logo multicolor 22 dp resmi.
  - Penanganan status komprehensif: `cancelled`, `networkError`, `authFailed`, `sessionExpired`, dan `accountDisabled`.
  - Penambahan 16 widget test cases (`test/widget/login_page_test.dart`) yang memvalidasi 8 skenario wajib (total 55/55 tests lulus).
- **feat(rbac)**: Penegakan Role-Based Access Control (RBAC) pada routing dan komponen antarmuka aplikasi (`RouteGuard`, `AccessDeniedPage`, `AppRouter`) sesuai user story PPL-02 dan PPL-03 (`TMG-16`, `TMG-18`).
  - Pembatasan menu sensitif Owner (Laporan Usaha, Ringkasan Omzet, Pengaturan Kasir) dari akses peran Kasir dan Pembeli.
  - Penyembunyian harga modal/beli barang dari antarmuka Kasir dan Pembeli pada `ProductCard` (aturan privasi bisnis UMKM PPL-02).
  - Halaman penolakan akses resmi TOMUGO (`AccessDeniedPage`) dengan status peran aktif, izin minimum, tombol kembali ke beranda resmi, dan opsi keluar/ganti akun.
  - Proteksi navigasi tombol Mode Pemilik pada `HomePage` pembeli dengan pengalihan otomatis ke `AccessDeniedPage`.
- **feat(cashier)**: Penyempurnaan modul Manajemen Akun Kasir oleh Owner (`OwnerCashierSettingsPage` / Phase 5 / PPL-02).
  - Integrasi live state kasir dengan `AuthController` & `MockAuthRepository` (daftar kasir, tambah kasir, toggle aktif/nonaktif).
  - Formulir pembuatan akun kasir baru lengkap dengan validasi nama, email login (`@tomugo.com`), nomor HP, kata sandi sementara, dan keterangan pembatasan izin POS.
  - Dialog konfirmasi resmi sebelum penonaktifan kasir (`AlertDialog`) dengan catatan audit trail: riwayat transaksi lama tetap tersimpan rapi di sistem.
  - Dukungan status `AuthStatus.accountDisabled`: kasir nonaktif langsung ditolak saat login dengan pesan informatif dalam Bahasa Indonesia.
- **feat(store)**: Integrasi foto produk `.webp` asli pada antarmuka Kelola Barang Owner (`ProductListPage`, `ProductCard`, `AddProductPage`, `EditProductPage`), lembar detail barang khusus pemilik (`OwnerProductDetailSheet` dengan metrik harga beli & estimasi laba per satuan), serta pemilih foto produk (`ProductImagePickerField`) dengan validasi ekstensi file (`.webp`, `.png`, `.jpg`, `.jpeg`) dan ukuran maksimal `2 MB` (`TMG-23`).
- **feat(ui)**: Halaman Katalog Produk Pembeli (`HomePage`, `BuyerProductCard`, `ProductDetailBottomSheet`) untuk mengecek harga jual, kategori, dan sisa stok barang (`Tersedia`, `Stok Menipis`, `Stok Habis`) di **Toko Muttoyah** (`Pemilik: Muttoyah`) (`TMG-44` / `PPL-12`).
- **feat(ui)**: Penambahan 120 foto produk kelontong Indonesia berformat `.webp` (`400x400`, total `1,31 MB`) pada `ProductModel.imagePath` dan `ProductController` (`PRD-006` s/d `PRD-125`), lengkap dengan widget `ProductThumbnail` (`BoxFit.contain`, `cacheWidth`, dan fallback placeholder) (`TMG-44`).
- **chore(mobile)**: Restrukturisasi platform menjadi khusus Android (Android-Only) sesuai kebutuhan operasional toko UMKM.
  - Menghapus seluruh direktori platform iOS (`ios/`) dan referensi Xcode metadata.
  - Mengabaikan folder `**/ios/` secara otomatis pada `.gitignore` monorepo dan aplikasi.
  - Menghapus dependensi tidak terpakai `cupertino_icons` demi optimasi ukuran APK dan efisiensi memori.
  - Memperbarui ikon navigasi kembali pada header kurva ke `Icons.arrow_back_rounded` sesuai pedoman *Material Design 3* Android.
- **feat(pos)**: Implementasi modul transaksi kasir (POS) interaktif dengan in-memory state (`PosController`).
  - Keranjang belanja kasir dengan perhitungan subtotal & total otomatis.
  - Validasi stok: barang habis tidak dapat ditambahkan; kuantitas item dibatasi oleh stok yang ada.
  - Lembar pembayaran kasir (BottomSheet) dengan input uang tunai, shortcut pecahan nominal, dan kembalian otomatis real-time.
  - Dialog nota bukti transaksi resmi TOMUGO (`ReceiptDialog`).
  - Pemotongan stok barang otomatis di `ProductController` saat transaksi kasir diselesaikan.
  - Tiket Jira: `TMG-20`, `TMG-38`.
- **feat(dashboard)**: Dashboard ringkasan owner (`OwnerSummaryPage`) reaktif membaca total penjualan hari ini, jumlah transaksi, dan peringatan stok menipis/habis secara live dari memori.
- **feat(tools)**: Tombol reset data demo pada menu Pengaturan Kasir untuk kemudahan pengujian berulang.
- **docs(frontend)**: Penyusunan panduan resmi dan aturan main baku frontend pada `frontend/README.md`.

### Fixed
- **fix(auth)**: Perbaiki aset logo resmi 4-warna Google (`assets/images/google_logo.png`) dan kurva bezier vektor pada `GoogleSignInButton` (`22 dp`) sesuai pedoman Google Identity serta selaraskan identitas pemilik toko `Muttoyah` (`Toko Muttoyah`) pada repositori autentikasi dan header Owner (`TMG-18`).

### Removed
- **refactor(auth)**: Menghapus alur login nomor HP, formulir pendaftaran manual umum, dan verifikasi OTP dari alur aktif antarmuka TOMUGO (`OtpVerificationBottomSheet` dan pendaftaran manual dilepas dari navigasi aktif).
- **refactor(onboarding)**: Memperbarui CTA slide terakhir onboarding langsung mengarah ke `LoginPage`.
---

## [Sprint 1 Baseline]

### Added
- **feat(store)**: Implementasi modul kelola barang UMKM (`TMG-23` / PPL-05): daftar produk, pencarian, filter status stok, form tambah & ubah barang, dialog konfirmasi hapus, pengaturan akun kasir, dan laporan ringkasan toko.
- **feat(auth)**: Implementasi tampilan Entrance dan Onboarding berlatar biru resmi TOMUGO (swipeable upper hero + stationary bottom navigation), `LoginPage`, `RegisterPage`, header kurva gelombang biru, form validasi, dan dialog OTP (`TMG-18`).
- **feat(ui)**: Pembuatan aset master branding logo dan Android Adaptive Launcher Icons (`ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground`) dengan palet resmi `#019FDE` untuk seluruh densitas (`mdpi` hingga `xxxhdpi`).
