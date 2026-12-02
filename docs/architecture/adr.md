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

---

## ADR-006: Pemilihan Duitku sebagai Payment Gateway Resmi TOMUGO

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-10
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi TOMUGO memfasilitasi transaksi non-tunai pada pemesanan online oleh pembeli dari rumah (`orders`) maupun kasir POS modern. Sistem membutuhkan payment gateway yang:
1. Mendukung metode pembayaran komprehensif khas Indonesia: QRIS dinamis/statis, Virtual Account bank nasional (BCA, Mandiri, BNI, BRI, Permata), dan E-Wallet (OVO, DANA, ShopeePay, LinkAja).
2. Memiliki biaya transaksi (*MDR / Merchant Discount Rate*) yang kompetitif dan bersahabat untuk skala toko kelontong & ritel UMKM.
3. Menyediakan lingkungan uji coba (*Sandbox mode*) yang stabil dan terdokumentasi lengkap tanpa memerlukan verifikasi badan usaha legal di tahap awal pengembangan prototipe.
4. Mendukung notifikasi server-to-server (*webhook callback*) yang aman dengan verifikasi signature MD5 hash.

### Keputusan
Menggunakan **Duitku** (Mode Sandbox untuk pengembangan & Mode Production untuk rilis) sebagai penyedia Payment Gateway resmi TOMUGO:
1. **Duitku Pop / API Direct**: Backend Go mengintegrasikan endpoint pembuatan invoice/inquiry (`/v2/inquiry`) dan penerimaan webhook callback (`/api/v1/payments/duitku/callback`).
2. **Validasi Keamanan Webhook Signature**: Signature dihitung dari kombinasi `MD5(merchantCode + orderId + amount + apiKey)`. Transaksi pesanan hanya ditandai `paid` jika signature valid dan status pembayaran sukses.
3. **Penyimpanan Referensi**: Nomor referensi transaksi dari Duitku disimpan pada kolom `orders.payment_ref` dan `transactions.payment_ref`.

### Konsekuensi
- Backend menyediakan variabel konfigurasi `DUITKU_MERCHANT_CODE`, `DUITKU_API_KEY`, `DUITKU_ENV`, dan `DUITKU_CALLBACK_URL`.
- Pengujian pembayaran online dapat disimulasikan menggunakan kredensial Sandbox resmi dan simulator VA/QRIS Duitku.
- Integrasi Duitku terisolasi pada modul `backend/internal/infrastructure/payment/duitku` tanpa mengotori domain logic.

---

## ADR-007: Pemilihan Biteship (Sandbox / Mode Testing) sebagai Agregator Pengiriman & Cek Ongkos Kirim

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-10
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Pembeli TOMUGO dapat memesan barang kelontong dengan opsi pengantaran ke alamat rumah (`delivery`). Toko kelontong membutuhkan layanan pengiriman yang fleksibel:
1. Perhitungan ongkos kirim (*shipping rate*) secara akurat dan real-time berdasarkan titik koordinat / kode pos toko dan alamat pengantaran pembeli.
2. Agregasi multi-kurir: Pengiriman instan & *same-day* (GrabExpress, GoSend, Lalamove) untuk barang sembako cepat saji/sayuran, serta kurir reguler (J&T, SiCepat, Anteraja, JNE).
3. Penerbitan resi dan pelacakan posisi paket (*tracking*) tanpa harus membuat akun dan integrasi API terpisah ke masing-masing ekspedisi.
4. Dukungan lingkungan pengujian (*Sandbox / Mode Testing*) yang memungkinkan simulasi tarif ongkir, pickup order, dan update status pengiriman melalui webhook.

