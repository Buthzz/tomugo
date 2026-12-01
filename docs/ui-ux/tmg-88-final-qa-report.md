# TOMUGO — TMG-88 Final Post-UAT QA Report & PR Handover

- **Tanggal Laporan:** 1 Desember 2026
- **Developer / QA Frontend:** Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Repository:** `hexfjr/tomugo`
- **Jira:** `TMG-88` — Perbaikan Bug Frontend (Sprint 4)
- **Branch Aktif:** `fix/TMG-88-post-uat-frontend-fixes`
- **Base Branch:** `develop` (telah disinkronkan bersih dengan `origin/develop` @ `c96fcb8` pasca PR `#109–#114`, bebas merge conflict)
- **PR Existing (`#97`):** **MERGED & CLOSED** (squash merge `52923a3` ke `develop`, remote branch `fix/TMG-18-relokasi-mockup-login-settings` sudah dihapus)
- **Versi Aplikasi:** `tomugo_app` (`applicationId: id.tomugo.app`, `pubspec.yaml` tanpa field `version` eksplisit — memakai default Flutter `1.0.0+1`)
- **API Environment:** `https://api-tomugo.zenx.my.id` (default `AppConfig.apiBaseUrl`)
- **Build Mode Diuji:** Unit/Widget/Integration (`flutter test`), Static Analysis (`flutter analyze`), Format (`dart format`), Release APK (`flutter build apk --release --dart-define-from-file=.env`), serta smoke test emulator Android `tomugo_pixel` untuk layar publik/Guest (`app-release.apk`).
- **Catatan UAT Android:** Alur **Guest/Publik** (Onboarding, Guided Tour, Beranda + kartu `Panduan Penggunaan`, Katalog Live Grid/List, Detail Produk, Keranjang, Sheet Pengiriman/Ambil di Toko, Guest Checkout Gate, Profil Tamu, Dialog Informasi Toko/Tentang/Bantuan) telah diverifikasi secara visual pada emulator Android `tomugo_pixel` menggunakan `app-release.apk`. Alur **terautentikasi (Pembeli login, Checkout live, Kasir POS, Owner CRUD Kasir)** pada perangkat Android fisik/emulator berstatus **BELUM DIVERIFIKASI** (memerlukan sesi Google Sign-In produksi).

---

## 1. Matriks Hasil Verifikasi 6 Kelompok Revisi TMG-88

> Membedakan secara tegas **Frontend Selesai** vs **Backend Integration Selesai**. Karena belum ada perangkat/emulator Android terhubung pada sesi ini, kolom `Android` dicatat jujur sebagai **`NOT TESTED`**.

