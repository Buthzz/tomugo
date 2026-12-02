# Sprint 4 Execution Tracker — TOMUGO Frontend Consolidation

> **Dokumen Tracking Lokal (Checkpoint Audit Sprint 4 & Integrasi PR Tunggal)**  
> **Lokasi Penempatan:** `frontend/SPRINT_4_EXECUTION_TRACKER.md` (disimpan di scope `/frontend/` agar selaras dengan `.github/CODEOWNERS` `@ZekkCode @RafliKhiyanuranB` dan tidak memicu konflik dokumentasi `/docs/sprint/` `@RafliKhiyanuranB @syadtt`; di-commit lokal pada branch konsolidasi, belum di-push).

---

## 1. Metadata Git, Branch & Status PR Existing

| Item | Nilai Terverifikasi | Keterangan |
| :--- | :--- | :--- |
| **Repository** | `hexfjr/tomugo` | Remote default origin |
| **Base Branch PR** | `develop` (`origin/develop` @ `fda4666`) | Merge base PR |
| **Target Branch Aktif (Tunggal)** | `fix/TMG-18-relokasi-mockup-login-settings` | Branch konsolidasi lokal (`TMG-18`, `TMG-88`, `TMG-75`, `TMG-76`, `TMG-135`, `TMG-82`, `TMG-130`, `TMG-132`) |
| **Parent Commit Sebelum TMG-132** | `b961b40` (`test(qa): prepare RC1 API regression suite [TMG-130]`) | Ahead dari `origin/develop` (`fda4666`) & `origin/fix/TMG-18-relokasi-mockup-login-settings` (`faf7f55`) |
| **Commit Origin Branch** | `faf7f55` (`origin/fix/TMG-18-relokasi-mockup-login-settings`) | HEAD lokal terus bertambah lokal tanpa push (`faf7f55` -> `0fb3d18` -> `51173d7` -> `e76555e` -> `efbd55e` -> `bc1d3ea` -> `b961b40` -> `TMG-132`) |
| **Commit Terlapor Sebelumnya** | `84e5a20` | Parent langsung dari `faf7f55` |
| **Diff vs `origin/develop...HEAD`** | `88 files changed, 14105 insertions(+), 2727 deletions(-)` | Terdiri atas kode Flutter (`lib/`), test (`test/`), pubspec, `frontend/` docs, dan `docs/` |
| **Worktree** | 1 worktree aktif di root repo (`f99300c`) | Tidak ada detached/secondary worktree |
| **Status PR Existing GitHub** | **Belum dapat diverifikasi via CLI (`BLOCKED`)** | `gh auth status` & `gh pr list` gagal karena GitHub CLI belum login (`GH_TOKEN` kosong / perlu `gh auth login`) |

---

## 2. Daftar Tiket Sprint 4 & Existing PR

| Kode Tiket | Lingkup / Judul Terverifikasi | Ketersediaan Spec & AC di Repo | Status Saat Ini |
| :--- | :--- | :--- | :--- |
| **TMG-18** *(Existing PR)* | Frontend Auth (Only Google OAuth), Guest Catalog, Real Profile Data & Login Gate | **Tersedia** (`docs/architecture/srs.md` `REQ-AUTH-01`, `docs/ui-ux/figma-links.md`, `frontend/FRONTEND_STATE_OF_TRUTH.md`, `docs/qa/test-cases.md` `TC-AUTH-001..008`) | Kode & regression suite selesai di `HEAD`; **belum di-push** (`faf7f55`..`f99300c`); **Live OAuth Android masih BLOCKED di AVD** |
| **TMG-135** | Upload Foto Produk dari Galeri Android & Cloudflare R2 (`POST /api/v1/products/upload-image`) | **Tersedia** (`docs/ui-ux/specs-tmg-135-product-gallery-upload.md`, `backend/internal/handler/http/v1/router.go` L117, `product_handler.go` L49–103, `ADR-012`) | **Hardening, Audit `9d06411`, & Test Suite (`286/286` PASS) selesai; belum di-push; Live R2 upload Owner di AVD `BLOCKED` (butuh sesi OAuth Owner / backend `TMG-134` live, unauthenticated probe `401`)** |
| **TMG-75** *(Parent: `TMG-73`, Dep: `TMG-74`)* | Opsi Pengiriman (`Diantar` / `Ambil di Toko`), Alamat & Kode Pos, Ongkos Kirim, Estimasi, State Loading/Error/Retry/Unreachable & Breakdown Total Checkout | **Parsial + Kontrak Backend Aktual** (`TMG-73`, `TMG-74` belum di-export ke repo; patuh pada `order_service.go`, live `GET /api/v1/store`, `shipping-rates-spike.md` `TMG-112`, `ADR-007`/`009`/`011`, `SRS` Q20 `TMG-113`, `specs-tmg-118-*`) | **Implementasi Frontend Selesai (`TMG-75`) — `261/261` tests passed; `TMG-74` Live Rates (`POST /api/v1/shipping/rates`) `BLOCKED` (`HTTP 404`); belum di-push** |
| **TMG-76** *(Parent: `TMG-73`)* | Unit Testing, Widget Testing, Mocked & Live Integration Testing Alur Ongkir & Checkout + Matriks Evidence | **Berdasarkan Implementasi `TMG-75` & Kontrak Backend** (unit/widget/mocked HTTP + live probe non-transaksional) | **Unit (`11`), Widget (`5` + `7` smoke `TMG-75`), & Mocked Integration (`2`) PASS (`279/279` total); Live Integration Transaksional `BLOCKED` (`localhost:8080` offline, dilarang transaksi produksi, `TMG-74` `404`) — JANGAN tandai Jira Done; belum di-push** |
| **TMG-82** *(Parent: `TMG-79`, Dep: `TMG-80`, `TMG-81`)* | Sales & Profit Report Testing (Pendapatan, HPP, Laba, Periode, Status, Paginasi, Grafik, & RBAC) | **Parsial (`SRS REQ-REP-01`, `specs-owner-sales-analytics.md`, `router.go` L108/157/202)**; file export Jira resmi **`TMG-80` & `TMG-82` TIDAK TERSEDIA di repo** | **Unit (`8`), Widget Grafik (`4`), & Mocked Staging Parity + RBAC (`2`) PASS (`300/300` total) — JANGAN tandai Jira Done: live staging parity & `GET /api/v1/reports/sales` (`TMG-80`) `BLOCKED` (`HTTP 404` / no live Owner OAuth) dan export AC resmi `TMG-80`/`TMG-82` belum tersedia; belum di-push** |
| **TMG-88** | Buyer UX & Guided Tour: Guest Katalog -> Keranjang Lokal -> Checkout Login Gate, Profil/Alamat Kosong, SnackBar Keranjang, & Role-Based Guided Tour | **Tersedia dari PO Slack & Spec Sprint 4** (`docs/ui-ux/specs-buyer-snackbar-and-guided-tour.md`) | Prompt 02A (`30af70c`) & Prompt 02B (`254/254` tests + Android Guest Tour/SnackBar smoke) selesai di lokal; **belum di-push**; live tour role login Google OAuth terblokir Play Store/SHA-1 di AVD |
| **TMG-130** *(Parent: `TMG-124`, Target: `v1.0-rc1`)* | Release Candidate API Regression (`v1.0-rc1` check, OpenAPI/Router inventory, Auth/Buyer/Kasir/Owner/Negative API regression, & placeholder elimination) | **Kontrak Aktual Backend & Spec Lokal** (`router.go` 43 routes, `docs/openapi.yaml` 25 paths, `docs/api/bruno/` + 21 paths live `/openapi.yaml`; **tag/versi `v1.0-rc1` BELUM ditetapkan** & export `TMG-130`/`TMG-124` tidak ada di repo) | **Suite & Perbaikan Klien Selesai (`311/311` mocked/local PASS + read-only live probes PASS); Pengujian Penuh RC1 `BLOCKED` (versi `v1.0-rc1` belum ditetapkan, `localhost:8080` offline, no authorized live OAuth/staging accounts, `TMG-74`/`TMG-80` `404`) — JANGAN klaim RC1 selesai** |
| **TMG-132** *(Parent: `TMG-125`, Target: `v1.0.0`)* | Final Release `v1.0.0` API & Android Regression (Release candidate check, full regression, RC1 defect retest, & `app-release.apk` smoke test) | **Kontrak Aktual Backend & Baseline RC1** (`b961b40`; **tag/versi `v1.0.0` BELUM tersedia**, 0 catatan `UAT`/`TMG-125` di repo, & export AC resmi Jira tidak tersedia) | **Suite Final + Fix Overflow POS (`321/321` PASS) & Release APK Smoke Test (`1.0 (1)`) PASS; Verifikasi Final `v1.0.0` `PENDING/BLOCKED` (belum ada tag `v1.0.0`/`v1.0-rc1`, `pubspec.yaml` tanpa `version:`, `signingConfig` debug, `buy_price` publik, `TMG-74`/`TMG-80` `404`, `localhost:8080` offline, & live OAuth AVD) — JANGAN klaim `v1.0.0` lulus** |

### Pekerjaan Terkait / Unassigned Ticket IDs di Branch Saat Ini

1. **Buyer UX SnackBar (`CartFeedbackSnackBar`) & Role-Based Guided Tour (`GuidedTourOverlay`)**  
   - **Spec:** [`docs/ui-ux/specs-buyer-snackbar-and-guided-tour.md`](../docs/ui-ux/specs-buyer-snackbar-and-guided-tour.md)  
   - **Status:** Terintegrasi penuh di `HEAD` (`dfffa9c`), namun belum memiliki nomor tiket Jira resmi.
2. **Grafik Laporan Penjualan Owner (`OwnerReportPage` + `fl_chart`)**  
   - **Spec:** [`docs/ui-ux/specs-owner-sales-analytics.md`](../docs/ui-ux/specs-owner-sales-analytics.md)  
   - **Status:** Terintegrasi penuh di `HEAD` (`0e8727b`), masih menunggu nomor tiket Jira resmi (secara eksplisit dilarang memakai nomor `TMG-18` atau mengarang nomor tiket).
