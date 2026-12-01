# Spesifikasi Kebutuhan Perangkat Lunak (Software Requirements Specification - SRS)
## Sistem Informasi Manajemen Toko: TOMUGO (Toko Muttoyah Go)
### Berdasarkan Standar IEEE Std 830-1998

---

- **Nama Proyek**: TOMUGO (Toko Muttoyah Go)
- **Status Siklus Proyek**: **Sprint 1–3 TELAH SELESAI (100% Done & Closed) | Sprint 4 AKTIF (Penyelesaian Laporan, Analitik & Rilis Final v1.0.0)**
- **Versi Dokumen**: 3.0.0-draft (Sprint 4: Kelengkapan Bab 5–6 & Appendix A–C - TMG-70)
- **Tanggal Rilis Dokumen**: 28 November 2026
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt`)
- **Backend & Database Engineer**: Muhammad Fajar Nugroho (`@mfajarninforutm`)
- **UI/UX Designer & Frontend Engineer**: Zakaria Mujur Prasetyo (`@jek`)
- **Scrum Master**: Rafli Khiyanuran B (`@raflikhiyanuran`)
- **Organisasi / Mitra**: Program Studi Informatika, Universitas Trunojoyo Madura & Toko Muttoyah

---

## DAFTAR ISI

```text
1. PENDAHULUAN (INTRODUCTION)
   1.1. Tujuan Dokumen (Purpose)
   1.2. Cakupan Produk (Scope of Product)
   1.3. Definisi, Akronim, dan Singkatan (Definitions, Acronyms, and Abbreviations)
   1.4. Dokumen Referensi (References)
   1.5. Gambaran Umum Dokumen (Document Overview)

2. DESKRIPSI KESELURUHAN (OVERALL DESCRIPTION)
   2.1. Perspektif Produk (Product Perspective)
   2.2. Fungsi Produk (Product Functions)
   2.3. Karakteristik Pengguna (User Characteristics)
   2.4. Batasan-Batasan Perancangan (Design Constraints)
   2.5. Asumsi dan Ketergantungan (Assumptions and Dependencies)
   2.6. Pembagian Tahapan Kebutuhan (Apportioning of Requirements)

3. KEBUTUHAN ANTARMUKA EKSTERNAL (EXTERNAL INTERFACE REQUIREMENTS)
   3.1. Kebutuhan Antarmuka Eksternal
        3.1.1. Antarmuka Pengguna (User Interfaces)
        3.1.2. Antarmuka Perangkat Keras (Hardware Interfaces)
        3.1.3. Antarmuka Perangkat Lunak (Software Interfaces)
        3.1.4. Antarmuka Komunikasi (Communications Interfaces)

4. FITUR SISTEM & KEBUTUHAN FUNGSIONAL (SYSTEM FEATURES)
   4.1. Kebutuhan Fungsional Terinci (REQ-AUTH s.d. REQ-DOC)
   4.2. Kebutuhan Basis Data Logis (Logical Database Requirements)
   4.3. Batasan Desain & Rekayasa Perangkat Lunak (Design Constraints)

5. KEBUTUHAN NON-FUNGSIONAL LAINNYA (OTHER NONFUNCTIONAL REQUIREMENTS)
   5.1. Kebutuhan Performa (Performance Requirements)
   5.2. Kebutuhan Keselamatan (Safety Requirements)
   5.3. Kebutuhan Keamanan (Security Requirements)
   5.4. Atribut Kualitas Perangkat Lunak (Software Quality Attributes)
   5.5. Aturan Bisnis (Business Rules - BR-x)

6. KEBUTUHAN LAINNYA (OTHER REQUIREMENTS)
   6.1. Penyelarasan Ambang Batas Stok & Dukungan Perangkat Cetak
   6.2. Lokalisasi Bahasa & Zona Waktu
   6.3. Kebutuhan Hukum, Lisensi & Kepatuhan

APPENDIX A: GLOSARIUM (GLOSSARY)
APPENDIX B: MODEL ANALISIS SISTEM (ANALYSIS MODELS)
   B.1. Diagram Use Case (Use Case Diagram)
   B.2. Alur Kasir POS & Checkout Daring
   B.3. Diagram Relasi Entitas Logis (Logical ERD)
   B.4. Diagram State Machine (Kasir POS & Siklus Pesanan Daring)
   B.5. Matriks Keterlacakan (PPL-xx, REQ-x, TMG-xx, dan Pengujian)
   B.6. Ringkasan Hasil Wawancara Pemilik Toko (Referensi Q1–Q23)
APPENDIX C: DAFTAR KEBUTUHAN TERBUKA (TBD LIST - TMG-113)
```

---

## 1. PENDAHULUAN (INTRODUCTION)

### 1.1. Tujuan Dokumen (Purpose)
Dokumen **Spesifikasi Kebutuhan Perangkat Lunak (*Software Requirements Specification* - SRS)** ini disusun berdasarkan acuan standar internasional **IEEE Std 830-1998** (*Recommended Practice for Software Requirements Specifications*). Dokumen ini bertujuan untuk:
1. Mendefinisikan secara menyeluruh kebutuhan fungsional, kebutuhan antarmuka eksternal, performa, batasan rancangan, serta atribut kualitas perangkat lunak dari sistem **TOMUGO (Toko Muttoyah Go)**.
2. Menjadi kontrak teknis dan tolok ukur verifikasi (*acceptance criteria*) antara mitra pemilik toko (Toko Muttoyah), System Analyst, tim pengembang perangkat lunak (*Frontend Flutter & Backend Golang*), serta Quality Assurance (QA).
3. Mendokumentasikan status implementasi perangkat lunak hingga **Sprint 4** di mana fitur inti kasir POS, stok atomik, *payment gateway* Duitku Sandbox, agregator kurir Biteship Sandbox, unggah presigned Cloudflare R2, serta laporan penjualan & laba historis telah selesai diimplementasikan dan lulus pengujian otomatis.

### 1.2. Cakupan Produk (Scope of Product)
**TOMUGO (Toko Muttoyah Go)** adalah platform digital terpadu berbasis aplikasi *mobile* dan *cloud backend* yang menggabungkan dua domain operasional utama ritel kelontong:
1. **Sistem Kasir Fisik (*Point of Sale* / POS)**: Digunakan secara harian oleh Kasir dan Pemilik Toko untuk mencatat penjualan langsung di meja kasir toko, kalkulasi total belanja dan kembalian otomatis menggunakan bilangan bulat Rupiah (*integer*), pengurangan kuantitas stok barang secara atomik (ACID), dan penerbitan nota belanja digital maupun fisik via printer *thermal Bluetooth* (ESC/POS).
2. **Platform Belanja Daring (*Ecommerce Sembako*)**: Memberikan kemudahan bagi warga sekitar dan pelanggan setia Toko Muttoyah untuk menelusuri katalog barang dagangan secara publik (*guest mode*) dari rumah, menambahkan pesanan ke keranjang belanja, melakukan *checkout*, dan membayar secara non-tunai melalui *payment gateway* resmi (Duitku Sandbox - QRIS dinamis & *Virtual Account*).

Sistem ini mentransformasi pembukuan konvensional berbasis kertas dan kalkulator manual menjadi ekosistem digital terpusat yang aman, transparan, dan terbebas dari kesalahan perhitungan (*zero human calculation error*).

### 1.3. Definisi, Akronim, dan Singkatan (Definitions, Acronyms, and Abbreviations)
* **ACID**: *Atomicity, Consistency, Isolation, Durability* (Prinsip transaksi basis data relasional).
* **API**: *Application Programming Interface* (Antarmuka pemrograman aplikasi).
* **Bru**: Bahasa penanda teks terstruktur deklaratif (*Bru Markup Language*) yang digunakan oleh REST client Bruno.
* **CDN**: *Content Delivery Network* (Jaringan pengiriman konten global untuk akselerasi aset statis).
* **DoD**: *Definition of Done* (Daftar kriteria baku penyelesaian suatu item pekerjaan/story).
* **ESC/POS**: *Epson Standard Code for Point of Sale* (Protokol kontrol standar untuk printer struk thermal).
* **ERD**: *Entity Relationship Diagram* (Diagram relasi entitas basis data).
* **FIFO**: *First-In, First-Out* (Metode mutasi inventaris barang).
* **FSM**: *Finite State Machine* (Model status transisi pesanan dan transaksi).
* **IEEE**: *Institute of Electrical and Electronics Engineers*.
* **JWT**: *JSON Web Token* (Standar token otorisasi antarsistem RFC 7519).
* **MD5**: *Message Digest Algorithm 5* (Fungsi hash kriptografis untuk kalkulasi signature Duitku).
* **OAuth**: *Open Authorization* (Protokol otentikasi standar terbuka Google OAuth 2.0).
* **POS**: *Point of Sale* (Perangkat lunak kasir transaksi jual-beli langsung).
* **QA**: *Quality Assurance* (Penjaminan mutu perangkat lunak).
* **RBAC**: *Role-Based Access Control* (Pengendalian akses berbasis peran: Pemilik, Kasir, Pembeli).
* **Scalar**: Pustaka modern visualisasi referensi API interaktif berbasis OpenAPI 3.1.
* **SOP**: Standar Operasional Prosedur.
* **SRS**: *Software Requirements Specification* (Spesifikasi Kebutuhan Perangkat Lunak).
* **TMG**: Kode prefix resmi proyek Jira untuk TOMUGO.
* **UMKM**: Usaha Mikro, Kecil, dan Menengah.
* **WebP**: Format kompresi gambar modern dengan efisiensi ukuran file hingga 30% lebih ringan tanpa penurunan mutu visual.

### 1.4. Dokumen Referensi (References)
1. **IEEE Std 830-1998**: *IEEE Recommended Practice for Software Requirements Specifications*, IEEE Computer Society, 1998.
2. **Dokumen Arsitektur & ERD TOMUGO**: [`docs/architecture/erd.md`](./erd.md).
3. **Dokumen Alur Data (DFD) TOMUGO**: [`docs/architecture/data-flow.md`](./data-flow.md).
4. **Catatan Rekayasa Arsitektur (ADR)**: [`docs/architecture/adr.md`](./adr.md).
5. **Spesifikasi Kontrak OpenAPI 3.1**: [`docs/openapi.yaml`](../openapi.yaml).
6. **Laporan Spike Evaluasi Payment Gateway Duitku (ADR-006)**: [`docs/architecture/payment-gateway-spike.md`](./payment-gateway-spike.md).
7. **Rencana & Matriks Kasus Uji Kualitas**: [`docs/qa/test-plan.md`](../qa/test-plan.md) dan [`docs/qa/test-cases.md`](../qa/test-cases.md).
8. **Dokumentasi Resmi Duitku API v2**: `https://docs.duitku.com`.
9. **Spesifikasi Bru Markup Language**: `https://docs.usebruno.com/bru-lang/overview`.
10. **Desain Teknis Payment Gateway & State Machine Transaksi (TMG-63)**: [`docs/architecture/payment-gateway-design.md`](./payment-gateway-design.md).
11. **Standar Rekayasa & Integritas Arsitektur (PostgreSQL, Security, Duitku, Biteship, R2)**: [`docs/architecture/ENGINEERING_STANDARDS.md`](./ENGINEERING_STANDARDS.md).

### 1.5. Gambaran Umum Dokumen (Document Overview)
Dokumen ini disusun menjadi enam bab utama dan tiga lampiran sesuai standar IEEE Std 830-1998:
- **Bab 1**: Menjelaskan tujuan, ruang lingkup produk, definisi istilah, dokumen rujukan, dan gambaran umum dokumen.
- **Bab 2**: Memberikan gambaran umum perspektif produk, fungsi produk, karakteristik pengguna, batasan perancangan, serta asumsi dan ketergantungan.
- **Bab 3**: Menjabarkan kebutuhan antarmuka eksternal (pengguna, perangkat keras, perangkat lunak, dan komunikasi).
- **Bab 4**: Merinci fitur sistem dan kebutuhan fungsional per modul (`REQ-x`), skema basis data logis, serta batasan desain rekayasa.
- **Bab 5**: Mendefinisikan kebutuhan non-fungsional lainnya mencakup performa, keselamatan, keamanan, atribut kualitas, dan aturan bisnis (`BR-x`).
- **Bab 6**: Menjelaskan kebutuhan khusus lainnya (penyelarasan stok, cetak thermal, lokalisasi WIB, serta kepatuhan lisensi).
- **Appendix A–E**: Menyajikan Glosarium (`Appendix A`), Model Analisis Sistem — Use Case, Alur Kasir & Checkout, ERD, State Machine, Matriks Keterlacakan `TMG-114`, Ringkasan Wawancara Q1–Q23 (`Appendix B`), Daftar TBD `TMG-113` (`Appendix C`), Ringkasan Verifikasi QA & Gladi UAT (`Appendix D`), serta Tautan Artefak Proyek (`Appendix E`).

