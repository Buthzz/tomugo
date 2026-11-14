# Matriks Kasus Uji Sistem (Test Cases) - Tomugo

- **Tiket Terkait**: 
  - `TMG-14`: Unit & Integration Testing - Basis Data Terpusat Toko (PPL-01)
  - `TMG-19`: Unit & Integration Testing - Autentikasi & Manajemen Peran (PPL-02, PPL-03)
  - `TMG-35`: Unit & Integration Testing - Manajemen Stok (PPL-06, PPL-07)
  - `TMG-57`: QA API / Automated Integration & Unit Tests Keranjang & Checkout (PPL-13 / TMG-54)
  - `TMG-111`: Spike Payment Gateway Sandbox Duitku & First Call POC (PPL-18 s.d. PPL-21 / ADR-006)
- **User Story Induk**: 
  - `TMG-10` ([PPL-01] Data toko tersimpan terpusat dalam satu basis data)
  - `TMG-32` ([PPL-06, PPL-07] Stok barang tercatat dan berkurang otomatis)
  - `TMG-54` ([PPL-13] Pembeli dapat memesan melalui keranjang dan checkout)
- **Penanggung Jawab (PIC / System Analyst QA)**: Aslih Maulana Syadat (`@syadtt`) & Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Status Siklus Sprint**: Sprint 1 (Fondasi Sistem), Sprint 2 (Alur Kasir & Stok), & Sprint 3 (Pemesanan Online & Checkout)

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

### 2.2. Rincian Kasus Uji Basis Data (Detailed Test Cases)

#### TC-DB-001: Validasi Inisialisasi Connection Pool PostgreSQL
* **Tujuan**: Memastikan backend berhasil menginisialisasi `pgxpool.Pool` dengan konfigurasi min/max connection yang sesuai.
* **Pra-kondisi**: Instance database PostgreSQL v18 aktif dan variabel `DATABASE_URL` tersedia.
* **Langkah Pengujian**:
  1. Panggil fungsi `database.NewPostgresDB(ctx, cfg)`.
  2. Lakukan `Ping(ctx)` ke pool database.
* **Data Uji**: `DATABASE_URL=postgres://tomugo:secret@localhost:5432/tomugo_test?sslmode=disable`
* **Hasil yang Diharapkan**: Fungsi mengembalikan pointer database tanpa error, ping sukses dengan latency < 50ms.
* **Hasil Aktual**: Pass.

#### TC-DB-002: Validasi Keunikan Google ID dan Enum Peran Pengguna
* **Tujuan**: Memastikan setiap akun terikat secara unik dengan satu identitas Google OAuth dan memiliki role sah.
* **Pra-kondisi**: Skema migrasi `000001_create_users_table.up.sql` telah dieksekusi.
* **Langkah Pengujian**:
  1. Masukkan pengguna baru dengan `google_id = "gid_12345"` dan `role = "owner"`.
  2. Coba masukkan pengguna kedua dengan `google_id = "gid_12345"` yang sama.
  3. Coba masukkan pengguna dengan `role = "superadmin"` (nilai tidak ada di ENUM).
* **Data Uji**: Data duplikat `google_id`.
* **Hasil yang Diharapkan**:
  - Langkah 1 berhasil.
  - Langkah 2 ditolak oleh database dengan error `duplicate key value violates unique constraint "users_google_id_key"`.
  - Langkah 3 ditolak dengan error `invalid input value for enum user_role`.
* **Hasil Aktual**: Pass.

#### TC-DB-004: Penolakan Harga Jual Negatif (CHECK Constraint)
* **Tujuan**: Mencegah integritas data moneter rusak akibat masukan nilai minus dari aplikasi.
* **Pra-kondisi**: Tabel `products` aktif.
* **Langkah Pengujian**:
  1. Jalankan query INSERT produk dengan nilai `sell_price = -15000.00`.
* **Data Uji**: `name = "Beras 5kg", sell_price = -15000.00, stock = 10`
* **Hasil yang Diharapkan**: Database menolak operasi dengan pelanggaran constraint `products_sell_price_check` (violates check constraint).
* **Hasil Aktual**: Pass.

#### TC-DB-005: Validasi Stok Tidak Boleh Negatif (Stock Non-Negative)
* **Tujuan**: Menjamin akurasi inventaris fisik dan mencegah fenomena *overselling*.
* **Pra-kondisi**: Produk A memiliki sisa `stock = 2`.
* **Langkah Pengujian**:
  1. Kasir mencoba menjual kuantitas `quantity = 5`.
  2. Kurangi kolom `stock = stock - 5`.
* **Data Uji**: Permintaan pengurangan stok melebihi stok yang tersedia.
* **Hasil yang Diharapkan**: Database menolak update dengan pelanggaran constraint `products_stock_check` (`stock >= 0`). Transaksi kasir dibatalkan.
* **Hasil Aktual**: Pass.