3. **Persiapan Ongkos Kirim Biteship (`TMG-112` / Sprint 4 Roadmap)**  
   - **Spec:** [`docs/architecture/shipping-rates-spike.md`](../docs/architecture/shipping-rates-spike.md) & [`docs/architecture/ENGINEERING_STANDARDS.md`](../docs/architecture/ENGINEERING_STANDARDS.md) Bab 5 (ADR-011).  
   - **Catatan:** Menyebut jadwal penuh pengiriman di Sprint 4 dan target endpoint `POST /api/v1/shipping/rates`, yang **belum ada** di `backend/internal/handler/http/v1/router.go`.

---

## 3. Ringkasan Acceptance Criteria (Terverifikasi vs Belum Tersedia)

### A. `TMG-18` (Existing PR — Revisi PO Slack 24 Nov 2026 & DoD Proyek)
- Masuk aplikasi pertama kali tetap bisa melihat katalog produk sebagai **Tamu (Guest)** tanpa paksaan login (`RouteGuard.protect(..., allowGuest: true)`).
- Penambahan keranjang / checkout / pesanan memicu `LoginGateBottomSheet` dan otomatis melanjutkan aksi setelah autentikasi berhasil.
- Only Google OAuth (tanpa popup skema dummy / hardcoded `mock-google-*` di jalur produksi `AuthRepositoryImpl`), memakai `GoogleSignInHelper` & `POST /api/v1/auth/google`.
- Profil pengguna menampilkan nama & email Google asli (`GET /api/v1/users/me`), nomor HP kosong bila belum diisi (tanpa placeholder dummy), daftar alamat awal kosong, dan label privasi bersih tanpa artefak ID tiket pada UI Pembeli.
- Persistensi sesi, keranjang, dan alamat per akun lewat `AuthLocalDataSource` (`SharedPreferences`).
- Kontrol debug (`Mode Uji` / switcher peran) hanya tampil bila `!kReleaseMode && kDebugMode` (fail-closed pada mode release).

### B. `TMG-135` (Upload Foto Produk Galeri ke Cloudflare R2)
- Audit branch `feature/TMG-135-gallery-product-image-upload` (`9d06411`): seluruh 6 file identik dan 7 file termodifikasi (`api_constants.dart`, `product_controller.dart`, `product_thumbnail.dart`, `add_product_page.dart`, `edit_product_page.dart`, `product_image_picker_field.dart`, `product_gallery_upload_test.dart`) sudah terintegrasi ke `HEAD` dengan penguatan RBAC, validasi URL, `Harga beli` `Wrap`, serta tanpa menghapus fitur Auth/Buyer UX/Checkout.
- Opsi **Pilih dari Galeri** (`image_picker` / Android Photo Picker SDK 35 tanpa `READ_MEDIA_IMAGES` berlebih) berdampingan dengan katalog foto existing (`ProductImagePickerField`), mendukung **Android activity recovery (`retrieveLostData`)**, pembatalan aman, replace, hapus, dan kembalikan foto awal.
- Validasi ketat sisi klien: MIME type (`image/jpeg`, `image/png`, `image/webp`), normalisasi nama file `content://` tanpa ekstensi tanpa menyamarkan ekstensi terlarang, ekstensi `.webp/.png/.jpg/.jpeg`, ukuran `> 0` s.d. `5 MB`, dan header magic bytes (`ProductThumbnail.validateImageBytes`).
- Kompresi sisi klien (`maxWidth: 1280`, `maxHeight: 1280`, `imageQuality: 85`), preview memori (`Image.memory`) sebelum simpan, dan guard RBAC fail-closed (`UserRole.owner` di `ProductController.uploadProductImage` + `AccessDeniedPage`).
- Progress bar upload, error handling jujur (`401`/`403`/`410`/R2 XML `Request has expired`/network/server error), tombol coba lagi, zero credential R2 di Flutter, dan anti-fake success jika server menolak.
- Patuh kontrak aktual backend `TMG-134` (`POST /api/v1/products/upload-image` `field: image` -> `HTTP 201 { data: { image_url, key } }`), sekaligus menyediakan dukungan `uploadToPresignedUrl` + penolakan presigned URL kedaluwarsa (`ADR-012` / `X-Amz-Expires`) apabila backend merilis presigned PUT langsung, lalu menyimpan ke `POST /api/v1/products` / `PUT /api/v1/products/:id` dan reload produk (`refreshProductById`).
- UI form `AddProductPage`, `EditProductPage`, `ProductImagePickerField`, sheet pemilih gambar, & `OwnerProductDetailSheet` lolos uji bebas `RenderFlex` overflow di layar sangat sempit (`320x568`) dengan `textScaler: 1.5`.

### C. `TMG-75` (Opsi Pengiriman, Ongkos Kirim, & Breakdown Checkout — Parent `TMG-73`, Dep `TMG-74`)
- Mode `Diantar`: pilih/tambah/ganti alamat dengan field opsional 5-digit `Kode Pos`, tampilkan opsi layanan pengiriman, ongkos kirim, dan estimasi/info layanan apabila tersedia, tanpa menebak atau meng-hardcode tarif di luar kontrak server/bisnis (`order_service.go` `store_delivery` `Rp0` <= 3 km dalam desa & `courier` `Rp10.000` luar desa, atau respon `POST /api/v1/shipping/rates` ketika flag `ENABLE_DYNAMIC_SHIPPING_RATES` diaktifkan).
- Penanganan state kalkulasi eksplisit: loading (`LinearProgressIndicator`), needs-address (`Isi alamat terlebih dahulu`), error jaringan/server (`Coba Lagi`, melarang keras error dianggap ongkir gratis `Rp0`), area tidak terjangkau (`switch_to_pickup_from_unreachable_btn`), serta proteksi respon usang (`_latestRequestId` di `ShippingCheckoutController`).
- Mode `Ambil di Toko`: sinkron dengan `GET /api/v1/store` (`TOMUGO (Toko Muttoyah Go)`, `Jl. Wijaya Kusuma, Ds.Canditunggal`, `07:00 - 21:00 WIB`, `081234567890`), ongkos `Rp0`, menyembunyikan field alamat tujuan, dan mengirim `shipping_address: ''` (tanpa alamat palsu).
- Rincian pembayaran konsisten (`Subtotal Belanja`, `Ongkos Kirim`, `Diskon` opsional, `Biaya Lainnya` opsional, `Total Pembayaran`) serta proteksi `LoginGateBottomSheet` jika Guest mengakses `CheckoutPage` langsung.
- `TMG-74` (`POST /api/v1/shipping/rates`) berstatus **`BLOCKED`**: diverifikasi langsung mengembalikan `HTTP 404` pada `https://api-tomugo.zenx.my.id/api/v1/shipping/rates` dan belum ada di `backend/internal/handler/http/v1/router.go`.

### D. `TMG-76` (Shipping Unit, Widget & Integration Testing + Evidence Matrix — Parent `TMG-73`)
- **Unit Testing** (`test/unit/tmg_76_shipping_unit_test.dart` — 11 skenario): parsing metode pengiriman, parsing ongkos kirim/diskon/biaya lain, kalkulasi subtotal (`2*68500 + 34000 = 171000`) & total (`182000`) independen + clamp `0`, Delivery/Pickup state, alamat valid/tidak valid + kode pos 5 digit, ongkir invalid (`< 0`, `NaN`, `Infinity`, hilang), response kosong / `options: []` / `success: false`, HTTP timeout (`NetworkException`), API error `404`/`503` (tidak pernah Rp0 gratis), pergantian alamat & metode pengiriman, dan race condition request (`_latestRequestId`).
- **Widget Testing** (`test/widget/tmg_76_shipping_widget_test.dart` — 5 skenario komplementer ke `tmg_75_shipping_checkout_smoke_test.dart`): pilihan Delivery + ganti kurir, Pickup info toko real + `shippingAddress == ''`, empty address + Tambah alamat (+ validasi kode pos 5 digit) + recalculate ongkir, loading indicator + disabled submit + error + retry + breakdown pembayaran + validasi tombol checkout, dan Login Gate Guest -> Google Login -> Checkout.
- **Integration Testing** (`test/integration/tmg_76_shipping_integration_test.dart` — 2 skenario HTTP E2E):
  - *Mocked Staging/Test Integration* (`HttpApiClient` + `http/testing.dart` `MockClient`): alur penuh `Login -> Katalog -> Keranjang -> Checkout -> Pilih alamat -> Metode pengiriman -> Ongkir -> Konfirmasi`, inspeksi JSON payload (`Authorization`, `X-Idempotency-Key`, `delivery_type`, `shipping_address`, `courier_code`, `rate_quote_id`), response API `201`, UI, dan total independen.
  - *Live Integration Non-Transaksional*: `GET /health` (`200`), `GET /api/v1/store` (`200`), `GET /api/v1/catalog` (`200`), `POST /api/v1/shipping/rates` (`404`); **`POST /api/v1/orders` live `BLOCKED`** karena tidak ada server staging aktif (`http://localhost:8080/health` timeout), aturan melarang transaksi/pembayaran di produksi (`https://api-tomugo.zenx.my.id`), absennya token Google OAuth AVD/CLI, serta endpoint `TMG-74` yang mengembalikan `404`.
- **Root Cause Perbaikan Minimal Selama Audit (`lib/data/models/shipping_option_model.dart`):**
  1. `ShippingOptionModel.fromJson` hanya mengecek `rawCost < 0`, padahal di Dart `double.nan < 0` bernilai `false` dan `double.nan.toInt()` / `double.infinity.toInt()` melempar `UnsupportedError` alih-alih `FormatException`. Ditambahkan `!rawCost.isFinite`.
  2. `ShippingCalculationResult.fromJson` belum memvalidasi top-level `shipping_cost < 0` / non-finite dan belum mengangkat pesan `json['message']` ketika `json['success'] == false`. Diperbaiki secara minimal dengan `FormatException`.