#### Tabel 2: Konvensi Penamaan Kode Keterlacakan (`TMG-114`)
| Kode | Arti & Sumber | Penggunaan Wajib |
| :--- | :--- | :--- |
| **`PPL-xx`** | Kode *User Story* kebutuhan proyek (`PPL-01` s.d. `PPL-32`) | Judul dan label kartu Jira serta acuan skenario UAT |
| **`REQ-x`** | Kode *Requirement* fungsional pada dokumen SRS (`REQ-AUTH-01` s.d. `REQ-DOC-02`) | Spesifikasi kebutuhan sistem & matriks keterlacakan |
| **`TMG-xx`** | Kode kartu Jira resmi proyek TOMUGO (`TMG-10` s.d. `TMG-141`) | Nama branch kerja, pesan commit, dan judul Pull Request agar tertaut otomatis ke Jira |
| **`TC-x` / `UAT-xx`** | Kode skenario pengujian QA (`docs/qa/test-cases.md`) dan UAT (`docs/qa/uat-script.md`) | Verifikasi acceptance criteria pada pengujian otomatis & lapangan |

---

## 2. DESKRIPSI KESELURUHAN (OVERALL DESCRIPTION)

### 2.1. Perspektif Produk (Product Perspective)
TOMUGO dibangun sebagai sistem terpusat mandiri (*self-contained client-server architecture*) yang menghubungkan aplikasi seluler klien Android (Flutter) dengan server backend (Golang Fiber) melalui protokol aman RESTful API HTTPS:

```mermaid
flowchart TD
    subgraph ClientLayer ["Lapisan Klien (Flutter Mobile)"]
        A["Aplikasi Android TOMUGO\n(Pemilik, Kasir, Pembeli)"]
    end

    subgraph APILayer ["Lapisan Backend API (Golang Fiber)"]
        B["Reverse Proxy & Router HTTPS\nhttps://api-tomugo.zenx.my.id"]
        C["Modul Autentikasi & JWT RBAC"]
        D["Modul Manajemen Produk & Stok"]
        E["Modul Transaksi Kasir POS"]
        F["Modul Pemesanan Online (Orders)"]
        G["Modul Integrasi Payment Duitku"]
        H["Modul Profil Toko & Pengguna"]
        I["Scalar API Docs Engine (/docs)"]
    end

    subgraph DataLayer ["Lapisan Data & Media"]
        J[("PostgreSQL v18\n9 Tabel Relasional")]
        K[("Cloudflare R2 Bucket\nhttps://r2-tomugo.zenx.my.id")]
    end

    subgraph ExternalServices ["Layanan Eksternal"]
        L["Google OAuth 2.0 Identity Server"]
        M["Duitku Payment Gateway Sandbox API"]
        N["Printer Thermal Bluetooth (ESC/POS)"]
    end

    A <-->|HTTPS REST JSON & Bearer JWT| B
    A -.->|Direct Print Bluetooth ESC/POS| N
    B --> C & D & E & F & G & H & I
    C & D & E & F & G & H <--> J
    D & H <-->|S3 API AWS SDK v2| K
    C -->|Verifikasi ID Token| L
    G <-->|Inquiry v2 & Callback Webhook| M
```

#### 2.1.1. Antarmuka Sistem (System Interfaces)
- **Backend API Server**: Menghubungkan aplikasi Flutter dengan basis data relasional PostgreSQL v18 pada domain produksi terproteksi `https://api-tomugo.zenx.my.id`.
- **Object Storage S3**: Mengelola penyimpanan berkas gambar logo toko dan foto produk terkompresi WebP pada bucket Cloudflare R2 publik `https://r2-tomugo.zenx.my.id`.

#### 2.1.2. Antarmuka Pengguna (User Interfaces)
- **Mode Pemilik (Owner Dashboard)**: Menyajikan grafik ringkasan omzet, laba kotor, banner peringatan stok menipis (*low stock alert*), manajemen master katalog produk, kelola akun kasir, dan pengaturan profil toko.
- **Mode Kasir (POS Screen)**: Menyajikan daftar produk siap jual, keranjang kasir interaktif, papan tombol angka (*numpad*) cepat, kalkulasi otomatis total dan kembalian tunai, serta dialog penerbitan struk nota.
- **Mode Pembeli (Buyer Home)**: Menyajikan etalase katalog publik (*guest mode*), pencarian komoditas, keranjang belanja, checkout pemesanan online, serta pemilihan metode bayar online.

#### 2.1.3. Antarmuka Perangkat Keras (Hardware Interfaces)
- **Gawai Seluler / Tablet Android**: Ponsel cerdas atau tablet kasir Android (Minimal Android 7.0 Nougat / API 24).
- **Printer Kasir Thermal Bluetooth**: Perangkat cetak struk kertas lebar 58mm atau 80mm yang mendukung protokol ESC/POS via koneksi Bluetooth SPP (*Serial Port Profile*).

#### 2.1.4. Antarmuka Perangkat Lunak (Software Interfaces)
- **PostgreSQL v18 Engine**: Driver koneksi adaptif `github.com/jackc/pgx/v5/pgxpool` dengan transaksi ACID terisolasi.
- **Google OAuth 2.0**: Layanan verifikasi identitas `https://oauth2.googleapis.com/tokeninfo`.
- **Duitku Sandbox API v2**: Layanan gateway pembayaran daring `https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry`.
- **Scalar API Reference Engine**: Penyaji dokumentasi interaktif pada endpoint `/docs` dan `/scalar` bersumber dari `docs/openapi.yaml`.

#### 2.1.5. Antarmuka Komunikasi (Communications Interfaces)
- Protokol komunikasi berbasis HTTPS dengan sertifikat TLS v1.3 aktif.
- Pertukaran data menggunakan format JSON terstandarisasi, serta form-urlencoded untuk webhook callback gateway pembayaran.
- Seluruh endpoint privat diwajibkan menyertakan header keamanan `Authorization: Bearer <jwt_access_token>`.

#### 2.1.6. Batasan Memori dan Penyimpanan (Memory & Storage Constraints)
- Ukuran file APK Android dioptimalkan di bawah 35 MB melalui kompresi aset dan tree-shaking icon.
- Seluruh unggahan foto dikonversi secara otomatis di backend menjadi format WebP dengan batas ukuran file maksimal 2 MB dan dimensi proporsional untuk menghemat konsumsi memori gawai klien.

#### 2.1.7. Operasi Sistem (Operations)
- Sistem beroperasi 24/7 di cloud, dengan jam transaksi operasional kasir fisik toko mengikuti waktu operasional toko (07.00 – 21.00 WIB).
- Pemeliharaan skema basis data dieksekusi secara otomatis dan idempotent melalui fungsi `ensureTables` dan `ensureEnumTypes` pada saat container backend melakukan *bootstrapping*.

#### 2.1.8. Kebutuhan Adaptasi Lokasi (Site Adaptation Requirements)
- Lokasi operasional utama sistem adalah Toko Muttoyah (Telang, Kamal, Bangkalan).
- Penetapan koordinat titik toko fisik dan batasan radius pengantaran sembako gratis (maksimal 3 km / 1 desa) dapat dikonfigurasi melalui modul profil toko.

---

### 2.2. Fungsi Produk (Product Functions)
Matriks fungsi produk mengelompokkan fungsionalitas sistem berdasarkan pemetaan tiket Jira kanonikal (**TMG-***) beserta status realisasinya:

| Kode Fungsi | Kode Tiket | Deskripsi Fungsi Produk | Aktor Pengguna | Status Sprint 1 & 2 |
| :--- | :--- | :--- | :--- | :---: |
| **FN-SYS-01** | `TMG-10` | Penyimpanan data toko terpusat dan persisten dalam PostgreSQL v18 | Sistem, Semua Peran | **100% Selesai (Done)** |
| **FN-AUTH-01**| `TMG-18` | Autentikasi satu pintu menggunakan akun resmi Google OAuth 2.0 | Semua Peran | **100% Selesai (Done)** |
| **FN-AUTH-02**| `TMG-19` | Pengendalian hak akses berbasis peran (Pemilik, Kasir, Pembeli) | RBAC Engine | **100% Selesai (Done)** |
| **FN-UX-01**  | `TMG-22` | Antarmuka dasbor ramah pengguna untuk tablet dan smartphone | Pemilik, Kasir | **100% Selesai (Done)** |
| **FN-PROD-01**| `TMG-23` | Manajemen katalog barang, foto produk, harga modal, dan harga jual | Pemilik | **100% Selesai (Done)** |
| **FN-STK-01** | `TMG-32` | Pencatatan saldo stok persisten dan pengurangan otomatis saat terjual | Kasir, Pembeli | **100% Selesai (Done)** |
| **FN-STK-02** | `TMG-33` | Audit mutasi stok masuk, keluar, dan penyesuaian opname | Pemilik | **100% Selesai (Done)** |
| **FN-RULE-01**| `TMG-36` | Peringatan dini stok menipis dengan inferensi aturan komputasional | Pemilik | **100% Selesai (Done)** |
| **FN-POS-01** | `TMG-38` | Transaksi kasir POS dengan kalkulasi subtotal dan total integer Rupiah | Kasir, Pemilik | **100% Selesai (Done)** |
| **FN-POS-02** | `TMG-39` | Validasi penerimaan uang tunai dan perhitungan nominal kembalian | Kasir, Pemilik | **100% Selesai (Done)** |
| **FN-POS-03** | `TMG-42` | Penerbitan struk nota digital dan dukungan cetak thermal Bluetooth | Kasir, Pemilik | **100% Selesai (Done)** |
| **FN-ORD-01** | `TMG-44` | Penelusuran etalase katalog online publik tanpa kewajiban login | Pembeli / Tamu | **100% Selesai (Done)** |
| **FN-ORD-02** | `TMG-54` | Pengelolaan keranjang belanja dan formulir checkout pesanan | Pembeli | **100% Selesai (Done)** |
| **FN-PAY-01** | `TMG-111`| Riset spike, validasi inquiry, dan webhook payment gateway Duitku | Pembeli, Sistem | **100% Selesai (Done)** |
| **FN-DOC-01** | `TMG-30` | Penyusunan dokumentasi kebutuhan formal IEEE Std 830-1998 | System Analyst | **100% Selesai (Done)** |
| **FN-DOC-02** | `TMG-101`| Dokumentasi Scalar API Reference & Koleksi Pengujian Bruno Bru | Pengembang, QA | **100% Selesai (Done)** |

---

### 2.3. Karakteristik Pengguna (User Characteristics)

1. **Pemilik Toko (Role: `pemilik`)**:
   - **Tingkat Pendidikan / Keahlian**: Pengusaha UMKM dengan literasi teknologi gawai menengah.
   - **Hak Istimewa**: Memiliki wewenang administratif tertinggi pada sistem. Berhak mengubah data profil toko, mengelola harga beli/modal, harga jual, kuantitas stok barang, batas minimum *alert restock*, menambah dan menonaktifkan akun kasir, melihat rekapitulasi omzet dan laba kotor, serta melayani kasir POS.
2. **Kasir Toko (Role: `kasir`)**:
   - **Tingkat Pendidikan / Keahlian**: Karyawan toko dengan literasi teknologi operasional dasar hingga menengah.
   - **Hak Akses**: Berhak mengoperasikan menu Kasir POS, memilih barang belanjaan, memvalidasi nominal uang bayar, menerbitkan struk nota transaksi, serta memeriksa sisa stok fisik. Dibatasi secara mutlak dari akses melihat harga beli/modal barang, mengubah stok opname secara manual, menghapus produk dari database, atau melihat laporan laba bersih toko.