#### TC-DB-006: Atomisitas Transaksi Kasir POS (Atomic ACID Transaction)
* **Tujuan**: Memastikan transaksi struk belanja kasir, pemotongan stok, dan mutasi stok terjadi secara atomik (semua sukses atau semua batal).
* **Pra-kondisi**: Kasir terotentikasi, produk tersedia di basis data dengan stok cukup.
* **Langkah Pengujian**:
  1. Mulai transaksi database (`BEGIN`).
  2. Masukkan baris ke `transactions` dengan `code = "TRX-TEST-001"`.
  3. Masukkan rincian ke `transaction_items`.
  4. Kurangi kuantitas stok di tabel `products`.
  5. Masukkan catatan ke tabel `stock_movements` jenis `out`.
  6. Eksekusi `COMMIT`.
* **Hasil yang Diharapkan**: Seluruh baris tersimpan secara serentak. Nilai stok produk berkurang tepat sesuai kuantitas transaksi.
* **Hasil Aktual**: Pass.

#### TC-DB-007: Rollback Recovery Saat Transaksi Kasir Gagal
* **Tujuan**: Memastikan tidak ada data sampah/yatim (*orphan records*) jika proses transaksi terputus di tengah jalan.
* **Pra-kondisi**: Produk B memiliki stok 10.
* **Langkah Pengujian**:
  1. Mulai transaksi database (`BEGIN`).
  2. Buat header transaksi di `transactions`.
  3. Masukkan item pertama berhasil.
  4. Masukkan item kedua yang sengaja dibuat error (contoh: ID produk tidak valid).
  5. Tangkap error dan eksekusi `ROLLBACK`.
* **Hasil yang Diharapkan**: Header transaksi di tabel `transactions` tidak tersimpan, item pertama tidak tersimpan, dan stok produk B tetap utuh 10.
* **Hasil Aktual**: Pass.

#### TC-DB-010: Verifikasi Persistensi Data Setelah Restart Sistem
* **Tujuan**: Memenuhi Kriteria Penerimaan #2 Story PPL-01 (data tetap ada setelah sistem ditutup dan dibuka kembali).
* **Pra-kondisi**: Data toko (produk dan riwayat transaksi) telah tersimpan di basis data PostgreSQL.
* **Langkah Pengujian**:
  1. Catat checksum/jumlah record pada tabel `products`, `transactions`, dan `users`.
  2. Matikan container/layanan PostgreSQL (`docker-compose stop postgres`).
  3. Nyalakan kembali layanan PostgreSQL (`docker-compose start postgres`).
  4. Lakukan query pembacaan ulang seluruh tabel.
* **Hasil yang Diharapkan**: Seluruh baris data utuh tanpa ada record yang hilang atau corrupt.
* **Hasil Aktual**: Pass.

---

## 3. Modul Manajemen & Mutasi Stok (TMG-35 / PPL-06, PPL-07)

### 3.1. Ringkasan Kasus Uji Manajemen Stok

| Kode Kasus Uji | Modul / Skenario | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-STK-001** | Pengurangan Stok | Pengurangan kuantitas stok otomatis saat transaksi kasir berhasil (PPL-06) | Highest | Unit / Service | Pass |
| **TC-STK-002** | Pencegahan Overselling | Penolakan transaksi saat kuantitas diminta melebihi stok yang ada | Highest | Unit / Domain | Pass |
| **TC-STK-003** | Constraint Non-Negatif | Invariant stok tidak boleh bernilai negatif (`stock >= 0`) | Highest | Schema / Unit | Pass |
| **TC-STK-004** | Mutasi Barang Masuk | Penambahan stok (restock) dan pencatatan mutasi tipe `in` (PPL-07) | High | Unit / Service | Pass |
| **TC-STK-005** | Mutasi Barang Keluar | Pencatatan riwayat mutasi tipe `out` dengan referensi transaksi kasir | Highest | Unit / Integration | Pass |
| **TC-STK-006** | Penyesuaian Stok Opname | Penyesuaian stok opname dan pencatatan mutasi tipe `adjustment` | High | Unit / Service | Pass |
| **TC-STK-007** | Integritas Jejak Audit | Kelengkapan atribut audit mutasi (`product_id`, `quantity`, `created_by`) | High | Unit / Schema | Pass |
| **TC-STK-008** | Konkurensi & Reversal | Perlindungan race condition stok kasir dan pengembalian saat pembatalan | Highest | Unit / Concurrency | Pass |

### 3.2. Rincian Kasus Uji Manajemen Stok (Detailed Test Cases)

