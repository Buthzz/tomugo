# Changelog Frontend TOMUGO (Flutter)

Catatan riwayat perubahan antarmuka (UI/UX) dan modul mobile aplikasi TOMUGO di bawah pengelolaan Primary Codeowner Zakaria Mujur Prasetyo (`@ZekkCode`).

Format pencatatan mengikuti standar Conventional Commits Bahasa Indonesia.

---

## [Unreleased]

### Added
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

### Fixed
- **fix(auth)**: Perbaiki aset logo resmi 4-warna Google (`assets/images/google_logo.png`) dan kurva bezier vektor pada `GoogleSignInButton` (`22 dp`) sesuai pedoman Google Identity serta selaraskan identitas pemilik toko `Muttoyah` (`Toko Muttoyah`) pada repositori autentikasi dan header Owner (`TMG-18`).

### Added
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
- **test(rbac)**: Penambahan test suite pengujian navigasi RBAC dan pengaturan kasir (`test/unit/route_guard_test.dart`, `test/widget/owner_cashier_settings_test.dart`, `test/widget/rbac_navigation_test.dart`, dan perluasan 19 skenario pada `test/unit/auth_controller_test.dart` — 44/44 tests lulus 100%).
- **feat(auth)**: Revisi total alur autentikasi mobile TOMUGO tanpa OTP (`TMG-18`).
  - Halaman masuk (`LoginPage`) eksklusif dengan dua metode: Alur Email & Password dan alur resmi Google Sign-In.
  - Tombol vektor resmi "Lanjutkan dengan Google" sesuai pedoman branding Google (Google Sign-In Button Branding Guidelines).
  - Halaman "Lengkapi Profil" (`CompleteProfilePage`) untuk akun Google baru dan profil belum lengkap (email read-only dengan status terverifikasi via Google, nama terisi otomatis, validasi nomor HP Indonesia +62, pilihan peran Pembeli atau Pemilik Toko, dan persetujuan S&K/Privasi tanpa password/OTP).
  - Lembar dialog penautan akun (`AccountLinkBottomSheet`) untuk skenario email yang telah memiliki kata sandi (Case D).
  - Abstraksi `AuthRepository` dan controller state `AuthController` (`ChangeNotifier`) terpisah dari implementasi mock.
  - Mock development mode (`MockAuthRepository`) yang mendukung pengujian lengkap 12+ skenario (sukses/gagal kredensial, Case A, Case B, Case C, Case D, pembatalan, network error, validasi nomor/S&K, dan penautan akun).
  - Panel pemilih skenario mock interaktif pada UI Login untuk kemudahan evaluasi demo dan pengujian dosen/asisten PPL.
  - Test suite komprehensif pada `test/unit/auth_controller_test.dart`, `test/widget/login_page_test.dart`, dan `test/widget/complete_profile_page_test.dart` (29/29 tests lulus 100%).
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

### Removed
- **refactor(auth)**: Menghapus alur login nomor HP, formulir pendaftaran manual umum, dan verifikasi OTP dari alur aktif antarmuka TOMUGO (`OtpVerificationBottomSheet` dan pendaftaran manual dilepas dari navigasi aktif).
- **refactor(onboarding)**: Memperbarui CTA slide terakhir onboarding langsung mengarah ke `LoginPage`.

---

## [Sprint 1 Baseline]

### Added
- **feat(store)**: Implementasi modul kelola barang UMKM (`TMG-23` / PPL-05): daftar produk, pencarian, filter status stok, form tambah & ubah barang, dialog konfirmasi hapus, pengaturan akun kasir, dan laporan ringkasan toko.
- **feat(auth)**: Implementasi tampilan Entrance dan Onboarding berlatar biru resmi TOMUGO (swipeable upper hero + stationary bottom navigation), `LoginPage`, `RegisterPage`, header kurva gelombang biru, form validasi, dan dialog OTP (`TMG-18`).
- **feat(ui)**: Pembuatan aset master branding logo dan Android Adaptive Launcher Icons (`ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground`) dengan palet resmi `#019FDE` untuk seluruh densitas (`mdpi` hingga `xxxhdpi`).
