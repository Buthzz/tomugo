# Architecture Decision Records (ADR) - Tomugo

Dokumen ini mencatat keputusan-keputusan arsitektur penting yang telah disepakati oleh tim pengembang Tomugo.

---

## ADR-001: Pemilihan Tech Stack Utama (Flutter, Golang, PostgreSQL v18)

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-01
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi Tomugo membutuhkan performa tinggi, kestabilan transaksi basis data terpusat, dan antarmuka mobile yang responsif untuk operasional toko kelontong (kasir POS, owner, dan pembeli).

### Keputusan
1. **Frontend**: Menggunakan **Flutter** untuk membangun aplikasi mobile (target utama Android APK).
2. **Backend**: Menggunakan **Golang** dengan framework **Gin** untuk RESTful API.
3. **Database**: Menggunakan **PostgreSQL v18** sebagai basis data relasional utama dengan driver `pgx/v5`.
4. **Desain UI/UX**: Menggunakan **Figma** sebagai acuan desain antarmuka.
5. **Kebijakan QA**: **Balik ke devnya** (developer yang menulis kode bertanggung jawab atas pembuatan dan kelulusan unit test serta integration test pada modulnya).

### Konsekuensi
- Arsitektur client-server terpisah secara bersih melalui kontrak REST API (OpenAPI 3.1).
- Performa backend ringan dan konsumsi memori rendah berkat Go.
- Integritas data keuangan, stok, dan transaksi terjamin dengan ACID pada PostgreSQL.

---

## ADR-002: Pemilihan Cloudflare R2 sebagai S3 Storage Bucket

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-04
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi memerlukan media storage untuk menampung berkas statis, khususnya:
- Foto produk katalog
- Gambar bukti pembayaran / nota digital
- File lampiran dokumen

Menyimpan gambar langsung di basis data PostgreSQL (sebagai BLOB) akan membebani ukuran basis data dan memicu bottleneck I/O. Selain itu, penyimpanan lokal server menyulitkan deployment horizontal dan backup.

### Keputusan
Menggunakan **Cloudflare R2** sebagai S3-compatible Object Storage Bucket.

### Alasan Pemilihan Cloudflare R2
1. **Kompatibilitas Penuh S3 API**: Backend Go dapat menggunakan standard AWS SDK v2 untuk S3 (`github.com/aws/aws-sdk-go-v2/service/s3`) tanpa dependensi khusus vendor.
2. **Bebas Biaya Egress (Zero Egress Fees)**: Tidak dikenakan biaya bandwidth download aset gambar saat dibuka oleh pengguna aplikasi Flutter.
3. **Keamanan & Presigned URLs**: Backend dapat menerbitkan presigned URL untuk proses upload langsung atau download aman.
4. **Performa Global**: Terintegrasi langsung dengan jaringan CDN Cloudflare untuk latency rendah di perangkat mobile.

### Konsekuensi
- Backend Golang menyediakan adapter storage (`internal/storage/r2_storage.go`) yang mengimplementasikan interface penyimpanan S3.
- Variabel lingkungan rahasia (`R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET_NAME`, `R2_PUBLIC_URL`) dikelola melalui environment variable di server dan `.env`, tidak pernah di-commit ke repositori.

---

## ADR-003: Autentikasi Tunggal Berbasis Google OAuth (Only Google Sign-In)

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-04
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi membutuhkan alur masuk yang praktis, aman, dan tanpa kerumitan lupa password bagi pengguna toko (owner, kasir, dan pembeli).

### Keputusan
1. **Hanya Google OAuth (Only Google Sign-In)**: Tidak menyediakan metode registrasi/login konvensional menggunakan username dan kata sandi (password).
2. **Alur Autentikasi**:
   - Client Flutter melakukan autentikasi ke Google SDK dan memperoleh Google ID Token.
   - Flutter mengirimkan Google ID Token ke backend via endpoint `POST /api/v1/auth/google`.
   - Backend memverifikasi token ke Google OAuth endpoint (`https://oauth2.googleapis.com/tokeninfo`).
   - Backend mencocokkan atau membuat pengguna baru (upsert berdasarkan `google_id` dan `email`), lalu menerbitkan JWT Internal (*Access Token* & *Refresh Token*).
3. **Database Schema**:
   - Kolom `password_hash` **dihapus** dari tabel `users`.
   - Menambahkan kolom `google_id` (UNIQUE, NOT NULL) dan `avatar_url`.

### Konsekuensi
- Tidak ada risiko kebocoran hash password di database.
- Backend tidak perlu mengelola alur forgot password, reset password, atau verifikasi email manual.
- Pengguna wajib memiliki akun Google untuk mengakses aplikasi.
