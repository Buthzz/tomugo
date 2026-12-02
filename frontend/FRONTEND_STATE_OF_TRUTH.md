# 🛡️ PANDUAN KEBENARAN TUNGGAL & ANTI-REGRESI FRONTEND TOMUGO
*(SINGLE SOURCE OF TRUTH — ANTI-HALUSINASI AGENT)*

> **PENTING UNTUK SELURUH AI AGENT & DEVELOPER:**
> Dokumen ini adalah **referensi mutlak tingkat tertinggi** untuk status arsitektur, antarmuka (UI), alur pengguna (UX), dan data mock frontend TOMUGO.
> **DILARANG MENGEMBALIKAN (REVERT) KODE KE VERSI LAMA SPRINT 1.** Bacalah dokumen ini sebelum membuat atau mengedit berkas apapun di folder `frontend/`.

---

## 1. Identitas Proyek & Otoritas

- **Nama Aplikasi**: TOMUGO (Toko Muttoyah Go)
- **Primary Codeowner Frontend**: **Zakaria Mujur Prasetyo (`@ZekkCode`)**
- **Pemilik Toko Resmi**: **Ibu Muttoyah (`Toko Muttoyah`)**
- **Warna Utama (Primary Brand)**: `#019FDE` (Biru TOMUGO)

---

## 2. Status Autentikasi & Login (TMG-18 / ADR-003) — ATURAN MUTLAK

Banyak agen AI mengalami halusinasi karena melihat sisa-sisa branch lama atau kode warisan di `develop`. Pahami tabel kebenaran mutlak berikut:

| Aspek Autentikasi | ❌ STATUS KUNO (DILARANG KERAS DIKEMBALIKAN!) | ✅ STATUS RESMI TERKINI (KONTRAK AKTIF) |
| :--- | :--- | :--- |
| **Metode Masuk** | Login Nomor HP / Ponsel | **HANYA DUA CARA MASUK:**<br>1. Masuk dengan Email (`owner@tomugo.com`, `buyer@tomugo.com`)<br>2. Masuk dengan Google (OAuth) |
| **Verifikasi OTP** | Kode OTP via SMS / WhatsApp | **TIDAK ADA OTP.** Alur OTP telah resmi dihapus permanen. |
| **Pendaftaran di Login** | Link "Belum punya akun? Daftar" / Form registrasi manual di halaman login | **TIDAK BOLEH ADA TOMBOL DAFTAR.** Halaman login khusus untuk masuk akun yang sudah ada atau onboarding Google baru. |
| **Pendaftaran Mandiri Google** | Bisa pilih peran Owner secara mandiri | **Akun Google baru OTOMATIS peran Pembeli (`UserRole.buyer`).** Owner (Muttoyah) dan Kasir tidak dapat didaftarkan mandiri. |
| **CTA Slide Terakhir Onboarding** | Tombol "Daftar" | Tombol **"Masuk"** (mengarahkan ke `LoginPage`). |
| **Logo Google** | Ikon generik atau teks saja | Logo resmi multicolor Google 4-warna (20–24 dp) pada latar putih berbingkai rapi. |
| **Panel Pengujian Mock** | Accordion "Skenario Pengujian Mock" di bawah form login aktif | **DIHILANGKAN DARI UI LOGIN.** Direlokasi ke kontrol header "Mode Uji" (`DebugTestModeButton`) khusus debug (`kDebugMode`) dan `MockAuthRepository`. |

---

## 3. Spesifikasi UI/UX Halaman Masuk (`login_page.dart`)

Antarmuka halaman `LoginPage` dirancang dengan arsitektur **dua langkah interaktif (Two-Step Decision Flow)**:

```
[ CurvedWaveHeader + Logo TOMUGO ]
          ↓
Judul: "Selamat Datang!"
Deskripsi: "Pilih cara masuk ke akun TOMUGO"
          ↓
[ Opsi 1: Tombol "Masuk dengan Email" (ElevatedButton Primary #019FDE) ]
[ Divider: "atau" ]
[ Opsi 2: Tombol "Masuk dengan Google" (GoogleSignInButton Outline) ]
          ↓
(Jika pengguna menekan "Masuk dengan Email")
          ↓
Tampilan Berganti ke Formulir Email:
  • Bar navigasi atas: "Masuk dengan Email" + Tombol "Ganti cara"
  • Input: "Alamat Email" (`nama@email.com`)
  • Input: "Kata Sandi" (`••••••••`) + Tombol intip sandi (visibility toggle)
  • Teks link: "Lupa kata sandi?" -> Menampilkan AlertDialog resmi dukungan backend
  • Tombol Submit: "Masuk"
  • Divider "atau"
  • Tombol Sekunder "Masuk dengan Google" (tetap dapat diakses)
```