### Keputusan
Menggunakan **Biteship (Sandbox / Mode Testing)** sebagai agregator kurir logistik dan mesin kalkulasi ongkos kirim resmi TOMUGO:
1. **Cek Ongkos Kirim Real-Time**: Endpoint backend mengonsumsi API `POST /v1/rates/couriers` Biteship untuk menampilkan pilihan kurir, estimasi durasi, dan tarif ongkir ke aplikasi pembeli.
2. **Pembuatan Order Pengiriman Otomatis**: Saat pesanan dibayar dan diproses pemilik, backend memanggil API `POST /v1/orders` Biteship untuk memesan kurir penjemputan barang di toko kelontong.
3. **Sinkronisasi Pelacakan Resi (Tracking Webhook)**: Perubahan status pengiriman kurir diterima melalui webhook Biteship `POST /api/v1/shipping/biteship/webhook` untuk memperbarui status pesanan (`processing` -> `shipped` -> `delivered`).

### Konsekuensi
- Backend menyediakan variabel konfigurasi `BITESHIP_API_KEY`, `BITESHIP_ENV`, dan `BITESHIP_ORIGIN_POSTAL_CODE`.
- Biaya ongkir disimpan pada kolom `orders.shipping_cost` dan nomor resi/tracking ID disimpan pada `orders.tracking_id`.
- Selama fase pengembangan dan pengujian, API key Biteship menggunakan prefix `biteship_test.` (Mode Testing Sandbox).

---

## ADR-008: Standar Integritas Finansial & Transaksional Basis Data PostgreSQL

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Aplikasi TOMUGO mengelola perputaran stok toko fisik dan pemesanan online secara bersamaan (*hybrid*). Ketidaktepatan representasi nilai uang (akibat pembulatan pecahan float) atau *race condition* saat dua pembeli checkout barang yang sama secara bersamaan dapat menyebabkan selisih kas dan *overselling* (stok minus).

### Keputusan
1. **Representasi Mata Uang Tanpa Float**: Dilarang keras menggunakan tipe `FLOAT`, `DOUBLE PRECISION`, atau `float64` untuk seluruh nilai uang. Wajib menggunakan `BIGINT` (Rupiah bulat) atau `NUMERIC(15,2)` dengan library `github.com/shopspring/decimal`.
2. **Zona Waktu Terstandarisasi**: Seluruh kolom timestamp menggunakan `TIMESTAMPTZ` di PostgreSQL dan logika bisnis waktu diselaraskan ke `Asia/Jakarta` (WIB / UTC+7).
3. **Pencegahan Overselling & Row Lock**: Checkout wajib dieksekusi di dalam transaksi database tunggal (`sql.Tx` / `pgx.Tx`) dengan mengunci baris produk melalui `SELECT ... FOR UPDATE` dan menegakkan constraint tabel `CHECK (stock >= 0)`.
4. **Snapshot Historis Pesanan**: Menyimpan `product_name_snapshot`, `price_snapshot`, dan `weight_snapshot` pada `order_items` agar rekap penjualan masa lalu tidak terdistorsi jika data master produk diubah pemilik toko.
5. **Idempotensi Transaksi**: Menerapkan constraint `UNIQUE` pada `orders.idempotency_key` dan `payment_transactions.provider_ref_id`.
6. **Higienitas Query**: Mewajibkan passing `context.Context`, memanggil `defer rows.Close()`, menghindari query N+1, menggunakan *cursor-based pagination*, dan mengonfigurasi batas pool koneksi `pgxpool`.

### Konsekuensi
- Integritas data keuangan toko bebas dari risiko *floating-point drift*.
- Stok terlindungi dari *concurrency race conditions*.
- Performa query database optimal dan terhindar dari *connection leak*.

---

## ADR-009: Standar Keamanan API & Kontrak Serialisasi JSON Flutter

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Klien mobile Flutter rentan terhadap crash runtime (misalnya `TypeError: null is not a subtype of type List`) jika backend menserialisasi slice kosong sebagai `null`. Selain itu, celah manipulasi harga dari klien (client-side price tampering) dan IDOR dapat dieksploitasi jika backend mempercayai payload klien.

