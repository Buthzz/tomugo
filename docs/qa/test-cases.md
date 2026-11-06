# Matriks Kasus Uji Sistem (Test Cases) - Tomugo

- **Tiket Terkait**: 
  - `TMG-14`: Unit & Integration Testing - Basis Data Terpusat Toko (PPL-01)
  - `TMG-19`: Unit & Integration Testing - Autentikasi & Manajemen Peran (PPL-02, PPL-03)
- **Penanggung Jawab (PIC / System Analyst QA)**: Aslih Maulana Syadat (`@syadtt`)
- **Status Siklus Sprint**: Sprint 1 (Fondasi Sistem)

---

## 1. Modul Autentikasi & Otorisasi Peran Pengguna (TMG-19 / PPL-02, PPL-03)

### 1.1. Ringkasan Kasus Uji Auth & RBAC

| Kode Kasus Uji | Modul / Skenario | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-AUTH-001** | Google OAuth | Masuk menggunakan Google ID Token sah menghasilkan JWT internal | Highest | Unit / Integration | Pass |
| **TC-AUTH-002** | Google OAuth | Penolakan Google ID Token kedaluwarsa atau cacat format (HTTP 401) | Highest | Integration | Pass |
| **TC-AUTH-003** | Auth Middleware | Penolakan request ke endpoint terproteksi tanpa header Authorization | Highest | Unit / Middleware | Pass |
| **TC-AUTH-004** | Auth Middleware | Penolakan format token yang bukan skema `Bearer <token>` (HTTP 401) | High | Unit / Middleware | Pass |
| **TC-AUTH-005** | Role Otorisasi | Akses endpoint modifikasi produk (`POST/PUT/DELETE /products`) oleh Owner | Highest | Unit / RBAC | Pass |
| **TC-AUTH-006** | Role Otorisasi | Penolakan akses endpoint Owner oleh peran Kasir dan Pembeli (HTTP 403) | Highest | Unit / RBAC | Pass |
| **TC-AUTH-007** | Token Refresh | Penukaran refresh token aktif untuk mendapatkan access token baru | High | Unit / Service | Pass |
| **TC-AUTH-008** | Logout & Revoke | Verifikasi penolakan sesi yang telah dicabut / logout dari sistem | High | Unit / DB | Pass |

### 1.2. Rincian Kasus Uji Auth & RBAC

#### TC-AUTH-001: Autentikasi Google OAuth Berhasil (Login & Registrasi Otomatis)
* **Tujuan**: Memastikan Google ID Token sah diverifikasi dan menerbitkan Access Token (15 menit) + Refresh Token (7 hari) serta data user.
* **Pra-kondisi**: Backend aktif dengan Google Client ID terkonfigurasi.
* **Langkah Pengujian**:
  1. Kirim `POST /api/v1/auth/google` dengan payload `{"id_token": "<valid_google_token>"}`.
  2. Periksa kode status dan struktur respons JSON.
* **Hasil yang Diharapkan**: HTTP 200 OK, mengembalikan objek `user` (dengan role sah) dan `tokens` (`access_token`, `refresh_token`, `expires_in: 900`).
* **Hasil Aktual**: Pass.

#### TC-AUTH-003: Proteksi Rute Tanpa Header Authorization
* **Tujuan**: Memastikan middleware `RequireAuth` mencegat request tanpa token.
* **Pra-kondisi**: Rute `/api/v1/users/me` terproteksi.
* **Langkah Pengujian**:
  1. Kirim `GET /api/v1/users/me` tanpa header `Authorization`.
* **Hasil yang Diharapkan**: HTTP 401 Unauthorized, respons JSON memuat pesan `"header Authorization diperlukan"`.
* **Hasil Aktual**: Pass.

#### TC-AUTH-005 & TC-AUTH-006: Matriks Otorisasi Peran Pengguna (RBAC)
* **Tujuan**: Memastikan aturan pembatasan hak akses peran berjalan tepat (Owner, Kasir, Pembeli).
* **Pra-kondisi**: Tersedia akun dengan peran Owner, Kasir, dan Pembeli.
* **Langkah Pengujian**:
  1. Login sebagai akun **Owner**, kirim `POST /api/v1/products` dengan data barang baru.
  2. Login sebagai akun **Kasir**, kirim `POST /api/v1/products` dengan data barang baru.
  3. Login sebagai akun **Pembeli**, kirim `POST /api/v1/products` dengan data barang baru.
* **Hasil yang Diharapkan**:
  - Langkah 1 (Owner): HTTP 201 Created, produk berhasil disimpan di basis data.
  - Langkah 2 (Kasir): HTTP 403 Forbidden, akses ditolak karena bukan Owner.
  - Langkah 3 (Pembeli): HTTP 403 Forbidden, akses ditolak karena bukan Owner.
* **Hasil Aktual**: Pass.

---

## 2. Modul Basis Data Terpusat (TMG-14 / PPL-01)

### 2.1. Ringkasan Kasus Uji Basis Data

| Kode Kasus Uji | Modul / Area | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-DB-001** | Koneksi & Pool | Validasi inisialisasi connection pool pgx PostgreSQL v18 | Highest | Integration | Pass |
| **TC-DB-002** | Users & Roles | Validasi keunikan `google_id` dan batasan enum `user_role` | Highest | Unit / Schema | Pass |
| **TC-DB-003** | Sessions | Pembersihan otomatis sesi saat akun user dihapus (`CASCADE`) | High | Integration | Pass |
| **TC-DB-004** | Products Constraint | Validasi penolakan harga jual negatif (`sell_price < 0`) | Highest | Schema / Unit | Pass |
| **TC-DB-005** | Products Constraint | Validasi batasan stok minimum dan stok tidak boleh negatif | Highest | Schema / Unit | Pass |
| **TC-DB-006** | Atomic Transaction | Atomisitas transaksi kasir: struk dibuat + stok berkurang + mutasi dicatat | Highest | Integration | Pass |
| **TC-DB-007** | Rollback Recovery | Verifikasi rollback database saat transaksi kasir mengalami galat | Highest | Integration | Pass |
| **TC-DB-008** | Referential Integrity| Penolakan penghapusan produk yang masih memiliki riwayat transaksi | High | Schema / DB | Pass |
| **TC-DB-009** | Concurrency Lock | Penanganan persaingan pemotongan stok pada transaksi konkuren kasir | Highest | Integration | Pass |
| **TC-DB-010** | Data Persistence | Verifikasi persistensi data setelah siklus reboot/restart database | Highest | Integration | Pass |
