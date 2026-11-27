# Sprint 4 Execution Tracker — TOMUGO Frontend Consolidation

> **Dokumen Tracking Lokal (Checkpoint Audit Sprint 4 & Integrasi PR Tunggal)**  
> **Lokasi Penempatan:** `frontend/SPRINT_4_EXECUTION_TRACKER.md` (disimpan di scope `/frontend/` agar selaras dengan `.github/CODEOWNERS` `@ZekkCode @RafliKhiyanuranB` dan tidak memicu konflik dokumentasi `/docs/sprint/` `@RafliKhiyanuranB @syadtt`; di-commit lokal pada branch konsolidasi, belum di-push).

---

## 1. Metadata Git, Branch & Status PR Existing

| Item | Nilai Terverifikasi | Keterangan |
| :--- | :--- | :--- |
| **Repository** | `hexfjr/tomugo` | Remote default origin |
| **Base Branch PR** | `develop` (`origin/develop` @ `fda4666`) | Merge base PR |
| **Target Branch Aktif (Tunggal)** | `fix/TMG-18-relokasi-mockup-login-settings` | Branch konsolidasi lokal (`TMG-18`, `TMG-88`, `TMG-135`, `TMG-75`) |
| **Parent Commit Sebelum TMG-75** | `0fb3d18` (`feat(frontend): integrate role-based guided tour and UI fixes [TMG-88]`) | Ahead dari `origin/develop` (`fda4666`) & `origin/fix/TMG-18-relokasi-mockup-login-settings` (`faf7f55`) |
| **Commit Origin Branch** | `faf7f55` (`origin/fix/TMG-18-relokasi-mockup-login-settings`) | HEAD lokal terus bertambah lokal tanpa push (`faf7f55` -> `0fb3d18` -> `TMG-75`) |
| **Commit Terlapor Sebelumnya** | `84e5a20` | Parent langsung dari `faf7f55` |
| **Diff vs `origin/develop...HEAD`** | `88 files changed, 14105 insertions(+), 2727 deletions(-)` | Terdiri atas kode Flutter (`lib/`), test (`test/`), pubspec, `frontend/` docs, dan `docs/` |
| **Worktree** | 1 worktree aktif di root repo (`f99300c`) | Tidak ada detached/secondary worktree |
| **Status PR Existing GitHub** | **Belum dapat diverifikasi via CLI (`BLOCKED`)** | `gh auth status` & `gh pr list` gagal karena GitHub CLI belum login (`GH_TOKEN` kosong / perlu `gh auth login`) |

---

## 2. Daftar Tiket Sprint 4 & Existing PR

