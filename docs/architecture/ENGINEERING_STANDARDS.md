# Standar Rekayasa & Integritas Arsitektur TOMUGO (Toko Muttoyah Go)

Dokumen ini mendefinisikan standar rekayasa perangkat lunak, integritas basis data, kepatuhan keamanan API, dan integrasi pihak ketiga untuk sistem **TOMUGO (Toko Muttoyah Go)**. Seluruh pengembang (Backend Golang & Frontend Flutter Mobile) wajib mematuhi panduan ini pada seluruh siklus pengembangan (Sprint 3 & Sprint 4).

---

## 1. Filosofi & Zero-Trust Architecture
1. **Zero-Trust Client Payload**: Backend adalah *single source of truth*. Klien mobile (Flutter) tidak dipercaya untuk kalkulasi harga, potongan, diskon, atau ongkos kirim.
2. **ACID Transactional Integrity**: Mutasi finansial, pergeseran stok, dan status pesanan wajib dilindungi oleh transaksi PostgreSQL atomik dengan row-level lock (`SELECT ... FOR UPDATE`).
3. **Defense-in-Depth Security**: Validasi ketat diterapkan pada seluruh pintu masuk: verifikasi signature MD5 webhook, proteksi IDOR berbasis JWT claims, dan pemisahan bucket media.

---

## 2. Database & Data Integrity (PostgreSQL)

### 2.1. Mata Uang & Kalkulasi Nilai Finansial
- **Larangan Tipe Data Pecahan**: Dilarang keras menggunakan tipe `FLOAT`, `DOUBLE PRECISION` di PostgreSQL maupun `float32`/`float64` di Golang untuk nilai uang.
- **Standar Tipe Data**:
  - Gunakan `BIGINT` untuk nominal Rupiah bulat di Golang dan PostgreSQL.
  - Atau gunakan `NUMERIC(15, 2)` pada skema PostgreSQL yang dipetakan menggunakan library `github.com/shopspring/decimal` di Golang jika membutuhkan presisi desimal.

### 2.2. Timestamp & Standarisasi Zona Waktu
- **Tipe Data Kolom**: Seluruh kolom waktu wajib menggunakan tipe `TIMESTAMPTZ` di PostgreSQL.
- **Zona Waktu Standar**: Standarisasi seluruh logika bisnis, kalkulasi kedaluwarsa invoice/pembayaran, dan jadwal operasional toko ke zona waktu **`Asia/Jakarta` (WIB / UTC+7)**.

### 2.3. Checkout Atomik & Anti-Overselling
- Seluruh alur checkout pesanan online maupun transaksi kasir POS wajib dieksekusi di dalam satu database transaction (`sql.Tx` / `pgx.Tx`).
- Kunci baris komoditas/produk yang dibeli menggunakan `SELECT ... FOR UPDATE` sebelum memverifikasi dan memotong kuantitas stok.
- Tegakkan integritas stok di tingkat tabel basis data dengan constraint:
  ```sql
  ALTER TABLE products ADD CONSTRAINT chk_products_stock_non_negative CHECK (stock >= 0);
  ```

### 2.4. Snapshot Historis Pesanan (Order Snapshots)
- Untuk mencegah distorsi riwayat pesanan ketika pemilik toko mengubah nama atau harga barang di masa depan, tabel `order_items` wajib menyimpan snapshot historis:
  - `product_name_snapshot` (VARCHAR)
  - `price_snapshot` (BIGINT / NUMERIC)
  - `weight_snapshot` (INTEGER dalam satuan gram)

### 2.5. Idempotensi & Integritas Transaksi
- Terapkan constraint `UNIQUE` pada kolom identitas idempotensi:
  - `orders.idempotency_key` (UUID/string sesi checkout dari Flutter).
  - `payment_transactions.provider_ref_id` (nomor referensi unik dari penyedia pembayaran).

### 2.6. Higienitas Query & Pool Koneksi
- **Context Awareness**: Selalu teruskan `ctx` (`context.Context`) ke seluruh pemanggilan database query (`QueryRow(ctx, ...)`, `Exec(ctx, ...)`).
- **Resource Management**: Wajib memanggil `defer rows.Close()` segera setelah pemanggilan `Query`.
- **Pencegahan N+1 Query**: Gunakan relasi `JOIN` atau klausa `ANY($1)` / batched queries.
- **Pagination**: Gunakan *cursor-based pagination* (berdasarkan `id` atau `created_at`) untuk dataset riwayat besar, hindari klausa `OFFSET` bernilai besar.
- **Connection Pool Tuning**: Konfigurasikan batas pool pada `pgxpool`:
  - `MaxOpenConns` / `MaxConns` (disesuaikan dengan kapasitas RAM server VPS).
  - `MaxIdleConns` / `MinConns`.
  - `ConnMaxLifetime` (misal 30–60 menit) dan `ConnMaxIdleTime` (misal 5–15 menit).