3. **Pelanggan / Pembeli (Role: `pembeli`)**:
   - **Tingkat Pendidikan / Keahlian**: Konsumen masyarakat umum pengguna smartphone Android.
   - **Hak Akses**: Berhak menelusuri katalog barang dagangan secara bebas tanpa login (*guest mode*). Saat ingin memasukkan barang ke keranjang belanja dan menyelesaikan pembayaran daring, pembeli diwajibkan melakukan autentikasi menggunakan akun Google untuk pengikatan data pemesan, alamat, dan nomor kontak.

---

### 2.4. Batasan-Batasan Perancangan (Design Constraints)
1. **Kebijakan Autentikasi Tunggal**: Sistem murni mengandalkan Google Sign-In via Google OAuth 2.0. Sistem tidak menyimpan kata sandi lokal (*passwordless*), mengeliminasi risiko kebocoran kredensial *hash* pada basis data.
2. **Kepatuhan Nilai Mata Uang Integer Rupiah**: Untuk mencegah galat presisi pecahan desimal (*floating-point rounding error*) pada transaksi kasir POS, seluruh kalkulasi moneter dan laporan keuangan wajib dihitung menggunakan bilangan bulat (`BIGINT` / `int64` Rupiah) dengan standarisasi zona waktu **`Asia/Jakarta` (WIB / UTC+7)**.
3. **Platform Sasaran Android-Only**: Aplikasi klien dikembangkan khusus untuk platform Android (Android SDK 24 s.d. Android 14+) dalam format distribusi APK dan AAB.
4. **Pencegahan Kebocoran Rahasia & Isolasi Data Sensitif**: Tidak boleh ada token akses, kunci privat API, kata sandi basis data, maupun email personal yang tertulis permanen (*hardcoded*) di repositori; serta field sensitif harga beli modal (`buy_price`) di-redaksi untuk peran non-Pemilik dan dilindungi RBAC (`TMG-87`).
5. **Integritas Pengiriman & Penyimpanan Media**: Tarif kurir ekspedisi luar desa dikunci via `rate_quote_id` server TTL (*Zero-Trust Payload*, `TMG-74`) dengan pemisahan bucket Cloudflare R2 publik (`public-assets`) vs privat (`private-docs`) via Presigned PUT/GET URL dan hanya menyimpan path relatif `object_key` di PostgreSQL (`TMG-134`).
6. **Kepatuhan Hak Cipta & Brand**: Nama resmi aplikasi adalah **TOMUGO (Toko Muttoyah Go)**. Seluruh teks, aset gambar, dan dokumentasi wajib selaras dengan identitas brand mitra resmi.
7. **Kebijakan Retur & Pengembalian Dana (Out of Scope v1.0)**: Sistem tidak memfasilitasi pengembalian dana (*refund*) uang secara otomatis via gateway. Pengembalian atau penukaran barang rusak dilakukan secara fisik langsung di toko dalam kurun 1x24 jam dengan membawa struk nota sah.

---

### 2.5. Asumsi dan Ketergantungan (Assumptions and Dependencies)
1. Perangkat tablet/ponsel kasir fisik di toko terhubung dengan jaringan internet yang stabil (koneksi WiFi toko atau paket data seluler 4G).
2. Printer kasir thermal Bluetooth berada dalam kondisi baterai/daya cukup dan telah berpasangan (*paired*) dengan perangkat kasir sebelum proses pencetakan dilakukan.
3. Server cloud hosting PostgreSQL v18, Redis/cache kuotasi, dan runtime Go aktif dengan uptime minimal 99,5%.
4. Layanan eksternal Google OAuth Console, Duitku Payment Gateway Sandbox, Biteship Agregator Kurir Sandbox (`Timeout: 10s`), serta Cloudflare R2 Object Storage beroperasi normal dan dapat dijangkau oleh server backend.

---

### 2.6. Pembagian Tahapan Kebutuhan (Apportioning of Requirements)
- **Sprint 1 (Fondasi Sistem — Selesai)**: Skema basis data terpusat PostgreSQL v18, otentikasi Google OAuth, otorisasi RBAC (Pemilik, Kasir, Pembeli), dasbor dasar Flutter, CRUD master produk dan foto WebP Cloudflare R2, serta setup CI/CD GitHub Actions.
- **Sprint 2 (Alur Kasir POS, Stok Atomik & Spike Duitku — Selesai)**: Transaksi kasir POS dengan total dan kembalian otomatis integer Rupiah, pemotongan stok atomik (anti-negatif), audit mutasi stok, *rule-based low stock alert*, katalog online publik, printer Bluetooth ESC/POS, migrasi domain `zenx.my.id`, dan riset spike Duitku & Biteship Sandbox.
- **Sprint 3 (Pemesanan Online & Pembayaran Otomatis — Selesai)**: Keranjang belanja dan checkout daring (`TMG-54`, `TMG-58`, `TMG-59`), integrasi Duitku Sandbox inquiry & webhook callback bertanda tangan (`TMG-62`, `TMG-64`, `TMG-120`), serta *state machine* pembatalan dan rollback stok atomik (`TMG-63`).
- **Sprint 4 (Pengiriman, Laporan, Analitik, R2 Presigned & Kesiapan UAT — Fitur & Backend Selesai)**: Kalkulasi ongkir desa gratis (`Rp0`) vs Biteship Sandbox anti-spoofing + webhook monoton (`TMG-74`), laporan penjualan & laba historis berbasis `cost_price_snapshot` zona WIB (`TMG-80`), daftar 5 produk terlaris (`TMG-84`), rekomendasi restock $\text{SMA}_3$ (`TMG-121`), proteksi HPP `buy_price` non-Owner (`TMG-87`), presigned upload Cloudflare R2 & pembersihan berkas yatim (`TMG-134`), serta persiapan naskah UAT (`TMG-116`) menuju UAT pemilik toko & rilis final `v1.0.0` (`TMG-124`, `TMG-125`).

---

## 3. KEBUTUHAN ANTARMUKA EKSTERNAL (EXTERNAL INTERFACE REQUIREMENTS)

### 3.1. Kebutuhan Antarmuka Eksternal (External Interface Requirements)

#### 3.1.1. Antarmuka Pengguna (User Interfaces)
Antarmuka pengguna dibangun menggunakan Flutter dengan desain responsif:
1. **Layar Kasir (POS Screen)**:
   - Menampilkan panel pemilihan produk dengan fitur pencarian teks instan dan filter kategori sembako.
   - Menyediakan keranjang kasir dinamis dengan penambahan kuantitas cepat (+/-) dan pencegahan otomatis pemilihan barang yang melebihi batas stok fisik toko.
   - Papan angka (*numpad*) untuk pengisian nominal uang tunai dengan tombol nominal cepat (*quick-cash shortcuts*: Uang Pas, Rp 20.000, Rp 50.000, Rp 100.000).
   - Dialog pratinjau nota belanja kasir dengan opsi simpan PDF atau cetak langsung ke printer Bluetooth thermal.
2. **Layar Pemilik (Owner Dashboard)**:
   - Ringkasan omzet penjualan harian, laba kotor, dan jumlah transaksi.
   - Banner peringatan dinamis produk kritis (*Habis* dan *Segera Restock*).
   - Formulir pengelolaan produk (tambah, lihat, ubah foto/kategori/harga, hapus).
   - Manajemen akun kasir (tambah kasir, aktivasi/nonaktifkan akun kasir).
   - Profil toko (nama toko, alamat, kontak WhatsApp, jam operasional).
3. **Layar Pembeli (Buyer Home Screen)**:
   - Mode tamu (*guest browsing*) yang memungkinkan penelusuran katalog sembako tanpa login.
   - Fitur keranjang belanja daring dan formulir ringkasan pesanan (*checkout*).
   - Pilihan metode bayar non-tunai (QRIS & Virtual Account Duitku).

#### 3.1.2. Antarmuka Perangkat Keras (Hardware Interfaces)
- **Koneksi Bluetooth SPP**: Aplikasi Android berkomunikasi langsung dengan printer kasir thermal ukuran kertas 58mm/80mm menggunakan pustaka ESC/POS.
- **Kamera Ponsel Android**: Digunakan untuk mengambil foto komoditas barang langsung dari meja toko atau memilih berkas gambar dari galeri perangkat.

#### 3.1.3. Antarmuka Perangkat Lunak (Software Interfaces)
- **Basis Data PostgreSQL v18**:
  - Driver: `github.com/jackc/pgx/v5/pgxpool`.
  - Protokol: TCP Port 5432 (PostgreSQL Wire Protocol v3).
  - Skema: 9 tabel relasional terpusat dengan integritas referensial dan penanganan transaksi ACID.
- **Object Storage Cloudflare R2**:
  - SDK: AWS SDK for Go v2 (`github.com/aws/aws-sdk-go-v2/service/s3`).
  - Endpoint Publik: `https://r2-tomugo.zenx.my.id`.
  - Fungsi: Mengunggah, menyimpan, dan menyajikan foto produk terkompresi WebP serta logo toko secara instan dengan *zero egress cost*.
- **Google OAuth 2.0 API**:
  - Endpoint Verifikasi Token: `GET https://oauth2.googleapis.com/tokeninfo?id_token=<google_id_token>`.
  - Fungsi: Memvalidasi integritas tanda tangan Google ID Token yang dikirimkan aplikasi seluler sebelum backend menerbitkan token JWT internal aplikasi TOMUGO.
- **Payment Gateway Duitku Sandbox v2**:
  - Endpoint Inquiry: `POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry`.
  - Endpoint Webhook Callback: `POST /api/v1/payments/duitku/callback`.
  - Algoritma Keamanan: Verifikasi hash signature MD5 dua arah untuk menjamin keaslian status transaksi pembayaran.

#### 3.1.4. Antarmuka Komunikasi (Communications Interfaces)
- **Protokol Jaringan**: RESTful API melalui HTTPS dengan enkripsi TLS v1.3.
- **Format Header Standar**:
  ```http
  Authorization: Bearer <jwt_access_token>
  Content-Type: application/json
  Accept: application/json
  ```
- **Spesifikasi Kontrak Terbuka**: Terpublikasikan secara real-time melalui Scalar API Reference di `https://api-tomugo.zenx.my.id/docs`.

---

## 4. FITUR SISTEM & KEBUTUHAN FUNGSIONAL (SYSTEM FEATURES)

### 4.1. Kebutuhan Fungsional Terinci (Detailed Functional Requirements)

#### 3.2.1. Modul Autentikasi & Otorisasi RBAC (REQ-AUTH)
- **REQ-AUTH-01 (Google Sign-In Masuk Tunggal)**:
  - *Deskripsi*: Pengguna dapat masuk ke sistem menggunakan akun Google resmi.
  - *Input*: `id_token` dari SDK Google Sign-In Flutter.
  - *Proses*: Backend memvalidasi integritas token ke server Google OAuth, mencocokkan `email` atau `google_id` pada tabel `users`, mendaftarkan pengguna baru secara otomatis jika belum ada (default role: `pembeli`), dan menerbitkan *Access Token* JWT (masa aktif 15 menit) serta *Refresh Token* acak 64-karakter (masa aktif 7 hari) yang disimpan pada tabel `sessions`.
  - *Output*: Objek data pengguna dan token otentikasi JWT.
- **REQ-AUTH-02 (Penegakan Hak Akses Peran / RBAC)**:
  - *Deskripsi*: Middleware backend `RequireRole` dan *route guard* Flutter memvalidasi wewenang setiap peran.
  - *Aturan*:
    - Rute `/api/v1/products` (POST, PUT, DELETE), `/api/v1/cashiers`, `/api/v1/store` (PUT, POST logo) khusus untuk role `pemilik`.
    - Rute `/api/v1/transactions` dan `/api/v1/stocks/deduct` dapat diakses oleh `pemilik` dan `kasir`.
    - Rute `/api/v1/catalog` dan `/api/v1/products` (GET) dapat diakses publik tanpa token.
    - Pelanggaran hak akses mengembalikan status HTTP 403 Forbidden.