| Kode Tiket | Lingkup / Judul Terverifikasi | Ketersediaan Spec & AC di Repo | Status Saat Ini |
| :--- | :--- | :--- | :--- |
| **TMG-18** *(Existing PR)* | Frontend Auth (Only Google OAuth), Guest Catalog, Real Profile Data & Login Gate | **Tersedia** (`docs/architecture/srs.md` `REQ-AUTH-01`, `docs/ui-ux/figma-links.md`, `frontend/FRONTEND_STATE_OF_TRUTH.md`, `docs/qa/test-cases.md` `TC-AUTH-001..008`) | Kode & regression suite selesai di `HEAD`; **belum di-push** (`faf7f55`..`f99300c`); **Live OAuth Android masih BLOCKED di AVD** |
| **TMG-135** | Upload Foto Produk dari Galeri Android & Cloudflare R2 (`POST /api/v1/products/upload-image`) | **Tersedia** (`docs/ui-ux/specs-tmg-135-product-gallery-upload.md`, `backend/internal/handler/http/v1/router.go` L117, `product_handler.go` L49–103) | Kode UI/Repo/Controller & unit/widget tests terintegrasi (`0154343`); **belum di-push**; **Live upload R2 butuh sesi login Owner**; belum tertulis di `docs/openapi.yaml` |
| **TMG-75** *(Parent: `TMG-73`, Dep: `TMG-74`)* | Opsi Pengiriman (`Diantar` / `Ambil di Toko`), Alamat & Kode Pos, Ongkos Kirim, Estimasi, State Loading/Error/Retry/Unreachable & Breakdown Total Checkout | **Parsial + Kontrak Backend Aktual** (`PPL-21..23` belum di-export ke repo; patuh pada `order_service.go`, live `GET /api/v1/store`, `shipping-rates-spike.md` `TMG-112`, `ADR-007`/`009`/`011`, `SRS` Q20 `TMG-113`, `specs-tmg-118-*`) | **Implementasi Frontend Selesai (`TMG-75`) — `261/261` tests passed; `TMG-74` Live Rates (`POST /api/v1/shipping/rates`) `BLOCKED` (`HTTP 404`); belum di-push** |
| **TMG-76** | *(Suite test pengiriman lanjutan — belum dikerjakan pada scope TMG-75)* | **TIDAK TERSEDIA** (0 kecocokan di repo & git history; Jira Cloud tidak dapat diakses) | **Belum dimulai** (di luar scope implementasi TMG-75) |
| **TMG-82** | *(Judul & deskripsi tiket tidak ditemukan di repositori; `#82` pada git log adalah PR docs link)* | **TIDAK TERSEDIA** (0 kecocokan `TMG-82` di repo & git history) | **Menunggu export / detail tiket & AC dari Jira Board `TMG`** |
| **TMG-88** | Buyer UX & Guided Tour: Guest Katalog -> Keranjang Lokal -> Checkout Login Gate, Profil/Alamat Kosong, SnackBar Keranjang, & Role-Based Guided Tour | **Tersedia dari PO Slack & Spec Sprint 4** (`docs/ui-ux/specs-buyer-snackbar-and-guided-tour.md`) | Prompt 02A (`30af70c`) & Prompt 02B (`254/254` tests + Android Guest Tour/SnackBar smoke) selesai di lokal; **belum di-push**; live tour role login Google OAuth terblokir Play Store/SHA-1 di AVD |
| **TMG-130** | *(Judul & deskripsi tiket tidak ditemukan di repositori)* | **TIDAK TERSEDIA** (0 kecocokan di repo & git history) | **Menunggu export / detail tiket & AC dari Jira Board `TMG`** |
| **TMG-132** | *(Judul & deskripsi tiket tidak ditemukan di repositori)* | **TIDAK TERSEDIA** (0 kecocokan di repo & git history) | **Menunggu export / detail tiket & AC dari Jira Board `TMG`** |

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
- Opsi **Pilih dari Galeri** (`image_picker`) berdampingan dengan pemilih katalog foto existing (`ProductImagePickerField`).
- Validasi ketat sisi klien: ekstensi `.webp/.png/.jpg/.jpeg`, ukuran `> 0` s.d. `5 MB`, dan validasi header magic bytes (`ProductThumbnail.validateImageBytes`).
- Kompresi sisi klien (`maxWidth: 1280`, `maxHeight: 1280`, `imageQuality: 85`), preview memori (`Image.memory`) sebelum simpan, opsi ganti/batalkan/kembalikan foto awal.
- Progress bar upload, error handling jujur (`401`/`403`/network/server error), tombol coba lagi, dan anti-fake success jika server menolak.
- Unggah multipart ke `POST /api/v1/products/upload-image` (`field: image`) -> `HTTP 201 { data: { image_url, key } }` -> simpan ke `POST /api/v1/products` atau `PUT /api/v1/products/:id`.

### C. `TMG-75` (Opsi Pengiriman, Ongkos Kirim, & Breakdown Checkout — Parent `TMG-73`, Dep `TMG-74`)
- Mode `Diantar`: pilih/tambah/ganti alamat dengan field opsional 5-digit `Kode Pos`, tampilkan opsi layanan pengiriman, ongkos kirim, dan estimasi/info layanan apabila tersedia, tanpa menebak atau meng-hardcode tarif di luar kontrak server/bisnis (`order_service.go` `store_delivery` `Rp0` <= 3 km dalam desa & `courier` `Rp10.000` luar desa, atau respon `POST /api/v1/shipping/rates` ketika flag `ENABLE_DYNAMIC_SHIPPING_RATES` diaktifkan).
- Penanganan state kalkulasi eksplisit: loading (`LinearProgressIndicator`), needs-address (`Isi alamat terlebih dahulu`), error jaringan/server (`Coba Lagi`, melarang keras error dianggap ongkir gratis `Rp0`), area tidak terjangkau (`switch_to_pickup_from_unreachable_btn`), serta proteksi respon usang (`_latestRequestId` di `ShippingCheckoutController`).
- Mode `Ambil di Toko`: sinkron dengan `GET /api/v1/store` (`TOMUGO (Toko Muttoyah Go)`, `Jl. Wijaya Kusuma, Ds.Canditunggal`, `07:00 - 21:00 WIB`, `081234567890`), ongkos `Rp0`, menyembunyikan field alamat tujuan, dan mengirim `shipping_address: ''` (tanpa alamat palsu).
- Rincian pembayaran konsisten (`Subtotal Belanja`, `Ongkos Kirim`, `Diskon` opsional, `Biaya Lainnya` opsional, `Total Pembayaran`) serta proteksi `LoginGateBottomSheet` jika Guest mengakses `CheckoutPage` langsung.
- `TMG-74` (`POST /api/v1/shipping/rates`) berstatus **`BLOCKED`**: diverifikasi langsung mengembalikan `HTTP 404` pada `https://api-tomugo.zenx.my.id/api/v1/shipping/rates` dan belum ada di `backend/internal/handler/http/v1/router.go`.