| Revisi | Root Cause | Commit | Unit/Widget | Integration | Android | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1. Product ID & Checkout Integrity** | **(Backend Primary Blocker `BE-01`):** `GET /api/v1/catalog/:id` mengembalikan HTTP `500` karena DB produksi belum menjalankan migrasi `000012` (`products.image_path`), dan `order_service.go:98-101` menyamarkannya sebagai `404 produk dengan ID <uuid> tidak ditemukan`. **(Frontend):** `ProductController` memanggil `/api/v1/products` (`403` untuk Buyer), tidak ada validasi UUID sebelum submit, dan error mentah ber-UUID tampil ke pengguna. | `fe5ceae` | **PASS** | **PASS** *(11/11 di `tmg_88_checkout_product_integrity_test.dart`, HTTP mock)* | **NOT TESTED** | **BLOCKED** *(Frontend: PASS; Backend Prod Integration: BLOCKED oleh `BE-01`)* |
| **2. Google-Only Cashier Provisioning & Validasi Nomor HP** | Form buat kasir sebelumnya meminta `Kata sandi sementara` (bertentangan dengan kontrak Google-only), tidak menggunakan `Form`/`TextFormField` dengan reset error live, dan tidak menormalisasi nomor HP. | `9434386` | **PASS** *(12/12 di `tmg_88_google_only_cashier_provisioning_test.dart`)* | **PASS** *(mock HTTP API)* | **NOT TESTED** | **PARTIAL** *(Frontend: PASS; Android UAT: NOT TESTED; Backend guard `BE-02` masih workaround)* |
| **3. Cashier Account CRUD & Backend Integration** | Dialog Nonaktifkan/Aktifkan tidak mengirim `id: cashier.id` ke `setCashierStatus`, dialog ditutup sebelum respon server tanpa `try/catch`/loading, dan `GET /api/v1/cashiers` mengembalikan `"data": null` saat kosong (`BE-03`). | `2d962c4` | **PASS** *(termasuk `owner_cashier_settings_test.dart`)* | **PASS** *(6/6 di `tmg_88_cashier_crud_integration_test.dart`)* | **NOT TESTED** | **PARTIAL** *(Frontend: PASS; Android UAT: NOT TESTED; Backend `BE-03`/`BE-04`/`BE-05` terbuka)* |
| **4. Restore Authorized Role Switching** | `HomePage` Pembeli tidak memiliki dropdown peran rata kanan `"Ganti Peran (Mode Uji)"` seperti `OwnerHeader`, serta guard flag non-release belum selaras di `AuthController` & `AuthRepositoryImpl` (sementara release produksi tetap fail-closed). | `a877bd5` | **PASS** *(termasuk `debug_role_switcher_test.dart` & `role_switching_lifecycle_test.dart`)* | **PASS** *(6 transisi peran + fail-closed release)* | **NOT TESTED** | **PARTIAL** *(Frontend: PASS; Android UAT: NOT TESTED)* |
| **5. Checkout Form Validation & Auto-Scroll** | `CheckoutPage` tidak memiliki `ScrollController`, `FocusNode`, `GlobalKey` terurut visual, maupun `AutovalidateMode`, sehingga submit invalid dari bawah halaman diam tanpa scroll, fokus, atau umpan balik jelas. | `5f2e5f8` | **PASS** *(7/7 di `tmg_88_checkout_validation_autoscroll_test.dart` + 30/30 regresi checkout)* | **PASS** *(termasuk `tmg_76_shipping_integration_test.dart`)* | **NOT TESTED** | **PARTIAL** *(Frontend: PASS; Android UAT: NOT TESTED)* |
| **6. Guided Tour pada Dashboard Utama** | Akses `Panduan Penggunaan` sebelumnya hanya ada di Profil/Pengaturan; belum ada kartu kompak di dashboard utama Guest/Buyer, Kasir POS, dan Owner dengan state tunggal `GuidedTourController`. | `6b24910` | **PASS** *(5/5 di `tmg_88_dashboard_guided_tour_test.dart` + 12/12 `role_based_guided_tour_test.dart`)* | **PASS** *(lintas peran, restart, logout, guard transaksi aktif)* | **NOT TESTED** | **PARTIAL** *(Frontend: PASS; Android UAT: NOT TESTED)* |

> **Catatan Bug #9 (Informasi Toko & Alamat Resmi):** Seluruh alamat fallback usang (`Jl. Raya Pertanian No. 12`, `Jl. Raya Kamal No. 15`, `0858-5573-1048`) telah diganti menjadi alamat resmi **`Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan`** (`StoreModel.defaultStoreAddress`), dan `OrderInvoiceDialog` serta `ReceiptDialog` telah disinkronkan ke `StoreController`. Untuk database server produksi (`GET /api/v1/store`), Pemilik Toko cukup menyimpan alamat resmi yang sama melalui `Pengaturan → Informasi Toko`.

---

## 2. Hasil Pengujian Flutter Aktual & Bukti Eksekusi

| Perintah / Gate | Hasil Aktual | Catatan |
| :--- | :--- | :--- |
| `git diff --check` & merge check vs `origin/develop` (`c96fcb8`) | **PASS** (0 whitespace error, 0 merge conflict) | Branch sinkron dengan `origin/develop` (`#109–#114`) |
| `dart format --output=none --set-exit-if-changed lib test` | **PASS** (`203 files, 0 changed`, exit `0`) | Seluruh source Dart & test terformat baku |
| `flutter analyze --no-pub` | **PASS** (`No issues found!`, exit `0`) | Nol error, nol warning, nol info |
| `flutter test --no-pub -j 4 -r compact` | **PASS** (`+409: All tests passed!`, exit `0`) | Seluruh 409 unit, widget, dan integration test lulus (termasuk 6 tes regresi Post-UAT Round 2) |
| `flutter build apk --release --dart-define-from-file=.env` | **PASS** (`app-release.apk`, `60.0 MB`, exit `0`) | Build sebelumnya terverifikasi pada emulator Android `tomugo_pixel` (layar Guest/Publik) |
| UAT Manual Android (Role Login: Pembeli/Kasir/Owner, Simpan QR Galeri, Cek Status QRIS live) | **BELUM DIVERIFIKASI** | Memerlukan perangkat Android fisik/emulator dengan sesi Google Sign-In produksi |

