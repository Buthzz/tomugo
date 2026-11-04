# Entity Relationship Diagram (ERD) - Tomugo

Dokumen ini memuat rancangan skema basis data relasional terpusat (**PostgreSQL v18**) untuk aplikasi **Tomugo (Toko Kelontong Modern)**.

> [!IMPORTANT]
> **Kebijakan Autentikasi Tunggal (Only Google OAuth)**:
> Sistem Tomugo **hanya** mendukung autentikasi menggunakan **Google Sign-In**. Tidak ada pendaftaran atau login dengan username, password, atau metode lainnya. Seluruh akun diidentifikasi melalui `google_id` dan `email` resmi dari akun Google pengguna. Oleh karena itu, tabel `users` tidak menyimpan `password_hash` atau kredensial kata sandi lokal.

---

## 1. Diagram Relasi Entitas (ERD)

```mermaid
erDiagram
    users {
        uuid id PK "gen_random_uuid()"
        varchar google_id UK "Google Subject ID"
        varchar email UK "Email resmi Google"
        varchar name "Nama lengkap pengguna"
        text avatar_url "Foto profil Google"
        varchar phone "Nomor telepon (opsional)"
        user_role role "owner | kasir | pembeli"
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
        text image_url "URL gambar Cloudflare R2"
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
        varchar reference_type "transaction | purchase | manual"
        uuid reference_id "ID referensi transaksi/pembelian"
        text notes "Catatan mutasi stok"
        uuid created_by FK "Referensi ke users.id"
        timestamptz created_at "Waktu pencatatan"
    }

    transactions {
        uuid id PK "gen_random_uuid()"
        varchar code UK "Nomor struk/transaksi unik"
        uuid cashier_id FK "Referensi ke users.id (kasir)"
        numeric total_amount "Total belanja (15,2)"
        numeric paid_amount "Nominal uang diterima (15,2)"
        numeric change_amount "Nominal kembalian (15,2)"
        payment_method payment_method "cash | online | qris | transfer"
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
        text shipping_address "Alamat pengantaran"
        numeric subtotal "Subtotal harga barang (15,2)"
        numeric shipping_cost "Ongkos kirim (15,2)"
        numeric total_amount "Total tagihan pesanan (15,2)"
        varchar payment_method "Metode pembayaran online"
        varchar payment_ref "Referensi gateway (Midtrans/Xendit)"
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

## 2. Deskripsi Modul & Best Practices

1. **Integritas Moneter**:
   - Seluruh nilai mata uang menggunakan tipe data `NUMERIC(15, 2)` (menghindari floating-point rounding error).
2. **Keamanan & Peran**:
   - Autentikasi **Only Google OAuth** menjamin tidak adanya kebocoran hash password di basis data.
   - Hak akses data dibedakan menggunakan tipe enum `user_role` (`owner`, `kasir`, `pembeli`).
3. **Penyimpanan Media**:
   - Gambar produk disimpan di **Cloudflare R2** (S3-compatible bucket) dan hanya menyimpan URL publik / CDN key di kolom `products.image_url`.
4. **Audit Mutasi Stok**:
   - Setiap pengurangan stok akibat transaksi kasir maupun pesanan online dicatat secara atomik pada tabel `stock_movements`.