### D. `TMG-76`, `TMG-82`, `TMG-130`, `TMG-132`
- **Acceptance Criteria resmi belum tersedia.** Dilarang mengarang AC sebelum ringkasan, deskripsi, subtask, dan link API dari Jira Cloud (`https://raflikhiyanuran.atlassian.net`) dilampirkan atau diakses melalui MCP/CLI yang terautentikasi (`TMG-76` penuh tidak ditulis dalam scope `TMG-75`).

### E. Aturan Proyek & Definition of Done Umum (`CONTRIBUTING.md`, `definition-of-done.md`, `ENGINEERING_STANDARDS.md`)
- Conventional Commits Bahasa Indonesia + referensi `TMG-<id>` (`<type>(<scope>): <deskripsi> (TMG-<id>)`).
- Satu PR aktif ke `develop` (dilarang membuat PR duplikat untuk pekerjaan satu kesatuan; hindari menyentuh `backend/` atau `/docs/sprint/` kecuali disetujui Codeowner terkait).
- Judul & deskripsi PR wajib mencantumkan seluruh kode `TMG-<id>` yang diselesaikan karena `.github/workflows/jira.yml` mengekstrak `TMG-[0-9]+` dari `PR_BRANCH`, `PR_TITLE`, dan `PR_BODY`.
- 4-point DoD: Fungsionalitas & RBAC tanpa stub, `100%` test pass + `dart format` + `flutter analyze` + zero secret leak (`Gitleaks`/`TruffleHog`), minimal `2` reviewer approval + `CODEOWNERS`, serta CI hijau.

---

## 4. Peta Implementasi: Sudah Ada vs Belum Ada

### Sudah Ada di `HEAD` (`0fb3d18` + `TMG-75`)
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
  - Smoke Test: `test/widget/tmg_75_shipping_checkout_smoke_test.dart` (7 skenario Delivery/Address switch, Pickup info toko real + `shippingAddress == ''`, validasi alamat kosong, API error + Retry tanpa `Rp0` gratis, Unreachable area + fallback Pickup, anti-stale `_latestRequestId`, Guest Login Gate guard).

### Belum Ada / Masih Gap
1. **Seluruh implementasi & verifikasi AC spesifik untuk `TMG-76`, `TMG-82`, `TMG-130`, `TMG-132`**, serta file export Jira **`PPL-21`, `PPL-22`, `PPL-23`** (belum tersedia di repositori maupun Git history; untuk `TMG-75`, perilaku ditambatkan langsung pada kontrak aktual backend Go & ADR/SRS yang ada).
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
- **Jira Cloud (`raflikhiyanuran.atlassian.net`):** Diperlukan akses MCP Jira (`mcp-atlassian`), `JIRA_API_TOKEN`, atau ekspor deskripsi + Acceptance Criteria resmi untuk `PPL-21..23`, `TMG-76`, `TMG-82`, `TMG-88`, `TMG-130`, `TMG-132`, serta nomor tiket resmi untuk Guided Tour & Owner Report Charts.
- **GitHub CLI / PR Access:** Diperlukan `gh auth login` / `GH_TOKEN` untuk memeriksa PR existing pada branch `fix/TMG-18-relokasi-mockup-login-settings` -> `develop`, memperbarui judul/body PR agar menyertakan kode `TMG-*` yang relevan, dan mengawasi checks CI.
- **Android Google Sign-In Live (`TMG-18`):** Membutuhkan perangkat Android dengan Google Play Services / akun Google aktif serta kecocokan SHA-1 keystore (debug/release) di Google Cloud Console agar OAuth `POST /api/v1/auth/google` dapat diuji end-to-end tanpa error `ApiException: 10` / SHA-1.
- **Backend Dependency (`TMG-74` — `BLOCKED`):** Endpoint `POST /api/v1/shipping/rates` & webhook Biteship belum tersedia pada `backend/internal/handler/http/v1/router.go` dan mengembalikan **`HTTP 404`** pada server `https://api-tomugo.zenx.my.id/api/v1/shipping/rates`. Frontend (`TMG-75`) tetap patuh kontrak `POST /api/v1/orders` (`order_service.go`) & `GET /api/v1/store` dan menyertakan adapter `ShippingRepositoryImpl` yang tinggal diaktifkan saat `TMG-74` siap.
- **Backend Dependency Lainnya:** Agregasi laporan, presigned R2, atau verifikasi pembayaran fallback harus disediakan backend Go (`@Buthzz`) di `router.go` & server `api-tomugo.zenx.my.id`.