#### 3.2.2. Modul Profil Toko & Manajemen Pengguna (REQ-STORE & REQ-USER)
- **REQ-STORE-01 (Pengaturan Identitas Toko)**:
  - *Deskripsi*: Pemilik dapat memperbarui nama toko resmi (`TOMUGO (Toko Muttoyah Go)`), alamat lengkap, nomor kontak WhatsApp, status buka/tutup toko, serta mengunggah logo toko.
  - *Tabel*: `store_settings`.
- **REQ-USER-01 (Pembaruan Profil Mandiri)**:
  - *Deskripsi*: Pengguna yang terautentikasi dapat memperbarui nama profil, nomor telepon WhatsApp, dan foto avatar.
- **REQ-USER-02 (Manajemen Akun Kasir oleh Owner)**:
  - *Deskripsi*: Pemilik dapat mendaftarkan akun kasir baru, memperbarui data kasir, mengaktifkan/menonaktifkan status aktif kasir, serta menghapus akses akun kasir.

#### 3.2.3. Modul Manajemen Produk & Kompresi Aset (REQ-PROD)
- **REQ-PROD-01 (Katalog Barang Persisten)**:
  - *Deskripsi*: Pemilik toko dapat menambahkan, melihat, memperbarui, dan menghapus data komoditas barang dagangan toko.
  - *Atribut Produk*: Nama barang, deskripsi, kategori sembako, harga modal/beli (`buy_price`), harga jual (`sell_price`), kuantitas stok fisik (`stock`), batas minimum restock (`min_stock`), satuan (`unit`), serta URL gambar.
- **REQ-PROD-02 (Kompresi Gambar WebP Otomatis)**:
  - *Deskripsi*: Setiap berkas foto produk yang diunggah diproses di backend dan dikonversi secara otomatis ke format WebP terkompresi sebelum disimpan pada bucket Cloudflare R2 publik `https://r2-tomugo.zenx.my.id`.

#### 3.2.4. Modul Manajemen Stok, Mutasi & Komputasi Rule-Based (REQ-STK & REQ-RULE)
- **REQ-STK-01 (Pengurangan Stok Atomik & Anti-Negatif)**:
  - *Deskripsi*: Pemotongan kuantitas stok saat terjadi transaksi penjualan kasir dieksekusi secara atomik dalam satu blok transaksi basis data dengan penguncian baris (*row-level locking*):
    ```sql
    UPDATE products SET stock = stock - $1 WHERE id = $2 AND stock >= $1;
    ```
  - *Aturan*: Jika sisa stok tidak mencukupi, transaksi kasir dibatalkan (*rollback*) dengan status HTTP 400 Bad Request dan pesan galat `"stok produk tidak mencukupi"`.
- **REQ-STK-02 (Audit Mutasi Stok Terperinci)**:
  - *Deskripsi*: Setiap penambahan stok (restock), penjualan kasir (POS), pesanan online, atau penyesuaian opname manual dicatat secara permanen pada tabel `stock_movements`.
- **REQ-RULE-01 (Logika Komputasional Rule-Based: Peringatan Stok Menipis)**:
  - *Deskripsi*: Sistem mengevaluasi status kesehatan inventaris menggunakan model inferensi berbasis aturan (*rule-based decision function*).
  - *Model Matematis*:
    Didefinisikan untuk setiap produk $i \in \{1, 2, \dots, N\}$:
    - $S_i$: Sisa kuantitas stok fisik saat ini (*current inventory stock level*).
    - $M_i$: Nilai ambang batas minimum (*minimum threshold*) yang ditetapkan per produk atau diturunkan dari kategori default.
    - $D_i$: Defisit kuantitas kebutuhan restock minimal.
    - $R_i$: Status peringatan visual restock.
    
    Perhitungan defisit stok:
    $$D_i = \max(0, M_i - S_i)$$
    
    Fungsi inferensi keputusan:
    $$\text{IF } S_i \le 0 \implies R_i = \text{"Habis" (Kritis)}$$
    $$\text{ELSE IF } S_i \le M_i \implies R_i = \text{"Segera restock" (Peringatan)}$$
    $$\text{ELSE } \implies R_i = \text{"Aman" (Stok Cukup)}$$

  - *Matriks Ambang Batas Default per Kategori*:
    1. **Bahan Sembako Utama** (Beras, Minyak Goreng): $M_{\text{default}} = 10$ unit.
    2. **Bahan Pokok Harian** (Gula, Tepung Terigu, Telur): $M_{\text{default}} = 5$ unit.
    3. **Makanan Instan & Camilan** (Mi Instan, Biskuit): $M_{\text{default}} = 20$ unit.
    4. **Minuman Kemasan & Bumbu Dapur** (Kopi, Teh, Kecap): $M_{\text{default}} = 10$ unit.
    5. **Kategori Lainnya**: $M_{\text{default}} = 5$ unit.
- **REQ-RULE-02 (Rekomendasi Jumlah Restock — Simple Moving Average 3 Periode - TMG-121)**:
  - *Deskripsi*: Di samping peringatan stok menipis (`REQ-RULE-01`), sistem menghitung perkiraan kebutuhan penjualan minggu berikutnya menggunakan metode *Simple Moving Average* 3 periode ($\text{SMA}_3$) dari data transaksi kasir POS dan pesanan online yang sah selama 3 minggu terakhir (21 hari terakhir).
  - *Rumus Komputasional*:
    $$\text{SMA}_3 = \text{round}\left(\frac{W_1 + W_2 + W_3}{3}\right)$$
    $$\text{RecommendedRestock} = \max\left(0,\; \max(M_i, \text{SMA}_3) - S_i\right)$$
    di mana $W_1, W_2, W_3$ adalah total unit terjual pada minggu ke-1 (15–21 hari lalu), minggu ke-2 (8–14 hari lalu), dan minggu ke-3 (0–7 hari terakhir), $M_i$ adalah batas minimum stok, dan $S_i$ adalah stok fisik saat ini.
  - *Contoh Perhitungan*: Jika produk memiliki penjualan 3 minggu terakhir $W_1 = 20$, $W_2 = 25$, $W_3 = 30$ unit dengan $M_i = 10$ dan sisa stok $S_i = 5$ unit, maka:
    $$\text{SMA}_3 = \frac{20 + 25 + 30}{3} = 25\text{ unit}$$
    $$\text{RecommendedRestock} = \max(0,\; \max(10, 25) - 5) = 20\text{ unit}$$

#### 3.2.5. Modul Transaksi Kasir Point of Sale (REQ-POS)
- **REQ-POS-01 (Kalkulasi Belanja Akurat Integer Rupiah)**:
  - *Deskripsi*: Kasir memilih beberapa barang belanjaan, sistem menghitung subtotal dan total transaksi secara otomatis menggunakan bilangan bulat integer Rupiah.
- **REQ-POS-02 (Validasi Uang Diterima & Kembalian Otomatis)**:
  - *Deskripsi*: Kasir memasukkan nominal uang tunai yang diserahkan pelanggan. Sistem menghitung uang kembalian:
    $$\text{change\_amount} = \text{paid\_amount} - \text{total\_amount}$$
  - *Aturan*: Jika $\text{paid\_amount} < \text{total\_amount}$, transaksi ditolak dengan pesan galat `"uang yang diterima kurang dari total belanja"`.
- **REQ-POS-03 (Penerbitan Struk Nota Transaksi & Cetak Thermal)**:
  - *Deskripsi*: Setiap transaksi kasir yang sukses menghasilkan kode struk unik (misal: `TRX-20261116-0001`), mencatat nama kasir, daftar item belanja, total, dan nominal kembalian.
  - *Dukungan Cetak*: Dialog nota pada aplikasi Flutter mendukung pencetakan langsung ke printer Bluetooth thermal dengan format ESC/POS serta opsi simpan bukti nota digital.

#### 3.2.6. Modul Katalog Pembeli & Checkout Ecommerce (REQ-ORD)
- **REQ-ORD-01 (Etalase Katalog Publik)**:
  - *Deskripsi*: Masyarakat luas dapat melihat seluruh komoditas sembako aktif, harga jual, dan status ketersediaan barang melalui rute publik `/api/v1/catalog` tanpa wajib login.
  - *Keamanan*: Field harga beli/modal (`buy_price`) dan batas minimum internal (`min_stock`) disembunyikan secara ketat dari respon publik.
- **REQ-ORD-02 (Keranjang & Pemesanan Belanja Online)**:
  - *Deskripsi*: Pembeli yang telah terautentikasi Google dapat memasukkan barang ke keranjang belanja, memilih metode pengantaran (ambil di toko / antar kurir desa), mengisi alamat pengantaran, dan membuat pesanan pada tabel `orders`.

#### 3.2.7. Modul Payment Gateway Duitku Sandbox (REQ-PAY)
- **REQ-PAY-01 (Pembuatan Tagihan Daring / Inquiry v2)**:
  - *Deskripsi*: Sistem menerbitkan permintaan pembayaran online ke endpoint Duitku Sandbox dengan formula signature aman:
    $$\text{signature} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$$
  - *Output*: Menerima URL halaman pembayaran Duitku Pop, string QRIS dinamis, nomor rekening Virtual Account, dan ID referensi transaksi Duitku.
- **REQ-PAY-02 (Verifikasi Webhook Callback)**:
  - *Deskripsi*: Endpoint callback `POST /api/v1/payments/duitku/callback` memverifikasi keaslian hash MD5 callback sebelum mengubah status pesanan dari `pending_payment` menjadi `paid`.
- **REQ-PAY-03 (State Machine Status Pesanan & Pembayaran Daring - TMG-63)**:
  - *Deskripsi*: Sistem mengelola siklus hidup status pesanan (`pending_payment` $\rightarrow$ `paid` $\rightarrow$ `processing` $\rightarrow$ `shipped` $\rightarrow$ `delivered` / `cancelled`) dengan matriks otorisasi transisi status yang ketat antara Pembeli, Kasir/Owner, dan Sistem (Webhook). Pembeli dilarang mengubah status setelah pesanan dibayar.
- **REQ-PAY-04 (Aturan Kedaluwarsa, Gagal Bayar & Rollback Stok Atomik - TMG-63)**:
  - *Deskripsi*: Tagihan pembayaran memiliki masa kedaluwarsa maksimal 30 menit (QRIS) dan 60 menit (Virtual Account). Apabila tagihan kedaluwarsa atau terjadi gagal bayar (`resultCode: "02"/"03"`), pesanan berpindah status ke `cancelled` dan seluruh stok barang dikembalikan ke basis data secara atomik (`stock = stock + qty`) dengan pencatatan audit pada `stock_movements`.
- **REQ-PAY-05 (Perlindungan Data Sensitif Transaksi / Anti-Data Leakage - TMG-63)**:
  - *Deskripsi*: Sistem secara mutlak dilarang menyimpan nomor kartu perbankan (PAN), kode keamanan CVV/CVC, OTP, atau PIN konsumen. Server hanya diizinkan menyimpan data referensi non-sensitif (`merchant_order_id`, `payment_ref`, `va_number`, `qr_string`, `amount`, `payment_status`). API key dan kredensial rahasia merchant dilindungi di environment variable dan dilarang terekspos ke respon JSON publik.

#### 3.2.8. Modul Laporan Penjualan, Laba & Produk Terlaris (`REQ-REP`)
- **REQ-REP-01 (Rekapitulasi Omzet & Laba Kotor Historis — `TMG-79`, `TMG-80`)**:
  - *Deskripsi*: Endpoint khusus Pemilik (`GET /api/v1/reports/sales?period=daily|weekly|monthly|custom`) mengagregasi omzet kasir POS langsung (memisahkan **tunai** vs **non-tunai**), omzet pesanan daring berstatus sah (`paid`, `processing`, `shipped`, `delivered`), total HPP historis menggunakan kolom `cost_price_snapshot` (sehingga perubahan `buy_price` produk di masa depan tidak mendistorsi laporan lampau), serta menandai `missing_cost_products` jika ada barang terjual tanpa HPP. Seluruh kalkulasi memakai bilangan bulat `BIGINT`/`int64` Rupiah dalam zona waktu **`Asia/Jakarta` (WIB / UTC+7)**.
