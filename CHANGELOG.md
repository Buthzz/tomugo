# Changelog

Semua perubahan pada proyek TOMUGO (Toko Muttoyah Go) dicatat di berkas ini sesuai format Conventional Commits.

## [2.2.5 / Backend 1.2.3] - 2026-12-07

### Fixed
- `product_repo.go`, `product_service.go`, & `product_handler.go`: implementasi soft-delete (`is_active = false`) pada produk yang sudah terhubung riwayat `stock_movements`/`transaction_items`/`order_items`, pembaruan/penghapusan `image_path` saat edit/hapus foto produk, filter default `is_active = true`, sanitasi nama berkas upload ke WebP/R2, serta penanganan error upload avatar/logo & timeout server HTTP 60 detik.
- `seed_store.sql`: mengubah upsert menjadi `ON CONFLICT (id) DO NOTHING` agar data informasi toko hasil edit Pemilik Toko tidak tertimpa saat server restart.
- `EditProductPage`, `ProductController`, `ProductRepositoryImpl`, `StoreController`, & `OwnerCashierSettingsPage`: mencegah race condition async overwriting perubahan/penghapusan foto, meneruskan error server saat hapus produk, serta auto-refresh JWT 401 saat simpan informasi toko.

### Changed
- `OwnerSummaryPage`, `PosCashierPage`, & `OwnerCashierSettingsPage`: menghapus kartu/tombol duplikat **Panduan Penggunaan** sehingga seluruh peran mengaksesnya secara konsisten melalui tab **Profil**.
- Mengompresi 17 aset gambar non-launcher PNG menjadi WebP (`assets/images/*.webp`) untuk ukuran aplikasi yang lebih ringan.

## [2.2.4 / Backend 1.2.2] - 2026-12-07

### CI/CD Security & Policy
- Menambahkan gerbang otomatis `OSINT, PII & Commit Privacy Guard` melalui [`scripts/ci/osint-guard.sh`](scripts/ci/osint-guard.sh) dan mengintegrasikannya ke workflow [`.github/workflows/security.yml`](.github/workflows/security.yml) serta pre-release gate [`.github/workflows/cd.yml`](.github/workflows/cd.yml) (bersama `Gitleaks` dan `TruffleHog`).
- Memperketat [`.gitignore`](.gitignore) terhadap `.history/`, `**/.env.*`, dan `*.private.json`, serta menerbitkan aturan resmi di [`SECURITY.md`](SECURITY.md), [`docs/setup/security-and-osint-policy.md`](docs/setup/security-and-osint-policy.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`README.md`](README.md), dan PR template.

### Security & Hardening
- `docs_handler.go`, `postgres.go`, & `auth_service.go`: menghapus seluruh hardcode email pribadi, nama alias, dan seed SQL kasir tetap dari source code; seluruh peran `OWNER_EMAILS`, `CASHIER_EMAILS`, dan `SUPPORT_EMAIL` kini 100% dikelola melalui environment variable sesuai praktik 12-Factor App.
- `.env.example`, `backend/.env.example`, `docs/setup/integrations.md`, `seed_users.sql`, Bruno, & test suite: mengganti identifier akun, SHA-1 debug, nomor telepon pribadi, dan data contoh menjadi placeholder/mock generik bebas informasi sensitif (OSINT-safe).
- `.github/CODEOWNERS`, `README.md`, `CONTRIBUTING.md`, `SRS.md`, `docs/**`, & OpenAPI `1.2.2`: menyelaraskan dokumentasi, versi (`Frontend 2.2.4+2010` / `Backend 1.2.2`), dan kepemilikan repositori secara konsisten ke `@hexfjr`.

## [2.2.3 / Backend 1.2.1] - 2026-12-06

### Added
- Aset foto warung asli terkompresi WebP (`store_front_banner.webp`, `store_interior_banner.webp`) untuk Hero Storefront di Beranda Buyer dan dialog Informasi Toko (`TMG-88`).
- `StoreModel.displayAddress`: normalisasi tampilan alamat resmi Desa Canditunggal, Kec. Kalitengah, Kab. Lamongan (`62255`) di seluruh UI Buyer, Checkout, Invoice, Profil, Pengaturan Toko, dan Struk POS tanpa mengubah alur perhitungan ongkir backend.

### Changed
- `OwnerMainScreen`, `StoreOrdersPage`, `ProductListPage`, `PosCashierPage`, dan `CartController`: sinkronisasi otomatis stok, HPP Owner, pesanan masuk antar tab (`refreshTrigger`), refresh katalog saat pembatalan pesanan, dan pull-to-refresh `NestedScrollView` daftar produk (`depth <= 1`).
- `ProductController` & `ProductRepositoryImpl`: ketahanan timeout upload multipart (45s), normalisasi URL publik R2 via `R2UrlHelper`, serta 1x auto-refresh JWT saat HTTP 401 pada operasi CRUD/upload produk.

## [2.2.2 / Backend 1.2.1] - 2026-12-02

### Added
- Backend publik `/`, `/privacy`, & `/terms` (`docs_handler.go`, `router.go`) untuk kebutuhan Google Auth Platform *Branding* & publikasi *In Production*.
- `AuthUser.createdAt` (disinkronkan dari respons backend `created_at`) untuk membedakan akun baru vs akun lama secara akurat.