### E. `TMG-82` (Sales & Profit Report Testing — Parent `TMG-79`, Dep `TMG-80` & `TMG-81`) & Tiket Lain (`TMG-130`, `TMG-132`)
- **Ketersediaan Dokumen AC:** Deskripsi/AC Jira resmi `TMG-80` dan `TMG-82` tidak ditemukan dalam repositori. Audit & pengujian didasarkan pada kontrak aktual backend (`transaction_response.go`, `order_response.go`, `router.go`), `SRS REQ-REP-01`, dan `docs/ui-ux/specs-owner-sales-analytics.md` (`feat/owner-sales-analytics-charts` @ `c347dfa` yang sudah terintegrasi di `HEAD` tanpa menimpa desain grafik Rafli).
- **Perbaikan Bug Minimal Terverifikasi Saat Audit (`TMG-82`):**
  1. `TransactionModel` (`lib/data/models/transaction_model.dart`) sebelumnya tidak mem-parsing `status` (`completed`/`pending`/`cancelled` di `transaction_response.go` L33) sehingga `SalesReportSummary.aggregate` menghitung transaksi POS batal/pending sebagai pendapatan. Ditambahkan `status` + filter `SalesReportSummary.isRevenueRecognizedTransactionStatus`.
  2. `SalesReportRepositoryImpl` (`lib/data/repositories/sales_report_repository_impl.dart`):
     - `_hydrateInPeriodOrders` sebelumnya menelan error detail `/orders/:id` tanpa menambah `skippedDetailCount`, sehingga HPP yang gagal dimuat terlihat utuh; kini ditandai ke `skippedDetailCount` -> `isTruncated = true`.
     - `_fetchPaged` kini membaca metadata server `total`/`pagination.total_items`/`total_pages` agar paginasi dengan limit < 100 tetap terdeteksi parsial jika masih ada sisa data, tanpa menaikkan batas klien (`_maxPages = 5`, `_maxProductPages = 10`, `_maxOrderDetailFetches = 40`).
  3. `OwnerReportPage` (`lib/presentation/pages/owner/owner_report_page.dart` L580): `Row` pada `kpi_gross_profit` (`Laba kotor` + `Margin`) memicu **`RenderFlex overflowed by 165 pixels on the right`** pada layar `320x568` `textScale 1.5`; diganti ke `Wrap` agar responsif tanpa overflow.
- **Temuan Security Backend Read-Only (`backend/`, Tidak Dimodifikasi):** Probe live `GET https://api-tomugo.zenx.my.id/api/v1/products?page=1&limit=2` tanpa token mengembalikan `HTTP 200` lengkap dengan field **`"buy_price": 2600`** (`router.go` L108 tidak memiliki middleware `RequireAuth`/filter peran Owner pada `buy_price`).
- **Cakupan Suite `TMG-82` (`14` test baru, semua PASS):**
  - `test/unit/tmg_82_sales_report_unit_test.dart` (`8` test): fixture independen Pendapatan (`Rp386.000`), HPP (`Rp349.500`), Laba (`Rp36.500`), 6 transaksi, pengecualian ongkir/batal/pending/luar periode, skenario rugi (`-Rp4.000`), pembulatan `Rp0`/`Rp1,6rb`/`Rp1,6jt`, data kosong, filter preset, batas `_maxPages=5` (`500` entri), `>150` & `>1000` produk, batas `limit < 100`, batas `_maxOrderDetailFetches=40` (`45` pesanan + detail timeout).
  - `test/widget/tmg_82_sales_report_widget_test.dart` (`4` test): konsistensi `LineChart` spots / `BarChart` rods / `TopProductsBarChartCard` dengan KPI, tooltip tanggal & nominal, preset periode + loading/empty/error+retry/banner `Data parsial`, serta bebas overflow di `320x568` (`textScale 1.5`) & `412x915`.
  - `test/integration/tmg_82_sales_report_integration_test.dart` (`2` test): mocked staging HTTP DTO parity (`Rp63.000` revenue, `Rp53.000` COGS, `Rp10.000` profit, `Margin 15.9%`) & RBAC fail-closed Guest/Pembeli/Kasir.
- **Tiket `TMG-132`:** Acceptance Criteria resmi belum tersedia; dilarang mengarang AC sebelum diekspor dari Jira Cloud.

### F2. `TMG-130` (Release Candidate `v1.0-rc1` API Regression — Parent `TMG-124`)
- **Identifikasi Versi & Lingkungan (`2026-11-27`):**
  - **Git HEAD sebelum commit `TMG-130`:** `bc1d3eaa53c0af092e49f5f31e1c9bf347f277c5` (tags yang ada hanya `v0.1.0`, `v0.2.0`, `v0.3.0`; **belum ada tag `v1.0-rc1`**).
  - **Frontend / APK:** `pubspec.yaml` tidak memiliki field `version:`; `app-debug.apk` & `app-release.apk` default Gradle ke `versionCode=1`, `versionName=1.0` (targetSdk `36`, minSdk `24`). Terpasang di `sdk_gphone64_x86_64` (Android `15`, SDK `35`, `1080x2400`) sebelum patch `TMG-130`; tangkapan layar `tmg130_android_01_catalog.png` menunjukkan dialog ANR `System UI isn't responding` saat beban CPU tinggi di atas `OnboardingPage`.
  - **Backend / API Version:** `https://api-tomugo.zenx.my.id/health` mengembalikan `status: ok`, `service: tomugo-backend`, `database: connected` **tanpa field `version`** (`OpenAPI info.version: "1.0.0"`); `http://localhost:8080/health` timeout (`OFFLINE`).
- **Inventaris Kontrak API & Drift:**
  - `router.go` mendaftarkan rute lebih lengkap (Auth, Users, Store, Cashiers, Catalog, Products+R2, Stocks+Movements, Transactions, Duitku Payments + `/api/v1/payments/*`, Orders), sementara `docs/openapi.yaml` (`SHA256 B7A90CE1...`, 25 paths), `backend/docs/openapi.yaml` (`SHA256 7C472146...`, 21 paths), live `https://api-tomugo.zenx.my.id/openapi.yaml` (`SHA256 ED6D56A0...`, 21 paths), dan `backend/docs/swagger/swagger.yaml|json` (0 bytes kosong) belum sinkron.
  - Tidak ada Postman collection; proyek memakai koleksi Bruno di `docs/api/bruno/`. `.github/workflows/cd.yml` masih memeriksa `/healthz` yang mengembalikan `HTTP 404` karena rute aktif adalah `/health`.
- **Defect Frontend Ditemukan & Diperbaiki (`TMG-130`):**
  1. **[High] `ProductRepositoryImpl.adjustStock` (`product_repository_impl.dart` L662):** sebelumnya mengirim `'stock'` alih-alih `'new_stock'` sesuai `AdjustStockRequest` (`stock_request.go` L27). Diperbaiki menjadi `'new_stock': newStock`.
  2. **[High] `PosCashierPage` (`pos_cashier_page.dart`) & `OwnerMainScreen` (`owner_main_screen.dart` L82) & `PosController.checkoutOnline`:** sebelumnya `generateQris`, `checkStatus`, `checkoutOnline`, dan `loadTransactions` tidak mengirim `token` JWT, dan error `400/401/403/500` saat sesi ber-token diam-diam jatuh ke `checkout()` lokal (struk palsu). Diperbaiki agar mengirim `token` dan gagal secara jujur saat sesi token aktif ditolak server; overflow `Row` header QRIS `pos_cashier_page.dart` L781 juga diperbaiki dengan `Flexible`.
  3. **[High] `StoreRepositoryImpl.updateStoreInfo`, `StoreController.updateStoreInfo`, & `OwnerCashierSettingsPage`:** sebelumnya menelan error `401/403/500` dan langsung mengubah `_cachedStore` serta menampilkan SnackBar sukses palsu. Kini error dilempar ulang, cache tidak rusak, dan dialog mempertahankan error validasi.
  4. **[Medium] `PaymentController.checkStatus` (`payment_controller.dart`):** sebelumnya mengirim `reference` alih-alih `merchantOrderId` (`_currentOrderId`) ke `GET /api/v1/payments/duitku/status/:orderId`.
  5. **[Medium] `ApiConstants` & `AuthRepositoryImpl` / `AuthController`:** `ApiConstants.baseUrl` dihubungkan ke `AppConfig.apiBaseUrl` agar `--dart-define=API_BASE_URL` berfungsi; `ApiConstants.me` diperbaiki ke `/api/v1/users/me`; `refreshSession()` (`POST /api/v1/auth/refresh`) ditambahkan pada `AuthRepositoryImpl` & `AuthController`.
- **Defect Backend Read-Only (`backend/`, Tidak Dimodifikasi):**
  - **[High/Security]** `GET /api/v1/products` & `GET /api/v1/products/:id` publik tanpa `RequireAuth()` masih membocorkan `buy_price`.
  - **[Medium]** `OrderHandler.CreateOrder` belum membaca header `X-Idempotency-Key` dari klien (`order_handler.go`); `OrderResponse` & `OrderModel` belum memiliki field `tracking_number` / nomor resi; `GET /health` tidak menyertakan field `version`; `POST /api/v1/shipping/rates` (`TMG-74`) & `GET /api/v1/reports/sales` (`TMG-80`) mengembalikan `404`.
- **Eliminasi Placeholder & Suite Terotomatisasi (`TMG-130`):**
  - Menghapus seluruh placeholder `expect(true, isTrue);` di `test/unit/repository_test.dart` (`5` tests `HttpApiClient`/Repo) dan `test/unit/usecase_test.dart` (`3` tests Auth refresh/Payment/POS) -> terverifikasi `ZERO_PLACEHOLDERS`.
  - Menambah suite end-to-end mocked staging & matriks negatif di `test/integration/tmg_130_rc1_api_regression_test.dart` (`5` skenario komprehensif).