- **REQ-REP-02 (Pemeringkatan Produk Terlaris 5 Teratas — `TMG-83`, `TMG-84`)**:
  - *Deskripsi*: Endpoint khusus Pemilik (`GET /api/v1/reports/top-products?period=week|month&limit=5`) mengidentifikasi 5 produk dengan jumlah unit terjual terbanyak dari gabungan transaksi POS sah (`status <> 'cancelled'`) dan pesanan daring sah (`status IN ('paid','processing','shipped','delivered')`) sebagai komponen *scoring* sederhana keputusan *restock*.
  - *Rumus Pemeringkatan*:
    $$\text{TotalSold}(p) = \sum_{t \in \text{POS}_{\text{valid}}} Q_{t,p} + \sum_{o \in \text{Online}_{\text{valid}}} Q_{o,p}$$
    $$\text{TotalRevenue}(p) = \sum_{t \in \text{POS}_{\text{valid}}} \text{Subtotal}_{t,p} + \sum_{o \in \text{Online}_{\text{valid}}} \text{Subtotal}_{o,p}$$
    Hasil diurutkan menurun berdasarkan $\text{TotalSold}(p)$ (*tie-breaker* $\text{TotalRevenue}(p)$ menurun, kemudian nama menaik) dengan `LIMIT 5`.
  - *Contoh Perhitungan (Periode Mingguan)*: Dalam 7 hari terakhir tercatat penjualan gabungan (POS + Online): Beras Ramos 5kg terjual 45 unit (Rp 3.150.000), Minyak Goreng 1L = 38 unit (Rp 684.000), Gula Pasir 1kg = 30 unit (Rp 510.000), Telur Ayam 1kg = 24 unit (Rp 672.000), Mi Instan Goreng = 20 unit (Rp 60.000), dan Tepung Terigu 1kg = 12 unit (Rp 144.000). Sistem mengambil **5 besar** dari rank 1 (Beras Ramos 5kg, 45 unit) hingga rank 5 (Mi Instan Goreng, 20 unit), sedangkan Tepung Terigu (12 unit) berada di peringkat ke-6 dan dikeluarkan dari hasil 5 teratas.

#### 3.2.9. Modul Dokumentasi & Pengujian API (REQ-DOC)
- **REQ-DOC-01 (Penyajian Scalar API Reference)**:
  - *Deskripsi*: Endpoint `/docs` dan `/scalar` menyajikan visualisasi dokumentasi interaktif yang membaca spesifikasi OpenAPI 3.1 dari file `docs/openapi.yaml`.
- **REQ-DOC-02 (Koleksi REST Client Bruno Berstandar Bru)**:
  - *Deskripsi*: Seluruh endpoint sistem didokumentasikan dan diuji menggunakan file deklaratif `.bru` pada folder `docs/api/bruno/` lengkap dengan environment `Production.bru` dan `Local.bru`.

---

### 4.2. Kebutuhan Basis Data Logis (Logical Database Requirements)
Basis data relasional PostgreSQL v18 mengelola **10 tabel inti terpadu**:
1. `users`: Menyimpan profil pengguna, identitas Google OAuth (`google_id`), peran (`pemilik`, `kasir`, `pembeli`), dan nomor telepon.
2. `sessions`: Menyimpan refresh token aktif, masa berlaku, dan pencabutan sesi (*revocation*).
3. `products`: Menyimpan katalog komoditas barang sembako, harga modal, harga jual, kuantitas stok fisik, batas minimum restock (`CHECK (stock >= 0)`), dimensi fisik pengiriman (`weight_gram`, `length_cm`, `width_cm`, `height_cm`), serta path relatif R2 `image_path` (`TMG-74`, `TMG-134`).
4. `stock_movements`: Menyimpan histori mutasi penambahan stok, pengurangan kasir, dan penyesuaian manual.
5. `transactions`: Menyimpan data induk struk transaksi kasir fisik POS, total belanja, nominal bayar, dan nominal kembalian.
6. `transaction_items`: Menyimpan rincian item komoditas POS beserta `cost_price_snapshot` historis (`TMG-80`).
7. `orders`: Menyimpan data induk pesanan daring pembeli ecommerce, nomor pesanan, `idempotency_key` unik, metode bayar Duitku, metadata kurir/kuotasi Biteship (`rate_quote_id`, `waybill_number`, `biteship_order_id`, `shipping_status_weight`, `actual_shipping_cost`), dan status pengiriman (`TMG-74`).
8. `order_items`: Menyimpan rincian item komoditas pesanan online beserta *snapshot* historis (`price_snapshot`, `cost_price_snapshot`, `weight_snapshot`).
9. `store_settings`: Menyimpan profil resmi toko (nama toko, alamat, kontak WhatsApp, jam operasional, dan logo).
10. `media_uploads`: Menyimpan rekam jejak presigned upload Cloudflare R2 (`object_key`, `bucket`, `visibility`, `status` `PENDING`/`ATTACHED`/`DELETED`) untuk pembersihan file yatim > 24 jam (`TMG-134`).

---

### 4.3. Batasan Desain & Rekayasa Perangkat Lunak (Design Constraints)
1. **Pola Arsitektur Bersih (Clean Architecture)**:
   - Backend Golang disusun modular: *Domain Entity*, *Repository Interface*, *Usecase Service*, *HTTP Handler*, dan *Infrastructure*.
   - Frontend Flutter disusun terstruktur: *Data Layer* (Model & Repository), *Domain Layer* (Entity & Usecase), dan *Presentation Layer* (Page, Widget, & Controller).
2. **Kepatuhan Tipe Data Finansial**: Seluruh variabel harga, subtotal, total, uang diterima, dan kembalian wajib menggunakan bilangan bulat integer Rupiah (`BIGINT` / `int64`) — dilarang menggunakan tipe pecahan (`float`).
3. **Kepatuhan Format Dokumen Pengujian API**: Menggunakan standar resmi Bru Markup Language (`.bru`) dengan pemisahan blok `meta`, `get/post`, `headers`, `auth:bearer`, dan `body:json`.
4. **Serialisasi JSON Ketat**: Seluruh struct Go memakai tag `json:"snake_case"` dan slice kosong wajib diinisialisasi (`make([]T, 0)`) agar tidak menghasilkan `null` pada klien Flutter.

---

## 5. KEBUTUHAN NON-FUNGSIONAL LAINNYA (OTHER NONFUNCTIONAL REQUIREMENTS)

### 5.1. Kebutuhan Performa (Performance Requirements)
1. **Waktu Respon API (*Response Time*)**: Waktu pemrosesan *request* pembacaan katalog dan penambahan item kasir di bawah **200 ms** pada kondisi jaringan normal.
2. **Kapasitas Konkurensi & Anti-Overselling**: Server backend mampu melayani transaksi konkuren menggunakan transaksi PostgreSQL atomik dan *row-level lock* (`SELECT ... FOR UPDATE`) tanpa terjadi *deadlock* atau alokasi stok berlebih.
3. **Kinerja Cetak Thermal**: Waktu pembuatan payload ESC/POS hingga printer thermal Bluetooth mencetak struk belanja tidak melebihi **3 detik**.
4. **Resiliensi HTTP & Pool Koneksi**: Seluruh pemanggilan API eksternal (Duitku dan Biteship) menggunakan `http.Client` kustom dengan batas waktu eksplisit **10 detik**, serta *connection pooling* `pgxpool` dengan pembatasan `MaxConns`, `ConnMaxLifetime`, dan *cursor-based pagination* untuk dataset riwayat besar.

---

### 5.2. Kebutuhan Keselamatan (Safety Requirements)
**Tidak berlaku.** Sistem TOMUGO merupakan perangkat lunak manajemen ritel toko sembako (kasir POS, inventaris, dan pemesanan daring) yang beroperasi pada perangkat mobile Android dan server cloud tanpa mengendalikan mesin industri, aktuator fisik berbahaya, maupun perangkat medis. Risiko kesalahan finansial dan stok ditangani melalui validasi integritas data pada Bab 5.3 dan 5.4.

---

### 5.3. Kebutuhan Keamanan (Security Requirements)
1. **Keamanan Transaksi & Zero-Trust Client Payload**:
   - Backend bertindak sebagai *single source of truth*. Klien Flutter dilarang mengirimkan nilai `price`, `discount`, `shipping_fee`, atau `total_amount` saat checkout; seluruh kalkulasi dihitung di sisi server berdasarkan basis data dan layanan logistik.
   - Aksi pembayaran dan pemotongan stok dilindungi kunci idempotensi (`orders.idempotency_key` dan `payment_transactions.provider_ref_id`).
2. **Manajemen API Key & Rahasia (*Zero Secret Leak*)**:
   - Seluruh kredensial sensitif (`DUITKU_API_KEY`, `BITESHIP_API_KEY`, `R2_ACCESS_KEY`, `JWT_SECRET`, DSN PostgreSQL) disimpan di variabel lingkungan (`.env`) dan dikecualikan dari repositori Git (dipantau via TruffleHog & Gitleaks pada CI).
   - Media pada Cloudflare R2 dipisah antara bucket `public-assets` (foto produk) dan `private-docs` (dokumen privat via Presigned GET URL berumur 5 menit); unggahan menggunakan Presigned PUT URL berumur 10 menit.
3. **Keamanan Webhook Bertanda Tangan (Duitku Signature)**:
   - Setiap callback notifikasi pembayaran dari Duitku wajib diverifikasi ulang menggunakan hash MD5: `MD5(merchantCode + amount + merchantOrderId + apiKey)`. Request dengan signature tidak sah ditolak (HTTP 400).
   - Validasi ganda memastikan `resultCode == "00"` dan `amount == order.GrandTotal` secara idempoten.
4. **Peran, Akses, & Proteksi IDOR**:
   - Autentikasi tunggal via Google OAuth 2.0 yang menerbitkan JWT Access Token (HMAC-SHA256, masa aktif 15 menit) dan Refresh Token acak (7 hari).
   - Middleware `RequireRole` menegakkan pembatasan akses RBAC (`pemilik`, `kasir`, `pembeli`).
   - Setiap query data milik pengguna memfilter ID pemilik dari klaim JWT (`WHERE id = $1 AND buyer_id = $2`) untuk mencegah *Insecure Direct Object Reference* (IDOR).
   - Komunikasi klien-server terenkripsi HTTPS TLS v1.3, dilindungi *rate limiting* pada rute `/api/v1/auth/*` dan `/api/v1/orders`, serta *safe error handling* tanpa membocorkan stack trace SQL.

---

### 5.4. Atribut Kualitas Perangkat Lunak (Software Quality Attributes)
1. **Keandalan (*Reliability*)**:
   - Seluruh transaksi kasir POS, checkout daring, dan pemotongan stok dibungkus dalam blok transaksi atomik ACID (`pgx.Tx`) dengan constraint `chk_products_stock_non_negative CHECK (stock >= 0)`. Kegagalan sebagian memicu *rollback* penuh.
2. **Ketersediaan (*Availability*)**:
   - Layanan backend bersifat *stateless* dalam kontainer Docker dengan dukungan *auto-restart* dan mekanisme *Graceful Shutdown* (`SIGTERM` / `os.Interrupt`) agar permintaan yang sedang diproses selesai dengan aman sebelum kontainer berhenti.
3. **Kemudahan Pemeliharaan (*Maintainability*)**:
   - Kode mengikuti Clean Architecture, terdokumentasi pada [`CONTRIBUTING.md`](../../CONTRIBUTING.md), kontrak terbuka [`docs/openapi.yaml`](../openapi.yaml), logging terstruktur `log/slog` dengan `X-Request-ID`, serta cakupan pengujian otomatis Go dan Flutter.
4. **Portabilitas (*Portability*)**:
   - Aplikasi mobile dikompilasi ke binary native Android (ARM64 & ARM32) untuk ponsel maupun tablet kasir, sedangkan backend berjalan konsisten di kontainer OCI/Docker.

---