### Changed
- `GuidedTourController`: panduan otomatis hanya tampil untuk akun baru (<= 24 jam) atau ketika ada versi fitur/menu baru untuk role tersebut; akun lama tidak lagi mendapat popup otomatis setiap install/login baru dan tetap dapat membuka panduan secara opsional dari Profil/Pengaturan.

## [2.2.1 / Backend 1.2.0] - 2026-12-02

### Fixed
- `AppConfig.googleServerClientId`, `docs/setup/integrations.md`, & `docs/setup/deploy-arcane.md`: selaraskan Web OAuth Client ID ke `592491258182-ht6vt58go6dsk1tq4d2lg3oqtpncpcc1.apps.googleusercontent.com` sesuai Google Cloud Console `Tomugo Backend` (mengatasi `ApiException: 10`).
- `GoogleSignInHelper`: pisahkan pemetaan error Google `12502` (*sign-in in progress*) dari error konfigurasi OAuth/SHA-1 (`10` / `12500`) serta tambahkan guard anti-dobel `signIn()`.

## [2.2.0 / Backend 1.2.0] - 2026-12-02

### Added
- Backend & OpenAPI: endpoint khusus Pemilik Toko `GET /api/v1/users` dan `PATCH /api/v1/users/:id/role` untuk melihat seluruh akun terdaftar serta menetapkan peran (`pemilik`, `kasir`, `pembeli`) dan status aktif akun tanpa edit database manual.
- Frontend Owner UI: tab **Semua akun** (`OwnerAllAccountsTab`) serta menu **Semua Akun & Atur Role** di halaman Profil Pemilik dengan pencarian, filter peran, dan perlindungan anti-self-demote.

### Changed
- `auth_service.go` & `user_repo.go`: seluruh email Google sembarangan kini otomatis terdaftar ke PostgreSQL dengan role default `pembeli` jika belum ditetapkan, dan login berikutnya memprioritaskan role yang tersimpan di database.
- Normalisasi menyeluruh kode tiket `PPL-*` menjadi kode kanonikal `TMG-*` di kode backend, frontend, test, OpenAPI, dan dokumentasi.

## [2.1.0 / Backend 1.1.0] - 2026-12-02

### Added
- `VERSIONS.md`: pencatatan versi lokal terpusat untuk Frontend (`2.1.0+2005`) dan Backend (`1.1.0`) beserta aturan wajib bump versi di `CONTRIBUTING.md`.
- `AboutAppDialog`: tampilan versi Frontend (`pubspec.yaml` / `AppConfig`) dan versi Backend live (dari `GET /health`) pada menu **Tentang Aplikasi & Tim Pengembang**.
- Konfigurasi multi-developer SHA-1 & release keystore (`TOMUGO_DEBUG_STORE_FILE`, `key.properties` / `TOMUGO_UPLOAD_*`) di `android/app/build.gradle.kts` dan `docs/setup/integrations.md`.

### Changed
- Perbaikan null-safe SQL scan akun kasir di `user_repo.go` (`COALESCE`), skema payload booking Biteship `POST /v1/orders`, alur tombol `Sudah Bayar` sandbox & `Simpan QR`, serta hardening RBAC/keranjang tamu/nomor telepon wajib.

### Removed
- Pembersihan berkas kosong dan tidak terpakai (`backend/docs/swagger/`, `.editorconfig`, `scratch/`, `backend/bin/`).

## [2.0.0] - 2026-11-16 (Penutupan Sprint 1 & Sprint 2)

### Added
- docs(srs): implementasi spesifikasi kebutuhan formal standar **IEEE Std 830-1998** lengkap (Bab 1, 2, 3, dan Lampiran A-C) pada `docs/architecture/srs.md` dan salinan kanonikal `SRS.md`.
- docs(sprint): tandai seluruh user story dan task Sprint 1 dan Sprint 2 sebagai **100% Selesai & Ditutup (*Done & Closed*)** pada `docs/sprint/sprint-1.md`, `docs/sprint/sprint-2.md`, dan `docs/sprint/backlog.md`.
- docs(architecture): selaraskan ERD (`docs/architecture/erd.md`) dan DFD (`docs/architecture/data-flow.md`) mencakup 9 tabel relasional inti (`store_settings`, `users`, `sessions`, `products`, `stock_movements`, `transactions`, `transaction_items`, `orders`, `order_items`).
- docs(api): perbarui panduan koleksi Bruno (`docs/api/README.md`) dengan Bru Markup Language standar industri serta Scalar API Reference di `/docs`.

### Changed
- refactor(brand): selaraskan identitas resmi merek menjadi **TOMUGO (Toko Muttoyah Go)** di seluruh dokumentasi proyek.
- refactor(domain): arahkan endpoint produksi ke `https://api-tomugo.zenx.my.id` dan penyimpanan Cloudflare R2 ke `https://r2-tomugo.zenx.my.id`.
- refactor(tickets): eliminasi total kode akademik tiket menjadi tiket kanonikal Jira `TMG-*`.

### Verified
- test(quality-gates): Go backend unit & integration tests **100% Passed**.
- test(quality-gates): Flutter analyze **0 issues** dan Flutter test **178/178 Passed**.
- sec(git-hygiene): Bebas 100% dari kebocoran token rahasia (*zero secret leak*).