---

## 3. API Security & Flutter JSON Contract

### 3.1. Zero-Trust Payload
- Backend **TIDAK PERNAH** menerima field `price`, `discount`, `shipping_fee`, atau `total_amount` dari payload request Flutter saat checkout pesanan.
- Klien Flutter hanya mengirimkan:
  - ID produk (`product_id`)
  - Kuantitas item (`quantity`)
  - Koordinat tujuan (`latitude`, `longitude`)
  - Kode kurir opsi (`courier_code` / `service_code`)
- Backend Go menghitung seluruh subtotal, tarif ongkir (via Biteship/aturan toko), dan grand total secara mandiri dari database dan API logistik.

### 3.2. Proteksi IDOR (Insecure Direct Object References)
- Setiap query yang mengakses data milik pengguna (pesanan, alamat pengiriman, keranjang, file privat) **WAJIB** memfilter berdasarkan ID pengguna terautentikasi dari JWT claims:
  ```sql
  SELECT ... FROM orders WHERE id = $1 AND buyer_id = $2;
  ```
- Dilarang hanya mengandalkan path parameter `id` tanpa memvalidasi kepemilikan atau hak akses peran (RBAC).

### 3.3. Serialisasi JSON Ketat (Mencegah Crash Flutter)
- **Penamaan Field**: Seluruh struct Go request dan response wajib memiliki tag eksplisit `json:"snake_case"`.
- **Anti-Null Slices**: Selalu inisialisasi slice kosong dengan `make([]T, 0)` sebelum mengembalikan response JSON. Go akan menserialisasi array kosong menjadi `[]` bukan `null`. Hal ini mencegah crash `TypeError: null is not a subtype of type List` pada aplikasi Flutter.

### 3.4. Safe Error Handling & Observabilitas
- **Penyembunyian Error Internal**: Dilarang membocorkan raw SQL error atau stack trace internal (`err.Error()`) ke klien HTTP.
- **Standar Envelope Error**: Respons kesalahan dikembalikan dalam format envelope standar:
  ```json
  {
    "code": "ERR_INSUFFICIENT_STOCK",
    "message": "Stok barang tidak mencukupi untuk jumlah yang diminta."
  }
  ```
- **Logging Terstruktur**: Catat detail error internal menggunakan `log/slog` dengan mengikutsertakan `X-Request-ID` untuk kemudahan penelusuran log.

### 3.5. Developer Experience (DX)
- Cantumkan anotasi Swagger/OpenAPI v3.1 pada setiap HTTP handler.
- Pelihara CLI seeder (`cmd/seed/main.go` atau file SQL seed) yang menyediakan akun demo pengguna, kategori, dan komoditas toko yang realistis.

---

## 4. Aturan Payment Gateway Duitku

### 4.1. Formula MD5 Signature Resmi
Seluruh nilai `amount` wajib diformat sebagai string bilangan bulat Rupiah tanpa tanda desimal (contoh: `"50000"`).

1. **Pembuatan Invoice / Inquiry (`/v2/inquiry`)**:
   $$\text{Signature} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$$
2. **Penerimaan Notifikasi / Webhook Callback**:
   $$\text{Signature} = \text{MD5}(\text{merchantCode} + \text{amount} + \text{merchantOrderId} + \text{apiKey})$$
3. **Pengecekan Status Transaksi (`/transactionStatus`)**:
   $$\text{Signature} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{apiKey})$$

### 4.2. Validasi Webhook & Idempotensi Status
- **Verifikasi Signature**: Hitung ulang signature MD5 dari payload callback dan pastikan cocok dengan field `signature`. Tolak request HTTP 400 jika tidak cocok.
- **Kondisi Sukses**: Pastikan `resultCode == "00"` dan verifikasi bahwa `amount == order.GrandTotal`.
- **State Machine Transisi**:
  - Transisi dari `pending_payment` ke `paid` hanya dieksekusi **satu kali** (idempoten). Webhook ganda tidak boleh memicu mutasi status atau efek samping berulang.
  - **Skenario Callback Terlambat**: Jika webhook valid dengan status `00` tiba ketika pesanan telah otomatis dibatalkan (`cancelled`), ubah status pesanan menjadi `paid_need_review` untuk audit pemilik toko, hindari mutasi status gagal buta atau overselling.

### 4.3. Endpoint Fallback Verifikasi & Konfirmasi Sandbox
- Sediakan endpoint aktif bagi klien Flutter: `POST /api/v1/orders/:id/verify-payment`.
- Endpoint ini memanggil langsung Duitku `transactionStatus` API untuk memastikan status pembayaran apabila callback webhook dari internet mengalami hambatan jaringan, dan mendukung `{ "confirm_sandbox": true }` khusus ketika `DUITKU_ENV != "production"` (wajib ditolak HTTP `403` saat `DUITKU_ENV == "production"`) untuk mempercepat alur uji tombol **"Sudah Bayar"**.