### Status Testing Saat Ini (Observasi Langsung `TMG-18`, `TMG-88 Prompt 02A–02B`, & `TMG-75`)
- `dart format --output=none --set-exit-if-changed lib test`: **PASS** (`Formatted 178 files (0 changed)`, exit `0`).
- `dart format --output=none --set-exit-if-changed .` (perintah CI `lint.yml`): **EXIT 1 secara lokal di Windows** karena `PathNotFoundException` saat memindai folder hasil build Android lokal (`.\build\flutter_plugin_android_lifecycle\.transforms\...`), bukan dari source `lib`/`test` (di CI Linux folder `build/` belum ada pada checkout bersih).
- `flutter analyze --no-fatal-infos`: **PASS** (`No issues found!`, exit `0`).
- `flutter test -r compact`: **PASS** (`261/261` test passed, `0` failed, `0` skipped — mencakup unit/widget/integration `TMG-18`, `TMG-88`, & `7` smoke test `TMG-75` di `test/widget/tmg_75_shipping_checkout_smoke_test.dart`, serta `12` skenario `test/widget/role_based_guided_tour_test.dart`).
- **Android Smoke Test Debug APK (`tomugo_pixel` / `emulator-5554`, `1080x2400`):**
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
12. *(commit `TMG-75` pada `HEAD` lokal)* — `feat(checkout): implement shipping options and delivery cost [TMG-75]`

### Status 3 Branch Fitur Lokal
Semua integrasi ke branch target menggunakan metode patch/cherry-pick non-fast-forward + hardening lanjutan, sehingga `git merge-base --is-ancestor <branch> HEAD` bernilai **`False`**, namun seluruh file fiturnya sudah masuk dan sebagian disempurnakan di `HEAD`:
- `feat/buyer-ux-snackbar-guided-tour` (`a735b46`, `35` file berubah vs `fda4666`): 13 file identik, 22 file telah disesuaikan/disempurnakan di `HEAD` (integrasi Auth/Report/UX/Guided Tour + Pengaturan + skala font `1.5x`).
- `feature/TMG-135-gallery-product-image-upload` (`9d06411`, `13` file berubah vs `fda4666`): 7 file identik, 6 file telah disempurnakan di `HEAD` (overflow fix & UI integration).
- `feat/owner-sales-analytics-charts` (`c347dfa`, `11` file berubah vs `fda4666`): 4 file identik, 7 file telah disempurnakan di `HEAD` (pagination warning, `fl_chart`, UI report).

> **Catatan Retensi:** Ketiga branch lokal di atas tetap dipertahankan apa adanya tanpa dihapus sampai tim memastikan seluruh diff/review pada PR utama selesai.

---

## 7. Blockers Utama

1. **[P0 — Ticket Visibility & TMG-74 Dependency Blocker]** Detail, judul, deskripsi, dan Acceptance Criteria resmi untuk `PPL-21..23`, `TMG-76`, `TMG-82`, `TMG-130`, `TMG-132` belum tersedia di repositori maupun alat lokal; **`TMG-74` (`POST /api/v1/shipping/rates`) masih `BLOCKED` (`HTTP 404` pada `api-tomugo.zenx.my.id` & `router.go`)**.
2. **[P0 — GitHub PR Visibility & Push Sync]** CLI `gh` belum terautentikasi sehingga status PR existing (`fix/TMG-18-relokasi-mockup-login-settings` -> `develop`) belum terverifikasi otomatis; branch lokal masih `ahead` terhadap `origin` (`faf7f55`) dan sengaja **belum di-push** menunggu instruksi tahap berikutnya.
3. **[P1 — Live Google OAuth Device Verification (`TMG-18`, `TMG-88`, & `TMG-135`)]** Belum ada eksekusi login Google OAuth nyata (`POST /api/v1/auth/google`), tour live Pembeli/Kasir/Owner setelah login, maupun upload foto galeri Owner R2 nyata pada perangkat Android dengan Play Services + SHA-1 keystore terdaftar.
4. **[P1 — Jira Sync Automation Coverage]** `.github/workflows/jira.yml` memindai `PR_BRANCH`, `PR_TITLE`, dan `PR_BODY`; saat PR diperbarui untuk mencakup tiket Sprint 4, judul/body PR harus mencantumkan seluruh kode `TMG-*` agar status Jira tersinkronisasi.
5. **[P2 — Backend & Docs Alignment]** Belum adanya endpoint `/api/v1/shipping/rates` (Biteship `TMG-112`) dan `/api/v1/reports/sales` di `router.go`, serta ketidaksinkronan antara `docs/openapi.yaml`, `backend/docs/openapi.yaml`, dan `SRS.md` akar vs `docs/architecture/srs.md`.