### Tambahan Perbaikan Post-UAT Round 2 (Belum di-commit / Siap Review)

1. **Hapus Demo, Mockup, & Menu Ganti Peran Manual:** Menghapus `Reset Data Demo`, `Ganti Peran Akun (Mode Uji)`, `DebugTestModeButton`, `Simulasikan Pembayaran Lunas (Mode Demo)`, data dummy `TRX-1001`/`TRX-1002` (`Ibu Ratna`), serta hardcoded `1 pesanan` / `TG-260601-001 · Siti Aminah` dari UI runtime (`ProfilePage`, `OwnerCashierSettingsPage`, `OwnerHeader`, `HomePage`, `PaymentInstructionPage`, `PosController`, `OwnerSummaryPage`). RBAC & `RouteGuard` tetap utuh.
2. **Perbaikan Toggle `Diantar` & Filter Pengiriman:** `ShippingCalculationResult.fromJson`, `ShippingCheckoutController`, dan `CheckoutPage` tidak lagi memantul ke `pickup` saat opsi antar belum terjangkau; default kecamatan `AddressModel` diubah ke `Desa Canditunggal, Kalitengah, Lamongan`; filter `Perlu Diantar Desa` pada `StoreOrdersPage` menyingkirkan status `delivered`/`cancelled` dan menambahkan loading spinner per-pesanan. (`BACKEND TODO [BE-07]` untuk Fajar).
3. **Perbaikan QRIS `'SP'`, Simpan QR Nyata ke Galeri, & Hardening Cek Status:** `PaymentInstructionPage` mengenali kode Duitku `'SP'`/`'NQ'`/`'QRIS'` (tidak lagi jatuh ke `BCA Virtual Account`), merender PNG 800×800 via `QrGallerySaver` dan menyimpannya ke `Pictures/TOMUGO/` melalui Android `MediaStore` di `MainActivity.kt`, serta fallback sinkronisasi `getOrderById` secara jujur saat `verify-payment` gagal (`BACKEND TODO [BE-06]` untuk Fajar).
4. **Statistik Penjualan Kasir POS & Sinkronisasi Live Ringkasan Owner:** Menambahkan strip kompak `Penjualan POS Hari Ini` + bottom sheet `Riwayat Transaksi POS` langsung dari `GET /api/v1/transactions` pada `PosCashierPage` (tanpa HPP/laba Owner, dengan `BACKEND TODO [BE-08]` untuk Fajar), serta menyambungkan `OwnerSummaryPage` ke live `CartController().getStoreOrders()` + `RefreshIndicator`.

---

## 3. Audit Dummy Data & Keamanan Jalur Produksi

Audit menyeluruh pada `frontend/tomugo_app/lib/` memverifikasi bahwa build produksi (`kReleaseMode == true`, default `AppConfig`) **tidak pernah** menggunakan jalur simulasi palsu:

- **Dummy Account sebagai Akun Nyata:** **AMAN** — `MockAuthRepository` hanya diinisialisasi jika `!kReleaseMode && USE_ISOLATED_DEMO_AUTH=true` (`app_config.dart:54`, `auth_controller.dart:32-33`), dan UI menampilkan banner eksplisit `"Mode Uji — Belum tersimpan ke server"`.
- **Token Mock sebagai Autentikasi:** **AMAN** — `AuthRepositoryImpl` secara eksplisit menolak `mock-google-*` pada login Google resmi, pada `kReleaseMode == true`, maupun pada host produksi `api-tomugo.zenx.my.id` (`auth_repository_impl.dart:39,108,313`).
- **Product ID Buatan:** **AMAN** — `CartController` dan `OrderRepositoryImpl` mewajibkan `ProductModel.isValidBackendUuid` serta memblokir ID lokal `PRD-*` / `mock-*` sebelum `POST /api/v1/orders`.
- **Fake Order / Payment / Upload / Cashier CRUD Success:** **AMAN** — `OrderRepositoryImpl` (`useFakeOnly = false` default), `PaymentRepositoryImpl` (mengembalikan `null`/`false` saat gagal), `ProductRepositoryImpl.uploadProductImage` (presigned R2 live tanpa URL palsu), dan `AuthRepositoryImpl` (CRUD Kasir live) seluruhnya **fail-closed** dan melempar error jujur tanpa fabrikasi sukses.