### Penanganan Status Autentikasi Google:
1. `AuthStatus.authenticated`: Pengguna lama masuk -> Navigasi otomatis sesuai peran (Owner Muttoyah ke `OwnerMainScreen`, Kasir ke POS, Pembeli ke `HomePage`).
2. `AuthStatus.profileIncomplete`: Akun Google baru -> Buka `CompleteProfilePage` (Email read-only, nama terisi otomatis dari Google, peran otomatis `Pembeli`, nomor HP via prefix `+62`, persetujuan S&K).
3. `AuthStatus.accountLinkRequired`: Email Google sudah terdaftar via email/password -> Buka `AccountLinkBottomSheet` untuk memasukkan password verifikasi penautan akun.
4. `AuthStatus.cancelled`: Pengguna membatalkan dialog Google -> Tetap di halaman login, hilangkan loading state, tampilkan banner info tanpa crash.
5. `AuthStatus.networkError`: Tampilkan banner umpan balik koneksi internet terganggu.
6. `AuthStatus.sessionExpired`: Tampilkan banner sesi Google telah berakhir dan minta masuk ulang.

---

## 4. Akun & Kredensial Uji Coba Resmi (Mock In-Memory)

Gunakan kredensial resmi berikut untuk pengujian dan evaluasi:

| Peran | Nama Pengguna | Email | Kata Sandi | Provider | Tujuan Halaman |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Pemilik Toko (Owner)** | Ibu Muttoyah | `owner@tomugo.com` | `password123` | Email/Password | `OwnerMainScreen(initialIndex: 0)` |
| **Pemilik Toko (Owner)** | Ibu Muttoyah | `muttoyah@gmail.com` | *(Google OAuth)* | Google Sign-In | `OwnerMainScreen(initialIndex: 0)` |
| **Pembeli (Buyer)** | Rina Pembeli | `buyer@tomugo.com` | `password123` | Email/Password | `HomePage()` |
| **Pembeli (Buyer)** | Rina Pembeli | `rina.pembeli@gmail.com`| *(Google OAuth)* | Google Sign-In | `HomePage()` |
| **Kasir (Cashier)** | Dewi Kasir | `kasir@tomugo.com` | `password123` | Email/Password | `OwnerMainScreen(initialIndex: 1)` |

> [!CAUTION]
> **JANGAN PERNAH MENGGANTI IDENTITAS OWNER:**
> Pemilik tunggal toko kelontong mitra TOMUGO adalah **Ibu Muttoyah (`Toko Muttoyah`)**. Jangan mengganti nama pemilik menjadi entitas fiktif lain.

---

## 5. Status Percabangan Git (Branch Map & Anti-Confusion)

Mengapa terkadang AI melihat kode lama?
- Branch `develop` (`650b474`) belum di-merge dengan branch fitur revisi TMG-18 dan TMG-23.
- **Jangan pernah menyalin file dari `develop` untuk menimpa pekerjaan di branch fitur!**

### Peta Branch:
- `feature/TMG-46-frontend-katalog-api`: **[BRANCH AKTIF INTEGRASI API KATALOG]** Berisi implementasi live API katalog pembeli `GET /api/v1/products`, safe mapping model, offline banner & error handling, serta 99/99 test cases lulus.
- `feature/TMG-18-revisi-auth-email-google`: Berisi implementasi final `LoginPage`, `GoogleSignInButton`, `CompleteProfilePage`, dan 16 test cases `login_page_test.dart`.
- `feature/TMG-23-foto-produk-owner`: Berisi foto produk asli katalog Owner.
- `feature/TMG-44-katalog-pembeli-ui`: Berisi foto produk asli katalog Pembeli.
- `feature/TMG-20-frontend-owner-ui`: Berisi antarmuka Kasir POS interaktif in-memory.
- `develop`: Branch integrasi bersama. Menunggu PR revisi digabungkan.

---

## 6. Standar Foto Produk & Katalog (TMG-44 & TMG-23)

