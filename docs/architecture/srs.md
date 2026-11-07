# Spesifikasi Kebutuhan Perangkat Lunak (SRS) - Tomugo
## Standard IEEE 830: Bab 1 & Bab 2

- **Kode Tiket Jira**: `TMG-30`, `TMG-31` (SRS Bab 1 & Bab 2)
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt`)
- **Nama Sistem**: Tomugo (Toko Kelontong Modern)
- **Versi Dokumen**: 1.0.0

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
* **UMKM**: Usaha Mikro, Kecil, dan Menengah.

### 1.4. Dokumen Referensi
1. IEEE Std 830-1998: *Recommended Practice for Software Requirements Specifications*.
2. Dokumen Entity Relationship Diagram (ERD) Tomugo: `docs/architecture/erd.md`.
3. Spesifikasi Kontrak API OpenAPI 3.1: `docs/api/openapi.yaml`.
4. Panduan Kontribusi dan Arsitektur: `CONTRIBUTING.md` & `docs/architecture/adr.md`.

---

## BAB 2: DESKRIPSI KESELURUHAN (OVERALL DESCRIPTION)

### 2.1. Perspektif Produk
Tomugo merupakan sistem terpusat mandiri (*self-contained client-server system*) yang menghubungkan aplikasi *client* seluler Android (Flutter) dengan server backend (Golang Gin) melalui protokol aman RESTful API HTTPS. Penyimpanan berkas gambar produk menggunakan Cloudflare R2 (kompatibel S3 API) untuk efisiensi biaya dan performa tinggi.

### 2.2. Fungsi Produk & Matriks Kebutuhan (PPL-xx)

| Kode Kebutuhan | Kode Kartu | Deskripsi Kebutuhan Fungsional | Peran Utama |
| :--- | :--- | :--- | :--- |
| **REQ-SYS-01** | `PPL-01` | Data toko tersimpan terpusat dalam satu basis data PostgreSQL | Owner, Kasir, Pembeli |
| **REQ-AUTH-01**| `PPL-02` | Pengguna dapat masuk ke sistem menggunakan akun resmi Google | Owner, Kasir, Pembeli |
| **REQ-AUTH-02**| `PPL-03` | Sistem mengenali peran pengguna (Owner, Kasir, Pembeli) dan membatasi hak akses | Sistem / RBAC |
| **REQ-UX-01**  | `PPL-04` | Antarmuka kasir dan owner dirancang sederhana, ergonomis, dan mudah dipakai | Owner, Kasir |
| **REQ-PROD-01**| `PPL-05` | Owner dapat mengelola data barang (tambah, lihat, ubah, hapus) | Owner |
| **REQ-STK-01** | `PPL-06` | Stok barang tercatat secara persisten dan berkurang otomatis saat terjual | Kasir, Pembeli |
| **REQ-STK-02** | `PPL-07` | Riwayat mutasi inventaris barang tercatat rapi (audit stok masuk/keluar) | Owner |
| **REQ-STK-03** | `PPL-08` | Owner mendapatkan indikator/peringatan visual saat stok mendekati batas minimum | Owner |
| **REQ-POS-01** | `PPL-09` | Kasir dapat melayani transaksi belanja dan sistem menghitung total secara otomatis | Kasir |
| **REQ-POS-02** | `PPL-10` | Kasir memasukkan uang diterima dan sistem menghitung nominal kembalian otomatis | Kasir |
| **REQ-POS-03** | `PPL-11` | Sistem mencetak nota/struk belanja sebagai bukti sah pembelian | Kasir, Pembeli |
| **REQ-ORD-01** | `PPL-12` | Pembeli dapat menelusuri katalog barang, harga, dan ketersediaan stok dari rumah | Pembeli |
| **REQ-ORD-02** | `PPL-13` | Pembeli dapat menambahkan barang ke keranjang belanja dan melakukan checkout | Pembeli |
| **REQ-ORD-03** | `PPL-14..17`| Pembeli dan Owner dapat memantau status pesanan (menunggu, diproses, selesai) | Pembeli, Owner |
| **REQ-REP-01** | `PPL-26..27`| Owner dapat melihat rangkuman laporan penjualan dan laba kotor | Owner |
| **REQ-DOC-01** | `PPL-29..30`| Kolaborasi tim terdokumentasi rapi (Sprint board, GitHub Actions, SRS bertahap)| Tim Pengembang |

### 2.3. Karakteristik Pengguna
1. **Owner (Pemilik Toko)**:
   - Tingkat literasi teknologi: Menengah.
   - Hak Akses: Memiliki wewenang tertinggi. Mengelola harga, stok barang, melihat ringkasan keuangan, serta mengoperasikan fungsi kasir jika diperlukan.
2. **Kasir**:
   - Tingkat literasi teknologi: Dasar s.d. Menengah.
   - Hak Akses: Menjalankan fungsi kasir POS, memeriksa stok barang, dan mencetak struk belanja. Dibatasi dari perubahan harga modal atau penghapusan master katalog.
3. **Pembeli**:
   - Tingkat literasi teknologi: Pengguna aplikasi belanja daring umum.
   - Hak Akses: Melihat katalog produk aktif, membuat pesanan belanja daring, dan memantau riwayat pesanan pribadi.

### 2.4. Batasan-Batasan Sistem (Constraints)
1. **Autentikasi**: Hanya mendukung Google Sign-In melalui Google OAuth 2.0; tidak disediakan pendaftaran akun menggunakan username dan password lokal.
2. **Platform Klien**: Aplikasi mobile dioptimalkan untuk perangkat Android (min SDK 24, Android 7.0+).
3. **Konektivitas Jaringan**: Memerlukan sambungan internet aktif untuk sinkronisasi data terpusat ke cloud backend.
4. **Keamanan Transaksi**: Seluruh pertukaran data API dienkripsi melalui protokol HTTPS dengan otorisasi JWT bertanda tangan HMAC-SHA256.

### 2.5. Asumsi dan Kebergantungan
1. Server PostgreSQL v18 dan runtime Go aktif pada lingkungan infrastruktur yang terlindungi.
2. Google Cloud Platform (GCP) OAuth Console aktif untuk verifikasi token Google client ID.
3. Layanan Cloudflare R2 bucket tersedia untuk penampungan media gambar katalog.