### F3. `TMG-132` (Final Release `v1.0.0` API & Android Regression — Parent `TMG-125`)
- **Verifikasi Ketersediaan Kandidat Final & Diff (`2026-11-27`):**
  - **SHA RC1 Baseline:** `b961b4077d09890e7f86d7b5dff121732a8585f9`; **SHA Kandidat Sebelum Commit `TMG-132`:** `b961b4077d09890e7f86d7b5dff121732a8585f9` (0 commit tambahan sejak RC1 hingga perbaikan layout POS pada `TMG-132`).
  - **Tags & UAT Docs:** Local & remote tags hanya `v0.1.0`, `v0.2.0`, `v0.3.0` (tag `v1.0-rc1` & `v1.0.0` **belum tersedia**); 0 catatan `UAT` atau `TMG-125` di `docs/`, `CHANGELOG.md`, maupun `backend/`.
  - **Konfigurasi Rilis:** `pubspec.yaml` masih tanpa `version:` (Gradle default `versionCode=1`, `versionName=1.0`, `minSdk=24`, `targetSdk=36`), dan `android/app/build.gradle.kts` (`buildTypes.release`) masih memakai `signingConfig = signingConfigs.getByName("debug")`.
  - **Live Probes Saat Audit `TMG-132`:** `https://api-tomugo.zenx.my.id/health` (`200 OK`, tanpa `version`), `GET /api/v1/products?page=1&limit=1` (`200 OK`, masih mengekspos `"buy_price": 2700` tanpa autentikasi), `/api/v1/shipping/rates` (`404`), `/api/v1/reports/sales` (`404`), dan `http://localhost:8080/health` (`ERR: Unable to connect`).
  - **Keputusan Tahap 1:** Kandidat final `v1.0.0` **BELUM tersedia** -> verifikasi final berstatus **`PENDING / BLOCKED`** (dilarang mengklaim `v1.0.0` lulus).
- **Suite Final & Retest Resolusi Defect RC1 (`test/integration/tmg_132_final_release_regression_test.dart`, `10` Skenario Mocked E2E):**
  - Regresi final (4 skenario): Auth cancel -> Guest, release flag `debugModeOverride: false` menyembunyikan debug role switcher, RBAC matrix antar peran, Guest catalog + cold-restart session/address persistence fail-closed, Checkout + dynamic & fallback shipping + sequence guard + Duitku + siklus status order (`paid -> processing -> shipped -> delivered`), Owner Product CRUD + R2 Upload + Stok + POS Kasir kembalian + kalkulasi pendapatan/HPP/laba/pembatalan laporan.
  - Verifikasi Resolusi Defect RC1 (6 skenario): `DEF-RC1-01` (`adjustStock` mengirim `new_stock` tanpa `stock`), `DEF-RC1-02` (`PosCashierPage` Bearer token, blokir fake local receipt saat `500`, & perbaikan UI `_PaymentBottomSheet` dengan `FittedBox`/`Expanded`/`Flexible` di `pos_cashier_page.dart` mengatasi overflow `30 px` pada lebar `360px` skala teks `1.3x`), `DEF-RC1-03` (`StoreController` menjaga cache saat `403`/`500` & RBAC UI), `DEF-RC1-04` (`PaymentController.checkStatus` mengirim `merchantOrderId`), `DEF-RC1-05` (`ApiConstants.me`, `AppConfig.apiBaseUrl`, & `refreshSession` fail-closed), dan `DEF-RC1-06` (`ProductRepositoryImpl.getCatalogProducts` `costPrice == 0` sementara defect open backend `GET /api/v1/products` `buy_price` masih terdokumentasi read-only).
- **Android Release APK & Smoke Test (`TMG-132`, `2026-11-27`):**
  - Artefak APK: `build/app/outputs/flutter-apk/app-release.apk` (`62,755,591` bytes / `59.8 MB`, SHA-256 `224EB1556C0E43DD643544CCBBCD5CF6700BA8EFD1937A545631F62A0F92C6DC`, `id.tomugo.app`, `versionCode=1`, `versionName=1.0`, `minSdk=24`, `targetSdk=36`).
  - Device smoke test (`sdk_gphone64_x86_64`, Android `15`, SDK `35`, `1080x2400`, API `https://api-tomugo.zenx.my.id`): Cold start `12889 ms` OK -> Onboarding -> `Lewati` -> Panduan Tamu (`Langkah 1 dari 3`) -> Katalog live (`121 barang` + gambar R2 `.webp`) -> `+ Keranjang` (`badge 1` + floating `CartFeedbackSnackBar` bersih) -> Tab `Profil` bebas tombol Mode Uji (`RELEASE_GUARD_OK_NO_DEBUG_SWITCHER`) -> `Keranjang Belanja (1)` -> `Checkout` memicu `LoginGateBottomSheet` (`Masuk untuk Melanjutkan`); proses `id.tomugo.app` (`pid 2437`) stabil tanpa crash Flutter. Live Google OAuth, checkout transaksional, & upload R2 perangkat tetap `BLOCKED`.

### F. Aturan Proyek & Definition of Done Umum (`CONTRIBUTING.md`, `definition-of-done.md`, `ENGINEERING_STANDARDS.md`)
- Conventional Commits Bahasa Indonesia + referensi `TMG-<id>` (`<type>(<scope>): <deskripsi> (TMG-<id>)`).
- Satu PR aktif ke `develop` (dilarang membuat PR duplikat untuk pekerjaan satu kesatuan; hindari menyentuh `backend/` atau `/docs/sprint/` kecuali disetujui Codeowner terkait).
- Judul & deskripsi PR wajib mencantumkan seluruh kode `TMG-<id>` yang diselesaikan karena `.github/workflows/jira.yml` mengekstrak `TMG-[0-9]+` dari `PR_BRANCH`, `PR_TITLE`, dan `PR_BODY`.
- 4-point DoD: Fungsionalitas & RBAC tanpa stub, `100%` test pass + `dart format` + `flutter analyze` + zero secret leak (`Gitleaks`/`TruffleHog`), minimal `2` reviewer approval + `CODEOWNERS`, serta CI hijau.

---

## 4. Peta Implementasi: Sudah Ada vs Belum Ada

### Sudah Ada di `HEAD` (`51173d7` + `TMG-76`)
- **Auth, Guest Catalog, Persistensi & RBAC (`TMG-18`, `TMG-15`, `TMG-44`):**
  - `lib/core/auth/google_sign_in_helper.dart`
  - `lib/core/router/app_router.dart` & `lib/core/router/route_guard.dart`
  - `lib/data/datasources/local/auth_local_datasource.dart`
  - `lib/data/repositories/auth_repository_impl.dart`
  - `lib/presentation/controllers/auth_controller.dart`, `address_controller.dart`, `cart_controller.dart`
  - `lib/presentation/pages/auth/login_page.dart`, `profile/profile_page.dart`, `splash/splash_page.dart`, `widgets/login_gate_bottom_sheet.dart`, `widgets/debug_role_switcher_sheet.dart`
  - Tests: `test/unit/auth_controller_test.dart`, `test/unit/address_controller_test.dart`, `test/unit/route_guard_test.dart`, `test/widget/tmg_18_guest_auth_profile_regression_test.dart`, `test/widget/login_page_test.dart`, `test/widget/debug_role_switcher_test.dart`, `test/widget/rbac_navigation_test.dart`, `test/integration/app_test.dart`.
- **Upload Foto Produk Galeri ke R2 (`TMG-135`):**
  - `lib/core/constants/api_constants.dart` (`productUploadImage`)
  - `lib/domain/repositories/product_repository.dart` & `lib/data/repositories/product_repository_impl.dart` (`uploadProductImage`)
  - `lib/presentation/controllers/product_controller.dart`
  - `lib/presentation/pages/owner/add_product_page.dart`, `edit_product_page.dart`, `widgets/product_image_picker_field.dart`, `home/widgets/product_thumbnail.dart`
  - Backend: `backend/internal/handler/http/v1/product_handler.go` (`UploadImage` WebP + R2) & `router.go` (`POST /api/v1/products/upload-image`).
  - Tests: `test/unit/product_image_upload_test.dart`, `test/widget/product_gallery_upload_test.dart`.
- **Buyer UX SnackBar & Role-Based Guided Tour:**
  - `lib/presentation/widgets/cart_feedback_snackbar.dart`, `guided_tour_overlay.dart`, `guided_tour_scope.dart`
  - `lib/data/models/guided_tour_model.dart`, `lib/presentation/controllers/guided_tour_controller.dart`
  - Tests: `test/widget/buyer_snackbar_ux_test.dart`, `test/widget/role_based_guided_tour_test.dart`.
- **Owner Sales Analytics Charts (`fl_chart`):**
  - `lib/data/models/sales_report_model.dart`, `lib/domain/repositories/sales_report_repository.dart`, `lib/data/repositories/sales_report_repository_impl.dart`
  - `lib/presentation/controllers/sales_report_controller.dart`, `lib/presentation/pages/owner/owner_report_page.dart`, `widgets/owner_sales_charts.dart`
  - Tests: `test/unit/sales_report_controller_test.dart`, `test/widget/owner_sales_analytics_test.dart`.
- **Checkout & Cross-Role Order Flow (`TMG-54`, `TMG-56`, `TMG-59`, `TMG-118`):**
  - `lib/presentation/pages/cart/cart_page.dart`, `checkout/checkout_page.dart` (`pickup`, `store_delivery`, `courier` flat `Rp10.000` — **belum menggunakan Biteship live rates**), `checkout/payment_instruction_page.dart`, `orders/order_history_page.dart`, `orders/order_detail_page.dart`, `owner/store_orders_page.dart`.

