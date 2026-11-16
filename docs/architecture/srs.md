# Spesifikasi Kebutuhan Perangkat Lunak (SRS) - Tomugo
## Standard IEEE 830: Bab 1, Bab 2, Bab 3, & Appendix C

- **Kode Tiket Jira Terkait**: `TMG-30`, `TMG-31` (SRS Bab 1 & Bab 2), `TMG-111` (Spike Payment Gateway Duitku & Bab 3.2), `TMG-113` (Konfirmasi Asumsi & Appendix C), `TMG-36` & `TMG-37` (Logika Komputasional Rule-Based Peringatan Restock)
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt`)
- **Nama Sistem**: Tomugo (Toko Kelontong Modern)
- **Versi Dokumen**: 1.3.0
- **Tanggal Pembaruan**: 11 November 2026 (Sprint 2)

---

## BAB 1: PENDAHULUAN

### 1.1. Tujuan Dokumen
Dokumen Spesifikasi Kebutuhan Perangkat Lunak (*Software Requirements Specification* - SRS) ini bertujuan untuk mendefinisikan kebutuhan fungsional, kebutuhan non-fungsional, serta batasan perancangan sistem aplikasi **Tomugo (Toko Kelontong Modern)**. Dokumen ini menjadi acuan utama bagi pengembang frontend (Flutter), pengembang backend (Golang), perancang UI/UX, dan penguji sistem (QA).

### 1.2. Cakupan Produk (Product Scope)
Tomugo adalah sistem terpadu berbasis aplikasi mobile dan backend terpusat yang dirancang khusus untuk memodernisasi toko kelontong / UMKM retail. Cakupan sistem meliputi:
1. **Pusat Data Terpadu**: Menggantikan buku catatan manual dan kalkulator dengan database relasional terpusat (PostgreSQL v18).
2. **Autentikasi Mandiri Tunggal**: Masuk aman satu pintu menggunakan Google OAuth tanpa manajemen kata sandi lokal.
3. **Manajemen Katalog & Inventaris**: Pencatatan harga modal, harga jual, kuantitas stok, dan peringatan restock otomatis.
4. **Kasir Point of Sale (POS)**: Perhitungan total belanja, nominal kembalian otomatis, dan penerbitan nota transaksi digital/fisik.
5. **Katalog & Pemesanan Online**: Memfasilitasi pembeli untuk melihat ketersediaan barang dan melakukan pemesanan dari rumah.

### 1.3. Definisi, Akronim, dan Singkatan
* **SRS**: *Software Requirements Specification* (Spesifikasi Kebutuhan Perangkat Lunak).
* **POS**: *Point of Sale* (Sistem kasir tempat transaksi ritel berlangsung).
* **RBAC**: *Role-Based Access Control* (Pembatasan akses berbasis peran pengguna).
* **JWT**: *JSON Web Token* (Format standar token otorisasi antarsistem).
* **ACID**: *Atomicity, Consistency, Isolation, Durability* (Prinsip transaksi basis data).
* **ESC/POS**: *Epson Standard Code for Point of Sale* (Protokol standar pencetakan thermal printer struk kasir).
* **QRIS**: *Quick Response Code Indonesian Standard* (Standar pembayaran kode QR nasional).
* **VA**: *Virtual Account* (Nomor rekening virtual pembayaran bank).
* **MDR**: *Merchant Discount Rate* (Biaya pemrosesan transaksi oleh penyedia payment gateway).
* **TBD**: *To Be Determined* (Hal yang sebelumnya masih menunggu konfirmasi pemangku kepentingan).
* **UMKM**: Usaha Mikro, Kecil, dan Menengah.

### 1.4. Dokumen Referensi
1. IEEE Std 830-1998: *Recommended Practice for Software Requirements Specifications*.
2. Dokumen Entity Relationship Diagram (ERD) Tomugo: `docs/architecture/erd.md`.
3. Spesifikasi Kontrak API OpenAPI 3.1: `docs/api/openapi.yaml`.
4. Panduan Kontribusi dan Arsitektur: `CONTRIBUTING.md` & `docs/architecture/adr.md`.
5. Rencana Pengujian Kualitas Perangkat Lunak: `docs/qa/test-plan.md` & `docs/qa/test-cases.md`.
6. Dokumentasi Resmi Duitku API v2 (Sandbox Mode): `https://docs.duitku.com` & Laporan Spike Evaluasi Payment Gateway: `docs/architecture/payment-gateway-spike.md` (ADR-006).