### 5.5. Aturan Bisnis (Business Rules - BR-x)
Berdasarkan hasil wawancara pemilik Toko Muttoyah (`TMG-113`) dan standar rekayasa sistem, berlaku aturan bisnis berikut:
- **BR-01 (Kalkulasi Uang & Kembalian Kasir)**: Total belanja, nominal bayar, dan kembalian kasir dihitung otomatis menggunakan integer Rupiah (`BIGINT`). Transaksi ditolak jika `uang_diterima < total_belanja`.
- **BR-02 (Stok Tidak Boleh Negatif)**: Kuantitas stok produk tidak boleh bernilai negatif (`stock >= 0`). Pemotongan stok pada kasir POS maupun checkout daring dikunci dengan `SELECT ... FOR UPDATE` dan dicatat otomatis ke riwayat mutasi (`stock_movements`).
- **BR-03 (Peringatan Restock Rule-Based)**: Produk dengan `stock <= min_stock` otomatis ditandai *"Segera Restock"* pada dasbor Pemilik. Nilai default per kategori mengikuti kesepakatan wawancara (`TMG-113`), dengan opsi penyesuaian manual per produk oleh Pemilik.
- **BR-04 (Antar Gratis Satu Desa $\le$ 3 km)**: Pengantaran oleh kurir toko untuk pembeli dalam 1 desa/kelurahan yang sama dengan radius maksimal **3 km** dikenakan biaya **Rp0 (Gratis Ongkir Desa)**, dan opsi Ambil di Toko (Pick-up) juga **Rp0**. Pengiriman di luar desa menggunakan kurir ekspedisi atau ambil sendiri.
- **BR-05 (Jam Operasional Toko)**: Toko Muttoyah beroperasi pukul **07.00 – 21.00 WIB** setiap hari (zona waktu `Asia/Jakarta`).
- **BR-06 (Siklus Status Pesanan & Pemesanan Kurir)**: Status pesanan daring mengikuti alur `pending_payment -> paid -> processing -> shipped -> delivered` (atau `cancelled` / `paid_need_review` jika callback terlambat). Pemesanan kurir logistik hanya dapat dilakukan setelah status pesanan terverifikasi `paid` atau `processing`.
- **BR-07 (Kebijakan Penukaran Barang / Tanpa Cash Refund)**: Rilis v1.0 tidak menyediakan pengembalian dana tunai otomatis di aplikasi. Barang cacat/rusak ditukar langsung secara fisik di toko dalam 1x24 jam dengan menunjukkan struk nota sah.

---

## 6. KEBUTUHAN LAINNYA (OTHER REQUIREMENTS)

### 6.1. Penyelarasan Ambang Batas Stok & Dukungan Perangkat Cetak
1. **Penyelarasan Nilai Ambang Batas Stok Minimum**: Sistem secara bawaan mengadopsi kesepakatan nilai batas stok minimum hasil wawancara pemilik toko (`TMG-113`), namun tetap memberikan keleluasaan bagi pemilik toko untuk menyesuaikan (*override*) batas stok per produk sesuai fluktuasi pasokan pasar.
2. **Dukungan Cetak Thermal Multi-Ukuran**: Dialog cetak nota Bluetooth pada Flutter mendukung tata letak cetak karakter 32 kolom (lebar kertas 58mm) dan 48 kolom (lebar kertas 80mm).

### 6.2. Lokalisasi Bahasa & Zona Waktu
- Seluruh antarmuka pengguna, pesan kesalahan ramah pengguna, dan format nota menggunakan **Bahasa Indonesia**.
- Seluruh timestamp basis data menggunakan `TIMESTAMPTZ` dengan standarisasi logika bisnis ke zona waktu **`Asia/Jakarta` (WIB / UTC+7)**.

### 6.3. Kebutuhan Hukum, Lisensi & Kepatuhan
**Tidak berlaku untuk lisensi perangkat lunak komersial berbayar.** Seluruh komponen inti sistem (Golang, Gin, Flutter, PostgreSQL) menggunakan lisensi *open-source* permisif. Pengelolaan data pengguna (nama, email, nomor telepon, alamat) dibatasi hanya untuk keperluan operasional transaksi dan pengiriman pesanan toko.

---

## APPENDIX A: GLOSARIUM (GLOSSARY)

| Istilah / Akronim | Definisi |
| :--- | :--- |
| **ACID** | *Atomicity, Consistency, Isolation, Durability* — properti yang menjamin transaksi basis data diproses secara andal dan utuh. |
| **API** | *Application Programming Interface* — antarmuka komunikasi pertukaran data antara aplikasi mobile Flutter dan backend Golang. |
| **Biteship** | Agregator layanan logistik pihak ketiga yang digunakan untuk estimasi ongkos kirim dan pemesanan kurir ekspedisi (mode sandbox). |
| **BR-x** | Kode pengenal aturan bisnis (*Business Rule*) yang diturunkan dari kebijakan operasional Toko Muttoyah. |
| **CDN** | *Content Delivery Network* — jaringan distribusi aset statis (Cloudflare R2 pada domain `r2-tomugo.zenx.my.id`). |
| **DoD** | *Definition of Done* — daftar kriteria baku yang wajib dipenuhi sebelum tiket Jira dinyatakan selesai (*Done*). |
| **Duitku** | Penyedia *payment gateway* untuk pembayaran non-tunai daring (QRIS dinamis, Virtual Account, dan E-Wallet) pada mode sandbox. |
| **ESC/POS** | Protokol standar kendali printer struk thermal melalui koneksi Bluetooth. |
| **ERD** | *Entity Relationship Diagram* — diagram pemodelan tabel relasional dan kardinalitas basis data PostgreSQL. |
| **FIFO** | *First-In, First-Out* — metode pencatatan mutasi keluar masuk inventaris barang. |
| **FSM** | *Finite State Machine* — pemodelan transisi status pesanan dan transaksi. |
| **IDOR** | *Insecure Direct Object Reference* — kerentanan akses data pengguna lain melalui manipulasi ID objek tanpa otorisasi kepemilikan. |
| **JWT** | *JSON Web Token* — token otorisasi terenkripsi HMAC-SHA256 untuk autentikasi sesi API. |
| **POS** | *Point of Sale* — modul kasir fisik untuk melayani pembelian langsung di meja kasir toko. |
| **Presigned URL** | URL sementara bertanda tangan kriptografis untuk unggah/unduh objek langsung ke Cloudflare R2. |
| **RBAC** | *Role-Based Access Control* — pengendalian hak akses berdasarkan peran (`pemilik`, `kasir`, `pembeli`). |
| **REQ-x** | Kode pengenal kebutuhan fungsional spesifik pada dokumen SRS. |
| **TBD** | *To Be Determined* — daftar kebutuhan terbuka yang memerlukan konfirmasi lebih lanjut kepada pemangku kepentingan. |
| **UAT** | *User Acceptance Testing* — uji penerimaan sistem secara langsung oleh pengguna akhir (Pemilik Toko Muttoyah). |

---

## APPENDIX B: MODEL ANALISIS SISTEM (ANALYSIS MODELS)

### B.1. Diagram Use Case (Use Case Diagram)
Diagram berikut memetakan interaksi seluruh aktor (**Pemilik Toko**, **Kasir**, **Pembeli**, dan layanan eksternal) terhadap fitur utama TOMUGO:

```mermaid
flowchart LR
    PEMILIK(["Pemilik Toko"])
    KASIR(["Kasir"])
    PEMBELI(["Pembeli"])

    subgraph TOMUGO ["Sistem Informasi TOMUGO"]
        UC1["Login Google OAuth & RBAC"]
        UC2["Kelola Master Barang & Foto R2"]
        UC3["Kelola Akun Kasir & Profil Toko"]
        UC4["Pantau Stok, Mutasi & Peringatan Restock"]
        UC5["Lihat Laporan Penjualan, Laba & Produk Terlaris"]
        UC6["Transaksi Kasir POS & Cetak Struk ESC/POS"]
        UC7["Proses Pesanan Online & Daftar Antar Desa"]
        UC8["Jelajah Katalog Publik"]
        UC9["Keranjang, Checkout & Pilih Pengiriman"]
        UC10["Bayar Online (Duitku) & Pantau Status/Resi"]
    end

    PEMILIK --> UC1
    PEMILIK --> UC2
    PEMILIK --> UC3
    PEMILIK --> UC4
    PEMILIK --> UC5
    PEMILIK --> UC6

    KASIR --> UC1
    KASIR --> UC6
    KASIR --> UC7

    PEMBELI --> UC8
    PEMBELI --> UC1
    PEMBELI --> UC9
    PEMBELI --> UC10
```

### B.2. Alur Kasir POS & Checkout Daring

#### 1. Alur Transaksi Kasir Fisik (POS)
```mermaid
sequenceDiagram
    actor K as Kasir / Pemilik
    participant F as Aplikasi Flutter (POS)
    participant B as Backend Go (Transaction Service)
    participant DB as PostgreSQL v18

    K->>F: Pilih barang, kuantitas & input uang diterima
    F->>B: POST /api/v1/transactions (JWT + items + paid_amount)
    B->>DB: BEGIN TRANSACTION
    B->>DB: SELECT stock, sell_price FROM products FOR UPDATE
    alt Stok tidak cukup atau uang < total
        DB-->>B: Validasi gagal
        B-->>F: ROLLBACK & HTTP 400 (ERR_INSUFFICIENT_STOCK / uang kurang)
    else Validasi terpenuhi
        B->>DB: UPDATE products SET stock = stock - qty
        B->>DB: INSERT stock_movements (type='out')
        B->>DB: INSERT transactions & transaction_items (int64 Rupiah)
        B->>DB: COMMIT
        B-->>F: HTTP 201 (Detail struk & kembalian)
        F-->>K: Tampilkan ReceiptDialog & cetak Bluetooth ESC/POS
    end
```

#### 2. Alur Checkout Pemesanan Daring
```mermaid
sequenceDiagram
    actor P as Pembeli
    participant F as Aplikasi Flutter
    participant B as Backend Go (Order Service)
    participant DB as PostgreSQL v18
    participant D as Duitku Sandbox

    P->>F: Checkout keranjang & pilih pengiriman (Pickup/Kurir Desa/Ekspedisi)
    F->>B: POST /api/v1/orders (idempotency_key + product_id + qty + opsi kirim)
    B->>DB: BEGIN TRANSACTION & SELECT products FOR UPDATE
    B->>B: Hitung harga & ongkir di server (Zero-Trust Payload)
    B->>DB: Potong stok atomik, simpan orders & order_items snapshot
    B->>D: POST /v2/inquiry (MD5 Signature)
    D-->>B: paymentUrl & reference
    B->>DB: COMMIT
    B-->>F: HTTP 201 (Detail pesanan & tautan bayar)
```

### B.3. Diagram Relasi Entitas Logis (Logical Entity Relationship Diagram)
Skema relasional 9 tabel inti PostgreSQL v18 pada sistem TOMUGO:

```mermaid
erDiagram
    store_settings {
        uuid id PK
        varchar name
        text address
        varchar phone
        text logo_url
        boolean is_open
        timestamptz created_at
        timestamptz updated_at
    }

    users {
        uuid id PK
        varchar google_id UK
        varchar email UK
        varchar name
        text avatar_url
        varchar phone
        user_role role
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }

    sessions {
        uuid id PK
        uuid user_id FK
        text refresh_token UK
        text user_agent
        varchar ip_address
        boolean is_revoked
        timestamptz expires_at
        timestamptz created_at
    }

    products {
        uuid id PK
        varchar name
        text description
        text image_url
        numeric sell_price
        numeric buy_price
        integer stock
        integer min_stock
        varchar unit
        boolean is_active
        uuid created_by FK
        timestamptz created_at
        timestamptz updated_at
    }

    stock_movements {
        uuid id PK
        uuid product_id FK
        stock_movement_type type
        integer quantity
        varchar reference_type
        uuid reference_id
        text notes
        uuid created_by FK
        timestamptz created_at
    }

    transactions {
        uuid id PK
        varchar code UK
        uuid cashier_id FK
        numeric total_amount
        numeric paid_amount
        numeric change_amount
        payment_method payment_method
        transaction_status status
        timestamptz created_at
        timestamptz updated_at
    }

    transaction_items {
        uuid id PK
        uuid transaction_id FK
        uuid product_id FK
        integer quantity
        numeric unit_price
        numeric subtotal
    }

    orders {
        uuid id PK
        varchar order_number UK
        uuid buyer_id FK
        order_status status
        delivery_type delivery_type
        text shipping_address
        numeric subtotal
        numeric shipping_cost
        numeric total_amount
        varchar payment_method
        varchar payment_ref
        varchar tracking_id
        text notes
        timestamptz created_at
        timestamptz updated_at
    }

    order_items {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        integer quantity
        numeric unit_price
        numeric subtotal
    }

    users ||--o{ sessions : "memiliki sesi"
    users ||--o{ products : "menginput produk"
    users ||--o{ stock_movements : "mencatat mutasi"
    users ||--o{ transactions : "melayani transaksi kasir"
    users ||--o{ orders : "membuat pesanan online"

    products ||--o{ stock_movements : "mengalami mutasi stok"
    products ||--o{ transaction_items : "termuat pada transaksi"
    products ||--o{ order_items : "termuat pada pesanan"

    transactions ||--|{ transaction_items : "memuat item belanja"
    orders ||--|{ order_items : "memuat item pesanan"
```