- **Opsi Pengiriman, Ongkos Kirim & Breakdown Checkout (`TMG-75`):**
  - Config & Model: `lib/core/config/app_config.dart` (`enableDynamicShippingRates`), `lib/core/constants/api_constants.dart` (`store`, `shippingRates`), `lib/data/models/shipping_option_model.dart`, `address_model.dart` (`postalCode`), `order_model.dart` (`discount`, `otherFee`, `courierName`, `courierService`, `estimatedDelivery`).
  - Domain & Repository: `lib/domain/repositories/shipping_repository.dart`, `order_repository.dart`; `lib/data/repositories/shipping_repository_impl.dart`, `order_repository_impl.dart`, `fake_order_repository.dart`, `store_repository_impl.dart`.
  - Controller & UI: `lib/presentation/controllers/shipping_checkout_controller.dart`, `cart_controller.dart`, `store_controller.dart`; `lib/presentation/pages/checkout/checkout_page.dart`, `widgets/delivery_address_sheet.dart`, `widgets/address_form_sheet.dart`, `cart/cart_page.dart`, `orders/order_detail_page.dart`.
  - Smoke Test (`TMG-75`): `test/widget/tmg_75_shipping_checkout_smoke_test.dart` (7 skenario smoke Checkout & Shipping).
  - Test Suite Lengkap (`TMG-76`): `test/unit/tmg_76_shipping_unit_test.dart` (11 unit test), `test/widget/tmg_76_shipping_widget_test.dart` (5 widget test), `test/integration/tmg_76_shipping_integration_test.dart` (2 mocked HTTP E2E integration test) + hardening validasi `NaN`/`Infinity`/`shipping_cost < 0` di `shipping_option_model.dart`.

### Belum Ada / Masih Gap
1. **Export AC Jira Resmi & Tiket Tersisa (`TMG-82`, `TMG-130`, `TMG-132`, serta file export Jira `TMG-73`, `TMG-74`):** untuk `TMG-75`/`TMG-76`, implementasi & suite unit/widget/mocked-integration berdasar kontrak aktual backend Go & ADR/SRS, sedangkan live integration transaksional masih `BLOCKED`.
2. **`TMG-74` Backend Endpoint Pengiriman Dinamis (`POST /api/v1/shipping/rates`) — `BLOCKED`:**
   - Diverifikasi langsung pada `backend/internal/handler/http/v1/router.go` & `POST https://api-tomugo.zenx.my.id/api/v1/shipping/rates` -> **`HTTP 404 Not Found`**.
   - Client memakai `ShippingRepositoryImpl` berbasis aturan aktual backend `order_service.go` (`store_delivery` Rp0, `courier` Rp10.000, `pickup` Rp0) + real `GET /api/v1/store`, dan siap mengaktifkan endpoint dinamis melalui flag `--dart-define=ENABLE_DYNAMIC_SHIPPING_RATES=true` begitu `TMG-74` rilis.
3. **Backend Endpoints Lain di Dokumen Arsitektur yang Belum Ada di `backend/internal/handler/http/v1/router.go`:**
   - `POST /api/v1/shipping/rates` & `POST /api/v1/shipping/biteship/webhook` (Biteship ADR-007 / ADR-011 / `TMG-112` / `TMG-74`).
   - Endpoint agregasi laporan `GET /api/v1/reports/sales` (saat ini client mengagregasi manual dari 4 endpoint dengan batas paginasi).
   - `POST /api/v1/orders/:id/verify-payment` (fallback verifikasi status Duitku pada `ADR-010` / `ENGINEERING_STANDARDS.md`).
   - Presigned PUT URL R2 + tabel `media_uploads` pada `ADR-012` (saat ini `upload-image` memakai multipart melalui server Go, bukan direct presigned PUT ke R2).
4. **Sinkronisasi Kontrak OpenAPI (`docs/openapi.yaml` & `backend/docs/openapi.yaml`):**
   - `docs/openapi.yaml` dan `backend/docs/openapi.yaml` memiliki isi berbeda (`backend/docs/openapi.yaml` tertinggal).
   - `POST /api/v1/products/upload-image`, `/api/v1/store`, dan `/api/v1/cashiers` sudah ada di `router.go`, tetapi belum terdokumentasi di `docs/openapi.yaml`.
5. **Konstanta Legacy di `ApiConstants`:**
   - `ApiConstants.me` (`/api/v1/auth/me`) dan `ApiConstants.register` (`/api/v1/auth/register`) tidak cocok dengan `router.go` (`/api/v1/users/me`), meski `AuthRepositoryImpl` saat ini langsung memanggil `/api/v1/users/me`.

---

## 5. Dependencies & Status Testing

### Dependencies
- **Jira Cloud (`raflikhiyanuran.atlassian.net`):** Diperlukan akses MCP Jira (`mcp-atlassian`), `JIRA_API_TOKEN`, atau ekspor deskripsi + Acceptance Criteria resmi untuk `TMG-73`, `TMG-74`, `TMG-76`, `TMG-82`, `TMG-88`, `TMG-130`, `TMG-132`, serta nomor tiket resmi untuk Guided Tour & Owner Report Charts.
- **GitHub CLI / PR Access:** Diperlukan `gh auth login` / `GH_TOKEN` untuk memeriksa PR existing pada branch `fix/TMG-18-relokasi-mockup-login-settings` -> `develop`, memperbarui judul/body PR agar menyertakan kode `TMG-*` yang relevan, dan mengawasi checks CI.
- **Android Google Sign-In Live (`TMG-18`):** Membutuhkan perangkat Android dengan Google Play Services / akun Google aktif serta kecocokan SHA-1 keystore (debug/release) di Google Cloud Console agar OAuth `POST /api/v1/auth/google` dapat diuji end-to-end tanpa error `ApiException: 10` / SHA-1.
- **Backend Dependency (`TMG-74` — `BLOCKED`):** Endpoint `POST /api/v1/shipping/rates` & webhook Biteship belum tersedia pada `backend/internal/handler/http/v1/router.go` dan mengembalikan **`HTTP 404`** pada server `https://api-tomugo.zenx.my.id/api/v1/shipping/rates`. Frontend (`TMG-75`) tetap patuh kontrak `POST /api/v1/orders` (`order_service.go`) & `GET /api/v1/store` dan menyertakan adapter `ShippingRepositoryImpl` yang tinggal diaktifkan saat `TMG-74` siap.
- **Backend Dependency Lainnya:** Agregasi laporan, presigned R2, atau verifikasi pembayaran fallback harus disediakan backend Go (`@Buthzz`) di `router.go` & server `api-tomugo.zenx.my.id`.

### Status Testing Saat Ini (Observasi Langsung `TMG-18`, `TMG-88`, `TMG-75`, `TMG-76`, `TMG-135`, `TMG-82`, `TMG-130`, & `TMG-132`)
- Placeholder `expect(true, isTrue)`: **`ZERO_PLACEHOLDERS`** di seluruh `test/`.
- `dart format --output=none --set-exit-if-changed lib test`: **PASS** (`Formatted 186 files (0 changed)`, exit `0`).
- `dart format --output=none --set-exit-if-changed .` (perintah CI `lint.yml`): **EXIT 1 secara lokal di Windows** karena `PathNotFoundException` saat memindai folder hasil build Android lokal (`.\build\flutter_plugin_android_lifecycle\.transforms\...`), bukan dari source `lib`/`test` (di CI Linux folder `build/` belum ada pada checkout bersih).
- `flutter analyze --no-fatal-infos --no-pub`: **PASS** (`No issues found!`, exit `0`).
- `flutter test --no-pub -r compact`: **PASS (`321/321` test passed, `0` failed, `0` skipped — mencakup `15/15` test pada `tmg_130_rc1_api_regression_test.dart` (`5`) & `tmg_132_final_release_regression_test.dart` (`10`) yang berjalan terhadap mocked staging `HttpApiClient` + `MockClient`)**.
- **Release APK & Live Smoke (`TMG-132`, `2026-11-27`):** `app-release.apk` (`59.8 MB` / `62,755,591` bytes, `1.0 (1)`, SHA-256 `224EB155...2C6DC`) berhasil dibangun dan lolos smoke test Tamu non-transaksional di `sdk_gphone64_x86_64` (Android `15` / SDK `35` / `1080x2400`) terhadap `https://api-tomugo.zenx.my.id`, serta probe read-only ulang menunjukkan `/health` (`200`, tanpa `version`), `GET /api/v1/products` (`200`, masih mengekspos `buy_price`), dan `/api/v1/shipping/rates` & `/api/v1/reports/sales` (`404`).
- **Live API Read-Only Probes Non-Transactional (`TMG-130`, `2026-11-27`):**
  - `GET /health` (`200 OK`, tanpa `version`), `GET /docs` (`200 OK`), `GET /openapi.yaml` (`200 OK`, spec lama 21 path), `GET /healthz` (`404 Not Found`), `GET /api/v1/store` (`200 OK`), `GET /api/v1/catalog?page=1&limit=2` (`200 OK`), `GET /api/v1/catalog?category=Sembako&in_stock_only=true&page=1&limit=2` (`200 OK`), `GET /api/v1/catalog?search=zzz_tidak_ada_rc1_probe` (`200 OK`, `items: []`), `GET /api/v1/catalog/not-a-uuid` (`400 Bad Request`), `GET /api/v1/catalog/00000000-0000-0000-0000-000000000000` (`404 Not Found`), `GET /api/v1/payments/duitku/methods` & `/api/v1/payments/methods` (`200 OK`), `GET /api/v1/products?page=1&limit=1` & `/api/v1/products/00000000-...099` (`200 OK` dengan temuan kebocoran `buy_price`).
  - Cek tanpa sesi (`401 Unauthorized`): `GET /api/v1/users/me`, `/transactions`, `/orders`, `/orders/store`, `/cashiers`, `/products/low-stock`, `/payments/duitku/status/ORD-RC1-PROBE`, `/stocks/movements/...`, `/products/.../movements`.
  - Cek route belum tersedia (`404 Not Found`): `GET /api/v1/shipping/rates`, `/api/v1/reports/sales`, `/api/v1/does-not-exist-rc1`.
  - **Mutasi & Login Live Produksi (`BLOCKED`):** tidak mengirim token spoofing atau transaksi nyata ke `api-tomugo.zenx.my.id`, dan `localhost:8080/health` offline (`timeout`).