### Keputusan
1. **Zero-Trust Client Payload**: Backend tidak pernah menerima harga, diskon, ongkos kirim, atau total tagihan dari payload Flutter. Klien hanya mengirimkan ID produk, kuantitas, koordinat, dan kode kurir; backend menghitung seluruh subtotal dan total dari database.
2. **Proteksi IDOR**: Setiap query yang mengakses resource pengguna (pesanan, keranjang, alamat) wajib memvalidasi kepemilikan berdasarkan user ID terautentikasi dari JWT claims (`WHERE id = $1 AND buyer_id = $2`).
3. **Serialisasi JSON Anti-Crash**:
   - Tag struct Go didefinisikan eksplisit dalam `json:"snake_case"`.
   - Seluruh slice kosong wajib diinisialisasi dengan `make([]T, 0)` sehingga Go menghasilkan array kosong `[]` bukan `null`.
4. **Safe Error Handling**: Dilarang membocorkan raw SQL error internal (`err.Error()`) pada respons HTTP JSON. Error internal dicatat menggunakan `log/slog` dengan `X-Request-ID`, sedangkan klien menerima envelope terstandarisasi `{"code": "...", "message": "..."}`.

### Konsekuensi
- Kontrak data antara backend Golang dan frontend Flutter kokoh dan bebas dari crash deserialisasi.
- Keamanan transaksi terjamin dari eksploitasi parameter tampering dan IDOR.

---

## ADR-010: Aturan Formula Signature & Idempotensi Duitku Webhook

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Notifikasi webhook dari payment gateway merupakan pintu masuk dari internet publik yang rentan terhadap spoofing dan pengiriman berulang (*duplicate callbacks*).

### Keputusan
1. **Formula MD5 Signature**:
   - Invoice inquiry: `MD5(merchantCode + merchantOrderId + paymentAmount + apiKey)`.
   - Webhook callback: `MD5(merchantCode + amount + merchantOrderId + apiKey)`.
   - Check status: `MD5(merchantCode + merchantOrderId + apiKey)`.
   - Parameter `amount` diformat sebagai string bilangan bulat Rupiah tanpa desimal (mis. `"50000"`).
2. **Validasi & Idempotensi**:
   - Verifikasi MD5 signature, periksa `resultCode == "00"`, dan pastikan `amount == order.GrandTotal`.
   - Mutasi status `pending_payment` ke `paid` hanya terjadi satu kali secara idempoten.
   - Jika callback sukses (`00`) diterima untuk pesanan yang telah dibatalkan otomatis karena kedaluwarsa, ubah status pesanan menjadi `paid_need_review` untuk audit manual pemilik toko tanpa langsung merusak stok.
3. **Endpoint Fallback & Konfirmasi Sandbox**: Menyediakan endpoint `POST /api/v1/orders/:id/verify-payment` yang dapat dipicu klien Flutter untuk memeriksa status transaksi Duitku secara aktif jika webhook terlambat, serta menerima flag `confirm_sandbox: true` (khusus mode non-produksi `DUITKU_ENV != production`, ditolak `403 Forbidden` pada produksi) agar tombol **"Sudah Bayar"** dapat melunasi pesanan Sandbox ke PostgreSQL dan meneruskannya ke alur Kasir/Owner & Biteship.

### Konsekuensi
- Webhook tahan terhadap manipulasi data dan *duplicate event delivery*.
- Alur audit tersedia jika terjadi pembayaran yang terlambat melewati batas kedaluwarsa.

---

## ADR-011: Aturan Validasi Logistik & Anti-Spoofing Tarif Biteship

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Biaya pengiriman ekspedisi ditentukan oleh bobot volumetrik dan jarak. Ketiadaan validasi koordinat atau penguncian tarif membuka celah pengguna mengubah ongkos kirim.

