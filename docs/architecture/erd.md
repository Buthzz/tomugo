# Entity Relationship Diagram (ERD) - TOMUGO (Toko Muttoyah Go)

Dokumen ini memuat perancangan skema basis data relasional terpusat (**PostgreSQL v18**) untuk aplikasi **TOMUGO (Toko Muttoyah Go)**.

- **Kode Tiket Jira**: `TMG-11` (Desain / Rancangan Basis Data Terpusat Toko), `TMG-14` (Pengujian Basis Data), `TMG-80` (Skema Relasional POS & Ecommerce)
- **User Story Induk**: `TMG-10` ([TMG-14] Data toko tersimpan terpusat dalam satu basis data)
- **Penanggung Jawab (PIC / System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Backend & Database Engineer**: Muhammad Fajar Nugroho (`@mfajarninforutm`)
- **Status Siklus Sprint**: **Sprint 1 & Sprint 2 TELAH SELESAI (100% Done & Closed)**

> [!IMPORTANT]
> **Kebijakan Autentikasi Tunggal (Only Google OAuth)**:
> Sistem TOMUGO **hanya** mendukung autentikasi menggunakan **Google Sign-In**. Tidak ada pendaftaran atau login dengan username, password, atau metode lainnya. Seluruh akun diidentifikasi melalui `google_id` dan `email` resmi dari akun Google pengguna. Oleh karena itu, tabel `users` tidak menyimpan `password_hash` atau kredensial kata sandi lokal.

---

## 1. Diagram Relasi Entitas (ERD 9 Tabel Terpadu)

```mermaid
erDiagram
    store_settings {
        uuid id PK "gen_random_uuid()"
        varchar name "Nama resmi toko (TOMUGO)"
        text address "Alamat lengkap toko fisik"
        varchar phone "Nomor WhatsApp operasional"
        text logo_url "URL logo resmi di Cloudflare R2"
        boolean is_open "Status buka-tutup toko"
        timestamptz created_at "Waktu pembuatan"
        timestamptz updated_at "Waktu pembaruan"
    }

    users {
        uuid id PK "gen_random_uuid()"
        varchar google_id UK "Google Subject ID"
        varchar email UK "Email resmi Google"
        varchar name "Nama lengkap pengguna"
        text avatar_url "Foto profil Google"
        varchar phone "Nomor telepon WhatsApp"
        user_role role "pemilik | kasir | pembeli"
        boolean is_active "Status aktif akun"
        timestamptz created_at "Waktu pembuatan"
        timestamptz updated_at "Waktu pembaruan otomatis"
    }

    sessions {
        uuid id PK "gen_random_uuid()"
        uuid user_id FK "Referensi ke users.id"
        text refresh_token UK "Token acak 64-karakter"
        text user_agent "Informasi browser/perangkat"
        varchar ip_address "IP client"
        boolean is_revoked "Status pencabutan sesi"
        timestamptz expires_at "Waktu kadaluarsa sesi"
        timestamptz created_at "Waktu terbit sesi"
    }

    products {
        uuid id PK "gen_random_uuid()"
        varchar name "Nama produk barang"
        text description "Deskripsi produk"
        text image_url "URL gambar Cloudflare R2 (r2-tomugo.zenx.my.id)"
        numeric sell_price "Harga jual barang (15,2)"
        numeric buy_price "Harga beli/modal (15,2)"
        integer stock "Jumlah stok saat ini"
        integer min_stock "Batas minimum alert restock"
        varchar unit "Satuan (pcs, kg, pack)"
        boolean is_active "Status ketersediaan produk"
        uuid created_by FK "Referensi ke users.id"
        timestamptz created_at "Waktu pembuatan"
        timestamptz updated_at "Waktu pembaruan otomatis"
    }

    stock_movements {
        uuid id PK "gen_random_uuid()"
        uuid product_id FK "Referensi ke products.id"
        stock_movement_type type "in | out | adjustment"
        integer quantity "Jumlah pergerakan barang"
        varchar reference_type "pos_transaction | online_order | manual"
        uuid reference_id "ID referensi transaksi/pesanan"
        text notes "Catatan mutasi stok"
        uuid created_by FK "Referensi ke users.id"
        timestamptz created_at "Waktu pencatatan"
    }

    transactions {
        uuid id PK "gen_random_uuid()"
        varchar code UK "Nomor struk/transaksi unik"
        uuid cashier_id FK "Referensi ke users.id (kasir)"
        numeric total_amount "Total belanja integer Rupiah"
        numeric paid_amount "Nominal uang diterima integer Rupiah"
        numeric change_amount "Nominal kembalian integer Rupiah"
        payment_method payment_method "cash | qris | transfer | online"
        transaction_status status "pending | completed | cancelled"
        timestamptz created_at "Waktu transaksi"
        timestamptz updated_at "Waktu pembaruan"
    }

    transaction_items {
        uuid id PK "gen_random_uuid()"
        uuid transaction_id FK "Referensi ke transactions.id"
        uuid product_id FK "Referensi ke products.id"
        integer quantity "Jumlah produk dibeli"
        numeric unit_price "Harga satuan saat transaksi"
        numeric subtotal "Subtotal item (qty x harga)"
    }

    orders {
        uuid id PK "gen_random_uuid()"
        varchar order_number UK "Nomor pesanan online unik"
        uuid buyer_id FK "Referensi ke users.id (pembeli)"
        order_status status "pending_payment | paid | processing | shipped | delivered | cancelled"
        delivery_type delivery_type "pickup | store_delivery | courier"
        text shipping_address "Alamat pengantaran pembeli"
        numeric subtotal "Subtotal harga barang"
        numeric shipping_cost "Ongkos kirim (gratis radius 3km)"
        numeric total_amount "Total tagihan pesanan"
        varchar payment_method "Metode pembayaran online Duitku"
        varchar payment_ref "Referensi transaksi gateway Duitku"
        varchar tracking_id "ID pelacakan kurir"
        text notes "Catatan pesanan dari pembeli"
        timestamptz created_at "Waktu checkout pesanan"
        timestamptz updated_at "Waktu pembaruan pesanan"
    }

    order_items {
        uuid id PK "gen_random_uuid()"
        uuid order_id FK "Referensi ke orders.id"
        uuid product_id FK "Referensi ke products.id"
        integer quantity "Jumlah pesanan"
        numeric unit_price "Harga satuan saat checkout"
        numeric subtotal "Subtotal item pesanan"
    }

    users ||--o{ sessions : "memiliki sesi"
    users ||--o{ products : "mendaftarkan produk"
    users ||--o{ stock_movements : "mencatat mutasi stok"
    users ||--o{ transactions : "melayani transaksi kasir"
    users ||--o{ orders : "membuat pesanan online"

    products ||--o{ stock_movements : "mengalami mutasi stok"
    products ||--o{ transaction_items : "terdapat pada item transaksi"
    products ||--o{ order_items : "terdapat pada item pesanan"

    transactions ||--|{ transaction_items : "berisi item belanja"
    orders ||--|{ order_items : "berisi item pesanan"
```

---

## 2. Kamus Data & Spesifikasi Skema (Data Dictionary)

### 2.1. Tabel `store_settings`
Menyimpan profil identitas toko TOMUGO (Toko Muttoyah Go).
| Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | Pengenal unik baris pengaturan toko |
| `name` | `VARCHAR(255)` | `NOT NULL, DEFAULT 'TOMUGO (Toko Muttoyah Go)'` | Nama resmi toko |
| `address` | `TEXT` | `NOT NULL` | Alamat fisik toko kelontong |
| `phone` | `VARCHAR(20)` | `NOT NULL` | Kontak WhatsApp operasional toko |
| `logo_url` | `TEXT` | `NULL` | URL logo resmi pada bucket Cloudflare R2 |
| `is_open` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Status buka/tutup jam operasional toko |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu inisialisasi profil toko |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu pembaruan profil toko |

### 2.2. Tabel `users`
Menyimpan data seluruh pengguna aplikasi (Pemilik, Kasir, dan Pembeli).
| Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | Pengenal unik pengguna |
| `google_id` | `VARCHAR(255)` | `NOT NULL, UNIQUE` | Subject ID dari Google OAuth |
| `email` | `VARCHAR(255)` | `NOT NULL, UNIQUE` | Alamat email resmi akun Google |
| `name` | `VARCHAR(255)` | `NOT NULL` | Nama profil pengguna |
| `avatar_url` | `TEXT` | `NULL` | Tautan foto avatar pengguna dari Google |
| `phone` | `VARCHAR(20)` | `NULL` | Nomor WhatsApp / kontak telepon |
| `role` | `user_role` (ENUM) | `NOT NULL, DEFAULT 'pembeli'` | Peran pengguna (`pemilik`, `kasir`, `pembeli`) |
| `is_active` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Status keaktifan akun pengguna |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu pembuatan baris |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu pembaruan data (via trigger) |

### 2.3. Tabel `sessions`
Menyimpan refresh token dan riwayat sesi aktif untuk otorisasi JWT.
| Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID sesi unik |
| `user_id` | `UUID` | `NOT NULL, FK -> users(id) ON DELETE CASCADE` | ID pengguna pemilik sesi |
| `refresh_token` | `TEXT` | `NOT NULL, UNIQUE` | Hash/token acak otorisasi refresh 64-karakter |
| `user_agent` | `TEXT` | `NULL` | Informasi browser / model perangkat HP |
| `ip_address` | `VARCHAR(45)` | `NULL` | Alamat IPv4/IPv6 client |
| `is_revoked` | `BOOLEAN` | `NOT NULL, DEFAULT false` | Status pencabutan sesi (logout/blacklist) |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | Batas kedaluwarsa refresh token (7 hari) |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu login/penerbitan sesi |

### 2.4. Tabel `products`
Menyimpan katalog komoditas barang toko kelontong.
| Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID produk unik |
| `name` | `VARCHAR(255)` | `NOT NULL` | Nama barang |
| `description` | `TEXT` | `NULL` | Deskripsi detail barang |
| `image_url` | `TEXT` | `NULL` | URL publik gambar di Cloudflare R2 (`https://r2-tomugo.zenx.my.id/`) |
| `sell_price` | `NUMERIC(15,2)` | `NOT NULL, CHECK (sell_price >= 0)` | Harga jual barang ke pelanggan |
| `buy_price` | `NUMERIC(15,2)` | `NOT NULL, DEFAULT 0, CHECK (buy_price >= 0)` | Harga modal/kulakan barang |
| `stock` | `INTEGER` | `NOT NULL, DEFAULT 0, CHECK (stock >= 0)` | Kuantitas sisa stok fisik di toko |
| `min_stock` | `INTEGER` | `NOT NULL, DEFAULT 5, CHECK (min_stock >= 0)` | Batas peringatan restock barang rule-based |
| `unit` | `VARCHAR(50)` | `NOT NULL, DEFAULT 'pcs'` | Satuan fisik barang (pcs, kg, pack) |
| `is_active` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Status display / penjualan produk |
| `created_by` | `UUID` | `NULL, FK -> users(id) ON DELETE SET NULL` | Akun pemilik pencatat produk |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu registrasi produk |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu pembaruan produk |

### 2.5. Tabel `stock_movements`
Catatan mutasi stok untuk transparansi audit dan akurasi riwayat inventaris.
| Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID riwayat mutasi |
| `product_id` | `UUID` | `NOT NULL, FK -> products(id) ON DELETE CASCADE` | Produk yang mengalami perubahan stok |
| `type` | `stock_movement_type` | `NOT NULL` | Jenis mutasi (`in`, `out`, `adjustment`) |
| `quantity` | `INTEGER` | `NOT NULL, CHECK (quantity != 0)` | Jumlah selisih pergerakan stok |
| `reference_type` | `VARCHAR(50)` | `NULL` | Sumber mutasi (`pos_transaction`, `online_order`, `manual`) |
| `reference_id` | `UUID` | `NULL` | ID transaksi atau pesanan terkait |
| `notes` | `TEXT` | `NULL` | Alasan penyesuaian / keterangan mutasi |
| `created_by` | `UUID` | `NULL, FK -> users(id) ON DELETE SET NULL` | Operator pelaksana mutasi |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL, DEFAULT now()` | Waktu terjadinya mutasi |

### 2.6. Tabel `transactions` & `transaction_items`
Pencatatan kasir Point of Sale (POS) langsung di toko fisik.
| Tabel | Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- | :--- |
| `transactions` | `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID transaksi unik |
| `transactions` | `code` | `VARCHAR(64)` | `NOT NULL, UNIQUE` | Kode struk transaksi kasir (misal: `TRX-20261116-001`) |
| `transactions` | `cashier_id` | `UUID` | `NOT NULL, FK -> users(id)` | Kasir yang memproses transaksi |
| `transactions` | `total_amount` | `NUMERIC(15,2)` | `NOT NULL, CHECK (total_amount >= 0)` | Total tagihan belanja (integer Rupiah) |
| `transactions` | `paid_amount` | `NUMERIC(15,2)` | `NOT NULL, CHECK (paid_amount >= 0)` | Jumlah uang diterima (integer Rupiah) |
| `transactions` | `change_amount` | `NUMERIC(15,2)` | `NOT NULL, CHECK (change_amount >= 0)` | Nilai uang kembalian (integer Rupiah) |
| `transactions` | `payment_method`| `payment_method`| `NOT NULL, DEFAULT 'cash'` | Metode pembayaran kasir |
| `transactions` | `status` | `transaction_status` | `NOT NULL, DEFAULT 'completed'` | Status transaksi kasir |
| `transaction_items`| `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID baris item belanja |
| `transaction_items`| `transaction_id`| `UUID` | `NOT NULL, FK -> transactions(id) ON DELETE CASCADE` | ID induk transaksi |
| `transaction_items`| `product_id` | `UUID` | `NOT NULL, FK -> products(id)` | Produk yang dibeli |
| `transaction_items`| `quantity` | `INTEGER` | `NOT NULL, CHECK (quantity > 0)` | Kuantitas produk dibeli |
| `transaction_items`| `unit_price` | `NUMERIC(15,2)` | `NOT NULL, CHECK (unit_price >= 0)` | Harga satuan riil saat transaksi |
| `transaction_items`| `subtotal` | `NUMERIC(15,2)` | `NOT NULL, CHECK (subtotal >= 0)` | Total harga item (qty x harga satuan) |

### 2.7. Tabel `orders` & `order_items`
Pencatatan pesanan online oleh pembeli dari rumah / aplikasi seluler.
| Tabel | Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- | :--- |
| `orders` | `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID unik pesanan online |
| `order_number` | `VARCHAR(64)` | `NOT NULL, UNIQUE` | Kode referensi pesanan (misal: `ORD-20261116-001`) |
| `buyer_id` | `UUID` | `NOT NULL, FK -> users(id)` | Pembeli pembuat pesanan |
| `status` | `order_status` | `NOT NULL, DEFAULT 'pending_payment'` | Status alur proses pesanan |
| `delivery_type` | `delivery_type`| `NOT NULL, DEFAULT 'pickup'` | Tipe pengiriman (ambil di toko / antar kurir desa) |
| `shipping_address`| `TEXT` | `NULL` | Alamat pengantaran pembeli |
| `subtotal` | `NUMERIC(15,2)` | `NOT NULL, CHECK (subtotal >= 0)` | Subtotal harga produk |
| `shipping_cost`| `NUMERIC(15,2)` | `NOT NULL, DEFAULT 0` | Ongkos kirim pengantaran |
| `total_amount` | `NUMERIC(15,2)` | `NOT NULL, CHECK (total_amount >= 0)` | Total pembayaran pesanan online |
| `payment_method`| `VARCHAR(50)` | `NULL` | Metode pembayaran online Duitku (QRIS / VA) |
| `payment_ref` | `VARCHAR(100)` | `NULL` | Nomor referensi transaksi dari Duitku |
| `tracking_id` | `VARCHAR(100)` | `NULL` | Nomor resi pelacakan pengiriman |
| `notes` | `TEXT` | `NULL` | Catatan khusus pesanan dari pembeli |
| `order_items` | `id` | `UUID` | `PRIMARY KEY, DEFAULT gen_random_uuid()` | ID item pesanan |
| `order_items` | `order_id` | `UUID` | `NOT NULL, FK -> orders(id) ON DELETE CASCADE` | ID induk pesanan |
| `order_items` | `product_id` | `UUID` | `NOT NULL, FK -> products(id)` | Produk yang dipesan |
| `order_items` | `quantity` | `INTEGER` | `NOT NULL, CHECK (quantity > 0)` | Kuantitas item |
| `order_items` | `unit_price` | `NUMERIC(15,2)` | `NOT NULL, CHECK (unit_price >= 0)` | Harga satuan produk saat checkout |
| `order_items` | `subtotal` | `NUMERIC(15,2)` | `NOT NULL, CHECK (subtotal >= 0)` | Subtotal belanja per item |

---

## 3. Strategi Pengindeksan & Performa Basis Data

Untuk menjamin performa query tinggi pada pembacaan kasir dan dashboard pemilik, skema menerapkan indeks berikut:
1. **Pencarian Pengguna & Autentikasi**:
   - `idx_users_google_id`: B-Tree pada `users(google_id)` untuk login instan.
   - `idx_users_role`: B-Tree pada `users(role)` untuk filtering peran pengguna.
2. **Katalog & Inventaris Produk**:
   - `idx_products_is_active`: Indeks parsial untuk produk aktif pada katalog pembeli dan kasir.
   - `idx_products_stock_min`: Mempercepat query peringatan stok restock owner (`stock <= min_stock`).
3. **Pencarian Transaksi & Audit Mutasi**:
   - `idx_transactions_cashier_date`: Composite index `(cashier_id, created_at)` untuk laporan kasir harian.
   - `idx_stock_movements_product_date`: Composite index `(product_id, created_at DESC)` untuk riwayat kartu stok.
   - `idx_orders_buyer_status`: Composite index `(buyer_id, status)` untuk tab pesanan saya di aplikasi pembeli.

---

## 4. Matriks Pemenuhan Kriteria Penerimaan (Story TMG-14)

| Kriteria Penerimaan Story TMG-14 | Solusi Rancangan Skema Basis Data Terpusat | Status Verifikasi |
| :--- | :--- | :---: |
| **1. Data produk, stok, transaksi, dan pesanan tersimpan di satu basis data** | Seluruh tabel (`products`, `stock_movements`, `transactions`, `orders`) terhubung langsung dalam satu relasi PostgreSQL v18 terpusat tanpa sistem terpisah. | **Terpenuhi (Pass)** |
| **2. Data tetap ada setelah aplikasi ditutup dan dibuka kembali** | Menggunakan PostgreSQL v18 engine dengan volume persisten Docker, skema relasional ACID compliant, dan transaksi terisolasi. | **Terpenuhi (Pass)** |
| **3. Perubahan dari kasir dan pembeli langsung terlihat oleh owner** | Tabel transaksi kasir (`transactions`) dan pesanan pembeli (`orders`) berbagi referensi produk (`products`) yang sama secara *real-time* di satu basis data. | **Terpenuhi (Pass)** |