- **Live Environment Non-Transactional Integration Probe (`TMG-76` & `TMG-82`):**
  - `http://localhost:8080/health` (Local/Staging): **TIMEOUT / tidak aktif** (`NO_LOCAL_BACKEND`).
  - `https://api-tomugo.zenx.my.id/api/v1/reports/sales` (`TMG-80`): **`HTTP 404 Not Found`** (belum tersedia di `router.go`).
  - `https://api-tomugo.zenx.my.id/api/v1/transactions` & `/api/v1/orders/store` (tanpa sesi Owner): **`HTTP 401 Unauthorized`**.
  - `https://api-tomugo.zenx.my.id/api/v1/products?page=1&limit=2`: **`HTTP 200 OK`** (**Catatan keamanan backend:** field `buy_price` masih terekspos pada respons tanpa `RequireAuth()`).
  - Paritas angka laporan live terhadap staging & upload/laporan live di Android: **`BLOCKED`** (`TMG-80` `404`, `localhost:8080` offline, dan tidak ada sesi Google OAuth Owner di CLI/AVD).
  - Android AVD RBAC check (`emulator-5554`): `tmg82_android_01_guest_mode_uji.png` membuktikan `Mode Pengujian` nonaktif pada build produksi dan portal Tamu tidak memiliki tab/akses Laporan/HPP.
- **Live Environment Non-Transactional Integration Probe (`TMG-76`):**
  - `http://localhost:8080/health` (Local/Staging): **TIMEOUT / tidak aktif** (`NO_LOCAL_BACKEND`).
  - `https://api-tomugo.zenx.my.id/health`: **`HTTP 200 OK`** (`database: connected`, `service: tomugo-backend`, `status: ok`).
  - `https://api-tomugo.zenx.my.id/api/v1/store`: **`HTTP 200 OK`** (`TOMUGO (Toko Muttoyah Go)`, `Jl. Wijaya Kusuma, Ds.Canditunggal`).
  - `https://api-tomugo.zenx.my.id/api/v1/catalog?page=1&limit=2`: **`HTTP 200 OK`** (`len=1036`).
  - `https://api-tomugo.zenx.my.id/api/v1/shipping/rates`: **`HTTP 404 Not Found`** (`TMG-74` belum rilis).
  - Transaksi checkout live ke produksi: **TIDAK DIJALANKAN (`BLOCKED`)** — dilarang membuat order/pembayaran di produksi, server staging tidak tersedia, Google OAuth live token terblokir di CLI/AVD, dan `POST /api/v1/shipping/rates` mengembalikan `404`.

### Matriks Evidence Pengujian `TMG-76`

| Test ID | Requirement | Expected | Actual | Evidence | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `U-01` | Unit: Parsing metode pengiriman (`courier_name`, `service`, fallback `price`/`title`) | Field `deliveryType`, `title`, `courierCode`, `rateQuoteId`, `duration`, `cost` ter-parse akurat | Sesuai ekspektasi (`JNE REG`, `Rp14.500`, `BEST` `Rp0`) | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-02` | Unit: Parsing ongkos kirim, diskon, biaya lain & `OrderModel` metadata | `shippingCost: 14500`, `discount: 5000`, `otherFee: 1500`, `total: 182000` | Sesuai ekspektasi pada `ShippingCalculationResult` & `OrderModel` | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-03` | Unit: Aturan backend default `order_service.go` (`TMG-74` non-aktif) | `store_delivery: 0`, `courier: 10000`, `pickup: 0` + info toko live | Sesuai ekspektasi dengan `usesFallbackBackendOrderRule == true` | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-04` | Unit: Subtotal & total independen (`2*68500+34000=171000`) & clamp minimum `0` | Belum siap -> `null`; siap -> `182000`; diskon melebihi -> `0` | `calculateTotal` mengembalikan `null`, `182000`, dan `0` | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-05` | Unit: Payload checkout Delivery vs Pickup (`shippingAddress` & metadata) | Delivery mengirim alamat + `courier_code`; Pickup memaksa `shipping_address: ''` | Payload HTTP `POST /api/v1/orders` & total `182000` cocok | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-06` | Unit: Alamat valid/tidak valid, Pickup state & penolakan alamat/HP kosong | `postalCode` opsional 5 digit bersih; alamat kosong -> `needsAddress`, checkout gagal | Status `needsAddress` + exception pada `CartController.checkout` | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-07` | Unit: Ongkir invalid (`-500`, `NaN`, `Infinity`, hilang, `shipping_cost < 0`) | Throw `FormatException`, controller -> `error` & `shippingCost == null` | Seluruh input invalid ditolak (fix `isFinite` diterapkan) | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-08` | Unit: Response kosong `{}`, `options: []`, `success: false` | `{}` & `success: false` -> `error`; `options: []` -> `unreachable`, ongkir `null` | Controller berstatus `error`/`unreachable` tanpa ongkir Rp0 palsu | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-09` | Unit: HTTP timeout (`NetworkException`) & API error `404`/`503` | Error bersih, status `error`, `shippingCost == null`, `canProceedCheckout == false` | `NetworkException` & status `error` terverifikasi | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-10` | Unit: Pergantian alamat & metode pengiriman | Request & ongkir terhitung ulang (`0 -> 14500 -> 26000 -> pickup 0`) | Semua nilai & payload `destination_postal_code` akurat | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `U-11` | Unit: Race condition (delivery lambat & error usang vs request baru/pickup) | Response/error lama diabaikan oleh sequence guard `_latestRequestId` | Hasil request terbaru menang (`11000` dan `pickup 0`) | `test/unit/tmg_76_shipping_unit_test.dart` (PASS) | **PASS** |
| `W-01` | Widget: Pilihan Delivery, ganti kurir & rincian pembayaran (`Rp182.000` -> `Rp193.500`) | Subtotal `Rp171.000`, Ongkir, Diskon `-Rp5.000`, Biaya Lain `Rp1.500`, Total terupdate | Semua teks rincian & pergantian kurir cocok independen | `test/widget/tmg_76_shipping_widget_test.dart` (PASS) | **PASS** |
| `W-02` | Widget: Pilihan Pickup info toko real & checkout tanpa alamat (`''`) | Field alamat tersembunyi, kartu toko server tampil, order `shippingAddress == ''` | Kartu `TOMUGO (Toko Muttoyah Go)` tampil & order valid | `test/widget/tmg_76_shipping_widget_test.dart` (PASS) | **PASS** |
| `W-03` | Widget: Empty address, tambah alamat baru (+ validasi kode pos) & kalkulasi | Kode pos `6916` ditolak, `69162` tersimpan & ongkir terhitung `Rp180.000` | Validasi form & recalculation `destination_postal_code` bekerja | `test/widget/tmg_76_shipping_widget_test.dart` (PASS) | **PASS** |
| `W-04` | Widget: Loading ongkir, error + retry, & validasi tombol checkout | Disabled saat loading/error; enabled saat ready; total tidak jadi Rp0 | Indikator loading, error card, retry & state tombol akurat | `test/widget/tmg_76_shipping_widget_test.dart` (PASS) | **PASS** |
| `W-05` | Widget: Login Gate (Cart -> Gate -> Google Sign-In -> Checkout) & akses langsung | Guest tertahan Login Gate dan lanjut otomatis ke Checkout pasca-login | `login_gate_title` tampil lalu bertransisi ke `CheckoutPage` | `test/widget/tmg_76_shipping_widget_test.dart` & `tmg_75` Test 7 (PASS) | **PASS** |
| `M-01` | Mocked Integration: Login -> Katalog -> Keranjang -> Checkout -> Alamat -> Courier -> Konfirmasi | E2E lewat `LoginPage` -> `BuyerMainScreen` -> `CartPage` -> `CheckoutPage` -> `POST /api/v1/orders` | Header Auth/Idempotency, payload alamat+courier, `ORD-INT-201`, & total `Rp147.000` cocok | `test/integration/tmg_76_shipping_integration_test.dart` (PASS) | **PASS** |
| `M-02` | Mocked Integration: Tarif dinamis `POST /api/v1/shipping/rates`, ganti kurir & order payload | `JNE OKE` (`Rp151.500`) -> `JNE YES` (`Rp161.500`), payload `courier_code` & `rate_quote_id` cocok | Request rate & order HTTP `201` + UI total `Rp161.500` akurat | `test/integration/tmg_76_shipping_integration_test.dart` (PASS) | **PASS** |
| `L-01` | Live Probe Non-Transaksional (`GET /health`, `/api/v1/store`, `/api/v1/catalog`) | Server merespons data toko & katalog valid tanpa transaksi order | `HTTP 200` pada `/health`, `/api/v1/store`, & `/api/v1/catalog` | PowerShell HTTP probe & `emulator-5554` (`tmg75_android_02..03`) | **PASS** |
| `L-02` | Live Route Probe `POST /api/v1/shipping/rates` (`TMG-74`) | Endpoint mengembalikan tarif atau status belum tersedia secara jujur | Mengembalikan **`HTTP 404 Not Found`** (belum ada di `router.go`) | PowerShell HTTP probe `POST /api/v1/shipping/rates` | **BLOCKED** |
| `L-03` | Live Integration Transaksional E2E (`Login -> Checkout -> Order Confirmation` di Staging) | Alur penuh pada server staging tanpa menyentuh transaksi produksi | `localhost:8080` offline/timeout, server publik adalah produksi (dilarang transaksi), OAuth live terblokir AVD, & `TMG-74` `404` | Probe `localhost:8080` + aturan no-prod-tx + hasil `M-01..M-02` | **BLOCKED** |
- **Android Smoke Test Debug APK (`tomugo_pixel` / `emulator-5554`, SDK `35`, `1080x2400`):**
  - `TMG-135`: Debug APK terbuild & terinstal bersih pasca perubahan (`app-debug.apk`). Katalog Tamu/Pembeli menampilkan `121` barang live dengan foto `.webp` Cloudflare R2 utuh (`tmg135_android_01_buyer_catalog.png`) serta lembar detail Pembeli (`Indomie Ayam Bawang`, `Rp3.100`, `tmg135_android_02_product_detail.png`) tanpa membocorkan `Harga beli`. Probe live unauthenticated `POST https://api-tomugo.zenx.my.id/api/v1/products/upload-image` mengembalikan `HTTP 401`. Alur **live Owner gallery upload ke R2 di perangkat AVD berstatus `BLOCKED`** karena tidak ada sesi Google OAuth Owner di AVD (absen Play Store & SHA-1 debug di GCP; ditutup oleh suite unit/widget `product_image_upload_test.dart` & `product_gallery_upload_test.dart`).
  - `TMG-75`: Verifikasi HTTP live `GET /api/v1/store` -> `TOMUGO (Toko Muttoyah Go)`, `Jl. Wijaya Kusuma, Ds.Canditunggal`, `07:00 - 21:00 WIB`, `081234567890`; `POST /api/v1/shipping/rates` -> **`HTTP 404` (`TMG-74` BLOCKED)**. Pada debug APK di `emulator-5554`: Guest `Lewati` Onboarding & Guided Tour -> `+ Keranjang` -> `CartPage` -> `Ganti` -> tab `Ambil di Toko` menampilkan info toko real tersinkron dari server dengan biaya `Gratis (Rp0)` (`tmg75_android_02_pickup_store_sheet.png`) -> `Pilih Ambil di Toko (Rp0)` memperbarui banner `CartPage` menjadi `TOMUGO (Toko Muttoyah Go) • Jl. Wijaya Kusuma, ...` (`tmg75_android_03_cart_pickup_selected.png`) -> ketuk `Checkout (1)` memicu `LoginGateBottomSheet` (`tmg75_android_04_checkout_login_gate.png`) -> `Tambah Alamat Baru` menampilkan form alamat dengan field opsional `Kode Pos (Opsional)` tanpa placeholder dummy (`tmg75_android_05_address_form.png`). Pengujian live `CheckoutPage` pasca-login masih terblokir OAuth Google AVD (ditutup oleh 7 skenario widget/unit smoke test pada `tmg_75_shipping_checkout_smoke_test.dart`).