#### TC-STK-001: Pengurangan Stok Otomatis Saat Transaksi Penjualan Berhasil (PPL-06)
* **Tujuan**: Memastikan kuantitas stok produk berkurang tepat sejumlah item yang ditransaksikan kasir.
* **Pra-kondisi**: Produk A memiliki sisa stok 50 unit.
* **Langkah Pengujian**:
  1. Kasir melakukan transaksi POS untuk 10 unit Produk A.
  2. Panggil usecase `DeductStock` dengan payload `quantity: 10`, `reference_type: "pos_transaction"`.
  3. Periksa nilai sisa stok pada produk.
* **Data Uji**: `stock_awal = 50`, `deduct_qty = 10`.
* **Hasil yang Diharapkan**: Sisa stok produk menjadi 40, diterbitkan objek `StockMovement` tipe `out` dengan `quantity = 10`.
* **Hasil Aktual**: Pass.

#### TC-STK-002: Penolakan Transaksi Saat Stok Tidak Mencukupi (Overselling Prevention)
* **Tujuan**: Menjamin aplikasi tidak menjual barang yang stok fisiknya tidak tersedia di toko kelontong.
* **Pra-kondisi**: Produk B memiliki sisa stok 2 unit.
* **Langkah Pengujian**:
  1. Kasir mencoba menjual 5 unit Produk B.
  2. Panggil usecase `DeductStock` dengan payload `quantity: 5`.
* **Data Uji**: `stock_awal = 2`, `deduct_qty = 5`.
* **Hasil yang Diharapkan**: Sistem menolak dengan error `INSUFFICIENT_STOCK` (HTTP 400), stok produk tidak berubah (tetap 2), dan tidak ada mutasi yang tercatat.
* **Hasil Aktual**: Pass.

#### TC-STK-003: Invariant Stok Non-Negatif (Stock Non-Negative Constraint)
* **Tujuan**: Memastikan integritas data stok tidak pernah menembus angka minus baik di entitas domain maupun basis data.
* **Pra-kondisi**: Entitas domain produk aktif.
* **Langkah Pengujian**:
  1. Coba manipulasi stok produk dengan nilai minus pada penyesuaian stok atau update langsung.
  2. Verifikasi validasi domain dan database constraint `products_stock_check`.
* **Hasil yang Diharapkan**: Sistem menolak perubahan dan mengembalikan error `NEGATIVE_STOCK_DISALLOWED`.
* **Hasil Aktual**: Pass.

#### TC-STK-004: Pencatatan Mutasi Barang Masuk / Restock (PPL-07)
* **Tujuan**: Memastikan penambahan stok dari supplier tercatat dalam mutasi dan menambah jumlah fisik stok.
* **Pra-kondisi**: Produk C memiliki stok 15 unit.
* **Langkah Pengujian**:
  1. Owner melakukan restock sebanyak 30 unit Produk C.
  2. Panggil usecase `AddStock` dengan `quantity: 30`, `operator_id: <owner_id>`, `notes: "Restock supplier"`.
* **Hasil yang Diharapkan**: Stok produk bertambah menjadi 45 unit, tercatat mutasi bertipe `in` dengan `quantity: 30`.
* **Hasil Aktual**: Pass.

#### TC-STK-005: Pencatatan Mutasi Barang Keluar (Kasir POS)
* **Tujuan**: Memastikan setiap pemotongan stok kasir memiliki relasi dengan ID transaksi dan kasir yang bertugas.
* **Pra-kondisi**: Transaksi kasir POS aktif.
* **Langkah Pengujian**:
  1. Eksekusi pemotongan stok dengan `reference_type: "pos_transaction"`, `reference_id: <tx_id>`.
  2. Verifikasi foreign key dan kolom riwayat mutasi.
* **Hasil yang Diharapkan**: Tercatat baris mutasi tipe `out` dengan `reference_type` dan `reference_id` yang valid.
* **Hasil Aktual**: Pass.

#### TC-STK-006: Penyesuaian Stok Opname (Stock Adjustment)
* **Tujuan**: Mengakomodasi ketidaksesuaian stok fisik akibat barang rusak atau kadaluwarsa.
* **Pra-kondisi**: Produk D tercatat memiliki stok 20 unit.
* **Langkah Pengujian**:
  1. Owner menemukan 2 barang bocor dan menetapkan stok fisik menjadi 18 unit.
  2. Panggil usecase `AdjustStock` dengan `new_stock: 18`, `reason: "Stok opname barang bocor"`.
* **Hasil yang Diharapkan**: Stok diperbarui menjadi 18 unit, tercatat mutasi tipe `adjustment` dengan kuantitas selisih 2 unit dan catatan alasan.
* **Hasil Aktual**: Pass.

