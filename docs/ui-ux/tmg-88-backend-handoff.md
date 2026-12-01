# TOMUGO — TMG-88 Backend Handoff untuk PIC Backend

- **Tanggal:** 1 Desember 2026
- **Penyusun (Frontend & QA Frontend):** Zakaria Mujur Prasetyo (`@ZekkCode`)
- **PIC Backend:** Muhammad Fajar Nugroho (`@Buthzz`)
- **Repository:** `hexfjr/tomugo`
- **Jira Terkait:** `TMG-88` — Perbaikan Bug Frontend (Sprint 4)
- **Lingkungan Terverifikasi:** `https://api-tomugo.zenx.my.id` (probe read-only tanpa kredensial/token)
- **Batasan CODEOWNERS:** Seluruh temuan di bawah adalah temuan backend terverifikasi; **tidak ada perubahan yang dilakukan pada `/backend/`** oleh tim frontend.

---

## 1. Ringkasan Matriks Handoff Backend (Terverifikasi)

| ID | Endpoint | Expected | Actual | Impact | Frontend Workaround | PIC | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **BE-01** *(Partially Resolved — Hardening Open)* | `GET /api/v1/catalog/:id` & `POST /api/v1/orders` | `GET /api/v1/catalog/:id` mengembalikan HTTP `200 OK` untuk produk aktif, dan `POST /api/v1/orders` hanya mengembalikan HTTP `404` untuk `sql.ErrNoRows` / produk tidak ada (error DB harus HTTP `500`). | **Update Verifikasi Ulang (1 Des 2026, pasca PR `#113` / `8b37967`):** Migrasi `000012` (`products.image_path`) sudah otomatis dijalankan saat boot sehingga probe read-only `GET /api/v1/catalog/00000000-0000-0000-0000-000000000068` kini mengembalikan **`HTTP 200 OK`**. **Tindak lanjut tersisa:** `backend/internal/service/order_service.go:98-101` masih menyamarkan seluruh `err != nil` dari `FindByID` menjadi `HTTP 404 "produk dengan ID <uuid> tidak ditemukan"`. | Blocker migrasi produksi sudah teratasi; jika terjadi error DB di `FindByID` pada masa depan, pesan `404 produk tidak ditemukan` masih dapat menyesatkan diagnosis. | Validasi ketat UUID backend sebelum submit, sinkronisasi katalog pra-checkout, dan pemetaan error mentah/UUID ke pesan ramah pengguna berbahasa Indonesia tanpa menghapus keranjang & tanpa membuat pesanan palsu (`CartController.formatCheckoutError`). | `@Buthzz` | **PARTIAL (Migration Resolved via #113; Error-Masking Hardening Open)** |
| **BE-02** *(High)* | `POST /api/v1/cashiers` | Otorisasi akun kasir berbasis email Google-only (`{name, email, phone}` tanpa `password`) menolak email milik akun `pemilik` dengan HTTP `409 Conflict` / `400 Bad Request` agar peran Owner tidak ter-demote menjadi `kasir`. | Kontrak Google-only (tanpa `password`) **sudah didukung** (`cashier_request.go:5-9`), namun `user_repo.go:219` menjalankan `ON CONFLICT (email) DO UPDATE SET role = 'kasir'` tanpa memeriksa apakah akun eksisting berstatus `pemilik`. | Jika Owner tidak sengaja memasukkan email miliknya sendiri, peran Owner di database berpotensi berubah menjadi `kasir` dan kehilangan akses Owner. | Guard sisi klien di `AuthController` dan `OwnerCashierSettingsPage` memblokir pengajuan email yang sama dengan akun Owner yang sedang masuk. | `@Buthzz` | **OPEN (Workaround Active)** |
| **BE-03** *(Medium)* | `GET /api/v1/cashiers` | Mengembalikan HTTP `200 OK` dengan `"data": []` (JSON array kosong) ketika belum ada akun kasir terdaftar. | `user_service.go:72` mendeklarasikan `var res []*response.UserResponse` (`nil` slice) sehingga Go `encoding/json` mengembalikan `"data": null` saat 0 kasir. | Parser klien yang mengharapkan `List` sebelumnya melempar `ServerException` ketika daftar kasir kosong. | `AuthRepositoryImpl.getCashiers()` memperlakukan `response['data'] == null` sebagai daftar kosong `const <AuthUser>[]` dan menampilkan empty state jujur. | `@Buthzz` | **OPEN (Workaround Active)** |
| **BE-04** *(Medium)* | `PUT /api/v1/cashiers/:id` | Mengembalikan HTTP `409 Conflict` dengan pesan duplikasi email yang jelas jika email baru sudah dipakai akun lain. | `user_repo.go:254` membungkus pelanggaran unique constraint PostgreSQL menjadi HTTP `500 Internal Server Error`. | Pengguna menerima error server umum alih-alih indikasi konflik email duplikat. | Frontend menjaga dialog tetap terbuka saat gagal, menampilkan pesan error jujur tanpa fake success, dan memetakan status konflik bila dikembalikan server. | `@Buthzz` | **OPEN (Workaround Active)** |
| **BE-05** *(Low–Medium)* | `GET /api/v1/cashiers` & DB Seed (`seeds/seed_users.sql`) | Lingkungan produksi/UAT hanya menyimpan akun kasir nyata yang diotorisasi oleh Pemilik Toko (tanpa data uji `mock-google-kasir`). | `seeds/seed_users.sql:18-48` dan uji sebelumnya meninggalkan record kasir dummy (`mock-google-kasir`) di database server. | Penguji melihat entri bernama `Mock User` pada daftar kasir yang berasal dari database server (bukan mock frontend). | Frontend **tidak menghapus** record server secara sepihak berdasarkan nama; frontend memisahkan secara ketat `MockAuthRepository` (hanya mode demo lokal non-release dengan banner `"Mode Uji — Belum tersimpan ke server"`). | `@Buthzz` | **OPEN (Ops / DB Cleanup)** |
| **BE-06** *(Verified OK — Store Address DB Update Recommended)* | `GET /api/v1/store` & `PUT /api/v1/store` | Menyajikan profil toko tunggal secara konsisten bagi Owner, Kasir, dan Pembeli/Pickup. | **Terverifikasi sehat di backend** — endpoint publik `GET /api/v1/store` aktif. Catatan operasional: record database produksi saat ini masih menyimpan alamat lama (`Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura 69162`), sedangkan default frontend telah diseragamkan ke alamat resmi **`Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan`**. | Tidak ada blocker kode backend. Pemilik Toko cukup menyimpan alamat resmi Lamongan lewat `Pengaturan → Informasi Toko` (atau update seed DB) agar respon live sinkron. | Seluruh layar frontend & struk/invoice sudah terhubung ke `StoreController` dengan fallback alamat resmi Lamongan. | `@Buthzz` *(info / ops)* | **VERIFIED OK** |
| **BE-07** *(Verified OK)* | Auth & RBAC (`GET /api/v1/products`, `POST /api/v1/auth/google`, `RoleMiddleware`) | Endpoint privat `GET /api/v1/products` hanya untuk Kasir/Owner (`403` untuk Pembeli per `TMG-87`); Pembeli/Guest memakai `GET /api/v1/catalog`; endpoint kasir dilindungi `RoleMiddleware(RolePemilik)`; login Google-only menolak token mock di produksi. | **Terverifikasi sesuai kontrak** pasca PR `#103` (`TMG-87`) & `#109` (`TMG-89`). Regresi sebelumnya muncul karena `ProductController.fetchCatalogProducts()` masih memanggil `/api/v1/products` untuk Pembeli. | Sudah diselesaikan di sisi frontend (`fe5ceae`): Pembeli/Guest selalu memanggil `GET /api/v1/catalog` dan fallback aman pada `401/403`. | Tidak memerlukan perubahan backend. | `@Buthzz` *(info only)* | **VERIFIED OK** |

---

## 2. Lokasi Komentar `TODO(TMG-88)` pada Source Frontend

Seluruh workaround sementara yang menunggu penyelesaian backend telah ditandai secara eksplisit dengan `TODO(TMG-88)`:

1. **`BE-01` (Checkout Product ID & Migrasi `000012`):**
   - `frontend/tomugo_app/lib/data/repositories/order_repository_impl.dart:41-53`
2. **`BE-03` (`GET /api/v1/cashiers` mengembalikan `"data": null`):**
   - `frontend/tomugo_app/lib/data/repositories/auth_repository_impl.dart:694-700`
3. **`BE-02` & `BE-04` (`POST /api/v1/cashiers` proteksi email Owner & `PUT /api/v1/cashiers/:id` HTTP `409`):**
   - `frontend/tomugo_app/lib/data/repositories/auth_repository_impl.dart:736-741`

---

## 3. Acceptance Criteria Penghapusan Workaround

Setiap workaround frontend hanya boleh dihapus setelah kriteria backend berikut terverifikasi pada lingkungan produksi/staging:

- **Untuk menghapus catatan blocker `BE-01`:**
  1. Migrasi `000012_add_media_uploads_and_product_image_path.up.sql` telah dijalankan pada database `api-tomugo.zenx.my.id`.
  2. `GET /api/v1/catalog/00000000-0000-0000-0000-000000000068` dan `GET /api/v1/catalog/00000000-0000-0000-0000-000000000007` mengembalikan **`HTTP 200 OK`**.
  3. `order_service.go:98-101` hanya mengembalikan `HTTP 404` untuk `sql.ErrNoRows` / `prod == nil`, dan `HTTP 500` terstruktur untuk error SQL/DB.
  4. Uji E2E `POST /api/v1/orders` dengan UUID produk katalog berhasil mengembalikan `HTTP 201 Created`. *(Catatan: validasi UUID & sanitasi pesan error di sisi frontend tetap dipertahankan sebagai praktik defensive programming).*
- **Untuk menghapus workaround `BE-02` & `BE-04`:**
  1. `POST /api/v1/cashiers` mengembalikan `HTTP 409 Conflict` / `400 Bad Request` saat diberi email milik akun `pemilik`, dan peran akun `pemilik` tidak berubah di DB.
  2. `PUT /api/v1/cashiers/:id` mengembalikan `HTTP 409 Conflict` (bukan `500`) saat email bentrok dengan pengguna lain.
  3. Terverifikasi oleh unit/E2E test backend pada `backend/test/e2e/`.
- **Untuk menghapus workaround `BE-03`:**
  1. `user_service.go:72` menginisialisasi `res := make([]*response.UserResponse, 0)` sehingga `GET /api/v1/cashiers` selalu mengembalikan `"data": []` saat 0 kasir.
- **Untuk menutup `BE-05`:**
  1. Record uji `mock-google-kasir` dibersihkan dari database produksi/UAT tanpa mengganggu riwayat transaksi resmi (atau diarsipkan sebagai nonaktif sesuai kebijakan operasional toko).