- **Android Smoke Test Debug APK (`tomugo_pixel` / `emulator-5554`, `1080x2400`):**
  - `TMG-18`: Onboarding -> `Lewati` -> Katalog Guest (`121` barang live) -> native Google `MinuteMaidActivity` -> Cancel tetap mempertahankan status Guest (`Proses masuk dengan Google dibatalkan.`). Login Google end-to-end dengan token live **BLOCKED** di AVD karena `PlayStore.enabled = no`, tidak ada akun Google di AVD, serta belum ada `google-services.json` / registrasi SHA-1 debug GCP (`14:CE:5C:7F:CB:DC:E1:8A:F1:44:42:5C:E5:36:50:64:8D:84:8D:0A`).
  - `TMG-88 (Prompt 02A)`: Guest `+ Keranjang` -> keranjang lokal terisi (`badge 1`) + `CartFeedbackSnackBar` melayang di atas `BottomNavigationBar` -> `CartPage` -> `Checkout` memicu `LoginGateBottomSheet` -> batal kembali belanja -> `DeliveryAddressSheet` menampilkan empty state `Belum Ada Alamat Tersimpan` tanpa alamat dummy.
  - `TMG-88 (Prompt 02B)`: Setelah `pm clear id.tomugo.app`, Onboarding `Lewati` -> Guest Guided Tour auto-start (`Langkah 1 dari 3`) -> `Lanjut` (`Langkah 2 dari 3`) -> `Kembali` (`Langkah 1 dari 3`) -> `Lanjut` -> `Lanjut` (`Langkah 3 dari 3`) -> `Selesai`; ketuk `+ Keranjang` menampilkan `CartFeedbackSnackBar` (`Barang ditambahkan ke keranjang` + `Lihat Keranjang` utuh tanpa elipsis di `[0,1998][1080,2187]` tepat di atas `BottomNavigationBar` `[0,2197][1080,2330]`, hilang otomatis dalam 3 detik); tab `Profil` -> `Panduan Penggunaan` membuka ulang Guest Guided Tour (`Langkah 1 dari 3`). Sheet `Mode Pengujian` pada build repositori produksi mengonfirmasi mode mock nonaktif (`Mode mock tidak tersedia pada lingkungan ini. Sesi berjalan dengan repositori produksi.`). Live Android tour role Pembeli, Kasir, dan Owner terblokir oleh absennya sesi Google OAuth di AVD (sudah diverifikasi melalui 12 skenario widget & integration test).

### Konflik Kontrak & Gap Backend (`TMG-18` & `TMG-88`)
1. **Keranjang Lokal Guest (`CartController`):** Backend (`router.go`) tidak menyediakan endpoint `/api/v1/cart`; seluruh pesanan baru dikirim saat `POST /api/v1/orders` (`RequireAuth()`). Dengan demikian alur `Guest -> Katalog -> Keranjang (lokal __guest_local__) -> Checkout -> Login Gate -> Google Sign-In -> Lanjut Checkout` berjalan penuh tanpa mengirim request privat apa pun saat Guest.
2. **Endpoint Buku Alamat Terpisah:** Backend (`router.go` L1–217) belum memiliki endpoint `/api/v1/addresses` (atau `/api/v1/users/me/addresses`), dan `UpdateProfileRequest` hanya menerima `name`, `phone`, `avatar_url`. Daftar alamat tersimpan Pembeli dikelola terisolasi per `userId` lewat `AuthLocalDataSource`, lalu `shipping_address` dikirim saat checkout ke `POST /api/v1/orders`.
3. **Penyimpanan Token Sesi:** `pubspec.yaml` & dokumen arsitektur saat ini memakai `shared_preferences: ^2.5.6` (tanpa `flutter_secure_storage`), dan `AuthLocalDataSource` memisahkan token di memori/session keys serta memvalidasi ulang integritas user & `isActive` fail-closed. Migrasi token refresh ke `flutter_secure_storage` disarankan jika paket native Keystore disetujui pada proyek.
4. **Audit Read-Only Backend Auth (`backend/internal/service/auth_service.go`, Tidak Dimodifikasi):**
   - L47–74: `verifyGoogleIDToken` menerima prefix `mock-google-*` tanpa pembatasan `APP_ENV`.
   - L118–140: `GoogleLogin` menentukan role via substring email (`owner@`, `pemilik@`, `mfajarninforutm`, `zakaria`, `kasir@`).
   - L94–103: verifikasi live `oauth2.googleapis.com/tokeninfo` belum memeriksa `EmailVerified == "true"`.

### Matriks Verifikasi Transisi & Loading Pergantian Peran (`TMG-18` — Prompt 03)

| Skenario | Subjudul Overlay Loading | Tujuan & Dropdown Header Baru | Evidence | Status |
| :--- | :--- | :--- | :--- | :--- |
| `RS-01`: Pembeli -> Kasir | `Mempersiapkan halaman Kasir...` | `OwnerMainScreen(initialIndex: 1)` + dropdown `Kasir` | `test/widget/role_switching_lifecycle_test.dart` (Test 1) | **PASS** |
| `RS-02`: Pembeli -> Pemilik Toko | `Mempersiapkan dashboard Pemilik Toko...` | `AppRouter.ownerDashboard` (`OwnerMainScreen(0)`) + dropdown `Pemilik Toko` | `test/widget/role_switching_lifecycle_test.dart` (Test 2) | **PASS** |
| `RS-03`: Kasir -> Pembeli | `Mempersiapkan katalog Pembeli...` | `AppRouter.buyerHome` (`BuyerMainScreen` / `HomePage`) + dropdown `Pembeli` | `test/widget/role_switching_lifecycle_test.dart` (Test 3) | **PASS** |
| `RS-04`: Kasir -> Pemilik Toko | `Mempersiapkan dashboard Pemilik Toko...` | `AppRouter.ownerDashboard` (`OwnerMainScreen(0)`) + dropdown `Pemilik Toko` | `test/widget/role_switching_lifecycle_test.dart` (Test 4) | **PASS** |
| `RS-05`: Pemilik Toko -> Pembeli | `Mempersiapkan katalog Pembeli...` | `AppRouter.buyerHome` (`BuyerMainScreen` / `HomePage`) + dropdown `Pembeli` | `test/widget/role_switching_lifecycle_test.dart` (Test 5) | **PASS** |
| `RS-06`: Pemilik Toko -> Kasir | `Mempersiapkan halaman Kasir...` | `OwnerMainScreen(initialIndex: 1)` + dropdown `Kasir` | `test/widget/role_switching_lifecycle_test.dart` (Test 6) | **PASS** |
| Edge Cases (`RS-07..14`) | Double tap, Back button (`PopScope`), `sessionExpired` -> `LoginPage`, Timeout + `Coba Lagi`, `SocketException`, App restart (`AuthLocalDataSource`), Repeated switch stack clean, & Cross-role cache isolation | Seluruh kondisi gagal mempertahankan sesi valid / redirect auth tanpa pesan sukses palsu dan membersihkan cache privat lintas peran | `test/widget/role_switching_lifecycle_test.dart` (Test 7–14) | **PASS** |

---

## 6. Commit Mapping & Status Integrasi Branch Lokal