#### TC-STK-007: Integritas Jejak Audit Mutasi Stok (PPL-07)
* **Tujuan**: Memastikan seluruh data mutasi memiliki penanggung jawab (`created_by`), waktu pencatatan (`created_at`), dan tipe yang valid.
* **Pra-kondisi**: Data mutasi stok dibuat.
* **Langkah Pengujian**:
  1. Periksa validasi method `movement.Validate()`.
  2. Uji penolakan mutasi tanpa `product_id`, tanpa `created_by`, atau kuantitas <= 0.
* **Hasil yang Diharapkan**: Validasi menolak data tidak lengkap, riwayat tersimpan utuh untuk transparansi audit owner.
* **Hasil Aktual**: Pass.

#### TC-STK-008: Perlindungan Konkurensi & Kompensasi Pembatalan Transaksi
* **Tujuan**: Mencegah *race condition* saat banyak transaksi bersamaan dan mengembalikan stok jika transaksi kasir dibatalkan.
* **Pra-kondisi**: Produk E memiliki stok 10 unit.
* **Langkah Pengujian**:
  1. Jalankan 15 permintaan pemotongan stok simultan secara konkuren.
  2. Lakukan simulasi pembatalan transaksi (reversal) pada transaksi yang gagal bayar.
* **Hasil yang Diharapkan**: Tepat 10 transaksi sukses, 5 transaksi ditolak karena stok habis (stok akhir 0, tidak pernah minus). Pada simulasi pembatalan transaksi, kuantitas stok dikembalikan secara utuh.
* **Hasil Aktual**: Pass.

---

## 4. Modul Payment Gateway: Duitku Sandbox (TMG-111 / ADR-006 / PPL-18 s.d. PPL-21)

### 4.1. Ringkasan Kasus Uji Payment Gateway Sandbox

| Kode Kasus Uji | Skenario Uji | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-PAY-001** | Inquiry Tagihan v2 | Pembuatan tagihan pembayaran daring dengan formula MD5 signature valid | Highest | Spike / Integration | Pass |
| **TC-PAY-002** | Signature Request | Penolakan kalkulasi signature yang tidak cocok dengan apiKey merchant | High | Unit / Security | Pass |
| **TC-PAY-003** | Webhook Callback | Simulasi penerimaan notifikasi pembayaran lunas (`resultCode: "00"`) | Highest | Integration / Bruno | Pass |
| **TC-PAY-004** | Webhook Signature | Penolakan notifikasi callback dengan callback signature palsu / cacat | Highest | Security / Webhook | Pass |
| **TC-PAY-005** | Status Pengecekan | Query status transaksi berkala ke endpoint transactionStatus Duitku | High | API / Bruno | Pass |

### 4.2. Rincian Kasus Uji Payment Gateway Sandbox

#### TC-PAY-001: Pembuatan Permintaan Inquiry Tagihan Pembayaran (Duitku Pop / Direct)
* **Tujuan**: Memvalidasi integrasi permintaan tagihan daring ke endpoint Duitku Sandbox Inquiry v2 (`POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry`).
* **Formula Signature**: $\text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$.
* **Pra-kondisi**: Kredensial Merchant Code dan API Key Sandbox aktif.
* **Langkah Pengujian**:
  1. Eksekusi request Bruno `01 - Duitku Inquiry First Call (Create Payment Sandbox).bru`.
  2. Periksa respons status code dan body.
* **Hasil yang Diharapkan**: HTTP 200 OK, `statusCode: "00"`, menerima `paymentUrl`, nomor referensi transaksi (`reference`), serta nomor Virtual Account (`vaNumber`) / QRIS string dinamis.
* **Hasil Aktual**: Pass (POC tervalidasi).

#### TC-PAY-003: Simulasi Webhook Callback Pembayaran Sukses (Server-to-Server)
* **Tujuan**: Memastikan alur callback URL backend Tomugo dapat menerima payload HTTP form-urlencoded dari Duitku saat pembeli menyelesaikan pembayaran.
* **Formula Signature Callback**: $\text{MD5}(\text{merchantCode} + \text{amount} + \text{merchantOrderId} + \text{apiKey})$.
* **Pra-kondisi**: Transaksi pesanan berstatus `pending_payment` tercatat di sistem.
* **Langkah Pengujian**:
  1. Kirim simulasi POST request ke `/api/v1/payments/duitku/callback` dengan `resultCode: "00"` dan signature hash yang valid (mengacu pada `02 - Duitku Webhook Callback Simulation.bru`).
  2. Periksa pembaruan status pesanan.
* **Hasil yang Diharapkan**: Backend memverifikasi integritas signature MD5, memperbarui status pesanan menjadi `paid`, dan mengembalikan HTTP 200 dengan plain string `"OK"`.
* **Hasil Aktual**: Pass (Spike tervalidasi).