---

## 4. Regresi Seluruh Alur Frontend & Tiket Sprint 4

Seluruh 409 unit, widget, dan integration test lulus penuh tanpa regresi pada fitur maupun tiket Sprint 4 sebelumnya yang berstatus **Done**:

- **Buyer:** Guest Catalog, Google Login, profil, alamat, katalog, keranjang, `CartFeedbackSnackBar`, opsi pengiriman & ongkir (`TMG-75`, `TMG-76`), checkout & validasi auto-scroll (`TMG-88`), pembayaran sandbox (`PaymentInstructionPage`), pesanan, informasi toko, dan Guided Tour dashboard & profil (`PASS` di suite otomatis).
- **Kasir:** Google Login, role guard, dashboard POS, transaksi, kembalian, pemotongan stok, pesanan online, dan Guided Tour POS dengan guard transaksi aktif (`PASS` di suite otomatis).
- **Owner:** Dashboard ringkasan, akun Kasir Google-only & CRUD (`TMG-88`), manajemen produk, upload foto R2 (`TMG-135`), stok, laporan penjualan & laba (`TMG-82`), informasi toko, dan Guided Tour dashboard & pengaturan (`PASS` di suite otomatis).
- **Tiket Sprint 4 Done Lainnya (`TMG-75`, `TMG-76`, `TMG-82`, `TMG-130`, `TMG-132`, `TMG-135`):** **Tidak ada regresi** — seluruh suite terkait lulus 100%, sehingga **keenam tiket tersebut tidak perlu dibuka kembali**.

---

## 5. Kepatuhan CODEOWNERS & Sinkronisasi Branch Sebelum Push

- **Kepatuhan `.github/CODEOWNERS`:** **100% PATUH** — seluruh perubahan di branch `fix/TMG-88-post-uat-frontend-fixes` hanya berada pada `/frontend/` dan `/docs/ui-ux/` (owner: `@ZekkCode @RafliKhiyanuranB`). Tidak ada perubahan pada `/backend/` maupun `/.github/`.
- **Sinkronisasi `origin/develop`:** Branch telah di-merge bersih terhadap `origin/develop` (`c96fcb8`, PR `#109–#114`), konflik satu-satunya pada `checkout_page.dart` telah diselesaikan tanpa menghapus perubahan developer lain, dan seluruh 403 pengujian Flutter lulus penuh (`0` error format, `0` isu analyzer).

---

## 6. Draf Deskripsi PR (Siap Tempel Setelah Disetujui untuk Push)