### Commit pada Branch Aktif (`origin/develop` `fda4666` .. `HEAD` lokal)
1. `84e5a20` — `fix(auth): hapus popup pilih skema google agar otomatis masuk dan perbaiki navigasi ganti peran [TMG-18]` *(commit terlapor sebelumnya)*
2. `faf7f55` — `fix(auth): tambah akses katalog tamu, login gate checkout, dan data profil nyata [TMG-18]` *(posisi `origin/fix/TMG-18-relokasi-mockup-login-settings` & tag `backup/pre-consolidation-tmg18`)*
3. `4f31f7d` — `fix(auth): tambah persistensi lokal, hapus stub produksi, dan tegakkan rbac fail-closed (TMG-18)` *(lokal, belum push)*
4. `dfffa9c` — `feat(ui): integrasikan snackbar keranjang dan panduan interaktif berbasis peran` *(integrasi dari `feat/buyer-ux-snackbar-guided-tour` @ `a735b46`)*
5. `0154343` — `feat(product): integrasikan unggah foto produk galeri ke R2 dan perbaikan overflow [TMG-135]` *(integrasi dari `feature/TMG-135-gallery-product-image-upload` @ `9d06411`)*
6. `0e8727b` — `feat(report): integrasikan grafik laporan penjualan owner dan deteksi batas paginasi` *(integrasi dari `feat/owner-sales-analytics-charts` @ `c347dfa`)*
7. `10ba84f` — `test(integration): ganti placeholder dengan alur end-to-end autentikasi, keranjang, checkout, persistensi, dan RBAC`
8. `f99300c` — `docs(frontend,qa): perbarui state of truth, changelog, readme, dan laporan QA konsolidasi`
9. `904cf63` — `fix(auth): enforce secure Google sign-in and RBAC [TMG-18]`
10. `30af70c` — `fix(buyer): resolve guest, profile, address and snackbar issues [TMG-88]`
11. `0fb3d18` — `feat(frontend): integrate role-based guided tour and UI fixes [TMG-88]`
12. `51173d7` — `feat(checkout): implement shipping options and delivery cost [TMG-75]`
13. `e76555e` — `test(checkout): validate shipping and delivery cost flows [TMG-76]`
14. `efbd55e` — `feat(products): implement gallery picker and R2 image upload [TMG-135]`
15. `bc1d3ea` — `test(reports): validate sales, profit and report integration [TMG-82]`
16. `b961b40` — `test(qa): prepare RC1 API regression suite [TMG-130]`
17. `8783d23` — `test(qa): prepare final v1.0.0 regression suite [TMG-132]`
18. `1b438aa` — `fix(security): ignore synthetic test JWT findings` *(penambahan entri `.gitleaksignore` dari remote PR)*
19. `83fc4be` — `docs(frontend): relocate QA documentation into UI/UX codeowner scope [TMG-88]` *(relokasi `docs/qa/frontend-consolidation-qa-report.md` -> `docs/ui-ux/frontend-consolidation-qa-report.md` & update link `frontend/README.md`)*
20. `d04095e` — `fix(ui): align role dropdown and header actions consistently [TMG-88]` *(perbaikan `Spacer` + `Flexible` di `OwnerHeader` agar dropdown peran Pembeli/Kasir/Pemilik Toko rata pojok kanan dengan padding 20dp & `SafeArea`, penyelarasan `DebugTestModeButton`, serta 7 uji responsif `320/360/393/412px` pada `test/widget/header_role_dropdown_alignment_test.dart`)*
21. `a760a14` — `fix(auth): restore authorized role switcher in header dropdown [TMG-18]` *(menampilkan akun aktif, `Peran aktif`, dan menu `Ganti Peran (Mode Uji)` pada dropdown `OwnerHeader` untuk Pembeli, Kasir, & Pemilik Toko pada lingkungan uji terotorisasi; memperbarui `DebugRoleSwitcherSheet` urutan Pembeli/Kasir/Pemilik Toko dengan ikon check `Sedang Aktif`, blokir request role sama, tanpa kredensial hardcode di UI, serta batas keamanan `AppConfig.isRoleSwitcherAuthorized`, `--dart-define=USE_ISOLATED_DEMO_AUTH=true` untuk demo lokal terisolasi, dan `--dart-define=ENABLE_AUTHORIZED_TEST_ROLE_SWITCHER=true` khusus staging non-produksi; produksi `kReleaseMode` dan host `api-tomugo.zenx.my.id` tetap tertutup total)*
22. `2aa2c7f` — `fix(auth): improve role switching loading and navigation lifecycle [TMG-18]` *(menambahkan `RoleSwitchingLoadingDialog` beridentitas TOMUGO dengan `TomugoLogo`, `CircularProgressIndicator`, judul `Mengganti peran`, subjudul dinamis per peran, `PopScope(canPop: false)`, tanpa artificial delay di `MockAuthRepository.switchDemoRole`; mengunci re-entrancy & double-tap di `AuthController` + `_DebugRoleSwitcherContent`, menghapus penggunaan context bottom sheet untuk navigasi, mengisolasi cache privat `PosController`/`PaymentController`/`ProductController`/`CartController`/`AuthController.cachedCashiers`, error handling jujur + `Coba Lagi` / redirect `LoginPage` saat `sessionExpired`, serta 14 skenario uji pada `test/widget/role_switching_lifecycle_test.dart`)*
23. `f5889df` — `fix(ui): remove duplicated add icon from cashier account button [TMG-88]` *(menghapus prefix `+ ` duplikat pada `label` tombol `ElevatedButton.icon` di `owner_cashier_settings_page.dart` sehingga hanya menampilkan satu ikon `Icons.add` sejajar vertikal diikuti teks `Buat akun`, memperbaiki `Wrap` responsif kartu kasir & tombol reset `320px @ 1.5x`, mengaudit seluruh tombol tambah lainnya di `lib/`, memperbarui & menambah uji anti-duplikasi/alignment/overflow `320px @ 1.5x`/RBAC pada `test/widget/owner_cashier_settings_test.dart`, serta screenshot before/after)*
24. *(commit `TMG-88` Sinkronisasi Informasi Toko Buyer pada `HEAD` lokal)* — `fix(buyer): synchronize store information with backend store controller [TMG-88]` *(menghapus data toko hardcoded lama `Jl. Raya Kamal No. 12` / `06:00 - 21:00 WIB` dari dialog & banner `HomePage` serta subtitle/dialog `Informasi Toko` & `Bantuan` pada `ProfilePage`; menghubungkan secara reaktif ke `StoreController` (`GET /api/v1/store` & hasil `PUT /api/v1/store` Owner) sekaligus menjaga pemisahan penuh antara alamat toko dan alamat pengantaran pelanggan `AddressController`, diverifikasi oleh `test/widget/store_information_sync_test.dart`)*

### Status 3 Branch Fitur Lokal
Semua integrasi ke branch target menggunakan metode patch/cherry-pick non-fast-forward + hardening lanjutan, sehingga `git merge-base --is-ancestor <branch> HEAD` bernilai **`False`**, namun seluruh file fiturnya sudah masuk dan sebagian disempurnakan di `HEAD`:
- `feat/buyer-ux-snackbar-guided-tour` (`a735b46`, `35` file berubah vs `fda4666`): 13 file identik, 22 file telah disesuaikan/disempurnakan di `HEAD` (integrasi Auth/Report/UX/Guided Tour + Pengaturan + skala font `1.5x`).
- `feature/TMG-135-gallery-product-image-upload` (`9d06411`, `13` file berubah vs `fda4666`): 7 file identik, 6 file telah disempurnakan di `HEAD` (overflow fix & UI integration).
- `feat/owner-sales-analytics-charts` (`c347dfa`, `11` file berubah vs `fda4666`): 4 file identik, 7 file telah disempurnakan di `HEAD` (pagination warning, `fl_chart`, UI report).

> **Catatan Retensi:** Ketiga branch lokal di atas tetap dipertahankan apa adanya tanpa dihapus sampai tim memastikan seluruh diff/review pada PR utama selesai.

---

## 7. Blockers Utama

1. **[P0 — Final Release `v1.0.0` / `v1.0-rc1` Version, Live Staging & Backend Blockers (`TMG-74` / `TMG-80` / `TMG-76` / `TMG-82` / `TMG-130` / `TMG-132`)]** Kandidat versi **`v1.0-rc1` dan final `v1.0.0` belum tersedia** (hanya ada tag `v0.1.0..v0.3.0`; 0 catatan `UAT` / `TMG-125`; `pubspec.yaml` tanpa `version:`; `buildTypes.release` di `build.gradle.kts` masih `signingConfig = debug`; APK `1.0 (1)`; `/health` tanpa `version`). Detail Jira resmi `TMG-73`, `TMG-74`, `TMG-80..27`, `TMG-124`, `TMG-125`, `TMG-130`, `TMG-132` belum tersedia di repo; **`TMG-74` (`POST /api/v1/shipping/rates`) & `TMG-80` (`GET /api/v1/reports/sales`) masih `BLOCKED` (`HTTP 404`)**, dan **live staging API regression/parity (`TMG-76`, `TMG-82`, `TMG-130`, `TMG-132`) masih `PENDING/BLOCKED`** (`localhost:8080` offline, larangan spoofing/transaksi produksi, absen akun uji OAuth terotorisasi di CLI/AVD). Selain itu defect backend `GET /api/v1/products` & `/products/:id` mengembalikan `buy_price` tanpa `RequireAuth()` serta `OrderHandler.CreateOrder` belum memproses header `X-Idempotency-Key` masih terbuka di live API `https://api-tomugo.zenx.my.id`. **Jangan menandai Jira `TMG-76`, `TMG-82`, `TMG-130`, atau `TMG-132` Done / lulus `v1.0.0`** sebelum kandidat final, staging, & AC resmi terpenuhi.
2. **[P0 — GitHub PR Visibility & Push Sync]** CLI `gh` belum terautentikasi sehingga status PR existing (`fix/TMG-18-relokasi-mockup-login-settings` -> `develop`) belum terverifikasi otomatis; branch lokal masih `ahead` terhadap `origin` (`faf7f55`) dan sengaja **belum di-push** menunggu instruksi tahap berikutnya.
3. **[P1 — Live Google OAuth Device Verification (`TMG-18`, `TMG-88`, & `TMG-135`)]** Belum ada eksekusi login Google OAuth nyata (`POST /api/v1/auth/google`), tour live Pembeli/Kasir/Owner setelah login, maupun upload foto galeri Owner R2 nyata pada perangkat Android dengan Play Services + SHA-1 keystore terdaftar.
4. **[P1 — Jira Sync Automation Coverage]** `.github/workflows/jira.yml` memindai `PR_BRANCH`, `PR_TITLE`, dan `PR_BODY`; saat PR diperbarui untuk mencakup tiket Sprint 4, judul/body PR harus mencantumkan seluruh kode `TMG-*` agar status Jira tersinkronisasi.
5. **[P2 — Backend & Docs Alignment]** Belum adanya endpoint `/api/v1/shipping/rates` (Biteship `TMG-112`) dan `/api/v1/reports/sales` di `router.go`, serta ketidaksinkronan antara `docs/openapi.yaml`, `backend/docs/openapi.yaml`, dan `SRS.md` akar vs `docs/architecture/srs.md`.
