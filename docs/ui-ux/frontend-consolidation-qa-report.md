# Laporan QA Konsolidasi Frontend TOMUGO (Satu Branch & Satu PR)

- **Repository**: `hexfjr/tomugo` (`frontend/tomugo_app`)
- **Branch Konsolidasi**: `fix/TMG-18-relokasi-mockup-login-settings` (target `develop`)
- **Developer & Frontend QA**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Backup Tag Pra-Konsolidasi**:
  - `backup/pre-consolidation-tmg18` (`faf7f55`)
  - `backup/pre-consolidation-buyer-ux` (`a735b46`)
  - `backup/pre-consolidation-gallery` (`9d06411`)
  - `backup/pre-consolidation-analytics` (`c347dfa`)

---

## 1. Ringkasan Eksekusi Quality Gates

| Pemeriksaan | Perintah | Hasil |
| :--- | :--- | :--- |
| Format Kode Dart | `dart format --output=none --set-exit-if-changed lib test` | **PASS** (`173` berkas, `0` perubahan) |
| Analisis Statis | `flutter analyze` | **PASS** (`No issues found`) |
| Suite Test Lengkap (Unit, Widget, Integrasi) | `flutter test --no-pub --coverage` | **PASS** (`241/241` lulus, `0` skipped) |
| Cakupan Kode Terukur | `coverage/lcov.info` | **7.869 / 10.780 baris (73%)** |
| Build APK Rilis Android | `flutter build apk --release --no-pub` | **PASS** (`build/app/outputs/flutter-apk/app-release.apk`, `59.4 MB`) |

---

## 2. Matriks Verifikasi Konsolidasi Lintas Fitur