---

## BAB 2: DESKRIPSI KESELURUHAN (OVERALL DESCRIPTION)

### 2.1. Perspektif Produk
Tomugo merupakan sistem terpusat mandiri (*self-contained client-server system*) yang menghubungkan aplikasi *client* seluler Android (Flutter) dengan server backend (Golang Gin) melalui protokol aman RESTful API HTTPS. Penyimpanan berkas gambar produk menggunakan Cloudflare R2 (kompatibel S3 API) untuk efisiensi biaya dan performa tinggi.

### 2.2. Fungsi Produk & Matriks Kebutuhan (TMG-xx)

| Kode Kebutuhan | Kode Kartu | Deskripsi Kebutuhan Fungsional | Peran Utama | Status Konfirmasi |
| :--- | :--- | :--- | :--- | :--- |
| **REQ-SYS-01** | `TMG-14` | Data toko tersimpan terpusat dalam satu basis data PostgreSQL | Owner, Kasir, Pembeli | Terverifikasi |
| **REQ-AUTH-01**| `TMG-18` | Pengguna dapat masuk ke sistem menggunakan akun resmi Google | Owner, Kasir, Pembeli | Terverifikasi |
| **REQ-AUTH-02**| `TMG-19` | Sistem mengenali peran pengguna (Owner, Kasir, Pembeli) dan membatasi hak akses | Sistem / RBAC | Terverifikasi |
| **REQ-UX-01**  | `TMG-22` | Antarmuka kasir dan owner dirancang sederhana, ergonomis, dan mudah dipakai di HP/tablet Android | Owner, Kasir | Terverifikasi (TMG-113 #2) |
| **REQ-PROD-01**| `TMG-23` | Owner dapat mengelola data barang (tambah, lihat, ubah, hapus) | Owner | Terverifikasi |
| **REQ-STK-01** | `TMG-35` | Stok barang tercatat secara persisten dan berkurang otomatis saat terjual | Kasir, Pembeli | Terverifikasi |
| **REQ-STK-02** | `TMG-33` | Riwayat mutasi inventaris barang tercatat rapi (audit stok masuk/keluar) | Owner | Terverifikasi |
| **REQ-STK-03** | `TMG-36` | Owner mendapatkan peringatan visual otomatis saat stok $\le$ batas minimum kategori | Owner | Terverifikasi (TMG-113 #4) |
| **REQ-POS-01** | `TMG-38` | Kasir dapat melayani transaksi belanja dan sistem menghitung total secara otomatis | Kasir | Terverifikasi |
| **REQ-POS-02** | `TMG-39` | Kasir memasukkan uang diterima dan sistem menghitung nominal kembalian otomatis | Kasir | Terverifikasi |
| **REQ-POS-03** | `TMG-43` | Sistem mencetak nota digital (PDF) dan mendukung pencetakan fisik printer thermal Bluetooth | Kasir, Pembeli | Terverifikasi (TMG-113 #3) |
| **REQ-ORD-01** | `TMG-44` | Pembeli dapat menelusuri katalog barang, harga jual, dan ketersediaan stok tanpa wajib login | Publik / Pembeli | Terverifikasi (TMG-113 #1) |
| **REQ-ORD-02** | `TMG-54` | Pembeli wajib login Google saat menambahkan ke keranjang dan checkout pesanan | Pembeli | Terverifikasi (TMG-113 #1) |
| **REQ-ORD-03** | `TMG-56..59`| Pembeli dan Owner dapat memantau status pesanan dan pengantaran dalam jam operasional toko | Pembeli, Owner | Terverifikasi (TMG-113 #5) |
| **REQ-PAY-01** | `TMG-64..121`| Pembeli dapat membayar secara non-tunai via QRIS & Virtual Account melalui payment gateway Duitku | Pembeli, Sistem | Terverifikasi (TMG-111) |
| **REQ-REP-01** | `TMG-80..81`| Owner dapat melihat rangkuman laporan penjualan dan laba kotor | Owner | Terverifikasi |
| **REQ-DOC-01** | `TMG-90..91`| Kolaborasi tim terdokumentasi rapi (Sprint board, GitHub Actions, SRS bertahap)| Tim Pengembang | Terverifikasi |

### 2.3. Karakteristik Pengguna
1. **Owner (Pemilik Toko)**:
   - Tingkat literasi teknologi: Menengah.
   - Hak Akses: Memiliki wewenang tertinggi. Mengelola harga modal dan harga jual, kuantitas stok barang, batas minimum restock, melihat laporan keuangan, serta mengoperasikan fungsi kasir POS.
2. **Kasir**:
   - Tingkat literasi teknologi: Dasar s.d. Menengah.
   - Hak Akses: Menjalankan transaksi kasir POS, memeriksa ketersediaan stok fisik barang, dan mencetak struk belanja. Dibatasi dari perubahan harga modal, modifikasi stok opname manual, atau penghapusan master katalog.
3. **Pembeli**:
   - Tingkat literasi teknologi: Pengguna aplikasi belanja daring umum.
   - Hak Akses: Menelusuri katalog produk publik, melakukan pemesanan belanja daring (setelah login Google), melakukan pembayaran non-tunai via QRIS/VA, dan memantau riwayat transaksi mandiri.

### 2.4. Batasan-Batasan Sistem (Constraints)
1. **Autentikasi**: Menggunakan Google Sign-In via Google OAuth 2.0; tidak menyediakan pendaftaran akun menggunakan username dan password lokal.
2. **Platform Klien**: Dioptimalkan untuk perangkat Android (min SDK 24, Android 7.0+) baik gawai smartphone maupun tablet kasir.
3. **Konektivitas Jaringan**: Memerlukan sambungan internet aktif (WiFi toko atau seluler 4G) untuk sinkronisasi terpusat ke cloud backend.
4. **Keamanan Data & Transaksi**: Pertukaran data API dienkripsi melalui protokol HTTPS dengan otorisasi JWT bertanda tangan HMAC-SHA256.
5. **Pencetakan Nota Kasir**: Mendukung format cetak struk thermal 58mm/80mm Bluetooth berbasis perintah ESC/POS serta opsi struk digital PDF/tangkapan layar.
6. **Kebijakan Pengembalian (Return & Refund)**: Tidak mendukung *cash refund* otomatis via payment gateway pada rilis v1.0. Penggantian barang cacat dilakukan secara fisik langsung di toko dalam kurun 1x24 jam dengan membawa nota sah.
7. **Jangkauan Pengantaran**: Layanan antar gratis dibatasi khusus untuk pemesanan dalam radius maksimal 3 km / 1 desa yang sama.

### 2.5. Asumsi dan Ketergantungan Operasional Toko
1. Toko fisik memiliki gawai tablet/HP Android aktif di meja kasir serta koneksi internet stabil (WiFi/paket data) untuk memproses transaksi penjualan.
2. Server PostgreSQL v18, runtime Go, dan penyimpanan Cloudflare R2 aktif pada infrastruktur cloud.
3. Kredensial Google Cloud Platform (GCP) OAuth Console terkonfigurasi dengan SHA-1 fingerprint aplikasi Android.
4. Akun sandbox Payment Gateway Duitku aktif dengan Merchant Code dan API Key yang valid.

### 2.6. Alur Hak Akses Pengguna & Belanja Publik (Konfirmasi SRS 2.7)
* **Katalog Publik (Guest Mode)**: Pengguna dapat langsung membuka aplikasi dan melihat daftar produk, foto, harga jual, dan status ketersediaan barang tanpa melalui proses login.
* **Keranjang & Checkout**: Saat pengguna menekan tombol *"Tambah ke Keranjang"* atau *"Beli Sekarang"*, sistem memunculkan prompt dialog Google Sign-In. Pengguna harus berhasil terautentikasi sebelum pesanan masuk ke database.

### 2.7. Aturan Ambang Batas Stok Minimum Default (Rule-Based Restock)
Untuk memenuhi komponen komputasional *rule-based* pada `TMG-36` / `TMG-37`, sistem menetapkan ambang batas minimum default per kategori:
1. **Bahan Sembako Utama (Beras & Minyak Goreng)**: Default `min_stock = 10` unit.
2. **Bahan Pokok Harian (Gula, Tepung, Telur)**: Default `min_stock = 5` unit.
3. **Makanan Instan & Makanan Ringan (Mi Instan, Biskuit)**: Default `min_stock = 20` unit.
4. **Minuman Kemasan & Bumbu Dapur**: Default `min_stock = 10` unit.
5. **Kustomisasi Per Produk**: Pemilik toko dapat mengubah nilai `min_stock` pada masing-masing produk melalui form edit barang jika memiliki perlakuan khusus.

---

## BAB 3: KEBUTUHAN ANTARMUKA EKSTERNAL (EXTERNAL INTERFACE REQUIREMENTS)

### 3.1. Antarmuka Pengguna (User Interfaces)
Aplikasi Tomugo menyediakan 3 antarmuka terpisah berbasis peran pengguna pada satu aplikasi Flutter:
1. **Antarmuka Kasir (POS Screen)**:
   - Tata letak ergonomis layar sentuh dengan pilihan mode grid dan list kartu produk.
   - Keypad numerik cepat untuk nominal uang tunai dan kalkulasi kembalian otomatis.
   - Dialog pratinjau nota belanja dengan aksi simpan PDF atau cetak langsung printer Bluetooth thermal.
2. **Antarmuka Pemilik (Owner Dashboard)**:
   - Panel ringkasan omzet harian, laba kotor, dan jumlah transaksi.
   - Daftar barang menipis (*Low Stock Alert Banner*) yang menuntut *restock* segera.
   - Formulir manajemen produk katalog, foto, harga modal, harga jual, dan stok minimum.
3. **Antarmuka Pembeli (Buyer Home Screen)**:
   - Banner toko aktif / status buka-tutup.
   - Grid katalog sembako publik dengan pencarian instan dan filter kategori.
   - Keranjang belanja, pilihan metode bayar (Tunai saat ambil vs QRIS/VA Duitku), dan pelacak status pesanan.

---

### 3.2. Antarmuka Perangkat Lunak (Software Interfaces)

#### 3.2.1. Antarmuka Basis Data Terpusat: PostgreSQL v18
* **Driver**: `github.com/jackc/pgx/v5/pgxpool`
* **Protokol**: TCP Port 5432 / PostgreSQL Wire Protocol v3
* **Karakteristik**: Mendukung connection pooling adaptif (`MaxConns = 25`, `MinConns = 5`), transaksi atomik ACID, dan enum PostgreSQL native.

#### 3.2.2. Antarmuka Media Penyimpanan: Cloudflare R2 (S3 API)
* **SDK**: AWS SDK for Go v2 (`github.com/aws/aws-sdk-go-v2/service/s3`)
* **Protokol**: REST HTTPS S3-compatible API
* **Fungsi**: Mengunggah foto produk resolusi terkompresi WebP dan menyajikan URL aset statis melalui Cloudflare CDN tanpa biaya egress (*zero egress fee*).

#### 3.2.3. Antarmuka Layanan Autentikasi: Google OAuth 2.0
* **Endpoint Verifikasi**: `GET https://oauth2.googleapis.com/tokeninfo?id_token=<google_id_token>`
* **Fungsi**: Memvalidasi integritas tanda tangan Google ID Token yang dikirimkan oleh aplikasi Flutter sebelum backend menerbitkan token JWT internal aplikasi Tomugo.

---

#### 3.2.4. Antarmuka Payment Gateway: Duitku API v2 (Hasil Spike TMG-111 / ADR-006)
Untuk memfasilitasi pembayaran daring non-tunai pembeli secara otomatis, Tomugo mengintegrasikan layanan **Duitku Payment Gateway (Mode Sandbox)**.

##### A. Endpoint Pembuatan Tagihan (Inquiry v2)
* **URL Sandbox**: `POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry`
* **Header**: `Content-Type: application/json`
* **Parameter Request Utama**:
  ```json
  {
    "merchantCode": "D12345",
    "paymentAmount": 34000,
    "paymentMethod": "SP",
    "merchantOrderId": "TMG-ORDER-001",
    "productDetails": "Pembayaran Belanja Tomugo",
    "additionalParam": "",
    "merchantUserInfo": "pembeli@tomugo.id",
    "customerVaName": "Pembeli Tomugo",
    "email": "pembeli@tomugo.id",
    "phoneNumber": "081234567890",
    "itemDetails": [
      {
        "name": "Minyak Goreng 2L",
        "price": 34000,
        "quantity": 1
      }
    ],
    "callbackUrl": "http://localhost:8080/api/v1/payments/duitku/callback",
    "returnUrl": "http://localhost:8080/payments/success",
    "signature": "<MD5_HASH>",
    "expiryPeriod": 60
  }
  ```
* **Kalkulasi Signature Permintaan**:
  $$\text{signature} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$$
* **Parameter Response Utama**:
  - `statusCode`: `"00"` menandakan permintaan tagihan berhasil dibuat.
  - `paymentUrl`: URL halaman pembayaran Duitku Pop.
  - `vaNumber`: Nomor Virtual Account bank tujuan transfer.
  - `qrString`: Konten payload string QRIS dinamis untuk dipindai melalui aplikasi e-wallet / mobile banking.
  - `reference`: ID unik referensi transaksi dari Duitku (disimpan pada `orders.payment_ref`).

##### B. Endpoint Notifikasi Pembayaran (Webhook Callback)
* **Rute Backend**: `POST /api/v1/payments/duitku/callback`
* **Header**: `Content-Type: application/x-www-form-urlencoded`
* **Kalkulasi Verifikasi Signature Callback**:
  $$\text{callback\_signature} = \text{MD5}(\text{merchantCode} + \text{amount} + \text{merchantOrderId} + \text{apiKey})$$
* **Alur Penanganan Webhook**:
  1. Backend memvalidasi `signature` yang dikirim Duitku sesuai dengan rumus di atas.
  2. Jika `signature` valid dan `resultCode == "00"`, status pesanan pada tabel `orders` diperbarui dari `pending` menjadi `paid`.
  3. Mengembalikan respons HTTP 200 dengan body string `"OK"`.

---

#### 3.2.5. Antarmuka Layanan Kurir & Ongkos Kirim: Biteship API (Testing Mode)
* **Endpoint Tarif Ongkir**: `POST https://api.biteship.com/v1/rates/couriers`
* **Endpoint Order Penjemputan**: `POST https://api.biteship.com/v1/orders`
* **Header**: `Authorization: Bearer biteship_test.<api_key>`
* **Fungsi**: Menghitung tarif pengiriman multi-ekspedisi real-time dan memesan kurir pengantaran sembako ke rumah pembeli.

---

### 3.3. Antarmuka Komunikasi (Communication Interfaces)
1. **Protokol**: RESTful API melalui HTTPS dengan enkripsi TLS v1.3.
2. **Format Data**: Seluruh pertukaran payload *request* dan *response* menggunakan format terstruktur JSON (*JavaScript Object Notation*), kecuali callback form-urlencoded dari Duitku.
3. **Format Header Keamanan**:
   - `Authorization: Bearer <jwt_access_token>`
   - `Content-Type: application/json`
   - `Accept: application/json`

---

### 3.4. Logika Komputasional Rule-Based: Peringatan Stok Menipis & Restock (REQ-STK-03 / TMG-36 / TMG-36, TMG-37)

Sesuai ketentuan **Panduan Tugas Akhir/Proyek Perangkat Lunak Bab 3.4 (Komponen Komputasional)**, TOMUGO menerapkan komponen komputasional berbasis aturan (*rule-based computation system*) untuk mengotomasi deteksi dini dan memicu peringatan restock barang toko kelontong sebelum terjadi kehabisan stok (*stockout*).

#### 3.4.1. Model Matematis & Rumus Evaluasi Aturan (Rule Model)

Didefinisikan parameter sistem untuk setiap komoditas barang $i \in \{1, 2, \dots, N\}$:
* $S_i \in \mathbb{Z}$: Kuantitas stok fisik barang yang tercatat pada sistem saat ini (*current inventory stock level*).
* $M_i \in \mathbb{Z}^+$: Nilai ambang batas minimum stok (*minimum threshold*) yang ditetapkan per produk atau diturunkan dari kategori default toko kelontong.
* $D_i \in \mathbb{N}$: Defisit kuantitas stok barang terhadap batas aman restock (*stock deficit* / rekomendasi restock minimal).
* $R_i$: Status peringatan visual restock pada dashboard manajemen pemilik (*restock alert label*).

Rumus perhitungan defisit stok $D_i$:
$$D_i = \max(0, M_i - S_i)$$

Fungsi inferensi keputusan berbasis aturan (*rule-based decision function*) $f(S_i, M_i) \to R_i$:

$$\text{IF } S_i \le 0 \implies R_i = \text{"Habis" (Kritis)}$$
$$\text{ELSE IF } S_i \le M_i \implies R_i = \text{"Segera restock" (Peringatan)}$$
$$\text{ELSE } \implies R_i = \text{"Aman" (Stok Cukup)}$$

#### 3.4.2. Matriks Ambang Batas Minimum Default per Kategori ($M_{\text{default}}$)

Berdasarkan kesepakatan wawancara kebutuhan dan konfirmasi pemilik toko kelontong mitra (**Appendix C.4 / TMG-113**), sistem menetapkan nilai ambang batas minimum standar untuk setiap kelompok komoditas sebagai berikut:

| No | Kategori Komoditas Barang | Karakteristik Perputaran (*Turnover*) | Nilai Default ($M_{\text{default}}$) | Satuan Acuan |
| :-: | :--- | :--- | :-: | :--- |
| 1 | **Bahan Sembako Utama** (Beras, Minyak Goreng) | Perputaran sangat tinggi, kebutuhan pokok esensial harian | **10** | Karung / Pouch 2L |
| 2 | **Bahan Pokok Harian** (Gula Pasir, Tepung Terigu, Telur) | Perputaran tinggi dengan masa simpan relatif stabil | **5** | Kilogram / Pack |
| 3 | **Makanan Instan & Camilan** (Mi Instan, Biskuit) | Volume penjualan unit tinggi dan frekuensi beli cepat | **20** | Bungkus / Pcs |
| 4 | **Minuman Kemasan & Bumbu Dapur** (Kopi, Teh, Saus/Kecap) | Perputaran stabil dan ragam varian banyak | **10** | Sachet / Botol |
| 5 | **Kategori Umum Lainnya** | Komoditas sekunder toko | **5** | Unit / Pcs |

*Catatan fleksibilitas*: Nilai default di atas diterapkan otomatis saat komoditas baru ditambahkan, namun pemilik toko tetap diberikan kewenangan (*override*) mengubah nilai $M_i$ pada masing-masing barang melalui formulir manajemen produk.

#### 3.4.3. Contoh Kasus Perhitungan Numerik (Panduan Dosen 3.4)

Toko kelontong Tomugo memiliki 3 produk sampel dengan data inventaris sebagai berikut:

1. **Produk A: Beras Pandan Wangi 5kg**
   * Kategori: Sembako Utama $\implies M_A = 10$ unit.
   * Transaksi kasir POS mengurangi stok fisik hingga $S_A = 4$ unit.
   * Evaluasi aturan: Karena $S_A \le M_A$ ($4 \le 10$) dan $S_A > 0$, maka:
     $$R_A = \text{"Segera restock"}$$
     $$D_A = \max(0, 10 - 4) = 6 \text{ unit}$$
   * *Aksi Sistem*: Produk A otomatis masuk ke banner peringatan dashboard Owner dengan label *"Segera restock"* dan rekomendasi pembelian restock minimal **6 unit**.

2. **Produk B: Minyak Goreng Sania 2L**
   * Kategori: Sembako Utama $\implies M_B = 10$ unit.
   * Penjualan habis hingga stok fisik $S_B = 0$ pouch.
   * Evaluasi aturan: Karena $S_B \le 0$ ($0 \le 0$), maka:
     $$R_B = \text{"Habis"}$$
     $$D_B = \max(0, 10 - 0) = 10 \text{ unit}$$
   * *Aksi Sistem*: Produk B ditandai warna merah dengan status *"Habis"* pada dashboard Owner dan katalog pembeli online secara otomatis menandai status stok sebagai *"Habis"*.

3. **Produk C: Gula Pasir Gulaku 1kg**
   * Kategori: Bahan Pokok Harian $\implies M_C = 5$ unit.
   * Stok fisik saat ini $S_C = 14$ unit.
   * Evaluasi aturan: Karena $S_C > M_C$ ($14 > 5$), maka:
     $$R_C = \text{"Aman"}$$
     $$D_C = \max(0, 5 - 14) = 0 \text{ unit}$$
   * *Aksi Sistem*: Produk C tidak memicu peringatan restock dan tidak ditampilkan pada daftar low stock alert dashboard.

---

## APPENDIX C: DAFTAR KEBUTUHAN TBD & HASIL KONFIRMASI PEMILIK TOKO (TIKET TMG-113)

Pada tahap awal perancangan Sprint 1, terdapat 6 pertanyaan dan asumsi terbuka yang berstatus *To Be Determined* (TBD). Melalui pelaksanaan tiket **TMG-113**, seluruh butir telah dikonfirmasikan langsung dengan pemilik toko kelontong mitra. Berikut adalah hasil konfirmasi resmi dan analisis dampaknya pada sistem:

| No | Butir Pertanyaan / Asumsi Terbuka | Jawaban & Konfirmasi Pemilik Toko | Dampak Teknis & Kebutuhan Terkait | Status |
| :---: | :--- | :--- | :--- | :---: |
| **1** | **Hak Akses Katalog vs Keranjang Belanja**<br>*Apakah katalog boleh dilihat tanpa login, sedangkan keranjang dan checkout wajib login? (SRS 2.7)* | **Disetujui.** Pembeli harus bisa langsung melihat etalase katalog dari rumah tanpa hambatan pendaftaran akun (*low friction*). Namun, saat memasukkan ke keranjang belanja dan checkout, pembeli wajib login Google agar identitas pemesan, nomor kontak, dan alamat tersimpan pasti. | **REQ-ORD-01 & REQ-ORD-02**:<br>Endpoint `GET /api/v1/products` dibuat publik tanpa middleware JWT. Endpoint `POST /api/v1/orders` dan `POST /api/v1/cart` diwajibkan header `Authorization: Bearer <token>`. | **RESOLVED** |
| **2** | **Kesiapan Perangkat & Jaringan Toko**<br>*Apakah toko fisik memiliki perangkat (HP/tablet/laptop) dan koneksi internet stabil untuk kasir?* | **Tersedia.** Toko fisik telah menyediakan 1 unit tablet Android di meja kasir dan koneksi internet WiFi toko (didukung cadangan paket data 4G seluler). Toko tidak menggunakan komputer PC desktop. | **REQ-UX-01 (TMG-22)**:<br>Antarmuka kasir POS Flutter didesain *touch-friendly* dengan tombol keypad angka besar, mendukung orientasi layar sentuh tablet, dan alur checkout kilat tanpa keyboard fisik. | **RESOLVED** |
| **3** | **Format Penerbitan Nota Transaksi**<br>*Apakah nota kasir cukup berupa tampilan digital / PDF, atau wajib mencetak fisik? Apakah ada printer di toko?* | **Keduanya diperlukan.** Toko memiliki printer kasir thermal Bluetooth 58mm/80mm di meja kasir. Pelanggan fisik meminta struk kertas, sedangkan pembeli online cukup melihat nota digital / PDF yang dapat dibagikan via WhatsApp. | **REQ-POS-03 (TMG-43)**:<br>Sistem menyediakan dialog nota digital dengan opsi unduh PDF serta integrasi direct-print via Bluetooth menggunakan perintah ESC/POS. | **RESOLVED** |
| **4** | **Ambang Batas Stok Minimum Restock**<br>*Berapa batas stok minimum yang menjadi acuan peringatan restock untuk setiap kategori barang?* | **Disepakati nilai default per kategori:**<br>- Beras & Minyak Goreng: $\le$ 10 unit.<br>- Gula, Tepung, Telur: $\le$ 5 unit.<br>- Mi Instan & Makanan Ringan: $\le$ 20 unit.<br>- Minuman & Bumbu: $\le$ 10 unit.<br>Pemilik tetap diberikan opsi mengubah batas khusus pada master produk. | **REQ-STK-03 (TMG-36 / TMG-36, TMG-37)**:<br>Logika komputasional rule-based: Jika `stock <= min_stock`, item otomatis masuk ke daftar peringatan *"Segera Restock"*. Database kolom `products.min_stock` menampung nilai ambang batas ini. | **RESOLVED** |
| **5** | **Jam Operasional & Jangkauan Pengantaran**<br>*Kapan jam operasional toko dan bagaimana batas wilayah pengantaran pesanan gratis?* | **Jam Operasional:** Pukul 07.00 – 21.00 WIB setiap hari.<br>**Batas Antar Gratis:** Khusus pelanggan dalam 1 desa / kelurahan yang sama dengan radius maksimal 3 km dari toko fisik. Pemesanan di luar desa diarahkan ambil sendiri (*pick-up*) atau kurir ekspedisi. | **REQ-ORD-03 & Modul Pengiriman**:<br>Aplikasi menampilkan status *"Toko Tutup"* di luar jam operasional. Fitur gratis ongkir memvalidasi jarak radius desa ($\le$ 3 km). | **RESOLVED** |
| **6** | **Kebijakan Retur & Pengembalian Dana (Refund)**<br>*Apakah perlu disediakan fitur pengembalian dana (refund) uang otomatis di aplikasi?* | **Tidak perlu untuk v1.0 (Out of Scope).** Toko tidak melayani pengembalian uang tunai. Jika ada barang cacat/rusak, pembeli menukar barang secara fisik langsung di toko dalam waktu 1x24 jam dengan menunjukkan bukti struk pembelian sah. | **Bab 2.4 Batasan Sistem**:<br>Fitur refund otomatis ditiadakan dari lingkup v1.0. Digantikan dengan Standar Operasional Prosedur (SOP) penukaran barang fisik secara manual di toko. | **RESOLVED** |

---

### Sign-Off & Status Verifikasi Tiket TMG-113 & TMG-111
* **Diverifikasi oleh**: Aslih Maulana Syadat (Product Owner / Analis Sistem)
* **Tanggal Sign-Off**: 11 November 2026
* **Status**: Seluruh butir pertanyaan terbuka pada Appendix C telah tervalidasi dan siap menjadi acuan teknis implementasi fitur Sprint 2 (Katalog Pembeli `TMG-44`, Peringatan Stok `TMG-36`, dan Transaksi POS `TMG-38`) serta Spesifikasi Antarmuka Software Bab 3.2.4 (Duitku Sandbox) telah tervalidasi tuntas.