### Keputusan
1. **Integritas Tarif & Bobot Volumetrik**: Menyertakan dimensi barang (`length`, `width`, `height`, `weight`) saat inquiry tarif ke Biteship. Mengunci penawaran tarif via `rate_quote_id` di Redis saat checkout.
2. **Validasi Kurir Instan**: Menolak checkout kurir instan/same-day jika koordinat tujuan (`latitude`/`longitude`) kosong atau bernilai `0`.
3. **Waktu Booking Resi**: API `POST /v1/orders` Biteship hanya dipanggil setelah pesanan berstatus `paid` (atau saat pemilik toko memproses pesanan), tidak pernah saat pesanan belum dibayar.
4. **Bobot Numerik Status Pengiriman**: Mengurutkan bobot status pengiriman (`confirmed` < `allocated` < `picking_up` < `picked` < `dropping_off` < `delivered`) agar webhook yang datang terlambat tidak memundurkan status pesanan. Menangani webhook `order.price` untuk pencatatan penyesuaian ongkir aktual.

### Konsekuensi
- Biaya pengiriman akurat dan bebas dari manipulasi harga oleh pengguna.
- Sinkronisasi status pengiriman ke database aman dari inkonsistensi urutan webhook.

---

## ADR-012: Pola Unggah Langsung Presigned URL Cloudflare R2

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Mengunggah file gambar produk atau dokumen melalui server backend membebani memori RAM dan bandwidth server Go. Selain itu, penyimpanan URL absolut pihak ketiga secara langsung di database menyulitkan migrasi domain CDN.

### Keputusan
1. **Presigned PUT URL**: Menggunakan `aws-sdk-go-v2` (`auto` region, endpoint R2) untuk menerbitkan URL Presigned PUT (TTL 10 menit) agar Flutter mengunggah file biner langsung ke Cloudflare R2.
2. **Penyimpanan Path Relatif**: Database PostgreSQL hanya menyimpan `object_key` relatif (misal: `products/2026/uuid.webp`). Prefix `CDN_BASE_URL` ditambahkan saat mapping DTO respons ke klien.
3. **Pemisahan Bucket**: Memisahkan aset publik (`public-assets`) dari dokumen privat (`private-docs` diakses via Presigned GET 5 menit). Memvalidasi MIME type (`image/jpeg`, `image/png`, `image/webp`) dan batas ukuran.
4. **Pembersihan File Yatim**: Mencatat URL upload di tabel `media_uploads` (`PENDING` -> `ATTACHED` di dalam transaksi database) dan menyediakan background cleanup untuk file `PENDING` > 24 jam.

### Konsekuensi
- Server backend tetap ringan karena tidak melayani lalu lintas streaming biner gambar.
- Database bersih dan portabel terhadap perubahan domain CDN publik.

---

## ADR-013: Resiliensi HTTP & Higienitas Server Backend

- **Status**: Diterima (Accepted)
- **Tanggal**: 2026-11-19
- **Pengambil Keputusan**: Rafli, Syadat, Zakaria, Fajar

### Konteks
Panggilan API eksternal yang lambat tanpa timeout eksplisit dapat menghabiskan koneksi server (thread/goroutine starvation), dan penghentian mendadak server dapat merusak transaksi yang sedang berjalan.

### Keputusan
1. **Custom HTTP Client**: Dilarang keras menggunakan `http.DefaultClient`. Seluruh pemanggilan Duitku dan Biteship wajib menggunakan `http.Client` kustom dengan timeout eksplisit 10 detik (`Timeout: 10 * time.Second`).
2. **Graceful Shutdown**: Mengimplementasikan `signal.NotifyContext(ctx, os.Interrupt, syscall.SIGTERM)` agar server HTTP menyelesaikan request yang sedang berjalan sebelum proses berhenti.
3. **Rate Limiting**: Menerapkan rate limiting berbasis Redis pada endpoint publik sensitif (`/api/v1/auth/*` dan `/api/v1/orders`).

### Konsekuensi
- Layanan backend memiliki ketahanan tinggi terhadap lonjakan trafik dan kegagalan respons pihak ketiga.
- Proses deployment atau restart kontainer tidak memutus transaksi pengguna yang sedang berlangsung.

