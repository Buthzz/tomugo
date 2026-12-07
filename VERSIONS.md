# Catatan Versi Lokal TOMUGO (Version Registry)

Berkas ini merupakan sumber pencatatan resmi (*single local source of truth*) untuk pelacakan versi **Frontend (Flutter Mobile)** dan **Backend (Golang API)** proyek **TOMUGO (Toko Muttoyah Go)**.

---

## Versi Aktif Saat Ini

| Komponen | Versi Aktif | Build / Tag | Lokasi Sumber Kode |
| :--- | :--- | :--- | :--- |
| **Frontend (`tomugo_app`)** | `2.2.5` | `2011` (`2.2.5+2011`) | [`pubspec.yaml`](frontend/tomugo_app/pubspec.yaml) & [`app_config.dart`](frontend/tomugo_app/lib/core/config/app_config.dart) |
| **Backend (`tomugo-backend`)** | `1.2.3` | `APP_VERSION` / default `1.2.3` | [`health_handler.go`](backend/internal/handler/http/v1/health_handler.go) & [`openapi.yaml`](backend/docs/openapi.yaml) |

---

## Aturan Wajib Pembaruan Versi Lokal

1. **Setiap PR yang mengubah kode Frontend (`frontend/`)**:
   - Naikkan `version: X.Y.Z+BUILD` pada `frontend/tomugo_app/pubspec.yaml`.
   - Sinkronkan `AppConfig.frontendVersion` dan `AppConfig.frontendBuildNumber` pada `frontend/tomugo_app/lib/core/config/app_config.dart`.
   - Validasi otomatis dijaga oleh unit test konsistensi versi Flutter (`test/unit/version_consistency_test.dart`).
2. **Setiap PR yang mengubah kode Backend (`backend/`)**:
   - Naikkan `defaultServiceVersion` di `backend/internal/handler/http/v1/health_handler.go` (kecuali di-override oleh env `APP_VERSION` di server).
   - Sinkronkan `info.version` & contoh `/health` di `docs/openapi.yaml`, `docs/api/openapi.yaml`, dan `backend/docs/openapi.yaml`.
   - Endpoint `GET /health` wajib selalu mengembalikan `data.version` aktual agar layar **Tentang Aplikasi** di HP menampilkan versi backend secara live.
3. **Pencatatan Riwayat Lokal**:
   - Setiap kenaikan versi Frontend maupun Backend **WAJIB** dicatat pada tabel di bawah ini serta ringkasan rilis di `CHANGELOG.md` sebelum PR di-merge.

---

## Riwayat Perubahan Versi

| Tanggal | Frontend | Backend | Ringkasan Perubahan |
| :--- | :--- | :--- | :--- |
| 2026-12-07 | `2.2.5+2011` | `1.2.3` | Perbaikan CRUD hapus produk berelasi (soft-delete `is_active = false`), update/hapus `image_path` foto produk, persistensi `seed_store.sql` (`ON CONFLICT DO NOTHING`), sanitasi upload media & timeout server 60s, deduplikasi tombol Panduan Penggunaan Owner/Kasir agar terpusat di Profil, serta kompresi aset PNG ke WebP. |
| 2026-12-06 | `2.2.4+2010` | `1.2.2` | Hardening keamanan & eliminasi eksposur OSINT: memindahkan email pemilik/kasir/dukungan (`OWNER_EMAILS`, `CASHIER_EMAILS`, `SUPPORT_EMAIL`) ke environment variable, mensterilkan seed/mock/test/bruno/contoh `.env`, menyelaraskan kepemilikan ke `@hexfjr`, serta memperbarui spesifikasi OpenAPI `1.2.2`. |
| 2026-12-06 | `2.2.3+2009` | `1.2.1` | Foto warung asli (`store_front_banner.webp` & `store_interior_banner.webp`) di Beranda Buyer dan dialog Info Toko, normalisasi tampilan alamat Lamongan (`StoreModel.displayAddress`), sinkronisasi HPP/stok/pesanan antar tab Owner & Kasir, auto-refresh JWT 401 pada CRUD/upload foto R2, dan perbaikan pull-to-refresh daftar produk (`PR #126`). |
| 2026-12-02 | `2.2.2+2008` | `1.2.1` | Aturan cerdas auto-start Guided Tour (muncul otomatis hanya untuk akun baru <= 24 jam atau saat ada fitur/menu baru pada role, opsional via Profil/Pengaturan untuk akun lama) serta halaman publik `/`, `/privacy`, `/terms` untuk Branding & Publish App OAuth. |
| 2026-12-02 | `2.2.1+2007` | `1.2.0` | Koreksi `AppConfig.googleServerClientId` ke Web Client ID Google Cloud Console aktual (`...-ht6vt58go6dsk1tq4d2lg3oqtpncpcc1...`), perbaikan pemetaan error `12502`, dan guard anti-double sign-in di `GoogleSignInHelper`. |
| 2026-12-02 | `2.2.0+2006` | `1.2.0` | Registrasi Google OAuth sembarang email otomatis masuk database dengan role default `pembeli`, prioritas role tersimpan di DB, halaman/tab Owner **Semua Akun & Atur Role** (`GET /api/v1/users`, `PATCH /api/v1/users/:id/role`), dan eliminasi total sisa kode `PPL-*` menjadi kanonikal `TMG-*`. |
| 2026-12-02 | `2.1.0+2005` | `1.1.0` | Pembersihan berkas kosong/sampah (`swagger`, `scratch`, `.editorconfig`), konfigurasi signing multi-dev SHA-1, pencatatan versi lokal (`VERSIONS.md`), dan tampilan versi Frontend & Backend live pada dialog Tentang Aplikasi. |
| 2026-12-02 | `2.0.4+2004` | `1.0.0` | Perbaikan query NULL kasir (`user_repo.go`), payload booking Biteship (`POST /v1/orders`), dan penerusan error gateway `> 500`. |
| 2026-12-01 | `2.0.3+2003` | `1.0.0` | Hardening RBAC live, wajib telepon checkout, persistensi keranjang tamu, tombol `Sudah Bayar` sandbox & `Simpan QR`. |