### B.4. Diagram State Machine & Alur Pembayaran

#### 1. Diagram Transisi Status Transaksi Kasir POS (State Machine Diagram)

```mermaid
stateDiagram-v2
    [*] --> MenungguPembayaran: Kasir memilih produk & total dihitung
    MenungguPembayaran --> UangKurang: paid_amount < total_amount
    UangKurang --> MenungguPembayaran: Masukkan kembali nominal yang cukup
    MenungguPembayaran --> TransaksiSelesai: paid_amount >= total_amount (Potong stok atomik & terbitkan kode struk)
    TransaksiSelesai --> CetakStruk: Cetak nota Bluetooth Thermal / Simpan PDF
    CetakStruk --> [*]
    MenungguPembayaran --> TransaksiDibatalkan: Kasir membatalkan keranjang
    TransaksiDibatalkan --> [*]
```

#### 2. Diagram Alur Transaksi Payment Gateway Duitku (Sequence Diagram - TMG-63)

Alur terintegrasi registrasi tagihan (*inquiry*), pembayaran QRIS/VA, dan *webhook callback*:

```mermaid
sequenceDiagram
    autonumber
    actor Pembeli
    participant Flutter as Frontend Flutter App
    participant Backend as Backend Gin (Go API)
    participant DB as PostgreSQL DB
    participant Duitku as Duitku Sandbox Gateway

    Pembeli->>Flutter: Checkout Keranjang Belanja
    Flutter->>Backend: POST /api/v1/orders (items, alamat, tipe pengantaran)
    Backend->>DB: Validasi & potong stok atomik (stock >= qty)
    Backend->>DB: Simpan Order (status: pending_payment)
    Backend-->>Flutter: 201 Created (Order Detail)

    Pembeli->>Flutter: Pilih Metode Bayar (QRIS / Virtual Account)
    Flutter->>Backend: POST /api/v1/payments/duitku/inquiry (order_id, method)
    Backend->>Backend: Hitung MD5 Inquiry Signature
    Backend->>Duitku: POST /webapi/api/merchant/v2/inquiry
    Duitku-->>Backend: 200 OK (paymentUrl, vaNumber, qrString, reference)
    Backend->>DB: Simpan payment_ref, va_number, qr_string
    Backend-->>Flutter: 200 OK (Invoice Detail)
    Flutter-->>Pembeli: Tampilkan QRIS / Nomor VA & Batas Bayar

    Pembeli->>Duitku: Membayar Tagihan (Scan QRIS / Transfer VA)
    Duitku->>Backend: POST /api/v1/payments/duitku/callback
    Backend->>Backend: Verifikasi MD5 Callback Signature & Idempotensi
    alt Signature Valid & Status Sukses (resultCode == "00")
        Backend->>DB: UPDATE orders SET status='paid'
        Backend->>DB: INSERT stock_movements (audit log: order_paid)
        Backend-->>Duitku: 200 OK (SUCCESS)
    else Gagal / Kedaluwarsa (resultCode == "02" / "03")
        Backend->>DB: UPDATE orders SET status='cancelled'
        Backend->>DB: Rollback Stok Atomik (+qty) ke tabel products
        Backend-->>Duitku: 200 OK (SUCCESS)
    end
```

#### 3. Diagram State Machine Siklus Pesanan Daring & Pembayaran (TMG-63)

Siklus hidup pesanan belanja online dan hak akses transisi status:

```mermaid
stateDiagram-v2
    [*] --> pending_payment: Pembeli Checkout & Buat Pesanan
    
    pending_payment --> paid: Webhook Duitku (resultCode="00")
    pending_payment --> cancelled: Tagihan Kedaluwarsa / Gagal Bayar (Rollback Stok)
    pending_payment --> cancelled: Pembeli Membatalkan Sebelum Bayar
    
    paid --> processing: Kasir Menerima & Mengemas Barang
    paid --> cancelled: Kasir Membatalkan (Kejadian Luar Biasa) (Refund Manual)
    
    processing --> shipped: Kasir Menyerahkan ke Kurir Desa / Menandai Siap Diambil
    shipped --> delivered: Pembeli Menerima Barang / Konfirmasi Tiba
    
    delivered --> [*]
    cancelled --> [*]
```

---

### B.5. Matriks Keterlacakan (`PPL-xx`, `REQ-x`, `TMG-xx`, dan Pengujian) (`TMG-114`)

Matriks berikut memetakan keterlacakan menyeluruh dari *User Story* (`PPL-xx`) $\rightarrow$ *Requirement* (`REQ-x`) $\rightarrow$ Kartu Jira (`TMG-xx`) $\rightarrow$ Skenario Pengujian (`TC-x` / `UAT-xx` / Test Suite) sesuai konvensi **Tabel 2**:

| User Story (`PPL-xx`) | ID Kebutuhan (`REQ-x`) | Kartu Jira (`TMG-xx`) | Modul Teknis | Skenario Pengujian / Test Suite | Status Siklus |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `PPL-01` | **REQ-DB-01** | `TMG-10`, `TMG-11`, `TMG-14` | Skema PostgreSQL v18 | `TC-DB-001` s.d. `TC-DB-010` | **Done** |
| `PPL-02`, `PPL-03` | **REQ-AUTH-01** | `TMG-15`, `TMG-17`, `TMG-18` | Auth Service / Controller | `TC-AUTH-001`, `UAT-10`, `auth_integration_test.go`, `auth_controller_test.dart` | **Done** |
| `PPL-02`, `PPL-03` | **REQ-AUTH-02** | `TMG-15`, `TMG-19` | Middleware RBAC | `TC-AUTH-005`, `TC-AUTH-006`, `UAT-10`, `auth_role_test.go`, `rbac_navigation_test.dart` | **Done** |
| `PPL-04` | **REQ-UI-01** | `TMG-20`, `TMG-52`, `TMG-53` | UI Sederhana & Usability | Uji Kemudahan Penggunaan (`TMG-53`), `rbac_navigation_test.dart` | **In Progress** |
| `PPL-01`, `PPL-04` | **REQ-STORE-01** | `TMG-10`, `TMG-20` | Store Service / Handler | `UAT-10`, `store_test.go`, `01 - Get Store Info.bru`, `seed_store.sql` | **Done** |
| `PPL-02`, `PPL-03` | **REQ-USER-01** | `TMG-15`, `TMG-18` | User Profile Service / Handler | `TC-AUTH-001`, `user_test.go`, `user_integration_test.go` | **Done** |
| `PPL-02`, `PPL-03` | **REQ-USER-02** | `TMG-15`, `TMG-20` | Cashier Service / Handler | `user_test.go`, `01 - List Cashiers.bru`, `02 - Create Cashier.bru` | **Done** |
| `PPL-05` | **REQ-PROD-01** | `TMG-23`, `TMG-24`, `TMG-25`, `TMG-26`, `TMG-87` | Product Service / RBAC | `UAT-03`, `catalog_test.go`, `product_rbac_test.go`, `product_model_regression_test.dart` | **Done** |
| `PPL-05` | **REQ-PROD-02** | `TMG-23`, `TMG-25`, `TMG-134`, `TMG-135` | S3 / R2 Presigned Client | `UAT-03`, `s3_test.go`, `media_upload_test.go`, `cmd/migrate-r2`, `product_image_upload_test.dart` | **Done** |
| `PPL-06`, `PPL-07` | **REQ-STK-01** | `TMG-32`, `TMG-35`, `TMG-119` | Stock Repo Atomik | `TC-STK-001`, `TC-DB-006`, `UAT-04`, `stock_test.go`, `stock_integration_test.go` | **Done** |
| `PPL-06`, `PPL-07` | **REQ-STK-02** | `TMG-32`, `TMG-33` | Stock Movement Audit | `TC-STK-003`, `UAT-04`, `stock_handler_test.go` | **Done** |
| `PPL-08` | **REQ-RULE-01** | `TMG-36`, `TMG-37` | Rule Engine Restock Alert | `TC-STK-005`, `UAT-05`, `low_stock_alert_test.go` | **Done** |
| `PPL-08` | **REQ-RULE-02** | `TMG-121` | Rekomendasi Restock SMA-3 | `restock_sma_test.go` (`TestCalculateSMA3`, `TestGetLowStockAlerts_WithSMA3Recommendation`) | **Done** |
| `PPL-09`, `PPL-10` | **REQ-POS-01** | `TMG-38`, `TMG-40`, `TMG-41` | Transaction Service | `TC-POS-001`, `UAT-01`, `transaction_pos_test.go`, `pos_controller_test.dart` | **Done** |
| `PPL-09`, `PPL-10` | **REQ-POS-02** | `TMG-38`, `TMG-39` | Transaction Domain | `TC-POS-002`, `UAT-01`, `transaction_integration_test.go` | **Done** |
| `PPL-11` | **REQ-POS-03** | `TMG-42`, `TMG-43` | Thermal Printing ESC/POS | `TC-POS-005`, `UAT-02`, `ReceiptDialog`, `BluetoothPrinterService` | **Done** |
| `PPL-12` | **REQ-ORD-01** | `TMG-44`, `TMG-45`, `TMG-46`, `TMG-47` | Public Catalog API | `UAT-06`, `catalog_test.go`, `buyer_navigation_test.dart` | **Done** |
| `PPL-13` s.d. `PPL-16` | **REQ-ORD-02** | `TMG-54`, `TMG-58`, `TMG-59` | Cart & Checkout Controller | `UAT-07`, `order_test.go`, `cart_controller_test.dart`, `buyer_cart_checkout_test.dart` | **Done** |
| `PPL-21` s.d. `PPL-25` | **REQ-ORD-03** | `TMG-73`, `TMG-74`, `TMG-75`, `TMG-76`, `TMG-77`, `TMG-112`, `TMG-118` | Pengiriman, Ongkir Biteship & Resi | `UAT-09`, `shipping_biteship_test.go`, `tmg_76_shipping_integration_test.dart`, Bruno Shipping/Orders | **Done (Backend & QA) / In Review (`TMG-73`)** |
| `PPL-17` s.d. `PPL-20` | **REQ-PAY-01** | `TMG-62`, `TMG-64`, `TMG-111` | Duitku Sandbox Gateway | `UAT-08`, `payment_duitku_test.go`, `payment_integration_test.go` | **Done** |
| `PPL-17` s.d. `PPL-20` | **REQ-PAY-02** | `TMG-62`, `TMG-64`, `TMG-120` | Webhook Callback Handler | `UAT-08`, `payment_duitku_test.go`, `02 - Duitku Webhook Callback Simulation.bru` | **Done** |
| `PPL-17` s.d. `PPL-20` | **REQ-PAY-03** | `TMG-63` | State Machine Status Pesanan | `UAT-08`, `payment-gateway-design.md`, SRS Appendix B.4 | **Done** |
| `PPL-17` s.d. `PPL-20` | **REQ-PAY-04** | `TMG-63`, `TMG-120` | Rollback Stok Kedaluwarsa | `payment_duitku_test.go`, `payment_integration_test.go` | **Done** |
| `PPL-17` s.d. `PPL-20` | **REQ-PAY-05** | `TMG-63`, `TMG-120` | Anti-Data Leakage Transaksi | `payment_duitku_test.go`, Security Scan CI | **Done** |
| `PPL-26`, `PPL-27` | **REQ-REP-01** | `TMG-79`, `TMG-80`, `TMG-81`, `TMG-82` | Laporan Penjualan & Laba WIB | `UAT-11`, `sales_report_test.go`, `tmg_82_sales_report_integration_test.dart`, Bruno Reports | **Done (`TMG-80`, `TMG-82`) / UI Pending (`TMG-81`)** |
| `PPL-28` | **REQ-REP-02** | `TMG-83`, `TMG-84` | Produk Terlaris (5 Teratas) | `UAT-12`, `top_products_test.go`, Bruno Reports | **Done (`TMG-84`) / In Review (`TMG-83`)** |
| `PPL-29`, `PPL-30` | **REQ-DOC-01** | `TMG-30`, `TMG-50`, `TMG-69`, `TMG-70`, `TMG-94`, `TMG-114` | Dokumentasi SRS IEEE 830 | Review silang tim & ekspor `.docx`/`.pdf` (`TMG-94`) | **Done (`TMG-70`, `TMG-114`) / In Review (`TMG-94`)** |
| `PPL-29`, `PPL-30` | **REQ-DOC-02** | `TMG-101` | Scalar Docs & Bruno Bru | `docs_handler.go`, `/docs`, `docs/api/bruno/` | **Done** |
| `PPL-31`, `PPL-32` | **REQ-UAT-01** | `TMG-71`, `TMG-85`, `TMG-86`, `TMG-116`, `TMG-131` | Video Iklan & UAT Pemilik | `UAT-01` s.d. `UAT-12` (`docs/qa/uat-script.md`) | **Siap Uji (`TMG-116` Done) / Menunggu Sesi Toko (`TMG-85`)** |