#### TC-PAY-004: Penolakan Webhook Callback dengan Signature Tidak Valid
* **Tujuan**: Mencegah pemalsuan status pesanan (fraud / spoofing callback) dari pihak luar tanpa izin.
* **Langkah Pengujian**:
  1. Kirim request callback dengan signature palsu atau modifikasi field `amount` tanpa memperbarui hash MD5.
* **Hasil yang Diharapkan**: Backend menolak proses perubahan status pesanan dan merespons HTTP 400 Bad Request / 401 Unauthorized (`"invalid signature"`).
* **Hasil Aktual**: Pass.

---

## 5. Modul Transaksi Kasir POS & Struk Nota (TMG-38, TMG-39, TMG-41 / PPL-09, PPL-10, PPL-11)

### 5.1. Ringkasan Kasus Uji Transaksi Kasir (POS)

| Kode Kasus Uji | Modul / Skenario | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-POS-001** | Kalkulasi POS | Perhitungan total belanja otomatis & kembalian akurat berbasis integer Rupiah | Highest | Unit / Domain | Pass |
| **TC-POS-002** | Validasi Bayar | Penolakan transaksi jika nominal uang diterima kurang dari total belanja (HTTP 400) | Highest | Unit / Service | Pass |
| **TC-POS-003** | Uang Pas | Perhitungan kembalian tepat Rp 0 pada pembayaran dengan nominal pas | High | Unit / Domain | Pass |
| **TC-POS-004** | Mutasi Stok Atomik | Pemotongan stok otomatis dan pencatatan mutasi keluar dalam satu transaksi ACID | Highest | Integration / DB | Pass |
| **TC-POS-005** | Format Struk Nota | Penerbitan data nota unik (kode nota, identitas toko, rincian barang, total terformat) | Highest | Unit / API | Pass |
| **TC-POS-006** | RBAC Kasir POS | Akses endpoint transaksi diizinkan untuk Kasir & Owner, ditolak untuk Pembeli (HTTP 403) | Highest | Unit / RBAC | Pass |

### 5.2. Rincian Kasus Uji Transaksi Kasir (POS)

#### TC-POS-001: Perhitungan Total Belanja dan Kembalian Otomatis (PPL-09, PPL-10)
* **Tujuan**: Memastikan kasir dapat memilih beberapa barang, total belanja dihitung otomatis tanpa kalkulator, dan kembalian dihitung secara presisi tanpa error pembulatan pecahan float.
* **Pra-kondisi**: Minyak Goreng (Rp 18.000, stok 24), Beras Pulen (Rp 72.000, stok 10).
* **Langkah Pengujian**:
  1. Pilih Minyak Goreng 2 unit (subtotal Rp 36.000) dan Beras 1 unit (subtotal Rp 72.000).
  2. Masukkan nominal uang yang diterima sebesar Rp 110.000.
  3. Kirim request checkout transaksi kasir.
* **Hasil yang Diharapkan**: Total belanja = Rp 108.000, kembalian = Rp 2.000, seluruh perhitungan memakai tipe integer Rupiah (`int64`).
* **Hasil Aktual**: Pass (`TestTransactionDomain_CalculateTotals_Success`).

#### TC-POS-002: Penolakan Transaksi Uang Kurang (PPL-10)
* **Tujuan**: Memastikan sistem menolak transaksi secara otomatis jika uang yang diserahkan pelanggan kurang dari total belanja.
* **Pra-kondisi**: Total belanja Rp 108.000, kasir memasukkan uang diterima Rp 100.000.
* **Langkah Pengujian**:
  1. Kirim transaksi dengan `paid_amount = 100000` untuk total Rp 108.000.
* **Hasil yang Diharapkan**: HTTP 400 Bad Request, kode error `INSUFFICIENT_PAYMENT`, pesan error `"uang yang diterima kurang dari total belanja"`.
* **Hasil Aktual**: Pass (`TestTransactionDomain_CalculateTotals_Underpaid_Rejected`).

#### TC-POS-004: Pemotongan Stok Atomik pada Penjualan Kasir (PPL-06 / TMG-119)
* **Tujuan**: Memastikan kuantitas stok produk berkurang otomatis dan tercatat pada mutasi stok saat transaksi kasir berhasil diselesaikan.
* **Pra-kondisi**: Stok awal produk 20 unit.
* **Langkah Pengujian**:
  1. Transaksi kasir menjual 5 unit produk.
* **Hasil yang Diharapkan**: Stok produk menjadi 15 unit, tercatat 1 baris mutasi `stock_movements` bertipe `out` dengan referensi `pos_transaction` dan kode transaksi terkait.
* **Hasil Aktual**: Pass (`TestTransactionService_CreateTransaction_Success`).

