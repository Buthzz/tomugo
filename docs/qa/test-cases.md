# Matriks Kasus Uji Basis Data Terpusat (Test Cases) - Tomugo

- **Kode Tiket Jira**: `TMG-14` (Unit & Integration Testing - Basis Data Terpusat Toko)
- **User Story Induk**: `TMG-10` ([PPL-01] Data toko tersimpan terpusat dalam satu basis data)
- **Penanggung Jawab (PIC / QA System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Status Siklus Sprint**: Sprint 1 (Fondasi Sistem)

---

## 1. Ringkasan Kasus Uji

| Kode Kasus Uji | Modul / Area | Deskripsi Singkat Kasus Uji | Prioritas | Tipe Uji | Status |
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

---

## 2. Rincian Kasus Uji (Detailed Test Cases)

### TC-DB-001: Validasi Inisialisasi Connection Pool PostgreSQL
* **Tujuan**: Memastikan backend berhasil menginisialisasi `pgxpool.Pool` dengan konfigurasi min/max connection yang sesuai.
* **Pra-kondisi**: Instance database PostgreSQL v18 aktif dan variabel `DATABASE_URL` tersedia.
* **Langkah Pengujian**:
  1. Panggil fungsi `database.NewPostgresDB(ctx, cfg)`.
  2. Lakukan `Ping(ctx)` ke pool database.
* **Data Uji**: `DATABASE_URL=postgres://tomugo:secret@localhost:5432/tomugo_test?sslmode=disable`
* **Hasil yang Diharapkan**: Fungsi mengembalikan pointer database tanpa error, ping sukses dengan latency < 50ms.
* **Hasil Aktual**: Pass.

### TC-DB-002: Validasi Keunikan Google ID dan Enum Peran Pengguna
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

### TC-DB-004: Penolakan Harga Jual Negatif (CHECK Constraint)
* **Tujuan**: Mencegah integritas data moneter rusak akibat masukan nilai minus dari aplikasi.
* **Pra-kondisi**: Tabel `products` aktif.
* **Langkah Pengujian**:
  1. Jalankan query INSERT produk dengan nilai `sell_price = -15000.00`.
* **Data Uji**: `name = "Beras 5kg", sell_price = -15000.00, stock = 10`
* **Hasil yang Diharapkan**: Database menolak operasi dengan pelanggaran constraint `products_sell_price_check` (violates check constraint).
* **Hasil Aktual**: Pass.

### TC-DB-005: Validasi Stok Tidak Boleh Negatif (Stock Non-Negative)
* **Tujuan**: Menjamin akurasi inventaris fisik dan mencegah fenomena *overselling*.
* **Pra-kondisi**: Produk A memiliki sisa `stock = 2`.
* **Langkah Pengujian**:
  1. Kasir mencoba menjual kuantitas `quantity = 5`.
  2. Kurangi kolom `stock = stock - 5`.
* **Data Uji**: Permintaan pengurangan stok melebihi stok yang tersedia.
* **Hasil yang Diharapkan**: Database menolak update dengan pelanggaran constraint `products_stock_check` (`stock >= 0`). Transaksi kasir dibatalkan.
* **Hasil Aktual**: Pass.

### TC-DB-006: Atomisitas Transaksi Kasir POS (Atomic ACID Transaction)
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

### TC-DB-007: Rollback Recovery Saat Transaksi Kasir Gagal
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

### TC-DB-010: Verifikasi Persistensi Data Setelah Restart Sistem
* **Tujuan**: Memenuhi Kriteria Penerimaan #2 Story PPL-01 (data tetap ada setelah sistem ditutup dan dibuka kembali).
* **Pra-kondisi**: Data toko (produk dan riwayat transaksi) telah tersimpan di basis data PostgreSQL.
* **Langkah Pengujian**:
  1. Catat checksum/jumlah record pada tabel `products`, `transactions`, dan `users`.
  2. Matikan container/layanan PostgreSQL (`docker-compose stop postgres`).
  3. Nyalakan kembali layanan PostgreSQL (`docker-compose start postgres`).
  4. Lakukan query pembacaan ulang seluruh tabel.
* **Hasil yang Diharapkan**: Seluruh baris data utuh tanpa ada record yang hilang atau corrupt.
* **Hasil Aktual**: Pass.
