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

---

## ADR-004: Pemilihan Bruno sebagai Client Pengujian REST API (Menggantikan Postman)

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-07
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Pengembangan antarmuka mobile Flutter dan backend Golang membutuhkan alat pengujian API interaktif untuk memverifikasi kontrak endpoint, memeriksa respons status HTTP, dan melakukan debugging alur autentikasi maupun CRUD produk. Sebelumnya, koleksi diekspor dalam format JSON Postman tunggal (`postman_collection.json`). Namun, Postman mewajibkan akun cloud eksternal untuk sinkronisasi workspace, berpotensi memicu konflik merge pada berkas JSON raksasa, dan menimbulkan risiko kebocoran token atau data staging ke server pihak ketiga.

### Keputusan
Menggunakan **Bruno** sebagai REST API Client resmi tim Tomugo menggantikan Postman:
1. **Penyimpanan Berbasis Git (Git-Native)**: Koleksi permintaan API disimpan dalam bentuk folder dan berkas teks biasa berformat `.bru` langsung di dalam repositori (`docs/api/bruno/`).
2. **Offline-First & Tanpa Akun Pihak Ketiga**: Bruno tidak mewajibkan login akun cloud atau koneksi ke cloud vendor pihak ketiga.
3. **Environment Lokal & Staging**: Variabel runtime (`baseUrl`, `accessToken`, `refreshToken`) dikelola melalui environment lokal (`docs/api/bruno/environments/Local.bru`).

### Konsekuensi
- Berkas `postman_collection.json` dihapus dari repositori.
- Seluruh perubahan endpoint (Auth, Produk, Stok, Transaksi POS) wajib didokumentasikan dalam format `.bru` di `docs/api/bruno/`.
- Perubahan endpoint dapat di-review baris per baris melalui Pull Request di GitHub.
- Seluruh pengembang dan QA tim Tomugo diwajibkan menggunakan aplikasi Bruno (tersedia via Flatpak/desktop).

---

## ADR-005: Dokumentasi API Interaktif Berbasis Scalar dengan Prioritas Latest OpenAPI 3.1

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-07
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi membutuhkan dokumentasi kontrak API yang selalu mutakhir, mudah dibaca, interaktif, dan terintegrasi langsung dengan runtime backend Gin agar tim frontend Flutter dan backend Golang memiliki satu acuan kontrak (*single source of truth*). Penggunaan Swagger UI konvensional memiliki tampilan yang sudah tertinggal dan berat, sementara dokumentasi statis seringkali tidak sinkron dengan berkas spesifikasi termutakhir.

### Keputusan
1. **Penyajian Dokumentasi Interaktif Menggunakan Scalar**:
   - Backend Go menyajikan antarmuka **Scalar API Reference** modern di rute publik `GET /docs`.
   - Menggunakan CDN resmi `@scalar/api-reference` yang ringan, responsif, dan mendukung fitur pencarian cepat serta contoh payload interaktif.
2. **Prioritas Berkas Spesifikasi Termutakhir (Latest OpenAPI 3.1)**:
   - Handler backend (`DocsHandler.ServeOpenAPISpec`) secara dinamis memindai berkas spesifikasi `openapi.yaml` dari beberapa lokasi kandidat (`docs/api/openapi.yaml`, `docs/openapi.yaml`, `backend/docs/openapi.yaml`) dan memprioritaskan berkas dengan waktu modifikasi termutakhir (*latest modified timestamp*).
   - Standar skema spesifikasi menggunakan versi **OpenAPI 3.1.0** (versi standar terkini).

### Konsekuensi
- Dokumentasi interaktif selalu dapat diakses secara langsung di browser melalui `http://localhost:8080/docs` atau server uji `https://<host>/docs`.
- Perubahan pada spesifikasi `openapi.yaml` langsung terefleksi pada Scalar UI tanpa perlu re-build backend secara berulang.
- Backend menyediakan rute `/api/v1/openapi.yaml`, `/docs/openapi.yaml`, dan `/openapi.yaml` untuk kemudahan konsumsi oleh tools eksternal.