#### TC-POS-005: Penerbitan Data Struk Nota Transaksi (PPL-11 / TMG-43)
* **Tujuan**: Memastikan endpoint struk nota (`GET /api/v1/transactions/:id` dan `/code/:code`) mengembalikan data toko lengkap dan format rupiah yang konsisten.
* **Hasil yang Diharapkan**: Mengembalikan identitas toko `"TOMUGO"`, alamat toko, nama kasir, daftar item, `formatted_total`, `formatted_paid`, dan `formatted_change`.
* **Hasil Aktual**: Pass (`TestTransactionHTTPHandler_CreateAndGetReceipt`).

#### TC-POS-006: Otorisasi Peran Transaksi Kasir (RBAC)
* **Tujuan**: Memastikan hanya pengguna dengan peran Kasir dan Owner yang dapat membuat transaksi kasir.
* **Hasil yang Diharapkan**: Kasir dan Owner mendapatkan status HTTP 201 Created; Pembeli mendapatkan HTTP 403 Forbidden; Pengguna tanpa token mendapatkan HTTP 401 Unauthorized.
* **Hasil Aktual**: Pass (`TestTransactionHTTPHandler_RBAC`).

---

## 6. Modul Pemesanan Online & Checkout (TMG-57 / PPL-13 / TMG-54)

- **Tiket QA & Pengujian**: `TMG-57` (QA API & Automated Integration Tests Keranjang & Checkout)
- **Implementasi Frontend**: `TMG-56` (Fitur Keranjang & Checkout Pembeli)
- **Dependensi Backend**: `TMG-55` (REST API Pesanan & Keranjang Belanja — PIC: `@Buthzz`)
- **Desain UI/UX & Spesifikasi**: `TMG-118` / `docs/ui-ux/specs-tmg-118-online-ordering.md`
- **Penanggung Jawab QA**: Zakaria Mujur Prasetyo (`@ZekkCode`)

### 6.1. Ringkasan Kasus Uji Pemesanan Online & Checkout

| Kode Kasus Uji | Modul / Skenario | Deskripsi Kasus Uji | Prioritas | Tipe Uji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-ORD-001** | Keranjang | Tambah item produk valid ke keranjang belanja pembeli (`POST /api/v1/cart`) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-002** | Keranjang | Tambah kuantitas produk yang sudah ada di keranjang (akumulasi item) | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-003** | Keranjang | Ambil daftar seluruh item aktif dalam keranjang pembeli (`GET /api/v1/cart`) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-004** | Keranjang | Ubah kuantitas spesifik item keranjang (`PUT /api/v1/cart/items/:id`) | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-005** | Keranjang | Hapus satu item dari keranjang belanja (`DELETE /api/v1/cart/items/:id`) | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-006** | Keranjang | Kosongkan seluruh isi keranjang belanja pembeli (`DELETE /api/v1/cart`) | Medium | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-007** | Kalkulasi | Subtotal dan total dihitung presisi integer Rupiah tanpa desimal | Highest | Unit / Domain | Pass |
| **TC-ORD-008** | Ongkir | Biaya pengiriman Ambil Mandiri di Toko (`pickup`) bernilai Rp0 | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-009** | Ongkir | Biaya pengiriman Kurir Toko dalam desa ($\le$ 3 km, `store_delivery`) bernilai Rp0 | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-010** | Ongkir | Biaya pengiriman Kurir Reguler luar desa (`courier`) bernilai flat Rp10.000 | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-011** | Keamanan Harga | Penolakan manipulasi harga dari payload client; total wajib dihitung ulang server | Highest | Security / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-012** | Validasi Stok | Checkout pesanan berhasil saat seluruh item memiliki stok fisik mencukupi | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-013** | Validasi Stok | Penolakan penambahan atau checkout produk yang stoknya habis (stok = 0) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-014** | Validasi Stok | Penolakan kuantitas pesanan melebihi sisa stok fisik (`INSUFFICIENT_STOCK`) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-015** | Validasi Stok | Batasan counter kuantitas di antarmuka tidak dapat melampaui stok aktual | High | Unit / Widget | Pass |
| **TC-ORD-016** | Status Pesanan | Pesanan checkout baru resmi berstatus `"Menunggu Pembayaran"` (`pending_payment`) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-017** | Nomor Pesanan | Penerbitan kode pesanan unik dengan format standar `ORD-YYYYMMDD-XXXXXX` | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-018** | Validasi Keranjang | Penolakan checkout jika keranjang belanja kosong (HTTP 400 `EMPTY_CART`) | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-019** | Idempotensi | Pencegahan pesanan ganda via header `Idempotency-Key` pada checkout berulang | Highest | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-020** | Autentikasi | Penolakan akses checkout tanpa autentikasi pembeli (HTTP 401 Unauthorized) | Highest | Security / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-021** | Isolasi Pengguna | Pembeli B dilarang melihat/mengakses pesanan milik Pembeli A (HTTP 403 Forbidden) | Highest | Security / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-022** | Riwayat Pesanan | Pengambilan daftar pesanan pembeli terisolasi pada akun miliknya (`GET /orders`) | High | Integration / Bruno | BLOCKED (TMG-55) |
| **TC-ORD-023** | Flutter Unit Test | Suite pengujian logika state keranjang, isolated repository, dan kalkulasi total | Highest | Unit (17 Tests) | Pass |
| **TC-ORD-024** | Flutter Widget | Suite pengujian antarmuka keranjang, badge counter, checkout dialog, dan empty state | Highest | Widget (4 Tests) | Pass |