1. **Prinsip Single Reference**:
   Foto produk untuk Katalog Pembeli dan Pengelolaan Barang Owner **wajib menggunakan sumber gambar yang sama** berdasarkan Product ID. Dilarang menduplikasi aset ke folder berbeda untuk peran yang berbeda.
2. **Penanganan Gambar (Fit)**:
   Gunakan `BoxFit.contain` pada tampilan detail atau kartu agar proporsi kemasan produk tidak terdistorsi atau terpotong.
3. **Fallback Placeholder**:
   Jika foto produk lokal/remote tidak tersedia atau rusak, sediakan container fallback elegan dengan ikon kemasan dan warna netral `AppColors.border`.

---

## 7. Quality Gates Wajib Sebelum Melaporkan Pekerjaan

Setiap perubahan kode di `frontend/tomugo_app` **wajib** lulus tiga gerbang kualitas tanpa pengecualian:

```bash
# 1. Pastikan seluruh berkas Dart terformat rapi sesuai style guide
dart format --output=none --set-exit-if-changed lib test

# 2. Pastikan compiler bersih dari segala error, warning, dan deprecation hint
flutter analyze

# 3. Pastikan 100% tes otomatis lulus (241/241 passed)
flutter test
```

Jika salah satu dari ketiga perintah di atas gagal, **perbaiki kodenya terlebih dahulu**. Jangan pernah mengabaikan kegagalan tes atau menghapus tes yang sudah ada tanpa izin dari Primary Codeowner (`@ZekkCode`).

---

## 8. Standar Navigasi Berbasis Peran & Profil V2 (TMG-20-15 / TMG-117)

Perubahan navigasi Owner dan Kasir V2 menyederhanakan tab navigasi bawah dan menegakkan pemisahan wewenang operasional:

| Peran | Jumlah Tab Bawah | Daftar Tab Resmi | Akses POS | Akses Pengaturan |
| :--- | :--- | :--- | :--- | :--- |
| **Owner / Pemilik** | **5 Tab** | `Ringkasan` (0), `Barang` (1), `Pesanan` (2), `Laporan` (3), `Profil` (4) | Via tombol shortcut **"Buka Kasir"** pada `OwnerSummaryPage` (dengan tombol kembali) | Ikon gear di sudut kanan atas header (`OwnerHeader`) |
| **Kasir / Cashier** | **3 Tab** | `Beranda` (0), `Kasir (POS)` (1), `Profil` (2) | Tab utama ke-2 (`Kasir (POS)`) | Tidak memiliki akses pengaturan administratif/toko |
| **Pembeli / Buyer** | **2 Tab** | `Beranda` (0), `Profil` (1) | Dilarang / Ditolak oleh `RouteGuard` | Menu Profil konsumen (Bantuan, Info Toko, Privasi TMG-19) |

### Aturan Baku Navigasi & Profil V2:
1. **Tidak Ada Tab Kasir di Navbar Owner**: Tab Kasir dihapus dari bottom navigation Owner. Owner membuka POS melalui kartu Ringkasan ("Buka Kasir") dan kembali via tombol back header.
2. **Pengaturan Berpindah ke Header**: Pengaturan toko & kasir diakses dari icon gear kanan atas pada `OwnerHeader` (hanya tampil untuk peran Pemilik/Owner).
3. **Katalog Kasir Bersih**: Tab Beranda Kasir menampilkan katalog barang (`Katalog Toko`) tanpa tombol "+ Tambah", tanpa tombol "Ubah/Hapus", dan tanpa harga modal/beli (`costPrice`).
4. **Halaman Profil Terpadu (`ProfilePage`)**:
   - Memadukan hierarki visual Alfagift yang bersih dengan identitas warna `#019FDE` TOMUGO.
   - Header kartu identitas toko/pengguna dengan role badge (`Pemilik Toko` / `Kasir`).
   - Kartu informasi akun pribadi (Nama, Email, Peran, Status).
   - Menu aksi & pengaturan operasional sesuai peran.
   - Tombol keluar aman dengan dialog konfirmasi (`AlertDialog`).
5. **Branch Fitur Aktif**: `feature/TMG-20-15-navigasi-owner-kasir`.

---

## 9. Standar Tampilan Produk Grid/List & Foto Sembako (TMG-23 / TMG-44 / TMG-117)