| Fitur | Jira | Source | Automated Test | Android Test | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Guest Catalog, Search & Filter tanpa Login | `TMG-44`, `TMG-18`, `TMG-113` | `home_page.dart`, `buyer_main_screen.dart` | **PASS** (`tmg_18_guest_auth_profile_regression_test.dart`, `app_test.dart`) | **PASS** (Emulator APK rilis memuat `121 barang` live dari API + foto WebP tanpa login) | **PASS** |
| Login Gate Checkout & `+ Keranjang` | `TMG-18`, `TMG-54` | `login_gate_bottom_sheet.dart`, `buyer_product_card.dart`, `product_detail_bottom_sheet.dart`, `app_router.dart` | **PASS** (`tmg_18_*`, `buyer_snackbar_ux_test.dart`, `app_test.dart`) | **PASS** (Tap `+ Keranjang` sebagai Tamu membuka `Masuk untuk Melanjutkan`; tap Google Sign-In memicu GMS native Play Services) | **PARTIAL / BLOCKED (OAuth)** |
| Google Sign-In Produksi, Profil Nyata & Persistensi Lokal | `TMG-18`, `TMG-15` | `auth_repository_impl.dart`, `auth_controller.dart`, `auth_local_datasource.dart`, `profile_page.dart`, `splash_page.dart` | **PASS** (`tmg_18_*` Test 8–19, `app_test.dart` Test 1–2; stub `mock-google-*` & `usr-completed-001` dihapus) | **PASS** (Profil Tamu & rilis tanpa `Mode Uji` terverifikasi; login Google akun Pembeli/Kasir/Owner **BLOCKED** karena AVD tanpa Play Store/akun Google SHA-1 debug) | **BLOCKED (Auth Live) / PASS (Code & Unit)** |
| Penegakan RBAC Fail-Closed & Penyembunyian Mode Uji | `TMG-15`, `TMG-18` | `route_guard.dart`, `owner_main_screen.dart`, `product_list_page.dart`, `add_product_page.dart`, `edit_product_page.dart`, `debug_role_switcher_sheet.dart` | **PASS** (`rbac_navigation_test.dart`, `tmg_18_*` Test 17, `product_gallery_upload_test.dart` Test 3, `app_test.dart` Test 3) | **PASS** (Mode rilis pada emulator tidak menampilkan shortcut `Mode Pemilik` ataupun `Ganti Peran Akun (Mode Uji)`) | **PASS** |
| Perbaikan Snackbar Keranjang Pembeli | *Menunggu tiket Jira resmi* | `cart_feedback_snackbar.dart`, `buyer_main_screen.dart`, `buyer_product_card.dart`, `buyer_product_list_card.dart`, `product_detail_bottom_sheet.dart` | **PASS** (`buyer_snackbar_ux_test.dart` Test 1–9, `app_test.dart` Test 1) | **BLOCKED** (Membutuhkan login Google Pembeli di device untuk transaksi live ke keranjang) | **PASS (Automated) / BLOCKED (Live Auth)** |
| Role-Based Guided Tour (Tamu, Pembeli, Kasir, Owner) | *Menunggu tiket Jira resmi* | `guided_tour_model.dart`, `guided_tour_controller.dart`, `guided_tour_overlay.dart`, `guided_tour_scope.dart`, `profile_page.dart` | **PASS** (`role_based_guided_tour_test.dart` Test 1–10, termasuk fallback pemusatan target tinggi di `320x568` & replay Tamu) | **PASS** (Panduan Tamu Langkah 1/3 tampil otomatis saat masuk katalog rilis; menu `Panduan Penggunaan` tampil di Profil Tamu; tur role terautentikasi **BLOCKED** oleh OAuth emulator) | **PASS (Guest Live & Automated)** |
| Upload Foto Produk dari Galeri Android ke R2 | `TMG-135` | `product_repository_impl.dart`, `product_controller.dart`, `add_product_page.dart`, `edit_product_page.dart`, `product_image_picker_field.dart`, `product_thumbnail.dart` | **PASS** (`product_image_upload_test.dart`, `product_gallery_upload_test.dart` Test 1–4 termasuk layar sempit `360x640` `textScale 1.5` & rollback `deleteProduct`) | **BLOCKED** (Membutuhkan sesi login Owner live di backend untuk membuka halaman Tambah/Ubah Barang & upload R2) | **PASS (Automated) / BLOCKED (Live Auth)** |
| Grafik Laporan Penjualan Owner & Deteksi Paginasi | *Menunggu tiket Jira resmi* | `sales_report_model.dart`, `sales_report_repository_impl.dart`, `sales_report_controller.dart`, `owner_sales_charts.dart`, `owner_report_page.dart` | **PASS** (`sales_report_controller_test.dart`, `owner_sales_analytics_test.dart` Test 1–5 termasuk banner `Data parsial` & paginasi HPP) | **BLOCKED** (Membutuhkan sesi login Owner live di backend) | **PASS (Automated) / BLOCKED (Live Auth)** |
| Alamat Kosong, Checkout & Sinkronisasi Pesanan | `TMG-54`, `TMG-56`, `TMG-59`, `TMG-118` | `address_controller.dart`, `cart_controller.dart`, `checkout_page.dart`, `delivery_address_sheet.dart` | **PASS** (`address_controller_test.dart`, `buyer_cart_checkout_test.dart`, `cross_role_order_test.dart`, `app_test.dart` Test 2) | **BLOCKED** (Membutuhkan sesi login Pembeli live di backend) | **PASS (Automated) / BLOCKED (Live Auth)** |

---

## 3. Catatan Penting untuk Tim (Tidak Ada Perubahan ke `backend/`)

1. **P0 Security Blocker di Backend (`@Buthzz`)**: `backend/internal/service/auth_service.go` masih mengizinkan token `mock-google-*` tanpa pembatasan `APP_ENV` serta pemetaan role berbasis substring email. Wajib diperbaiki oleh tim backend agar selaras dengan penghapusan stub di klien.
2. **Kebutuhan Endpoint Agregasi Laporan (`@Buthzz` / `@syadtt`)**: Frontend saat ini mempaginasi `/transactions`, `/orders/store`, dan `/products`, serta menampilkan banner **Data parsial** bila batas halaman klien tercapai. Tim backend disarankan menyediakan `GET /api/v1/reports/sales`.
3. **Penetapan Tiket Jira**: *Buyer Cart Snackbar + Role-Based Guided Tour* dan *Grafik Laporan Penjualan Owner* belum terikat pada kode `TMG-*` resmi dan perlu dibuatkan/dikaitkan tiket Jira oleh Scrum Master/PO sebelum atau saat review PR.