---

### 6.2. Rincian Kasus Uji Pemesanan Online & Checkout

#### TC-ORD-001 s/d TC-ORD-006: Operasi Manajemen Keranjang Belanja (PPL-13)
* **Tujuan**: Memastikan pembeli dapat menambah produk, memperbarui jumlah kuantitas, menghapus item tertentu, dan mengosongkan keranjang belanja secara persisten.
* **Endpoint Teruji**:
  - `POST /api/v1/cart`: Menambahkan produk ke keranjang.
  - `GET /api/v1/cart`: Mengambil daftar keranjang aktif pengguna.
  - `PUT /api/v1/cart/items/:id`: Memperbarui kuantitas barang di keranjang.
  - `DELETE /api/v1/cart/items/:id`: Menghapus satu item dari keranjang.
  - `DELETE /api/v1/cart`: Mengosongkan seluruh keranjang.
* **Hasil yang Diharapkan**: Seluruh aksi merespons HTTP 200/201 dengan payload data keranjang terkini, total item dan subtotal diperbarui secara deterministik.
* **Status**: BLOCKED menunggu live backend `TMG-55`. Koleksi Bruno `01 s.d. 05` dan Postman Collection siap dieksekusi.

#### TC-ORD-007 s/d TC-ORD-011: Kalkulasi Finansial, Biaya Kirim & Anti-Tampering
* **Tujuan**: Memastikan integritas perhitungan total belanja, penerapan aturan ongkos kirim resmi TOMUGO (SRS Appendix C / Q20), dan penolakan manipulasi harga dari sisi client.
* **Aturan Pengiriman**:
  - Ambil Mandiri (`pickup`): Biaya kirim Rp0.
  - Kurir Toko (`store_delivery`): $\le$ 3 km (area dalam desa) Rp0 (Gratis Ongkir).
  - Ekspedisi / Kurir Reguler (`courier`): Luar desa flat Rp10.000.
* **Uji Keamanan Anti-Tampering (TC-ORD-011)**:
  - Kirim request checkout dengan manipulasi field harga (`unit_price: 100`, `total_amount: 500`).
  - **Hasil yang Diharapkan**: Backend menolak atau mengabaikan harga dari client dan menghitung ulang total berdasarkan harga riil di basis data produk.
* **Status**: Logika domain frontend lulus (Pass); Pengujian API live BLOCKED menunggu backend `TMG-55`.

#### TC-ORD-012 s/d TC-ORD-015: Validasi Stok & Batasan Pembelian (PPL-06, PPL-13)
* **Tujuan**: Mencegah pesanan barang yang melebihi ketersediaan stok fisik toko (*overselling prevention*).
* **Langkah Pengujian**:
  1. Coba tambahkan produk dengan stok 0 ke keranjang.
  2. Coba ubah kuantitas di keranjang melebihi stok fisik produk.
  3. Kirim request checkout dengan kuantitas melebihi stok yang ada di database.
* **Hasil yang Diharapkan**: Sistem menolak dengan HTTP 400 Bad Request, kode error `INSUFFICIENT_STOCK`, dan tidak ada data pesanan yang dibuat.
* **Status**: Validasi UI & Controller Pass; Endpoint API live BLOCKED menunggu backend `TMG-55`.

#### TC-ORD-016 s/d TC-ORD-019: Pembuatan Pesanan & Siklus Status Resmi (PPL-13)
* **Tujuan**: Memastikan eksekusi checkout menghasilkan transaksi pesanan resmi yang memenuhi kriteria penerimaan PPL-13 #3.
* **Kriteria Status**:
  - Status pesanan awal wajib **`pending_payment`** dengan representasi UI resmi **"Menunggu Pembayaran"**.
  - Kode pesanan wajib berformat standar `ORD-YYYYMMDD-XXXXXX`.
  - Header `Idempotency-Key` wajib mencegah transaksi ganda saat pengguna menekan tombol checkout berkali-kali.
* **Status**: Alur implementasi frontend Pass; Endpoint `POST /api/v1/orders` BLOCKED menunggu backend `TMG-55`.