---

### B.6. Ringkasan Hasil Wawancara Pemilik Toko (Referensi Q1–Q23)

Wawancara mendalam dengan mitra pemilik Toko Muttoyah menghasilkan 23 butir pertanyaan (`Q1–Q23`) yang menjadi landasan aturan bisnis dan perancangan sistem. Butir utama yang berdampak langsung pada arsitektur meliputi:
- **Q8 (Deteksi Stok Habis)**: Pemilik baru mengetahui barang habis saat pelanggan hendak membeli $\rightarrow$ dijawab melalui modul *Rule-Based Low Stock Alert* (`TMG-36`) dan rekomendasi restock opsional (`TMG-121`).
- **Q20 (Kebijakan Pengantaran Desa)**: Pengiriman kurir toko dalam satu desa/kelurahan radius $\le 3$ km gratis (`Rp0`), sedangkan luar desa diarahkan *pick-up* atau kurir ekspedisi (`TMG-112`, `TMG-118`).
- **Q22 (Literasi Digital Pengguna)**: Pemilik toko belum terbiasa menggunakan perangkat komputer/HP kompleks $\rightarrow$ antarmuka dirancang sederhana dengan tombol besar berbahasa Indonesia (`TMG-52`, `TMG-53`) serta naskah UAT berbahasa sederhana (`TMG-116`).
- **Q23 (Prioritas Alur Utama)**: Prioritas utama operasional toko adalah kasir POS, pencatatan stok, pemesanan online, dan pembayaran terverifikasi (`TMG-116`).

*(Catatan: Detail konfirmasi 6 butir kebutuhan terbuka dari wawancara tercatat pada Appendix C, sedangkan transkrip lengkap Q1–Q23 dirujuk pada arsip dokumen wawancara tim.)*

---

## APPENDIX C: DAFTAR KEBUTUHAN TERBUKA (TBD LIST - TMG-113)

Pada tahap awal perancangan Sprint 1, terdapat 6 butir kebutuhan terbuka (*To Be Determined* / TBD). Melalui pelaksanaan wawancara mendalam tiket **TMG-113**, seluruh butir telah dikonfirmasikan langsung dengan mitra pemilik toko (Toko Muttoyah) dan diselesaikan statusnya:

| No | Butir Kebutuhan Terbuka | Jawaban & Konfirmasi Mitra Pemilik Toko | Dampak Teknis & Realisasi Sistem | Status |
| :-: | :--- | :--- | :--- | :---: |
| **1** | **Hak Akses Katalog vs Keranjang Belanja**<br>*Apakah katalog boleh dilihat tanpa login, sedangkan keranjang belanja dan checkout wajib login?* | **Disetujui.** Pembeli harus bisa langsung melihat etalase katalog dari rumah tanpa hambatan login (*low-friction*). Namun, saat memasukkan ke keranjang belanja dan checkout, pembeli wajib login Google agar identitas, nomor telepon WhatsApp, dan alamat tercatat pasti. | Rute `GET /api/v1/catalog` dibuat publik tanpa middleware JWT. Rute `POST /api/v1/orders` diwajibkan menyertakan header `Authorization: Bearer <token>`. | **RESOLVED (Selesai)** |
| **2** | **Kesiapan Perangkat Keras & Jaringan Meja Kasir**<br>*Apakah toko fisik memiliki perangkat (HP/tablet/laptop) dan koneksi internet stabil untuk kasir?* | **Tersedia.** Toko fisik telah menyediakan 1 unit tablet Android di meja kasir dan koneksi internet WiFi toko (didukung cadangan paket data 4G seluler). Toko tidak menggunakan komputer PC desktop. | Antarmuka kasir POS Flutter didesain *touch-friendly* dengan tombol keypad angka besar, mendukung orientasi layar sentuh tablet, dan alur checkout kilat tanpa keyboard fisik (`pos_cashier_page.dart`). | **RESOLVED (Selesai)** |
| **3** | **Format Penerbitan Struk Nota Belanja**<br>*Apakah nota kasir cukup berupa tampilan digital / PDF, atau wajib mencetak struk fisik?* | **Keduanya diperlukan.** Toko memiliki printer thermal Bluetooth di meja kasir. Pelanggan fisik meminta struk kertas, sedangkan pembeli daring cukup melihat nota digital yang dapat dibagikan via WhatsApp. | Sistem menyediakan dialog nota digital (`ReceiptDialog`) resmi "TOKO MUTTOYAH" dengan opsi unduh PDF serta direct-print ke printer thermal Bluetooth via ESC/POS (`TMG-43`). | **RESOLVED (Selesai)** |
| **4** | **Ambang Batas Stok Minimum Restock**<br>*Berapa batas kuantitas minimum yang menjadi acuan peringatan restock untuk setiap kategori komoditas?* | **Disepakati nilai default per kategori:**<br>- Beras & Minyak Goreng: $\le$ 10 unit.<br>- Gula, Tepung, Telur: $\le$ 5 unit.<br>- Mi Instan & Makanan Ringan: $\le$ 20 unit.<br>- Minuman & Bumbu: $\le$ 10 unit.<br>Pemilik tetap diberikan opsi mengubah batas khusus pada master produk. | Logika komputasional *rule-based*: Jika `stock <= min_stock`, item otomatis masuk ke daftar peringatan *"Segera Restock"*. Kolom `products.min_stock` menampung ambang batas dinamis ini (`TMG-36`). | **RESOLVED (Selesai)** |
| **5** | **Jam Operasional & Batasan Wilayah Pengantaran**<br>*Kapan jam operasional toko dan bagaimana batasan wilayah pengantaran pesanan gratis?* | **Jam Operasional:** Pukul 07.00 – 21.00 WIB setiap hari.<br>**Batas Antar Gratis:** Khusus pelanggan dalam 1 desa / kelurahan yang sama dengan radius maksimal 3 km dari toko fisik. Pemesanan di luar desa diarahkan ambil sendiri (*pick-up*) atau kurir ekspedisi. | Modul pengaturan profil toko menyimpan status operasional dan batasan wilayah desa untuk validasi tarif checkout belanja daring (`TMG-118`). | **RESOLVED (Selesai)** |
| **6** | **Kebijakan Pengembalian Dana (Refund)**<br>*Apakah sistem wajib menyediakan fitur pengembalian uang (cash refund) otomatis via aplikasi?* | **Tidak perlu untuk rilis v1.0 (Out of Scope).** Toko tidak melayani pengembalian uang tunai. Jika ada barang cacat/rusak, pembeli menukar barang fisik secara langsung di toko dalam kurun 1x24 jam dengan membawa struk nota sah. | Fitur refund otomatis ditiadakan dari lingkup v1.0. Digantikan dengan Standar Operasional Prosedur (SOP) penukaran barang fisik di meja kasir toko. | **RESOLVED (Selesai)** |

---

## APPENDIX D: RINGKASAN VERIFIKASI QA & PENGUJIAN REGRESI (`TMG-89`, `TMG-124`, `TMG-131`)

1. **Verifikasi Backend Golang (`go vet ./...`, `go build ./...`, `go test -count=1 -race ./...`)**:
   - Seluruh suite paket unit (`backend/test/unit`), integrasi (`backend/test/integration`), penyimpanan R2 (`backend/internal/infrastructure/storage`), dan E2E (`backend/test/e2e`) lulus 100% dengan detektor *race condition* aktif (`-race`).
   - Cakupan kritis yang teruji otomatis meliputi: RBAC proteksi `buy_price` (`TMG-87`), ongkos kirim lokal vs Biteship + anti-spoofing kuotasi TTL & webhook monoton (`TMG-74`), laporan penjualan/laba berbasis `cost_price_snapshot` zona `Asia/Jakarta` (`TMG-80`), pemeringkatan 5 produk terlaris (`TMG-84`), rekomendasi restock $\text{SMA}_3$ (`TMG-121`), dan R2 presigned PUT/GET URL + *orphan cleanup* (`TMG-134`).
2. **Verifikasi Frontend Flutter (`dart format`, `flutter analyze`, `flutter test`)**:
   - Seluruh **190 berkas Dart** terformat bersih, `flutter analyze --no-fatal-infos` **0 isu**, dan **350/350** pengujian unit, widget, dan integrasi Flutter lulus 100%.
3. **Verifikasi Keamanan (`Gitleaks` & `govulncheck`)**:
   - Pemindaian rahasia Gitleaks di seluruh riwayat Git (208+ *commit*) bersih (*no leaks found*) serta `govulncheck` CI GitHub lulus tanpa kerentanan kritikal.
4. **Checklist UAT Lapangan & Rilis Produksi**:
   - Naskah & lembar observasi UAT siap pakai tersedia pada [`docs/qa/uat-script.md`](../qa/uat-script.md) (`TMG-116`), siap diisi tanda tangan/catatan pemilik toko pada sesi UAT (`TMG-85`, `TMG-86`) dan rilis `v1.0.0` (`TMG-125`).

---

## APPENDIX E: TAUTAN ARTEFAK RESMI PROYEK (`TMG-94`, `TMG-125`)

| Artefak Proyek | Lokasi / Tautan |
| :--- | :--- |
| **Repositori Monorepo GitHub** | `https://github.com/hexfjr/tomugo` |
| **Endpoint API Produksi & Scalar Docs** | `https://api-tomugo.zenx.my.id/docs` |
| **Spesifikasi Kontrak OpenAPI 3.1** | [`docs/openapi.yaml`](../openapi.yaml) dan [`docs/api/openapi.yaml`](../api/openapi.yaml) |
| **Koleksi Uji API REST Client Bruno** | [`docs/api/bruno/`](../api/bruno/bruno.json) |
| **Naskah UAT & Lembar Observasi (`TMG-116`)** | [`docs/qa/uat-script.md`](../qa/uat-script.md) |
| **Ekspor Resmi Dokumen SRS IEEE 830** | [`TOMUGO-SRS-IEEE830.docx`](./TOMUGO-SRS-IEEE830.docx) & [`TOMUGO-SRS-IEEE830.pdf`](./TOMUGO-SRS-IEEE830.pdf) |
| **Papan Proyek Jira TOMUGO** | `https://raflikhiyanuran.atlassian.net/jira/software/projects/TMG/boards/35` |

---

### Pengesahan Dokumen Kebutuhan (Sign-Off)
- **Product Owner & System Analyst**: Aslih Maulana Syadat (`@syadtt`)
- **Backend & Database Engineer**: Muhammad Fajar Nugroho (`@Buthzz`)
- **UI/UX & Frontend Engineer**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Project Manager / DevOps**: Rafli Khiyanuran B (`@RafliKhiyanuranB`)
- **Scrum Master**: Rafli Khiyanuran B (`@raflikhiyanuran`)
- **Pembaruan Terakhir**: 28 November 2026 (Sprint 4 — Pembaruan Bab 5–6 & Appendix A–C, `TMG-70`)
- **Status Dokumen**: **DRAFT FINAL SPRINT 4 (Siap Review Silang Tim & Penyisipan Hasil UAT)**