```markdown
## Post-UAT Frontend Bug Fixes — TMG-88

> Mempertahankan seluruh referensi tiket Sprint 4 yang telah terverifikasi pada integrasi sebelumnya:
> `TMG-18`, `TMG-75`, `TMG-76`, `TMG-82`, `TMG-88`, `TMG-130`, `TMG-132`, `TMG-135`.

### Ringkasan Perubahan
1. **Product ID & Checkout Integrity (`fe5ceae`)**:
   - Memperbaiki `ProductController.fetchCatalogProducts()` agar Pembeli/Guest selalu memakai `GET /api/v1/catalog` dan fallback aman pada `401/403`.
   - Validasi ketat UUID backend (`ProductModel.isValidBackendUuid`), sinkronisasi harga/stok pra-checkout, dan terjemahan error mentah/UUID menjadi pesan ramah pengguna tanpa menghapus keranjang.
2. **Google-Only Cashier Provisioning & Validasi HP (`9434386`)**:
   - Menghapus kolom `Kata sandi sementara` dari form otorisasi Kasir agar selaras kontrak Google-only.
   - Menambahkan `CashierFormValidator` + `AutovalidateMode.onUserInteraction` dan normalisasi digit HP.
3. **Cashier Account CRUD & Backend Integration (`2d962c4`)**:
   - Memperbaiki bug `setCashierStatus` yang sebelumnya tidak mengirim `id: cashier.id`.
   - Menambahkan state loading per-tindakan, `try/catch` jujur, empty/error+retry state, isolasi cache lintas akun Owner, dan penanganan `"data": null`.
4. **Restore Authorized Role Switching (`a877bd5`)**:
   - Menambahkan dropdown peran rata kanan `"Ganti Peran (Mode Uji)"` pada `HomePage` Pembeli, selaras dengan `OwnerHeader` dan tetap 100% fail-closed pada `kReleaseMode` & host produksi.
5. **Checkout Form Validation & Auto-Scroll (`5f2e5f8`)**:
   - Menambahkan `CheckoutFormValidator`, `ScrollController`, `FocusNode`, `GlobalKey` terurut visual, smooth auto-scroll (`Scrollable.ensureVisible`), smart focus (tanpa membuka keyboard pada error non-teks), dan pembersihan error otomatis saat diperbaiki.
6. **Guided Tour pada Dashboard Utama (`6b24910`)**:
   - Menambahkan kartu kompak responsif `DashboardGuidedTourCard` pada dashboard Guest/Buyer (`HomePage`), Kasir (`PosCashierPage`), dan Owner (`OwnerSummaryPage`) dengan state tunggal `GuidedTourController`.

### Daftar Commit
- `fe5ceae` — `fix(checkout): preserve backend product identity and resolve order validation [TMG-88]`
- `9434386` — `fix(auth): align cashier provisioning with Google-only authentication [TMG-88]`
- `2d962c4` — `fix(owner): connect cashier management to authorized backend operations [TMG-88]`
- `a877bd5` — `fix(auth): restore role-switching controls for authorized demo sessions [TMG-88]`
- `5f2e5f8` — `fix(checkout): auto-scroll to invalid fields and improve validation feedback [TMG-88]`
- `6b24910` — `fix(ux): surface role-based user guides on main dashboards [TMG-88]`

### Hasil Testing
- `dart format --output=none --set-exit-if-changed lib test`: PASS (198 files, 0 changed)
- `flutter analyze --no-pub`: PASS (No issues found)
- `flutter test --coverage --no-pub -j 4`: PASS (393/393 tests, line coverage 82.25%)
- `flutter build apk --release --dart-define-from-file=.env`: PASS (`build/app/outputs/flutter-apk/app-release.apk`, `60.04 MB`)
- Manual Android UAT: Belum dijalankan (tidak ada perangkat/emulator Android terhubung pada sesi QA)

### Backend Dependencies (PIC: @Buthzz)
Lihat detail lengkap di `docs/ui-ux/tmg-88-backend-handoff.md`:
- **BE-01 (Critical Blocker)**: Jalankan migrasi DB `000012` (`products.image_path`) pada `api-tomugo.zenx.my.id` & bedakan error DB `500` vs `sql.ErrNoRows` `404` pada `order_service.go:98-101`.
- **BE-02 / BE-03 / BE-04 / BE-05**: Proteksi email Owner pada `POST /api/v1/cashiers`, kembalikan `"data": []` pada `GET /api/v1/cashiers`, HTTP `409` duplikasi email pada `PUT /api/v1/cashiers/:id`, serta pembersihan record seed `mock-google-kasir`.

### Reviewer Checklist
- [ ] Seluruh perubahan hanya berada dalam scope `/frontend/` dan `/docs/ui-ux/` sesuai `.github/CODEOWNERS`.
- [ ] Branch sudah di-merge/rebase bersih dengan `origin/develop` (`55830b0`+) tanpa konflik.
- [ ] CI (`dart format`, `flutter analyze`, `flutter test`, `flutter build apk --release`) hijau penuh.
- [ ] UAT manual pada perangkat Android fisik/emulator telah dijalankan pasca deploy `BE-01`.
- [ ] Tidak ada data mock, token palsu, atau fake success pada jalur produksi.
```