---

## 5. Aturan Agregator Logistik Biteship

### 5.1. Integritas Tarif & Bobot Volumetrik
- Sertakan dimensi fisik komoditas (`length`, `width`, `height`, `weight`) saat meminta kalkulasi tarif pengiriman ke Biteship.
- Kunci penawaran tarif ongkos kirim saat checkout menggunakan `rate_quote_id` di Redis dengan TTL singkat agar pengguna tidak dapat memanipulasi biaya kurir.

### 5.2. Validasi Kurir Instan & Same-Day
- Tolak checkout dengan kurir `instant` atau `same_day` jika titik koordinat alamat tujuan (`latitude` atau `longitude`) kosong, tidak valid, atau bernilai `0`.

### 5.3. Waktu Pemesanan Kurir (Booking Timing)
- Panggilan API Biteship `POST /v1/orders` (penerbitan resi / penjemputan barang) **HANYA DILAKUKAN SETELAH** pembayaran pesanan terverifikasi (`status == "paid"`) atau saat pemilik toko memproses pesanan (`processing`).
- Dilarang keras memesan kurir pada saat pesanan masih berstatus belum dibayar (`pending_payment`).

### 5.4. Mitigasi Out-of-Order Webhook
- Berikan bobot numerik urutan status pengiriman:
  $$\text{confirmed (1)} < \text{allocated (2)} < \text{picking\_up (3)} < \text{picked (4)} < \text{dropping\_off (5)} < \text{delivered (6)}$$
- Webhook yang datang terlambat (*out-of-order*) dilarang memundurkan status pesanan yang sudah lebih maju.
- Tangani event webhook `order.price` untuk mencatat penyesuaian ongkos kirim aktual dari ekspedisi.

---

## 6. Aturan Object Storage Cloudflare R2

### 6.1. Direct Upload via Presigned PUT URL
- Gunakan `aws-sdk-go-v2` (region `"auto"`, endpoint S3 R2) untuk menerbitkan **Presigned PUT URL** berumur pendek (TTL 10 menit).
- Klien Flutter mengunggah file biner media langsung ke Cloudflare R2 tanpa melewati RAM server Golang.

### 6.2. Kunci Objek & URL Relatif
- Backend menghasilkan nama file unik berbasis UUID acak.
- Basis data PostgreSQL **HANYA MENYIMPAN PATH RELATIF** `object_key` (contoh: `products/2026/f47ac10b-58cc.webp`)—dilarang keras menyimpan URL absolut `r2.dev` di database.
- Sambungkan path relatif dengan `CDN_BASE_URL` saat pemetaan respons DTO ke klien.

### 6.3. Pemisahan Bucket & Kontrol Akses
- **Public Assets (`public-assets`)**: Foto produk, logo toko, avatar publik pengguna. Dapat diakses publik melalui domain CDN custom.
- **Private Documents (`private-docs`)**: Bukti transfer/pembayaran, dokumen klaim retur. Hanya dapat diakses melalui Presigned GET URL berumur 5 menit setelah verifikasi otorisasi pengguna.
- Batasi *Content-Type* yang diizinkan (`image/jpeg`, `image/png`, `image/webp`, `video/mp4`) dan tetapkan kuota ukuran file maksimal.

### 6.4. Pembersihan File Yatim (Orphan File Cleanup)
- Catat URL unggah yang diterbitkan pada tabel `media_uploads` dengan status `PENDING`.
- Ubah status menjadi `ATTACHED` di dalam transaksi database entitas saat produk atau profil disimpan.
- Jalankan scheduled cleanup job untuk menghapus objek pada Cloudflare R2 yang berstatus `PENDING` selama lebih dari 24 jam.

---

## 7. Resiliensi HTTP & Higienitas Server

### 7.1. Timeout Klien HTTP Kustom
- Dilarang keras menggunakan `http.DefaultClient`.
- Inisialisasi instance `http.Client` kustom dengan timeout eksplisit 10 detik (`Timeout: 10 * time.Second`) untuk seluruh integrasi API pihak ketiga (Duitku dan Biteship).

### 7.2. Graceful Shutdown & Rate Limiting
- Terapkan mekanisme penghentian server HTTP yang anggun (*Graceful Shutdown*) menggunakan `signal.NotifyContext(ctx, os.Interrupt, syscall.SIGTERM)` agar request yang sedang berjalan dapat diselesaikan sebelum server berhenti.
- Terapkan proteksi *Rate Limiting* (didukung Redis) pada rute publik sensitif:
  - `/api/v1/auth/*` (mencegah brute-force autentikasi).
  - `/api/v1/orders` (mencegah spam pembuatan invoice / checkout abuse).