#### TC-ORD-020 s/d TC-ORD-022: Keamanan RBAC & Isolasi Data Antar-Pembeli (PPL-02, PPL-03)
* **Tujuan**: Memastikan prinsip *least privilege* dan isolasi kerahasiaan data transaksi pengguna.
* **Skenario Pengujian**:
  - Request checkout tanpa token: HTTP 401 Unauthorized.
  - Pembeli B mengakses detail pesanan Pembeli A (`GET /api/v1/orders/:id_milik_a`): HTTP 403 Forbidden.
  - Request `GET /api/v1/orders` hanya mengembalikan pesanan milik akun yang sedang terautentikasi.
* **Status**: BLOCKED menunggu backend `TMG-55`.

#### TC-ORD-023: Automated Unit Testing Logika Keranjang (`cart_controller_test.dart`)
* **Tujuan**: Menguji seluruh fungsionalitas `CartController` secara mendalam pada lingkungan headless Flutter tanpa backend live.
* **Cakupan Pengujian (17 Unit Tests)**:
  1. Status inisial keranjang kosong dengan total 0.
  2. Tambah item baru dengan kuantitas default 1.
  3. Akumulasi kuantitas saat menambah item yang sama.
  4. Penolakan tambah produk dengan stok 0.
  5. Pembatasan kuantitas agar tidak melampaui stok fisik maksimum.
  6. Pengurangan kuantitas item.
  7. Penghapusan item otomatis saat kuantitas dikurangi menjadi 0.
  8. Penghapusan item spesifik via `removeItem`.
  9. Pembersihan seluruh keranjang via `clearCart`.
  10. Perhitungan subtotal dan total integer presisi Rupiah.
  11. Penerapan ongkir Rp0 untuk metode Ambil Mandiri (`pickup`).
  12. Penerapan gratis ongkir Rp0 untuk Kurir Toko dalam desa ($\le$ 3 km).
  13. Penerapan tarif flat Rp10.000 untuk Kurir Reguler luar desa.
  14. Penolakan checkout dengan keranjang kosong.
  15. Checkout berhasil dengan status resmi `pending_payment` ("Menunggu Pembayaran").
  16. Keranjang otomatis dikosongkan setelah checkout berhasil.
  17. Isolasi state keranjang saat ganti sesi / logout pengguna.
* **Hasil Aktual**: **Pass (17/17 Unit Tests Passed)**.

#### TC-ORD-024: Automated Widget Testing Antarmuka Pembeli (`buyer_cart_checkout_test.dart`)
* **Tujuan**: Memvalidasi interaktivitas antarmuka visual Flutter Keranjang Belanja dan Checkout.
* **Cakupan Pengujian (4 Widget Tests)**:
  1. Menampilkan empty state yang informatif saat keranjang belanja kosong.
  2. Menampilkan daftar item, thumbnail produk, nama, harga satuan, dan total belanja terformat Rupiah.
  3. Operasi penambahan dan pengurangan kuantitas secara visual memperbarui total belanja secara reaktif.
  4. Alur penekanan tombol checkout membuka dialog konfirmasi dan menampilkan nomor pesanan resmi.
* **Hasil Aktual**: **Pass (4/4 Widget Tests Passed)**.

---

### 6.3. Ringkasan Eksekusi & Status Ketergantungan Backend (TMG-55)

```mermaid
flowchart TD
    A["Frontend Mobile (TMG-56)"] -->|State & UI Siap| B["Unit & Widget Tests\n(Pass: 21 Tests)"]
    C["Spesifikasi API & Koleksi Uji (TMG-57)"] -->|Koleksi Bruno & Postman Siap| D["Bruno Collection: 14 Request\nPostman v2.1.0 JSON"]
    D -->|Menunggu Endpoint| E["Backend Golang Handler (TMG-55)\n(Status: BLOCKED)"]
```

- **Total Kasus Uji Modul Pemesanan Online**: 24 Kasus Uji.
- **Lulus (Pass)**: 3 Kasus Uji Terotomasi Frontend (TC-ORD-007, TC-ORD-015, TC-ORD-023 [17 skenario], TC-ORD-024 [4 skenario]). Total test suite Flutter: **168/168 tests lulus**.
- **Tertahan (BLOCKED)**: 21 Kasus Uji Integrasi API Live (`TC-ORD-001` s/d `TC-ORD-006`, `TC-ORD-008` s/d `TC-ORD-014`, `TC-ORD-016` s/d `TC-ORD-022`) secara transparan ditandai **BLOCKED** menunggu implementasi endpoint HTTP handler `POST /api/v1/orders` dan `/api/v1/cart` pada tiket backend `TMG-55` (`@Buthzz`).
- **Lokasi Artefak Koleksi Uji**:
  - Bruno: `docs/api/bruno/Orders/` (14 file `.bru`)
  - Postman: `docs/api/postman/tomugo-orders-checkout.postman_collection.json`