Penyempurnaan tampilan barang Owner dan Pembeli mengadopsi standar layout katalog Alfagift berpadu identitas desain TOMUGO (#019FDE):

1. **Product View Organizer (Grid & List)**:
   - **Default View**: Grid 2 kolom dengan rasio seimbang (susunan awal 6 kartu pertama membentuk formasi 2 kolom × 3 baris).
   - **Toggle Tampilan**: Pengguna dapat beralih antara Grid dan List secara instan via tombol ikon di subheader (`view_mode_grid` / `view_mode_list` pada Owner, `buyer_view_mode_grid` / `buyer_view_mode_list` pada Pembeli).
   - **Preservasi State**: Pencarian teks dan filter kategori stok tidak pernah ter-reset saat beralih tampilan.
2. **Kartu Produk Owner (`OwnerProductGridCard` & `ProductCard`)**:
   - Thumbnail foto produk berukuran proporsional dengan `BoxFit.contain`.
   - Lencana status stok di sudut foto produk (Habis, Sisa N, Stok: N).
   - Nama barang maksimal 2 baris dengan pemotongan ellipsis bersih.
   - Harga jual tercantum jelas dan harga beli/modal hanya dapat dilihat oleh Pemilik (`isOwner`).
   - Tombol aksi Ubah dan Hapus tetap dapat diakses di kedua mode tampilan.
3. **Kartu Produk Pembeli (`BuyerProductCard` & `BuyerProductListCard`)**:
   - Menampilkan informasi esensial konsumen (Nama, Kategori, Satuan, Harga Jual, Status Ketersediaan).
   - **Penegakan Privasi RBAC**: Harga modal/beli (`costPrice`) dan keuntungan kotor (`grossProfit`) TIDAK PERNAH dibocorkan ke konsumen.
4. **Integrasi Foto Sembako Asli (WebP Teroptimasi)**:
   - Seluruh foto produk menggunakan format standar WebP pada direktori resmi `assets/images/products/`:
     - `PRD-001` (Minyak Goreng 1L) -> `assets/images/products/prd-001-minyak-goreng.webp`
     - `PRD-002` (Gula Pasir 1kg) -> `assets/images/products/prd-002-gula-pasir.webp`
     - `PRD-003` (Beras Pulen 5kg) -> `assets/images/products/prd-003-beras-pulen.webp`
     - `PRD-004` (Sabun Mandi 80g) -> tanpa foto (fallback placeholder)
     - `PRD-005` (Telur Ayam 1kg) -> `assets/images/products/prd-005-telur-ayam.webp`
     - Referensi `mi-instan.webp` -> `assets/images/products/prd-006-indomie-mi-goreng-original-86010947.webp`
5. **Identitas Toko pada Nota Transaksi**:
   - Nama toko pada nota transaksi POS (`receipt_dialog.dart`) adalah **TOKO MUTTOYAH** dengan identitas resmi *"Mitra Resmi TOMUGO"*. Dilarang keras menggunakan *"Toko Sumber Rezeki"*.
6. **Branch Fitur & Bugfix**:
   - PR A: `feature/TMG-23-grid-list-foto-produk`
   - PR B: `fix/TMG-42-nama-toko-nota` (Merged to develop via PR #42)
   - PR POS: `feature/TMG-38-pos-grid-list-foto-produk`

---

## 10. Standar Navigasi Shell Pembeli & Pengetatan RBAC (TMG-15 / TMG-18 / TMG-19)

Mengatasi temuan pengujian Android pada akun Pembeli, di mana bilah navigasi bawah sebelumnya tidak tampil dan terdapat shortcut admin di header:

1. **Shell Navigasi Pembeli (`BuyerMainScreen`)**:
   - Menyediakan bilah navigasi bawah resmi khusus Pembeli (`buyer_bottom_navigation_bar`) dengan tepat 2 tab: `Beranda` (katalog belanja) dan `Profil` (akun & preferensi).
   - Menggunakan `IndexedStack` untuk menjaga state pencarian dan filter katalog saat berpindah tab.
   - Menghindari tab dummy (Keranjang / Pesanan) hingga endpoint transaksi resmi tersedia di backend.
2. **Pembersihan Header Pembeli dari Shortcut Admin (`HomePage`)**:
   - Tombol `Mode Pemilik (TMG-23)` disembunyikan sepenuhnya dari antarmuka Pembeli (prinsip least privilege).
   - Ikon etalase toko difungsikan sebagai `Informasi Toko` yang membuka modal informasi resmi Toko Muttoyah (alamat, jam operasional, kemitraan TOMUGO).
   - Tombol profil di header mengarahkan pengguna ke tab Profil.
3. **Penyempurnaan Halaman Profil Pembeli (`ProfilePage`)**:
   - Menampilkan lencana peran `Pembeli`, nama, email, dan nomor HP pengguna.
   - Subtitle header mencerminkan aktivitas konsumen: *"Informasi akun dan aktivitas belanja"*.
   - Section 2 khusus konsumen: Informasi Toko Muttoyah, Bantuan & Layanan Pelanggan, serta Ketentuan Layanan & Privasi (TMG-19).
   - Tombol keluar akun aman dengan dialog konfirmasi (`AlertDialog`).
4. **Penegakan RBAC Ketat**:
   - Rute `/owner/*` dan `/pos` dilindungi oleh `RouteGuard.protect` dan `RouteGuard.checkAccessOrDeny`, menolak akses Pembeli dengan tampilan `AccessDeniedPage`.
5. **Branch Bugfix**: `fix/TMG-15-buyer-navigation-rbac`.

---

## 11. Standar Kontrol Pengujian Mock Berbasis Peran (TMG-18 / Debug Test Mode)

Untuk menjamin efisiensi pengujian antarmuka multi-peran (Owner, Kasir, Pembeli) tanpa mengorbankan higienitas halaman login maupun keamanan produksi:

1. **Relokasi dari UI Auth ke Header Aplikasi**:
   - Panel accordion *"Skenario Pengujian Mock"* telah dihapus permanen dari antarmuka login aktif (`LoginPage`).
   - Kontrol pengujian baru berupa tombol berikon flask (`Icons.science_outlined`) dengan tooltip `"Mode Uji"` (`DebugTestModeButton`) diletakkan di sudut kanan atas header shell aplikasi:
     - `OwnerHeader` (untuk antarmuka Owner dan Kasir).
     - `HomePage.appBar.actions` (untuk antarmuka Pembeli).
2. **Keamanan Produksi Absolut (Zero-Backdoor & Release Safe)**:
   - Komponen dibungkus ketat dengan pemeriksaan konstanta compiler `kDebugMode`. Pada build release (`flutter build apk --release`), widget mengembalikan `const SizedBox.shrink()` tanpa jejak visual, tanpa route terdaftar, dan tanpa backdoor deep link.
   - Pergantian peran HANYA diizinkan jika runtime mendeteksi repositori aktif adalah `MockAuthRepository`.
   - Jika aplikasi dijalankan di atas produksi / REST API (`AuthRepositoryImpl`), tombol membuka dialog peringatan keamanan bahwa mode simulasi dinonaktifkan.
3. **Higienitas Sesi & Siklus Transisi Peran**:
   - Pergantian peran mock membersihkan sesi aktif terlebih dahulu via `authController.logout()`.
   - Menginisiasi autentikasi ulang menggunakan akun fixture resmi:
     - Pemilik Toko: `owner@tomugo.com` -> mengarahkan ke `OwnerMainScreen(initialIndex: 0)`.
     - Kasir: `kasir@tomugo.com` -> mengarahkan ke `OwnerMainScreen(initialIndex: 1)`.
     - Pembeli: `buyer@tomugo.com` -> mengarahkan ke `HomePage()`.
   - Navigasi menggunakan `pushAndRemoveUntil((route) => false)` untuk mencegah penumpukan riwayat rute antar peran.
4. **Branch Bugfix**: `fix/TMG-18-relokasi-mode-uji-mock`.

---

## 12. Standar Tampilan Produk POS Kasir (TMG-38 / POS Grid/List & Photo Integration)

Penyempurnaan area pemilihan produk pada modul POS Kasir (`PosCashierPage`):

1. **Product View Organizer POS (Grid & List)**:
   - **Default View**: Grid 2 kolom (`crossAxisCount: 2`, `mainAxisExtent: 236`), memperlihatkan 6 produk pertama dalam susunan 2 kolom × 3 baris secara proporsional.
   - **Toggle Tampilan**: Kasir dapat beralih antara Grid (`pos_view_mode_grid`) dan List (`pos_view_mode_list`) secara instan melalui kontrol toggle pada subheader produk.
   - **Preservasi Transaksi & Keranjang Aktif**: Mengganti mode tampilan antara Grid dan List mempertahankan seluruh state transaksi aktif (keranjang belanja, kuantitas item, pencarian teks, subtotal, dan total pembayaran) tanpa reset state.
2. **Kartu Produk POS (`PosProductGridCard` & `PosProductListCard`)**:
   - **Thumbnail Foto Produk Asli**: Menggunakan `ProductThumbnail` dengan `BoxFit.contain` dan format WebP resmi berdasarkan `product.id` dan `product.imagePath`.
   - **Lencana Status Stok**: Menampilkan badge stok di sudut thumbnail (Habis, Sisa N, Stok: N).
   - **Tombol Tambah & Counter Kuantitas**: Mendukung penambahan langsung ke keranjang dengan tombol `Tambah`, atau penambahan/pengurangan kuantitas via tombol counter `[-]` dan `[+]`.
   - **Proteksi Stok 0**: Produk dengan stok 0 otomatis menampilkan lencana `Habis` dan tombol dinonaktifkan sehingga tidak dapat ditambahkan ke transaksi kasir.
3. **Penegakan Privasi RBAC Kasir**:
   - Harga beli/modal (`costPrice`), margin laba, dan HPP **TIDAK PERNAH** ditampilkan pada antarmuka Kasir.
4. **Identitas Toko**:
   - Nota transaksi POS (`ReceiptDialog`) menampilkan nama resmi **TOKO MUTTOYAH**.

---

## 13. Standar Arsitektur Keranjang Belanja, Checkout & Pesanan Daring (TMG-54 / TMG-56 / TMG-57 / TMG-54)

Menerapkan modul pemesanan online konsumen (Sprint 3) berbasis kontrak SRS Bab 3.1 & TMG-54:

1. **State Management & Single Source of Truth Keranjang (`CartController`)**:
   - Keranjang belanja dikelola terpusat via `CartController` (ChangeNotifier).
   - **Perhitungan Total Integer Rupiah**: Nilai harga barang, subtotal, ongkir, dan total akhir seluruhnya dihitung dalam satuan integer penuh (`int` / `int64`) tanpa pecahan floating point atau pembulatan tidak terduga.
   - **Validasi Kuantitas & Batasan Stok**: Produk dengan stok 0 otomatis menampilkan lencana `'Stok Kosong'` dan dinonaktifkan dari aksi penambahan. Penambahan kuantitas di keranjang dibatasi ketat agar tidak melebihi sisa stok fisik riil (`item.quantity < product.stock`).
   - **Preservasi & Isolasi State**: Keranjang belanja hanya terikat pada sesi aktif. Saat sesi logout atau berganti pengguna, state keranjang dibersihkan secara higienis via `cartController.clearCart()`.
2. **Kebijakan Pengiriman Resmi TOMUGO (SRS Appendix C / Q20 & TMG-113)**:
   - **Ambil Mandiri (`pickup`)**: Pelanggan mengambil belanjaan langsung di toko — **Rp0**.
   - **Kurir Toko (`store_delivery`)**: Pengantaran oleh kurir toko untuk area dalam desa ($\le$ 3 km) — **Rp0 (Gratis Ongkir Desa)**.
   - **Kurir Reguler (`courier`)**: Pengantaran ekspedisi luar desa — **Rp10.000 flat**.
3. **Kontrak Status Pesanan & Penomoran Resmi (TMG-54 #3)**:
   - Setiap pesanan checkout baru berstatus resmi **`pending_payment`** dengan representasi label UI wajib: **"Menunggu Pembayaran"**.
   - Nomor pesanan diterbitkan secara unik dengan format standar: `ORD-YYYYMMDD-XXXXXX`.
4. **Abstraksi Repositori Pesanan & Eliminasi Mock pada Jalur Produksi**:
   - `OrderRepository` mendefinisikan kontrak method: `createOrder`, `getOrders`, `getOrderById`, `updateOrderStatus`.
   - `OrderRepositoryImpl` terintegrasi langsung dengan backend REST API resmi (`POST /api/v1/orders`, `GET /api/v1/orders`, `GET /api/v1/orders/:id`).
   - **Tanpa Fallback Sukses Palsu**: Ketika berjalan di lingkungan live (`useFakeOnly == false`), kegagalan API melempar error transparan dan keranjang belanja tetap dipertahankan utuh agar pembeli dapat melakukan coba lagi (Retry), tanpa berpura-pura berhasil menggunakan mock.
   - `FakeOrderRepository` diisolasi secara eksklusif untuk pengujian unit dan widget otomatis.
5. **Ketergantungan Backend & Catatan QA (TMG-55, TMG-59 & TMG-57)**:
   - Endpoint backend pemesanan daring (`POST /api/v1/orders`, `GET /api/v1/orders`, `GET /api/v1/orders/:id`, dan `PATCH /api/v1/orders/store/:id/status`) telah resmi diimplementasikan dan di-merge ke `develop` melalui PR #91 (`TMG-59` / `@syadtt`).
   - Frontend dan test suite Flutter telah 100% siap (**181/181 tests PASS**).
   - Tombol "Simulasikan Pembayaran Lunas" pada `PaymentInstructionPage` hanya tampil jika pesanan berstatus simulasi uji (`order.isSimulated == true`), sehingga tidak ada tombol manipulasi status pada alur pesanan sesungguhnya di produksi.
6. **Integritas Rute & Navigasi Pembeli (TMG-54)**:
   - `MaterialApp` pada `lib/main.dart` wajib meregistrasikan `onGenerateRoute: AppRouter.generateRoute`.
   - Navigasi AppBar `CartBadgeButton` dan CTA SnackBar katalog mengarah ke rute `/cart`.
   - Tombol checkout pada `CartPage` mengarah ke rute `/checkout` yang diproteksi `RouteGuard`.
   - Default nomor telepon dan nama penerima dijamin memiliki nilai aman untuk akun Google / akun tanpa telepon sehingga form checkout dapat diselesaikan tanpa hambatan validasi.
7. **Branch Kerja**: `fix/TMG-54-buyer-cart-checkout-navigation`.

---

## 14. Standar Sinkronisasi Pesanan Lintas Peran Pembeli, Kasir & Pemilik (TMG-54, TMG-59 & TMG-118)

Menerapkan modul operasional pemrosesan pesanan toko dan sinkronisasi lintas peran:

1. **Prinsip Sumber Data Tunggal (Single Source of Truth)**:
   - Tidak ada duplikasi sumber data pesanan antara Pembeli dan Kasir. Seluruh data pesanan dialirkan melalui REST API backend TOMUGO (`/api/v1/orders` dan `/api/v1/orders/store`).
   - Setiap mutasi status oleh Kasir/Owner langsung terrefleksi pada riwayat belanja Pembeli (`OrderHistoryPage` dan `OrderDetailPage`).
2. **Navigasi Pesanan Toko Kasir & Pemilik**:
   - **Kasir**: Mengakses pesanan melalui tombol aksi header `"Pesanan"` pada halaman Beranda (`ProductListPage`) dan POS (`PosCashierPage`), membuka `StoreOrdersPage(showBackButton: true)`. Hal ini menjaga kontrak navigasi bawah Kasir tetap tepat 3 tab (`['Beranda', 'Kasir (POS)', 'Profil']`).
   - **Pemilik (Owner)**: Mengakses pesanan secara langsung melalui Tab 2 Navigasi Bawah Utama (`OwnerMainScreen`).
3. **Finite State Machine Pesanan Toko**:
   - `pending_payment` -> Kasir melakukan "Konfirmasi Pembayaran" -> `paid`.
   - `paid` -> Kasir melakukan "Proses & Kemas" -> `processing`.
   - `processing` -> Kasir menandai "Kirim Pesanan" (antar desa) / "Siap Diambil" (ambil toko) -> `shipped`.
   - `shipped` -> Pembeli atau Kasir menandai "Konfirmasi Selesai" -> `delivered` (terminal).
   - Setiap status sebelum `shipped` dapat dibatalkan (`cancelled`) oleh Kasir/Owner dengan dialog konfirmasi.
4. **Dokumen Transaksi (Faktur Belanja vs. Kuitansi Sah)**:
   - **Faktur Belanja (Invoice)**: Selalu dapat diakses sejak pesanan dibuat sebagai bukti rincian tagihan belanja.
   - **Kuitansi Sah (Receipt)**: Hanya dapat diakses dan berlaku secara sah setelah transaksi berstatus lunas (`paid` atau `delivered`). Menampilkan cap verifikasi sah Toko Muttoyah.
5. **Jaminan Kualitas & Anti-Regresi**:
   - Seluruh alur diuji otomatis via `test/widget/cross_role_order_test.dart` (4 skenario komprehensif).

---

## 15. Standar Konsolidasi Lintas Track (Auth/Guest, Buyer UX, Galeri TMG-135, & Grafik Owner)

Seluruh perubahan frontend terbaru dikonsolidasikan ke satu branch **`fix/TMG-18-relokasi-mockup-login-settings`** (target PR: `develop`) tanpa duplikasi PR:

1. **Auth, Guest Catalog & Persistensi (`TMG-18`, `TMG-15`, `TMG-44`, `TMG-113`)**:
   - Pengguna dapat menelusuri katalog publik sebagai Tamu (Guest) tanpa dipaksa login. `LoginGateBottomSheet` muncul saat Pembeli mengetuk `+ Keranjang` atau `/checkout` ketika belum login.
   - `AuthLocalDataSource` (`shared_preferences`) memulihkan sesi, keranjang, dan daftar alamat lintas restart secara deterministik.
   - `AuthRepositoryImpl` memblokir token stub `mock-google-*`, menghapus stub `usr-completed-001` pada `completeProfile` (menggunakan `PATCH /api/v1/users/me`), dan tidak pernah memalsukan URL R2 bila upload gagal.
   - RBAC bersifat **fail-closed**: `userRole == null` ditolak pada `OwnerMainScreen`, `ProductListPage`, `AddProductPage`, `EditProductPage`, `OwnerReportPage`, `ProductCard`, dan `OwnerProductGridCard`.
2. **Buyer Snackbar & Role-Based Guided Tour (`specs-buyer-snackbar-and-guided-tour.md` — menunggu nomor tiket Jira resmi)**:
   - `CartFeedbackSnackBar` memakai `SnackBarBehavior.floating`, `persist: false`, durasi ~2,5 detik (`defaultDuration`), di atas bottom nav, serta dibersihkan oleh `SnackBarRouteDismissObserver` dan perpindahan tab.
   - `GuidedTourOverlay` melayani peran Tamu (`guest`, 3 langkah), Pembeli (`buyer`), Kasir (`cashier`), dan Owner (`owner`), dilengkapi fallback pemusatan kartu tooltip untuk target tinggi di viewport sempit (`320x568`).
3. **Upload Foto Produk Galeri ke R2 (`TMG-135`)**:
   - `AddProductPage` dan `EditProductPage` mendukung pratinjau byte galeri, validasi ekstensi/ukuran/signature header via `ProductThumbnail.validateImageBytes`, upload R2 dengan progres, dan penolakan jujur jika server gagal.
   - Label `Harga beli` + lencana memakai `Wrap` agar bebas overflow di `360x640` (`textScale: 1.5`), dan `ProductController.deleteProduct` mengembalikan `Future<bool>` dengan rollback item jika server menolak.
4. **Grafik Laporan Penjualan Owner (`specs-owner-sales-analytics.md` — menunggu nomor tiket Jira resmi)**:
   - `OwnerReportPage` menampilkan 3 grafik `fl_chart` (`RevenueTrendLineChartCard`, `TransactionCountBarChartCard`, `TopProductsBarChartCard`) dari data API nyata (`transactions`, `orders/store`, `products`).
   - `SalesReportRepositoryImpl` mempaginasi daftar HPP produk (`_maxProductPages: 10`) dan menandai `SalesReportSummary.isTruncated` saat batas halaman klien atau batas hidrasi detail pesanan (`40`) tercapai agar `OwnerReportPage` menampilkan banner **Data parsial** secara transparan (sambil menunggu endpoint server `GET /api/v1/reports/sales`).
5. **P0 Blocker Backend (Di Luar Scope Frontend — Hanya Dilaporkan untuk `@hexfjr`)**:
   - `backend/internal/service/auth_service.go` masih menerima prefix token `mock-google-` tanpa guard `APP_ENV` serta aturan role berbasis substring email pada backend; tim backend wajib menindaklanjuti di PR backend terpisah.
   - Quality Gates terverifikasi penuh pasca-konsolidasi: **241/241 tests lulus**, `0` analyzer issues, `0` format diffs (`173` berkas), cakupan **`7869 / 10780` baris (`73%`)**, dan `app-release.apk` (`59.4MB`) ter-build sukses.

