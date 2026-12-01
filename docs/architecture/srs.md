# Software Requirements Specification
## For TOMUGO (Toko Muttoyah Go)

Version 4.0 (Sprint 4 — Diselaraskan dengan Markdown SRS Template `jam01/SRS-Template`, IEEE Std 830-1998 & ISO/IEC/IEEE 29148)  
Prepared by Aslih Maulana Syadat (`@syadtt`), Muhammad Fajar Nugroho (`@hexfjr`), Zakaria Mujur Prasetyo (`@ZekkCode`), Rafli Khiyanuran B (`@RafliKhiyanuranB`)  
Program Studi Informatika, Universitas Trunojoyo Madura & Toko Muttoyah  
2026-12-01

## Table of Contents
<!-- TOC -->
* [1. Introduction](#1-introduction)
    * [1.1 Document Purpose](#11-document-purpose)
    * [1.2 Product Scope](#12-product-scope)
    * [1.3 Definitions, Acronyms, and Abbreviations](#13-definitions-acronyms-and-abbreviations)
    * [1.4 References](#14-references)
    * [1.5 Document Overview](#15-document-overview)
* [2. Product Overview](#2-product-overview)
    * [2.1 Product Perspective](#21-product-perspective)
    * [2.2 Product Functions](#22-product-functions)
    * [2.3 Product Constraints](#23-product-constraints)
    * [2.4 User Characteristics](#24-user-characteristics)
    * [2.5 Assumptions and Dependencies](#25-assumptions-and-dependencies)
    * [2.6 Apportioning of Requirements](#26-apportioning-of-requirements)
* [3. Requirements](#3-requirements)
    * [3.1 External Interfaces](#31-external-interfaces)
        * [3.1.1 User Interfaces](#311-user-interfaces)
        * [3.1.2 Hardware Interfaces](#312-hardware-interfaces)
        * [3.1.3 Software Interfaces](#313-software-interfaces)
        * [3.1.4 Communications Interfaces](#314-communications-interfaces)
    * [3.2 Functional](#32-functional)
    * [3.3 Quality of Service](#33-quality-of-service)
        * [3.3.1 Performance](#331-performance)
        * [3.3.2 Security](#332-security)
        * [3.3.3 Reliability](#333-reliability)
        * [3.3.4 Availability](#334-availability)
        * [3.3.5 Observability](#335-observability)
    * [3.4 Compliance](#34-compliance)
    * [3.5 Design and Implementation](#35-design-and-implementation)
        * [3.5.1 Installation](#351-installation)
        * [3.5.2 Build and Delivery](#352-build-and-delivery)
        * [3.5.3 Distribution](#353-distribution)
        * [3.5.4 Maintainability](#354-maintainability)
        * [3.5.5 Reusability](#355-reusability)
        * [3.5.6 Portability](#356-portability)
        * [3.5.7 Cost](#357-cost)
        * [3.5.8 Deadline](#358-deadline)
        * [3.5.9 Proof of Concept](#359-proof-of-concept)
        * [3.5.10 Change Management](#3510-change-management)
        * [3.5.11 Logical Database Requirements](#3511-logical-database-requirements)
    * [3.6 AI/ML & Komponen Komputasional](#36-aiml--komponen-komputasional)
        * [3.6.1 Model Specification](#361-model-specification)
        * [3.6.2 Data Management](#362-data-management)
        * [3.6.3 Guardrails](#363-guardrails)
        * [3.6.4 Ethics](#364-ethics)
        * [3.6.5 Human-in-the-Loop](#365-human-in-the-loop)
        * [3.6.6 Model Lifecycle and Operations](#366-model-lifecycle-and-operations)
* [4. Verification](#4-verification)
* [5. Appendixes](#5-appendixes)
    * [5.1 Appendix A: Glossary](#51-appendix-a-glossary)
    * [5.2 Appendix B: Analysis Models](#52-appendix-b-analysis-models)
    * [5.3 Appendix C: TBD List (TMG-113)](#53-appendix-c-tbd-list-tmg-113)
    * [5.4 Appendix D: Dokumentasi Manajemen Proyek & QA](#54-appendix-d-dokumentasi-manajemen-proyek--qa)
    * [5.5 Appendix E: Daftar Tautan Artefak Proyek & Sign-Off](#55-appendix-e-daftar-tautan-artefak-proyek--sign-off)
<!-- TOC -->

## Revision History

| Name | Date | Reason For Changes | Version |
| :--- | :--- | :--- | :---: |
| Aslih Maulana Syadat | 2026-11-05 | Inisiasi SRS Sprint 1 sesuai IEEE Std 830-1998 (`TMG-30`, `TMG-50`) | 1.0 |
| Aslih Maulana Syadat & Tim | 2026-11-16 | Pembaruan Sprint 2–3: POS kasir, Duitku Sandbox gateway, state machine, dan rollback stok atomik (`TMG-63`) | 2.0 |
| Aslih Maulana Syadat | 2026-11-28 | Kelengkapan Bab 5–6, Appendix A–C, matriks keterlacakan `TMG-114`, rumus Top-5 `REQ-REP-02`, dan ekspor DOCX/PDF (`TMG-70`, `TMG-94`) | 3.0 |
| Muhammad Fajar Nugroho | 2026-12-01 | Penyelarasan penuh dengan *Panduan Spesifikasi Tugas Proyek PPL* (`Appendix D`: dokumentasi manajemen proyek, rekap rencana vs realisasi Sprint 1–4, bukti integrasi `I-1 s.d. I-3`, kontribusi anggota; `Appendix E`: Tabel tautan resmi), pembaruan channel Duitku (`BC`/`I1`) & penguatan *fail-closed* Biteship/Auth | 4.2 |

---

## 1. Introduction

Dokumen **Software Requirements Specification (SRS)** ini mendefinisikan kebutuhan fungsional, antarmuka eksternal, kualitas layanan (*Quality of Service*), kepatuhan, serta batasan desain dari sistem informasi manajemen toko **TOMUGO (Toko Muttoyah Go)**. Dokumen ini disusun mengikuti struktur modern Markdown SRS Template (`jam01/SRS-Template`) yang selaras dengan standar internasional **IEEE Std 830-1998** dan **ISO/IEC/IEEE 29148:2011/2017**, sehingga setiap kebutuhan bersifat teridentifikasi unik, teruji (*verifiable*), dan dapat dilacak (*traceable*) dari *User Story* (`PPL-xx`) hingga skenario pengujian (`TC-x`, `UAT-xx`, dan test suite otomatis).

### 1.1 Document Purpose

Dokumen SRS ini bertujuan menjadi kontrak teknis tunggal (*single source of truth*) antara mitra pemilik **Toko Muttoyah**, **Product Owner / System Analyst**, **Backend Engineer (Golang)**, **Frontend Engineer (Flutter)**, serta **Quality Assurance (QA)** selama seluruh siklus hidup pengembangan dan rilis **TOMUGO v1.0.0**. Spesifikasi ini menetapkan **apa** yang harus dilakukan oleh sistem — bukan detail implementasi internal baris kode — sebagai acuan perancangan arsitektur, penyusunan kasus uji regresi, serta pelaksanaan *User Acceptance Testing* (**UAT**) bersama pemilik toko. Pembaca teknis dapat merujuk pada dokumen arsitektur pendamping seperti ERD, DFD, ADR, dan spesifikasi kontrak OpenAPI 3.1 pada Bagian 1.4.

### 1.2 Product Scope

**TOMUGO (Toko Muttoyah Go)** v1.0.0 adalah platform digital ritel kelontong berbasis aplikasi Android (Flutter) dan *cloud backend* (Golang Gin + PostgreSQL v18) yang menggantikan pencatatan buku manual dan kalkulator konvensional dengan sistem terpusat bebas galat hitung. Sistem ini mencakup enam kapabilitas inti:
1. **Kasir Fisik (*Point of Sale* / POS)** dengan kalkulasi integer Rupiah dan cetak struk Bluetooth *thermal* (`ESC/POS`).
2. **Manajemen Produk, Stok Atomik & Komputasi *Restock*** berbasis aturan ambang batas (`Rule-Based`) dan *Simple Moving Average* 3 periode ($\text{SMA}_3$).
3. **Pemesanan Belanja Daring (*Ecommerce Sembako*)** lengkap dengan etalase katalog publik (*guest mode*), keranjang belanja, dan manajemen pesanan lintas peran.
4. **Pembayaran Daring Otomatis** terintegrasi **Duitku Payment Gateway Sandbox** (QRIS & *Virtual Account*) dengan verifikasi *signature* MD5 idempoten.
5. **Pengiriman Lokal Desa & Ekspedisi**: pengantaran gratis kurir toko dalam 1 desa ($\le 3\text{ km}$), integrasi tarif **Biteship Sandbox** (*Zero-Trust* `rate_quote_id`), serta pencatatan nomor resi manual (`TMG-78`).
6. **Laporan Penjualan, Laba Kotor Historis & Produk Terlaris** dalam zona waktu `Asia/Jakarta` (WIB), serta penyimpanan aset teroptimasi WebP di **Cloudflare R2** (*presigned upload* + pembersihan file yatim otomatis).

**Di Luar Lingkup (Out of Scope Rilis v1.0.0)**: manajemen multi-cabang, akuntansi pajak formal, pengembalian dana tunai (*cash refund*) otomatis lewat aplikasi (diganti SOP penukaran fisik di toko dalam 1x24 jam), serta pelacakan resi kurir *real-time* penuh di luar *webhook* Biteship.

### 1.3 Definitions, Acronyms, and Abbreviations

Seluruh istilah diurutkan secara alfabetis sebagai acuan baku penafsiran spesifikasi:

| Term | Definition |
| :--- | :--- |
| **ACID** | *Atomicity, Consistency, Isolation, Durability* — properti transaksi basis data relasional untuk mencegah kehilangan atau korupsi data stok. |
| **API** | *Application Programming Interface* — antarmuka pertukaran data RESTful JSON melalui HTTPS antara klien Flutter dan server backend Go. |
| **Biteship** | Agregator layanan ekspedisi logistik pihak ketiga (mode sandbox) untuk kalkulasi estimasi ongkos kirim luar desa dan *webhook* pengiriman. |
| **Bru** | Format penanda teks deklaratif (*Bru Markup Language*) untuk koleksi pengujian API di REST client Bruno (`docs/api/bruno/`). |
| **CDN** | *Content Delivery Network* — jaringan distribusi aset publik Cloudflare R2 pada domain `https://r2-tomugo.zenx.my.id`. |
| **DoD** | *Definition of Done* — daftar kriteria baku penyelesaian kartu Jira sebelum berpindah status menjadi `Done`. |
| **Duitku** | Penyedia layanan *payment gateway* daring (QRIS dinamis & *Virtual Account*) pada lingkungan sandbox untuk simulasi pembayaran v1.0. |
| **ERD** | *Entity Relationship Diagram* — diagram pemodelan entitas, tipe kolom, kunci primer/asing, dan kardinalitas PostgreSQL v18. |
| **ESC/POS** | *Epson Standard Code for Point of Sale* — protokol standar perintah pencetakan struk pada printer *thermal Bluetooth* 58mm/80mm. |
| **FSM** | *Finite State Machine* — mesin status berhingga yang mengatur transisi valid transaksi kasir dan siklus pesanan daring. |
| **HPP** | Harga Pokok Penjualan (`buy_price` / `cost_price_snapshot`) — nilai modal pembelian barang yang bersifat rahasia khusus untuk Pemilik Toko. |
| **IDOR** | *Insecure Direct Object Reference* — kerentanan akses data pengguna lain secara ilegal akibat manipulasi parameter ID objek. |
| **JWT** | *JSON Web Token* — standar token otorisasi bertanda tangan kriptografis HMAC-SHA256 (RFC 7519). |
| **MD5** | *Message Digest Algorithm 5* — fungsi hash yang diwajibkan protokol Duitku API v2 untuk tanda tangan *inquiry* dan *callback*. |
| **OAuth 2.0** | Protokol otorisasi terbuka yang digunakan oleh Google Sign-In sebagai gerbang masuk tunggal tanpa kata sandi lokal. |
| **POS** | *Point of Sale* — modul kasir fisik untuk melayani transaksi pembelian tunai langsung di meja kasir toko. |
| **RBAC** | *Role-Based Access Control* — mekanisme pembatasan hak akses berdasarkan peran (`pemilik`, `kasir`, `pembeli`). |
| **SRS** | *Software Requirements Specification* — dokumen spesifikasi kebutuhan perangkat lunak standar IEEE 830 / ISO 29148. |
| **TBD** | *To Be Determined* — butir kebutuhan terbuka pada awal Sprint 1 yang memerlukan konfirmasi mitra pemilik toko (`TMG-113`). |
| **TMG** | Kode prefix kanonikal proyek Jira TOMUGO (`TMG-1` s.d. `TMG-141`). |
| **UAT** | *User Acceptance Testing* — pengujian penerimaan langsung oleh pemilik Toko Muttoyah (`docs/qa/uat-script.md`). |
| **WebP** | Format gambar modern terkompresi *lossy/lossless* untuk efisiensi bandwidth katalog produk di perangkat mobile. |
| **WIB** | Waktu Indonesia Barat (`Asia/Jakarta`, UTC+7) — zona waktu baku seluruh agregasi laporan transaksi dan jadwal operasional. |

### 1.4 References

| Referensi | Penulis / Pemilik | Sifat | Lokasi / Tautan |
| :--- | :--- | :---: | :--- |
| **IEEE Std 830-1998 & ISO/IEC/IEEE 29148** | IEEE Computer Society | **Normative** | Standar Internasional Spesifikasi Kebutuhan Perangkat Lunak |
| **Markdown SRS Template (`jam01/SRS-Template`)** | jam01 (CC0 1.0 Universal) | **Normative** | `https://github.com/jam01/SRS-Template` |
| **Standar Rekayasa Arsitektur (`ENGINEERING_STANDARDS.md`)** | Tim Teknis TOMUGO | **Normative** | [`docs/architecture/ENGINEERING_STANDARDS.md`](./ENGINEERING_STANDARDS.md) |
| **Spesifikasi Kontrak OpenAPI 3.1** | Syadat & Fajar | **Normative** | [`docs/openapi.yaml`](../openapi.yaml) & [`docs/api/openapi.yaml`](../api/openapi.yaml) |
| **Dokumen Arsitektur & ERD (`erd.md`)** | Tim Teknis TOMUGO | **Informative** | [`docs/architecture/erd.md`](./erd.md) |
| **Dokumen Alur Data (`data-flow.md`)** | Tim Teknis TOMUGO | **Informative** | [`docs/architecture/data-flow.md`](./data-flow.md) |
| **Architecture Decision Records (`adr.md`)** | Tim Teknis TOMUGO | **Informative** | [`docs/architecture/adr.md`](./adr.md) |
| **Desain Teknis Payment Gateway (`TMG-63`)** | Fajar & Syadat | **Normative** | [`docs/architecture/payment-gateway-design.md`](./payment-gateway-design.md) |
| **Spike Evaluasi Duitku & Biteship** | Aslih Maulana Syadat | **Informative** | [`payment-gateway-spike.md`](./payment-gateway-spike.md) & [`shipping-rates-spike.md`](./shipping-rates-spike.md) |
| **Rencana, Kasus Uji QA & Naskah UAT** | Zakaria & Fajar | **Normative** | [`test-plan.md`](../qa/test-plan.md), [`test-cases.md`](../qa/test-cases.md), [`uat-script.md`](../qa/uat-script.md) |
| **Dokumentasi Resmi Duitku & Biteship API** | Duitku / Biteship | **Normative** | `https://docs.duitku.com` & `https://biteship.com/id/docs/api` |

### 1.5 Document Overview

Dokumen ini mengikuti organisasi lima bagian utama `jam01/SRS-Template`:
- **Bagian 1 (*Introduction*)**: Menjelaskan tujuan SRS, cakupan produk TOMUGO v1.0.0, glosarium istilah, rujukan standar, dan konvensi kode penelusuran.
- **Bagian 2 (*Product Overview*)**: Menguraikan perspektif arsitektur klien-server, peta fungsi produk, batasan rancangan wajib, karakteristik tiga peran pengguna, asumsi/ketergantungan eksternal, serta pembagian tahapan rilis Sprint 1–4.
- **Bagian 3 (*Requirements*)**: Merinci spesifikasi kebutuhan yang dapat diuji dengan pola terstruktur (`ID`, `Title`, `Statement`, `Rationale`, `Acceptance Criteria`, `Verification Method`, `More Information`) mencakup antarmuka eksternal (`3.1`), perilaku fungsional (`3.2`), atribut *Quality of Service* (`3.3`), kepatuhan (`3.4`), batasan desain & basis data logis 10 tabel (`3.5`), serta komponen komputasional/algoritmik (`3.6`).
- **Bagian 4 (*Verification*)**: Menyajikan matriks verifikasi terintegrasi yang memetakan setiap `Requirement ID` terhadap metode uji, berkas skrip uji Go/Flutter/Bruno/UAT, dan status pembuktian.
- **Bagian 5 (*Appendixes*)**: Memuat materi pendukung non-normatif berupa Glosarium (`Appendix A`), Model Analisis — Use Case, Sequence Diagram, 10-Tabel Logical ERD, State Machine, Matriks Keterlacakan lengkap, Ringkasan Wawancara Q1–Q23 (`Appendix B`), Daftar TBD terselesaikan (`Appendix C`), Ringkasan QA Regresi (`Appendix D`), serta Tautan Artefak Resmi & Lembar Pengesahan (`Appendix E`).

#### Konvensi Penamaan Kode Keterlacakan (`TMG-114`)

| Kode | Arti & Sumber | Penggunaan Wajib |
| :--- | :--- | :--- |
| **`REQ-[AREA]-[NNN]`** | Kode unik kebutuhan SRS versi `jam01/SRS-Template` (dipasangkan dengan alias legacy `REQ-AUTH/PROD/STK/RULE/POS/ORD/PAY/REP/DOC`) | Identitas tunggal pada Bagian 3 & Matriks Verifikasi Bagian 4 |
| **`PPL-xx`** | Kode *User Story* kebutuhan proyek (`PPL-01` s.d. `PPL-32`) | Kartu Jira, judul fitur, dan skenario penerimaan UAT |
| **`TMG-xx`** | Kode tiket Jira resmi proyek TOMUGO (`TMG-10` s.d. `TMG-141`) | Nama *branch*, pesan *commit* Conventional Commits, dan judul Pull Request |
| **`TC-x` / `UAT-xx`** | Kode skenario uji QA & UAT (`docs/qa/test-cases.md`, `docs/qa/uat-script.md`) | Bukti pengujian otomatis maupun uji lapangan di toko |

---

## 2. Product Overview

### 2.1 Product Perspective

**TOMUGO (Toko Muttoyah Go)** dibangun sebagai sistem klien-server mandiri (*greenfield self-contained client-server architecture*) yang menggantikan pembukuan kertas dan perhitungan kalkulator manual di **Toko Muttoyah**. Aplikasi klien **Android Flutter** berkomunikasi melalui HTTPS RESTful JSON API dan WebSocket ringan dengan layanan backend terpusat **Golang Gin** yang berjalan di server cloud privat (`https://api-tomugo.zenx.my.id`), terhubung ke basis data **PostgreSQL v18** serta layanan pihak ketiga Google OAuth 2.0, Duitku Sandbox, Biteship Sandbox, dan Cloudflare R2.

```mermaid
flowchart TD
    subgraph ClientLayer ["Lapisan Klien (Flutter Android Mobile)"]
        A["Aplikasi Android TOMUGO\n(Pemilik, Kasir, Pembeli)"]
    end

    subgraph APILayer ["Lapisan Backend API (Golang Gin)"]
        B["Reverse Proxy & Router HTTPS\nhttps://api-tomugo.zenx.my.id"]
        C["Auth & JWT RBAC Middleware"]
        D["Produk, Stok & SMA-3 Restock"]
        E["Transaksi Kasir POS"]
        F["Pemesanan Online & Resi Manual"]
        G["Payment Duitku & Ongkir Biteship"]
        H["Laporan Penjualan, Laba & Top-5"]
        I["Media Presigned R2 & Worker Cleanup"]
        J["Scalar API Docs (/docs) & /healthz"]
    end

    subgraph DataLayer ["Lapisan Data & Penyimpanan"]
        K[("PostgreSQL v18\n10 Tabel Relasional ACID")]
        L[("In-Memory TTL Quote Cache\n(rate_quote_id)")]
        M[("Cloudflare R2 S3 Storage\npublic-assets & private-docs")]
    end

    subgraph ExternalServices ["Layanan & Perangkat Eksternal"]
        N["Google OAuth 2.0 Identity"]
        O["Duitku Sandbox Payment v2"]
        P["Biteship Sandbox Shipping API"]
        Q["Printer Thermal Bluetooth ESC/POS"]
    end

    A <-->|HTTPS JSON & Bearer JWT| B
    A -.->|Bluetooth SPP ESC/POS| Q
    A -->|Direct Binary PUT/GET Presigned| M
    B --> C & D & E & F & G & H & I & J
    C & D & E & F & G & H & I <--> K
    G <--> L
    I <-->|AWS SDK v2 Presigner & Orphan Cleanup| M
    C -->|Verifikasi ID Token| N
    G <-->|Inquiry v2 & Webhook MD5| O
    G <-->|Rates, Orders & Webhook HMAC| P
```

### 2.2 Product Functions

Ringkasan fungsionalitas utama sistem TOMUGO per area kapabilitas:
- **Autentikasi & Otorisasi RBAC (`TMG-15`–`TMG-19`)**: Masuk tunggal tanpa kata sandi lokal via Google OAuth 2.0 dengan penegakan isolasi peran Pemilik, Kasir, dan Pembeli serta manajemen akun kasir.
- **Katalog Produk & Media Cloudflare R2 (`TMG-23`, `TMG-87`, `TMG-134`)**: Pengelolaan master barang dengan privasi HPP (`buy_price` khusus Pemilik), unggah langsung via Presigned PUT/GET URL R2, konversi WebP, serta pembersihan otomatis berkas yatim `PENDING` > 24 jam.
- **Stok Atomik & Peringatan Restock Cerdas (`TMG-32`, `TMG-36`, `TMG-121`)**: Pemotongan stok anti-negatif (`CHECK stock >= 0`), audit mutasi (`stock_movements`), peringatan berbasis aturan kategori, dan rekomendasi jumlah beli ulang metode $\text{SMA}_3$.
- **Kasir Fisik POS & Struk Thermal (`TMG-38`, `TMG-39`, `TMG-42`)**: Pembayaran tunai/non-tunai kasir dengan kalkulasi total & kembalian bilangan bulat Rupiah serta cetak struk ESC/POS 58mm/80mm.
- **Pemesanan Online & Antarmuka Daftar Antar Desa (`TMG-44`, `TMG-54`, `TMG-59`)**: Penjelajahan katalog publik *guest mode*, keranjang belanja, *checkout* daring, pemrosesan pesanan oleh Kasir, dan filter *"Perlu Diantar"*.
- **Pembayaran Duitku Sandbox & Webhook Idempoten (`TMG-62`–`TMG-64`, `TMG-120`)**: Pembuatan invoice QRIS/VA berumur terbatas dan mutasi status otomatis `pending_payment -> paid` atau *rollback* stok atomik saat gagal bayar.
- **Pengiriman Desa Gratis, Biteship & Resi Manual (`TMG-74`, `TMG-78`, `TMG-112`)**: Pemilihan metode *Pick-up* (Rp0), antar kurir desa gratis (Rp0 untuk satu desa $\le 3\text{ km}$), kurir ekspedisi Biteship anti-spoofing, serta pencatatan nomor resi manual oleh Kasir.
- **Laporan Keuangan Historis & Top-5 Produk (`TMG-80`, `TMG-84`)**: Rekapitulasi omzet (POS tunai/non-tunai + Online) dan laba kotor berbasis *snapshot* HPP historis zona `Asia/Jakarta`, serta pemeringkatan 5 produk terlaris.

### 2.3 Product Constraints

Batasan mutlak (*verifiable "must" constraints*) yang membentuk seluruh perancangan dan implementasi TOMUGO:
1. **Must use Passwordless Google OAuth 2.0**: Sistem dilarang menyimpan kata sandi lokal; seluruh autentikasi menggunakan Google ID Token yang ditukarkan JWT internal.
2. **Must enforce Integer Rupiah & WIB Timezone**: Seluruh perhitungan uang, HPP, ongkos kirim, total tagihan, dan kembalian wajib memakai integer (`BIGINT` / `int64` Rupiah) dalam zona waktu `Asia/Jakarta` — tipe pecahan (`float`/`DOUBLE PRECISION`) dilarang keras untuk kalkulasi moneter.
3. **Must uphold Zero-Trust Checkout Payloads**: Klien Flutter dilarang mengirim nilai `price`, `shipping_cost`, atau `total_amount` manual saat *checkout*; server menghitung dan mengunci tarif via `rate_quote_id`.
4. **Must isolate Sensitive Data & Secrets**: Kolom `buy_price` / `cost_price_snapshot` hanya boleh diakses oleh peran `pemilik` (`TMG-87`); nomor kartu pembayaran (PAN/CVV/PIN) dilarang disimpan; kredensial API wajib berada di *environment variables* terpisah dari repositori Git.
5. **Must maintain Atomic Non-Negative Stock**: Setiap pengurangan stok di POS maupun pemesanan daring wajib dibungkus transaksi PostgreSQL atomik dengan constraint `CHECK (stock >= 0)`.
6. **Must target Android-Only & Bahasa Indonesia UI**: Aplikasi seluler dibangun untuk Android (SDK 24–34+) dan seluruh teks antarmuka pengguna menggunakan Bahasa Indonesia sederhana.

### 2.4 User Characteristics

| User Class / Role | Literasi Digital & Profil | Frekuensi Penggunaan | Hak Akses & Tujuan Utama | Kebutuhan Khusus / Aksesibilitas |
| :--- | :--- | :--- | :--- | :--- |
| **Pemilik Toko (`pemilik`)** | Pemilik UMKM dengan literasi HP/tablet menengah; belum terbiasa perangkat desktop kompleks (`Q22`) | Harian (pagi cek stok, malam tutup toko cek laba) | Akses penuh: kelola master produk & HPP (`buy_price`), audit & opname stok, tambah/nonaktifkan kasir, atur profil toko, lihat laporan omzet/laba/top-5, akses POS & resi | Tombol besar, kontras tinggi, Bahasa Indonesia baku non-teknis, maksimal 6 menu utama (`PPL-04`), notifikasi visual status *"Habis"* & *"Segera Restock"* |
| **Kasir Toko (`kasir`)** | Karyawan toko operasional harian menggunakan tablet meja kasir | Terus-menerus (jam operasional 07.00–21.00 WIB) | Melayani penjualan POS tunai, cetak struk thermal Bluetooth, memproses pesanan online (*Perlu Diantar*), input nomor resi manual (`TMG-78`), melihat stok | Keypad angka besar ramah layar sentuh tablet, *quick-cash shortcuts*, isolasi ketat agar tidak bisa melihat/mengubah `buy_price` maupun laporan laba Owner |
| **Pembeli / Tamu (`pembeli`)** | Masyarakat umum sekitar desa & luar desa pengguna smartphone Android | Sesuai kebutuhan belanja (mingguan / harian) | Bebas melihat katalog & harga tanpa login (*guest mode*); login Google saat keranjang/checkout; pilih antar desa gratis/kurir; bayar Duitku; pantau status & resi | *Onboarding* minim hambatan (*low-friction*), informasi ketersediaan stok & ongkir transparan sebelum bayar, label resi `"Belum dikirim"` bila resi belum terbit |

### 2.5 Assumptions and Dependencies

| Asumsi / Ketergantungan Eksternal | Pemilik Risiko | Dampak Apabila Tidak Terpenuhi & Mitigasi |
| :--- | :--- | :--- |
| Tablet kasir dan gawai pengguna terhubung ke internet WiFi toko atau jaringan seluler 4G stabil selama transaksi | Pemilik Toko | Transaksi POS tertahan sementara jika offline total; mitigasi berupa pesan kesalahan ramah Bahasa Indonesia dan timeout klien HTTP eksplisit |
| Printer thermal Bluetooth meja kasir dalam daya baterai cukup dan telah ter-*pairing* dengan tablet Android (`ESC/POS`) | Kasir Toko | Cetak kertas tidak langsung keluar; mitigasi menyediakan opsi simpan & bagikan nota digital PDF (`ReceiptDialog`) |
| Layanan eksternal Google OAuth 2.0, Duitku Sandbox v2, Biteship Sandbox, dan Cloudflare R2 tersedia | Backend / DevOps | Gangguan Biteship diatasi dengan *graceful fallback* estimasi tarif sandbox sementara & pencatatan resi manual kasir (`TMG-78`) tanpa memblokir pengiriman desa |
| Layanan database PostgreSQL v18 pada container produksi memiliki uptime $\ge 99,5\%$ | DevOps / Fajar | Koneksi putus sementara diatasi via mekanisme *background auto-reconnect worker* (`db.Reconnect`) pada server startup dan *healthcheck* `/health` + `/healthz` |

### 2.6 Apportioning of Requirements

| Fase / Rilis | Rentang Waktu | Kebutuhan yang Dialokasikan (`REQ` / `PPL`) | Status Realisasi |
| :--- | :--- | :--- | :---: |
| **Sprint 1 (`v0.1.0`) — Fondasi Sistem** | Pekan 11 (2–7 Nov) | `PPL-01..04`, `PPL-05`: Skema PostgreSQL, Google OAuth + JWT RBAC, CRUD Produk, Profil Toko & Kasir, CI/CD (`TMG-10..28`) | **Done & Released** |
| **Sprint 2 (`v0.2.0`) — Kasir POS, Stok & Katalog** | Pekan 12 (9–14 Nov) | `PPL-06..12`: Stok atomik + audit mutasi, peringatan restock rule-based, POS & kembalian integer, cetak Bluetooth ESC/POS, katalog publik, Spike Duitku & Biteship (`TMG-32..49`, `TMG-111..119`) | **Done & Released** |
| **Sprint 3 (`v0.3.0`) — Order Daring & Duitku** | Pekan 13 (16–21 Nov) | `PPL-13..20`: Keranjang & checkout pembeli, daftar pesanan kasir *Perlu Diantar*, Duitku Inquiry v2 & Webhook MD5 idempoten, state machine & rollback stok atomik (`TMG-54..64`, `TMG-120`) | **Done & Released** |
| **Sprint 4 (`v1.0-rc1` -> `v1.0.0`) — Pengiriman, Analitik, R2 & UAT** | Pekan 14–15 (23 Nov–5 Des) | `PPL-21..32`: Ongkir desa vs Biteship + anti-spoofing (`TMG-74`), Resi manual (`TMG-77`, `TMG-78`), Laporan omzet/laba historis (`TMG-80`, `TMG-81`), Top-5 Terlaris (`TMG-84`), Restock SMA-3 (`TMG-121`), Proteksi HPP `buy_price` (`TMG-87`), R2 Presigned + Orphan Worker (`TMG-134`), Regresi E2E (`TMG-89`), UAT Toko (`TMG-85`), SRS Final (`TMG-94`) | **Implemented & Verified / Ready for Shop UAT (`TMG-85`)** |

---

## 3. Requirements

Seluruh kebutuhan pada bagian ini ditulis menggunakan kata kunci normatif **shall** / **wajib** dan mengikuti struktur standar **`jam01/SRS-Template`** (`ID`, `Title`, `Statement`, `Rationale`, `Acceptance Criteria`, `Verification Method`, `More Information`) dengan pengidentifikasian unik `REQ-[AREA]-[NNN]`.

### 3.1 External Interfaces

#### 3.1.1 User Interfaces

- **ID**: `REQ-INT-001` (`REQ-UI-01`)
- **Title**: Antarmuka Mobile Sederhana Multi-Peran Berbahasa Indonesia
- **Statement**: Aplikasi klien Flutter wajib menyajikan antarmuka terpisah untuk peran **Pemilik** (maksimal 6 menu utama), **Kasir** (POS & proses pesanan), dan **Pembeli** (*guest catalog*, keranjang, status & resi) seluruhnya dalam Bahasa Indonesia dengan tata letak ramah pengguna non-teknis.
- **Rationale**: Berdasarkan wawancara mitra pemilik toko (`Q22`, `PPL-04`), pemilik dan staf toko belum terbiasa menggunakan aplikasi akuntansi atau komputer yang rumit sehingga kompleksitas navigasi dapat menghambat adopsi harian.
- **Acceptance Criteria**:
  1. Menu utama Pemilik dan Kasir masing-masing menampilkan maksimal 6 pilihan navigasi berlabel jelas dalam Bahasa Indonesia.
  2. Seluruh label tombol, pesan sukses, validasi input, dan dialog galat di layar menggunakan Bahasa Indonesia tanpa teks debugging mentah.
  3. Antarmuka merender bersih pada lebar layar sempit (`320x568`) hingga tablet kasir dengan skala font hingga `1.5x` tanpa *overflow* widget.
- **Verification Method**: Test & Demonstration (`flutter test`, `role_based_guided_tour_test.dart`, serta uji kemudahan `TMG-53`).
- **More Information**: Terkait `PPL-04`, `TMG-22`, `TMG-52`, `TMG-53`.

#### 3.1.2 Hardware Interfaces

- **ID**: `REQ-INT-002`
- **Title**: Antarmuka Perangkat Gawai Android & Printer Thermal Bluetooth ESC/POS
- **Statement**: Aplikasi klien wajib berinteraksi dengan perangkat keras gawai Android (minimal Android 7.0 Nougat / API 24, kamera/galeri untuk foto produk) serta printer *thermal* kasir 58mm atau 80mm melalui koneksi Bluetooth *Serial Port Profile* (SPP) memakai protokol **ESC/POS**.
- **Rationale**: Toko Muttoyah menggunakan satu tablet Android dan printer *thermal Bluetooth* fisik di meja kasir tanpa PC desktop (`TBD #2`, `TBD #3` pada `TMG-113`).
- **Acceptance Criteria**:
  1. Aplikasi dapat memindai perangkat Bluetooth ter-*pairing* dan mencetak struk nota 32 kolom (58mm) maupun 48 kolom (80mm) dalam waktu $\le 3$ detik setelah transaksi POS selesai.
  2. Apabila perangkat tidak terhubung ke printer fisik, kasir tetap dapat mengekspor/menyimpan nota PDF dari `ReceiptDialog`.
- **Verification Method**: Demonstration & Inspection (`BluetoothPrinterService`, `ReceiptDialog`, `UAT-02`).
- **More Information**: Terkait `PPL-11`, `TMG-42`, `TMG-43`, `TMG-113`.

#### 3.1.3 Software Interfaces

- **ID**: `REQ-INT-003`
- **Title**: Integrasi Sistem Eksternal (PostgreSQL v18, Google OAuth, Duitku, Biteship, Cloudflare R2)
- **Statement**: Server backend Golang Gin wajib terintegrasi dengan PostgreSQL v18 (`pgxpool`), Google OAuth 2.0 TokenInfo, Duitku Payment Gateway Sandbox API v2, Biteship Agregator Kurir Sandbox API, serta Cloudflare R2 Object Storage via AWS SDK for Go v2 (`s3.NewPresignClient`).
- **Rationale**: Pemisahan penyimpanan media, verifikasi identitas terpercaya, pemrosesan pembayaran non-tunai, dan estimasi logistik kurir memerlukan kontrak integrasi terstandarisasi dan tahan gangguan (*fault-tolerant*).
- **Acceptance Criteria**:
  1. Koneksi PostgreSQL v18 menjaga keutuhan transaksi ACID (`pgx.Tx`) pada 10 tabel inti dan melakukan *auto-reconnect* setiap 5 detik saat database startup terlambat.
  2. Seluruh panggilan HTTP keluar ke Duitku dan Biteship menggunakan `http.Client` dengan batas waktu eksplisit maksimal **10 detik** (`Timeout: 10 * time.Second`).
  3. Unggahan aset gambar produk, logo toko, dan avatar memakai Presigned PUT URL berumur **10 menit** ke Cloudflare R2 (`public-assets`), sedangkan berkas privat memakai Presigned GET URL berumur **5 menit** (`private-docs`).
- **Verification Method**: Test & Integration (`payment_duitku_test.go`, `shipping_biteship_test.go`, `media_upload_test.go`, `database_integration_test.go`).
- **More Information**: Terkait `PPL-01`, `PPL-18`, `PPL-23`, `TMG-64`, `TMG-74`, `TMG-134`.

#### 3.1.4 Communications Interfaces

- **ID**: `REQ-INT-004`
- **Title**: Protokol RESTful HTTPS TLS v1.3, Envelope JSON Terstandar & Kontrak OpenAPI 3.1
- **Statement**: Seluruh komunikasi antarmuka API publik dan privat wajib berjalan di atas protokol HTTPS (TLS v1.3) dengan format payload `application/json`, header otorisasi `Authorization: Bearer <jwt_access_token>` untuk rute terproteksi, *webhook* `application/x-www-form-urlencoded` (Duitku) atau JSON bertanda tangan HMAC-SHA256 (Biteship), serta dokumentasi interaktif OpenAPI 3.1 di `/docs`.
- **Rationale**: Menjamin keseragaman antara backend Go, klien Flutter, pengujian REST client Bruno (`docs/api/bruno/`), dan peninjauan dosen/QA via Scalar.
- **Acceptance Criteria**:
  1. Seluruh DTO respons API mematuhi konvensi `snake_case`, menginisialisasi slice kosong (`[]` bukan `null`), dan mengembalikan error envelope terstruktur `{"success": false, "message": "...", "error": {"code": "...", "details": "..."}}`.
  2. Spesifikasi [`docs/openapi.yaml`](../openapi.yaml) dapat diakses pada `/docs`, `/scalar`, dan `/api/v1/openapi.yaml` serta selaras 100% dengan implementasi router [`router.go`](../../backend/internal/handler/http/v1/router.go).
- **Verification Method**: Inspection & Test (`TestE2E_FullAPIRegressionAndRBAC`, Bruno Collection, CI OpenAPI sync check).
- **More Information**: Terkait `TMG-101`, `TMG-78`, `TMG-84`.

---

### 3.2 Functional

#### Modul Autentikasi, Pengguna & Profil Toko

- **ID**: `REQ-FUNC-001` (`REQ-AUTH-01`)
- **Title**: Masuk Tunggal Berbasis Google OAuth 2.0 (*Passwordless*)
- **Statement**: Sistem wajib mengautentikasi pengguna secara tunggal melalui verifikasi *Google ID Token* ke Google OAuth 2.0, mendaftarkan pengguna baru secara otomatis dengan peran default `pembeli`, dan menerbitkan pasangan token sesi (*JWT Access Token* 15 menit & *Refresh Token* 7 hari).
- **Rationale**: Menghilangkan kebutuhan manajemen kata sandi lokal, mempercepat registrasi pelanggan toko (`PPL-02`), dan meminimalkan risiko kebocoran kredensial pengguna.
- **Acceptance Criteria**:
  1. Token Google sah menghasilkan HTTP 200 beserta `access_token`, `refresh_token`, dan profil peran pengguna dari database.
  2. Pengguna baru yang belum terdaftar pada tabel `users` otomatis dibuatkan akun dengan role `pembeli` (atau peran yang dipetakan di basis data / environment).
  3. Token Google kedaluwarsa atau tidak sah ditolak dengan HTTP 401 Unauthorized.
- **Verification Method**: Test (`auth_test.go`, `auth_integration_test.go`, `auth_controller_test.dart`, `UAT-10`).
- **More Information**: Terkait `PPL-02`, `PPL-03`, `TMG-15`, `TMG-17`, `TMG-18`.

- **ID**: `REQ-FUNC-002` (`REQ-AUTH-02`)
- **Title**: Penegakan Hak Akses Berbasis Peran (RBAC) Lintas Rute
- **Statement**: Middleware otorisasi backend (`RequireAuth` & `RequireRoles`) dan *route guard* frontend wajib membatasi akses seluruh sumber daya sistem sesuai hak peran **`pemilik`**, **`kasir`**, dan **`pembeli`**.
- **Rationale**: Mencegah kasir atau pembeli mengakses data sensitif modal pembelian (`buy_price`), laporan laba bersih toko, akun kasir, atau mutasi inventaris opname.
- **Acceptance Criteria**:
  1. Permintaan tanpa JWT valid ke rute terproteksi mengembalikan HTTP 401 Unauthorized.
  2. Permintaan lintas peran yang tidak berwenang (misalnya Kasir mengakses `GET /api/v1/reports/sales`, `GET /api/v1/reports/top-products`, `GET /api/v1/cashiers`, `POST /api/v1/products`, atau `POST /api/v1/media/cleanup-orphans`; Pembeli mengakses `GET /api/v1/products` atau `PATCH /api/v1/orders/store/:id/waybill`) mengembalikan HTTP 403 Forbidden.
  3. Pergantian peran mode pengujian pada klien selalu membersihkan cache state privat sebelumnya agar tidak terjadi kebocoran tampilan lintas peran.
- **Verification Method**: Test (`auth_role_test.go`, `product_rbac_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `rbac_navigation_test.dart`).
- **More Information**: Terkait `PPL-02`, `PPL-03`, `TMG-19`, `TMG-87`.

- **ID**: `REQ-FUNC-003` (`REQ-STORE-01`, `REQ-USER-01`, `REQ-USER-02`)
- **Title**: Pengelolaan Profil Toko, Profil Pengguna & Akun Kasir oleh Pemilik
- **Statement**: Sistem wajib memungkinkan Pemilik Toko memperbarui identitas toko (`store_settings`), logo toko R2, serta membuat/mengubah/mengaktifkan/menonaktifkan akun kasir, sekaligus memungkinkan pengguna terautentikasi memperbarui nama, nomor WhatsApp, dan avatar pribadinya.
- **Rationale**: Jam operasional toko, kontak WhatsApp, dan identitas staf kasir dapat berubah secara dinamis tanpa perubahan kode sumber (`PPL-01`, `PPL-03`).
- **Acceptance Criteria**:
  1. Rute `/api/v1/store` (PUT/POST logo) dan `/api/v1/cashiers` hanya dapat diakses oleh role `pemilik`.
  2. Ketika avatar atau logo toko baru berasal dari `object_key` R2, backend otomatis menandai record pada `media_uploads` dari `PENDING` menjadi `ATTACHED`.
- **Verification Method**: Test (`store_test.go`, `user_test.go`, `user_integration_test.go`).
- **More Information**: Terkait `TMG-10`, `TMG-20`, `TMG-134`.

#### Modul Produk, Media R2, Stok & Komponen Komputasional

- **ID**: `REQ-FUNC-004` (`REQ-PROD-01`, `REQ-PROD-02`)
- **Title**: Manajemen Produk Sembako, Privasi Harga Beli & Penyimpanan Foto Cloudflare R2
- **Statement**: Sistem wajib memungkinkan Pemilik Toko melakukan CRUD produk lengkap (`name`, `category`, `sell_price`, `buy_price`, `stock`, `min_stock`, `unit`, dimensi kirim `weight_gram`/`length_cm`/`width_cm`/`height_cm`, dan `image_path` relatif), mengonversi unggahan ke WebP atau menerbitkan *Presigned PUT URL* R2, serta menyembunyikan field `buy_price` dari seluruh peran non-Pemilik.
- **Rationale**: Pemilik membutuhkan katalog digital 100+ barang yang ringan dimuat melalui CDN tanpa membocorkan margin modal toko kepada kasir ataupun pelanggan (`TMG-87`, `TMG-134`).
- **Acceptance Criteria**:
  1. Rute publik `GET /api/v1/catalog` dan daftar produk untuk `kasir` meredaksi/tidak menyertakan field sensitif `buy_price`.
  2. Unggahan media memvalidasi tipe MIME (`image/jpeg`, `image/png`, `image/webp`) serta batas ukuran maksimal (2 MB untuk avatar/logo, 5 MB untuk foto produk), lalu menerbitkan Presigned PUT URL berumur 10 menit.
  3. Hanya `object_key` relatif (`products/...`, bukan URL penuh domain R2) yang disimpan permanen di kolom `image_path`; penyimpanan entitas otomatis menandai media menjadi `ATTACHED`, dan pekerja latar belakang (`StartOrphanCleanupWorker`) rutin menghapus objek R2 berstatus `PENDING` berumur $> 24$ jam.
- **Verification Method**: Test (`catalog_test.go`, `product_rbac_test.go`, `media_upload_test.go`, `s3_test.go`, `TestMediaWorker_PeriodicCleanupAndAutoAttachOnSave`).
- **More Information**: Terkait `PPL-05`, `TMG-23`, `TMG-87`, `TMG-134`, `TMG-135`.

- **ID**: `REQ-FUNC-005` (`REQ-STK-01`, `REQ-STK-02`)
- **Title**: Pengurangan Stok Atomik Anti-Negatif & Pencatatan Audit Mutasi Stok
- **Statement**: Sistem wajib mengeksekusi setiap pengurangan stok pada penjualan POS atau *checkout* online secara atomik di dalam transaksi database (`UPDATE products SET stock = stock - $1 WHERE id = $2 AND stock >= $1`) disertai pencatatan permanen histori mutasi pada `stock_movements`.
- **Rationale**: Mencegah *overselling* dan stok negatif pada kondisi beberapa transaksi terjadi bersamaan di kasir maupun pembeli online (`PPL-06`, `PPL-07`).
- **Acceptance Criteria**:
  1. Constraint database `CHECK (stock >= 0)` menolak nilai stok negatif dalam kondisi konkurensi tinggi.
  2. Transaksi yang meminta kuantitas melebihi sisa stok melakukan *rollback* penuh dan mengembalikan HTTP 400 dengan pesan `"stok produk tidak mencukupi"`.
  3. Penambahan stok (`in`), penjualan (`out`), dan opname (`adjustment`) tercatat dengan `reference_type`, `reference_id`, catatan, dan aktor pembuat pada `stock_movements`.
- **Verification Method**: Test (`stock_test.go`, `stock_integration_test.go`, `stock_handler_test.go`, `UAT-04`).
- **More Information**: Terkait `PPL-06`, `PPL-07`, `TMG-32`, `TMG-33`, `TMG-35`, `TMG-119`.

- **ID**: `REQ-FUNC-006` (`REQ-RULE-01`, `REQ-RULE-02`)
- **Title**: Peringatan Dini Stok Menipis (*Rule-Based*) & Rekomendasi Restock $\text{SMA}_3$
- **Statement**: Sistem wajib mengevaluasi status kesehatan stok setiap produk menggunakan model inferensi aturan berbasis batas minimum ($M_i$), serta menghitung saran jumlah *restock* mingguan menggunakan metode *Simple Moving Average* 3 periode ($\text{SMA}_3$) dari histori penjualan sah 21 hari terakhir.
- **Rationale**: Mengatasi keluhan pemilik toko (`Q8`) yang baru mengetahui barang habis saat ada pembeli mencari, sehingga pengadaan barang lebih proaktif dan berbasis data (`PPL-08`, `TMG-121`).
- **Acceptance Criteria**:
  1. Dengan stok $S_i$, batas minimum kategori default/khusus $M_i$, defisit $D_i = \max(0, M_i - S_i)$: jika $S_i \le 0$ status adalah **`"Habis"`**; jika $S_i \le M_i$ status adalah **`"Segera restock"`**; selain itu **`"Aman"`**.
  2. Ambang batas default kategori mengikuti kesepakatan mitra (`TMG-113`): Sembako Utama $M=10$, Bahan Pokok Harian $M=5$, Makanan Instan $M=20$, Minuman & Bumbu $M=10$, Lainnya $M=5$ (dapat diubah Pemilik per produk).
  3. Perhitungan rekomendasi *restock* mengikuti formula:
     $$\text{SMA}_3 = \text{round}\left(\frac{W_1 + W_2 + W_3}{3}\right), \quad \text{RecommendedRestock} = \max\left(0,\; \max(M_i, \text{SMA}_3) - S_i\right)$$
     *(Contoh: $W_1=20, W_2=25, W_3=30, M_i=10, S_i=5 \implies \text{SMA}_3 = 25 \implies \text{RecommendedRestock} = 20$ unit).*
- **Verification Method**: Test (`low_stock_alert_test.go`, `restock_sma_test.go`, `UAT-05`).
- **More Information**: Terkait `PPL-08`, `TMG-36`, `TMG-37`, `TMG-121`.

#### Modul Kasir POS, Pemesanan Online, Pembayaran & Pengiriman

- **ID**: `REQ-FUNC-007` (`REQ-POS-01`, `REQ-POS-02`, `REQ-POS-03`)
- **Title**: Transaksi Kasir Fisik (POS), Validasi Kembalian & Penerbitan Struk Nota
- **Statement**: Sistem wajib menghitung total belanja kasir (`total_amount`) dan uang kembalian ($\text{change\_amount} = \text{paid\_amount} - \text{total\_amount}$) menggunakan integer Rupiah, menolak pembayaran di bawah total, serta menerbitkan kode struk unik (`TRX-YYYYMMDD-XXXXXX`) siap cetak/bagikan.
- **Rationale**: Mengeliminasi kesalahan hitung kembalian manual saat melayani pembeli toko fisik dengan kalkulator konvensional (`Q5`, `PPL-09`, `PPL-10`, `PPL-11`).
- **Acceptance Criteria**:
  1. Jika `paid_amount < total_amount`, API mengembalikan HTTP 400 dengan pesan Bahasa Indonesia `"uang yang diterima kurang dari total belanja"` tanpa mengurangi stok.
  2. Saat transaksi berhasil, `transactions` & `transaction_items` menyimpan `unit_price` dan `cost_price_snapshot` historis secara atomik dan mengembalikan HTTP 201 lengkap dengan detail nota.
- **Verification Method**: Test (`transaction_pos_test.go`, `transaction_integration_test.go`, `pos_controller_test.dart`, `UAT-01`, `UAT-02`).
- **More Information**: Terkait `PPL-09`, `PPL-10`, `PPL-11`, `TMG-38`, `TMG-39`, `TMG-42`, `TMG-43`.

- **ID**: `REQ-FUNC-008` (`REQ-ORD-01`, `REQ-ORD-02`)
- **Title**: Etalase Katalog Publik, Keranjang Daring & Antrean Pesanan Kasir
- **Statement**: Sistem wajib membuka akses penelusuran katalog publik tanpa login (`GET /api/v1/catalog`), membatasi *checkout* pada akun Pembeli terautentikasi dengan reservasi stok atomik, serta menyediakan antrean pengelolaan pesanan bagi Kasir/Pemilik termasuk filter *"Perlu Diantar"* (`delivery_only=true`).
- **Rationale**: Pelanggan dapat mengecek harga dan stok dari rumah tanpa datang ke toko (`Q14`, `Q16`), sedangkan kasir dapat segera memantau pesanan desa yang perlu diantar (`PPL-12` s.d. `PPL-17`).
- **Acceptance Criteria**:
  1. Pembeli hanya dapat melihat daftar & detail pesanannya sendiri (`WHERE id = $1 AND buyer_id = $2`), percobaan akses pesanan pembeli lain ditolak HTTP 403.
  2. Kasir dan Pemilik dapat memfilter daftar pesanan masuk toko dan menggerakkan status melalui *state machine* yang sah.
- **Verification Method**: Test (`catalog_test.go`, `order_test.go`, `cart_controller_test.dart`, `buyer_cart_checkout_test.dart`, `UAT-06`, `UAT-07`).
- **More Information**: Terkait `PPL-12..17`, `TMG-44..47`, `TMG-54`, `TMG-58`, `TMG-59`.

- **ID**: `REQ-FUNC-009` (`REQ-PAY-01` s.d. `REQ-PAY-05`)
- **Title**: Pembayaran Online Duitku Sandbox v2, Idempotensi Webhook & Rollback Stok
- **Statement**: Sistem wajib membuat tagihan Duitku Inquiry v2 bertanda tangan $\text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$, memverifikasi keaslian *webhook callback*, memperbarui pesanan menjadi `paid` secara idempoten (`resultCode == "00"`), serta membatalkan pesanan dan mengembalikan stok secara atomik apabila pembayaran gagal/kedaluwarsa (`resultCode == "02"/"03"`).
- **Rationale**: Memberikan pembayaran QRIS/VA otomatis tanpa konfirmasi transfer manual oleh pemilik toko sekaligus menjamin stok tidak tertahan pada pesanan yang batal (`PPL-18..20`, `TMG-63`).
- **Acceptance Criteria**:
  1. Callback dengan signature MD5 tidak valid ditolak HTTP 400 tanpa mengubah status pesanan.
  2. Callback ganda (*duplicate webhook*) bersifat idempoten tanpa memotong/menambah stok berulang kali.
  3. Data sensitif kartu (PAN, CVV, OTP, PIN) maupun *merchant secret key* tidak pernah disimpan atau terekspos pada respons JSON API.
- **Verification Method**: Test (`payment_duitku_test.go`, `payment_integration_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `UAT-08`).
- **More Information**: Terkait `PPL-18..20`, `TMG-62`, `TMG-63`, `TMG-64`, `TMG-111`, `TMG-120`.

- **ID**: `REQ-FUNC-010` (`REQ-ORD-03`)
- **Title**: Opsi Pengiriman Desa Gratis vs Biteship Sandbox & Pencatatan Nomor Resi Manual
- **Statement**: Sistem wajib menyediakan 3 metode penerimaan barang saat *checkout* (**Ambil di Toko Rp0**, **Kurir Toko Satu Desa Rp0** khusus radius $\le 3\text{ km}$ / kode pos toko `69112`, dan **Kurir Ekspedisi Biteship**), mengunci tarif pengiriman lewat `rate_quote_id` anti-spoofing, menolak booking Biteship sebelum pesanan berstatus `paid`/`processing`, menangani *out-of-order webhook* via bobot status monoton, serta menyediakan pencatatan nomor resi manual (`PATCH /api/v1/orders/store/:id/waybill`) untuk Kasir/Pemilik.
- **Rationale**: Menyelaraskan kebijakan antar gratis satu desa milik Toko Muttoyah (`Q20`) dengan transparansi ongkos kurir API sandbox dan pelacakan nomor resi oleh pembeli (`PPL-21` s.d. `PPL-25`).
- **Acceptance Criteria**:
  1. Pengiriman `store_delivery` di luar wilayah desa toko ditolak HTTP 400; pengiriman `shipping_cost` manual dari klien ditolak HTTP 400 (*Zero-Trust*); layanan kurir `instant`/`same_day` tanpa `latitude`/`longitude` non-zero ditolak HTTP 400.
  2. Pencatatan resi manual oleh Kasir/Pemilik (`waybill_number` 4–100 karakter) pada pesanan kurir berstatus `paid`/`processing`/`shipped` memutakhirkan resi & kurir dan mengubah status pesanan menjadi `shipped`.
  3. Respons detail pesanan menyertakan `waybill_status_label`: **`"Belum dikirim"`** jika nomor resi kosong, **`"Dikirim"`** saat nomor resi tercatat, dan **`"Sudah diterima"`** saat status `delivered`.
  4. *Webhook* Biteship mengevaluasi bobot status (`confirmed` < `allocated` < `picking_up` < `picked` < `dropping_off` < `delivered`) agar notifikasi terlambat tidak menurunkan status pengiriman.
- **Verification Method**: Test (`shipping_biteship_test.go`, `order_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `tmg_76_shipping_integration_test.dart`, `UAT-09`).
- **More Information**: Terkait `PPL-21..25`, `TMG-73..78`, `TMG-112`.

#### Modul Laporan Penjualan, Laba & Produk Terlaris

- **ID**: `REQ-FUNC-011` (`REQ-REP-01`)
- **Title**: Laporan Penjualan Harian/Mingguan/Bulanan & Laba Kotor Historis
- **Statement**: Sistem wajib menyediakan laporan keuangan khusus Pemilik Toko (`GET /api/v1/reports/sales?period=daily|weekly|monthly|custom`) yang memisahkan omzet POS tunai, POS non-tunai, dan pesanan online sah (`paid`, `processing`, `shipped`, `delivered`), menghitung laba kotor menggunakan *snapshot* HPP historis (`cost_price_snapshot`), serta menandai daftar produk tanpa harga modal (`missing_cost_products`).
- **Rationale**: Menggantikan rekap manual malam hari setelah toko tutup sekaligus memastikan perubahan `buy_price` di masa depan tidak mendistorsi laporan laba masa lampau (`Q11`, `PPL-26`, `PPL-27`).
- **Acceptance Criteria**:
  1. Seluruh batasan hari/minggu/bulan dihitung tepat dalam zona waktu **`Asia/Jakarta` (WIB)** menggunakan tipe integer Rupiah `BIGINT`.
  2. Rumus laba kotor: $\text{GrossProfit} = \text{TotalRevenue} - \sum (Q \times \text{cost\_price\_snapshot})$.
  3. Barang terjual dengan HPP $\le 0$ dikembalikan di array `missing_cost_products` agar pemilik melengkapi `buy_price`.
- **Verification Method**: Test (`sales_report_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `tmg_82_sales_report_integration_test.dart`, `UAT-11`).
- **More Information**: Terkait `PPL-26`, `PPL-27`, `TMG-79`, `TMG-80`, `TMG-81`, `TMG-82`.

- **ID**: `REQ-FUNC-012` (`REQ-REP-02`)
- **Title**: Pemeringkatan Lima Produk Terlaris (*Top-5 Products*)
- **Statement**: Sistem wajib menyediakan endpoint khusus Pemilik (`GET /api/v1/reports/top-products?period=week|month&limit=5`) yang menampilkan maksimal 5 produk dengan akumulasi kuantitas terjual tertinggi dari gabungan transaksi POS sah (`status <> 'cancelled'`) dan pesanan online sah.
- **Rationale**: Memberikan komponen *scoring* sederhana bagi pemilik untuk menentukan barang prioritas saat *restock* (`PPL-28`).
- **Acceptance Criteria**:
  1. Akumulasi per produk mengikuti rumus:
     $$\text{TotalSold}(p) = \sum_{t \in \text{POS}_{\text{valid}}} Q_{t,p} + \sum_{o \in \text{Online}_{\text{valid}}} Q_{o,p}, \quad \text{TotalRevenue}(p) = \sum_{t \in \text{POS}_{\text{valid}}} \text{Subtotal}_{t,p} + \sum_{o \in \text{Online}_{\text{valid}}} \text{Subtotal}_{o,p}$$
  2. Hasil diurutkan menurun berdasarkan $\text{TotalSold}(p)$ (*tie-breaker* $\text{TotalRevenue}(p)$ menurun lalu nama menaik), dibatasi maksimal 5 item.
  3. Contoh numerik mingguan: Dari 6 barang terjual (Beras Ramos 5kg = 45 unit, Minyak Goreng 1L = 38 unit, Gula Pasir 1kg = 30 unit, Telur 1kg = 24 unit, Mi Instan = 20 unit, Tepung Terigu = 12 unit), sistem menampilkan peringkat 1 s.d. 5 (Beras s.d. Mi Instan) dan mengeluarkan Tepung Terigu di peringkat ke-6.
- **Verification Method**: Test (`top_products_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `UAT-12`).
- **More Information**: Terkait `PPL-28`, `TMG-83`, `TMG-84`.

---

### 3.3 Quality of Service

#### 3.3.1 Performance

- **ID**: `REQ-PERF-001`
- **Title**: Latensi API Rendah, Konkurensi Anti-Deadlock & Kinerja Cetak Thermal
- **Statement**: Sistem wajib merespons permintaan baca katalog dan transaksi POS di bawah **200 ms** pada kondisi normal (di luar pihak ketiga), melayani konkurensi pemotongan stok tanpa *deadlock* melalui *row-level locking* `SELECT ... FOR UPDATE`, serta memproses pencetakan struk thermal Bluetooth $\le 3$ detik.
- **Rationale**: Kasir fisik melayani pelanggan langsung di meja toko secara cepat tanpa antrean menumpuk, sedangkan ukuran APK dijaga $< 35\text{ MB}$ agar ringan pada HP berspesifikasi rendah.
- **Acceptance Criteria**:
  1. Koneksi PostgreSQL `pgxpool` memakai batas `MaxConns` & `ConnMaxLifetime`, serta query riwayat besar memakai indeks `created_at` dan `status` atau filter rentang terindeks.
  2. Unggahan media terkompresi WebP menjaga ukuran payload gambar di bawah 2 MB (avatar/logo) dan 5 MB (foto produk).
- **Verification Method**: Test & Analysis (`stock_test.go`, `go test -race ./...`, profiling APK release).

#### 3.3.2 Security

- **ID**: `REQ-SEC-001`
- **Title**: Isolasi RBAC, Anti-IDOR, Verifikasi Webhook Kriptografis & Zero Secret Leak
- **Statement**: Sistem wajib melindungi seluruh endpoint dan aset data dengan autentikasi JWT HMAC-SHA256, otorisasi `RequireRoles`, filter ID kepemilikan anti-IDOR, verifikasi *signature* webhook Duitku/Biteship, pembatasan laju permintaan (*Rate Limiting*), pemisahan bucket R2 `public-assets` vs `private-docs`, dan nihil kebocoran rahasia di Git.
- **Rationale**: Mencegah manipulasi harga/ongkir oleh klien nakal, kebocoran HPP toko kepada kompetitor/staf, maupun eksekusi callback pembayaran palsu.
- **Acceptance Criteria**:
  1. Seluruh pemindaian **Gitleaks** dan **TruffleHog** di CI GitHub melaporkan **0 kebocoran kredensial**.
  2. Permintaan webhook palsu ditolak HTTP 400; akses `private-docs` lintas pengguna ditolak HTTP 403; error internal database tidak pernah mengekspos detail SQL ke HTTP response.
- **Verification Method**: Test & Inspection (`product_rbac_test.go`, `payment_duitku_test.go`, `media_upload_test.go`, CI `security.yml` & `gitleaks`).

#### 3.3.3 Reliability

- **ID**: `REQ-REL-001`
- **Title**: Transaksi Atomik ACID, Idempotensi & Degradasi Anggun Layanan Pihak Ketiga
- **Statement**: Sistem wajib menjaga konsistensi penuh via transaksi PostgreSQL atomik (*full rollback* bila sebagian gagal), memastikan pemrosesan webhook idempoten, membatasi timeout panggilan keluar ke Duitku/Biteship maksimal **10 detik**, serta menyediakan *graceful fallback* estimasi ongkir dan pencatatan resi manual apabila sandbox kurir tidak tersedia.
- **Rationale**: Gangguan jaringan atau pengiriman ulang *webhook* dari *payment gateway* maupun agregator logistik tidak boleh menimbulkan pemotongan/penambahan stok ganda ataupun menghambat kasir melayani pengiriman desa.
- **Acceptance Criteria**:
  1. Seluruh unit dan E2E test lulus dengan flag `-race` aktif (`go test -count=1 -race ./...`).
  2. Webhook duplikat `resultCode: "00"` atau status pengiriman lebih rendah (*out-of-order*) tidak mengubah data secara destruktif.
- **Verification Method**: Test (`payment_integration_test.go`, `shipping_biteship_test.go`, `TestE2E_FullAPIRegressionAndRBAC`).

#### 3.3.4 Availability

- **ID**: `REQ-AVAIL-001`
- **Title**: Ketersediaan Layanan Kontainer, Auto-Reconnect Database & Graceful Shutdown
- **Statement**: Server backend wajib bersifat *stateless* di dalam kontainer Docker dengan dukungan *healthcheck* `/health` (konvensi Docker/REST) dan `/healthz` (alias pola *z-pages* ala Kubernetes untuk memisahkan rute diagnostik dari rute bisnis serta kompatibel dengan pipeline CD), pemulihan koneksi PostgreSQL otomatis di latar belakang (`db.Reconnect`), dan mekanisme *Graceful Shutdown* (`SIGINT`/`SIGTERM`, timeout 10 detik).
- **Rationale**: Menjamin ketersediaan layanan 24/7 serta menjaga proses rilis ulang kontainer tidak memutus paksa permintaan transaksi yang sedang berjalan.
- **Acceptance Criteria**:
  1. Endpoint `/health` dan `/healthz` selalu merespons HTTP 200 beserta status koneksi database (`connected`/`disconnected`).
  2. Pekerja latar belakang (`StartOrphanCleanupWorker`) maupun server HTTP berhenti rapi saat `ctx.Done()` atau sinyal penghentian OS diterima.
- **Verification Method**: Test & Demonstration (CD `post-deploy-smoke-test`, `TestE2E_FullAPIRegressionAndRBAC`, Docker healthcheck).

#### 3.3.5 Observability

- **ID**: `REQ-OBS-001`
- **Title**: Structured Logging & Pemantauan Pekerjaan Latar Belakang
- **Statement**: Backend wajib mencatat log terstruktur (`log/slog`) mencakup metode, rute, status HTTP, latensi (*latency_ms*), dan peringatan eksekusi *webhook* maupun hasil pemindaian *orphan cleanup* tanpa pernah mencetak token JWT, DSN, atau API key ke log.
- **Rationale**: Memudahkan pelacakan insiden produksi saat uji QA regresi dan UAT toko secara cepat dan aman.
- **Acceptance Criteria**:
  1. Middleware logger mencatat setiap request HTTP (`status`, `method`, `path`, `ip`, `latency_ms`).
  2. Worker pembersihan berkas yatim mencatat jumlah berkas `scanned`, `deleted`, dan `failed` jika ditemukan entri tertunda.
- **Verification Method**: Inspection & Test (log middleware output & CI runtime test).

---

### 3.4 Compliance

- **ID**: `REQ-COMP-001`
- **Title**: Aturan Bisnis Operasional Toko (`BR-01..BR-07`), Bahasa, Zona Waktu & Lisensi Open-Source
- **Statement**: Sistem wajib mematuhi tujuh aturan bisnis resmi hasil wawancara pemilik Toko Muttoyah (`BR-01` s.d. `BR-07`), menyeluruh menggunakan Bahasa Indonesia pada UI, menstandarkan zona waktu laporan ke `Asia/Jakarta` (WIB), membatasi penggunaan data pribadi hanya untuk operasional transaksi/pengiriman, serta menggunakan ketergantungan perangkat lunak berlisensi *open-source* permisif.
- **Rationale**: Menjamin keselarasan aplikasi dengan praktik nyata operasional Toko Muttoyah, kejelasan hukum distribusi, serta kepatuhan dokumentasi proyek PPL (`PPL-29`, `PPL-30`).
- **Acceptance Criteria**:
  1. Matriks Aturan Bisnis tervalidasi penuh:
     - **BR-01**: Kembalian kasir = integer Rupiah; pembayaran $<$ total ditolak.
     - **BR-02**: Stok tidak pernah negatif (`CHECK (stock >= 0)`).
     - **BR-03**: Produk `stock <= min_stock` berstatus *"Segera Restock"*.
     - **BR-04**: Pengantaran dalam satu desa $\le 3\text{ km}$ dan *pick-up* di toko gratis (**Rp0**).
     - **BR-05**: Operasional toko tercatat pada pukul **07.00 – 21.00 WIB**.
     - **BR-06**: Siklus order mengikuti *state machine* sah dan booking kurir hanya pasca-bayar.
     - **BR-07**: Penukaran barang cacat ditangani via SOP fisik 1x24 jam tanpa fitur *cash refund* otomatis di v1.0.0.
  2. Penyelarasan ambang batas default kategori dapat di-*override* per produk oleh Pemilik (`TMG-113`), dan pencetakan thermal mendukung 32 kolom (58mm) & 48 kolom (80mm).
- **Verification Method**: Inspection & Demonstration (`UAT-01` s.d. `UAT-12`, pemeriksaan `go.mod` & `pubspec.yaml`).

---

### 3.5 Design and Implementation

#### 3.5.1 Installation
- Aplikasi backend dikemas menjadi *container image* OCI berbasis Alpine 3.20 ([`backend/Dockerfile`](../../backend/Dockerfile)) dengan konfigurasi murni via *environment variables* (tanpa ketergantungan berkas fisik `.env` di GitOps), sedangkan klien Android dipasang melalui berkas APK/AAB standar (`id.tomugo.app`).

#### 3.5.2 Build and Delivery
- Setiap Push/PR ke branch `develop` dan `main` divalidasi oleh GitHub Actions (`ci.yml`, `lint.yml`, `security.yml`, `cd.yml`) yang menjalankan `gofmt`, `go vet`, `go test`, `govulncheck`, `gitleaks`, `trufflehog`, `dart format`, `flutter analyze`, `flutter test`, kompilasi Linux `amd64`, serta build Docker image dan *smoke test* produksi.

#### 3.5.3 Distribution
- Topologi sistem terdiri atas klien mobile Android terdistribusi pada gawai pengguna/kasir yang terhubung melalui Cloudflare Tunnel/TLS ke layanan tunggal kontainer Go backend (`api-tomugo.zenx.my.id`), basis data PostgreSQL v18, dan Cloudflare R2 Edge CDN (`r2-tomugo.zenx.my.id`).

#### 3.5.4 Maintainability
- Kode mengikuti **Clean Architecture** (pemisahan *Domain Entity*, *Repository Interface*, *Usecase Service*, *HTTP Handler*, *Infrastructure*) baik pada backend Golang maupun klien Flutter (*Data*, *Domain*, *Presentation*), lengkap dengan pedoman kontribusi [`CONTRIBUTING.md`](../../CONTRIBUTING.md), kontrak OpenAPI, dan koleksi Bruno `.bru`.

#### 3.5.5 Reusability
- Komponen layanan penyimpanan (`StorageService` & `attachTrackedMedia`), DTO *response envelope*, serta helper perhitungan HPP/ongkir dipusatkan dalam paket domain/service agar dipakai seragam lintas modul produk, toko, profil, kasir, dan order tanpa duplikasi logika.

#### 3.5.6 Portability
- Layanan backend dapat dijalankan identik di lingkungan Linux `amd64`/`arm64`, Docker Compose lokal, maupun server produksi melalui binary Go statis (`CGO_ENABLED=0`), sedangkan klien Flutter mendukung arsitektur Android ARM64 dan ARM32 (SDK 24+).

#### 3.5.7 Cost
- Seluruh layanan infrastruktur rintisan memanfaatkan komponen berbiaya nol/rendah untuk skala UMKM (*Cloudflare R2 zero egress fee*, *free-tier* sandbox Duitku/Biteship/Google OAuth saat pengujian, dan server VPS tunggal).

#### 3.5.8 Deadline
- Siklus pengiriman dibagi dalam 4 Sprint (Pekan 11–15, 2 November – 5 Desember 2026): rilis kandidat `v1.0-rc1` pasca-*feature freeze* Pekan 14, sesi UAT pemilik toko di Pekan 15 awal, dan rilis final produksi **`v1.0.0`** dari `develop -> main` pada akhir Pekan 15 sebelum presentasi Pekan 16.

#### 3.5.9 Proof of Concept
- Kelayakan integrasi kritis telah dibuktikan lebih awal melalui dua dokumen *spike*: evaluasi sandbox *payment gateway* Duitku ([`payment-gateway-spike.md`](./payment-gateway-spike.md), `TMG-111`) dan evaluasi agregator tarif ongkos kirim Biteship ([`shipping-rates-spike.md`](./shipping-rates-spike.md), `TMG-112`).

#### 3.5.10 Change Management
- Perubahan perubahan kode wajib melalui *branch* berawalan tiket Jira (`TMG-xx`), *Pull Request* dari `hexfjr` / pengembang ke `develop` yang lolos seluruh CI checks serta review/approval pemilik area (`hexfjr`), sedangkan rilis produksi `v1.0.0` dipromosikan melalui PR `develop -> main` dengan tag SemVer.

#### 3.5.11 Logical Database Requirements

Basis data relasional PostgreSQL v18 mengelola **10 tabel inti terpadu** dengan skema skrip migrasi bertahap (`backend/internal/infrastructure/database/migrations/`):
1. `users`: Profil pengguna, `google_id`, peran RBAC (`pemilik`, `kasir`, `pembeli`), nomor telepon, dan status aktif.
2. `sessions`: Refresh token sesi aktif, metadata perangkat, masa berlaku, dan pencabutan sesi (*revocation*).
3. `products`: Katalog barang, harga jual, harga modal (`buy_price`), stok fisik (`CHECK (stock >= 0)`), batas minimum `min_stock`, dimensi pengiriman (`weight_gram`, `length_cm`, `width_cm`, `height_cm`), dan `image_path` relatif R2 (`TMG-74`, `TMG-134`).
4. `stock_movements`: Jejak audit permanen mutasi stok `in`, `out`, dan `adjustment`.
5. `transactions`: Header struk kasir POS (`code`, `cashier_id`, `total_amount`, `paid_amount`, `change_amount`, `payment_method`).
6. `transaction_items`: Rincian baris item POS lengkap dengan `unit_price` & `cost_price_snapshot` historis (`TMG-80`).
7. `orders`: Header pesanan online pembeli (`order_number`, `idempotency_key`, `delivery_type`, metode/referensi bayar Duitku, kuotasi/resi Biteship maupun manual `rate_quote_id`, `waybill_number`, `shipping_status_weight`, `actual_shipping_cost`, `shipping_cost_diff`).
8. `order_items`: Rincian item pesanan online beserta `unit_price` & `cost_price_snapshot` historis.
9. `store_settings`: Profil operasional Toko Muttoyah (nama, alamat, WhatsApp, jam buka, logo R2).
10. `media_uploads`: Rekam jejak siklus hidup objek Cloudflare R2 (`object_key`, `bucket`, `asset_type`, `visibility`, status `PENDING` $\rightarrow$ `ATTACHED` $\rightarrow$ `DELETED`) untuk pekerjaan pembersihan file yatim (`TMG-134`).

---

### 3.6 AI/ML & Komponen Komputasional

#### 3.6.1 Model Specification
Sistem **TOMUGO v1.0.0 tidak menggunakan model *machine learning* probabilistik/LLM *black-box***, melainkan tiga **komponen komputasional deterministik** yang sepenuhnya dapat diaudit secara matematis:
1. **Model Inferensi Berbasis Aturan (*Rule-Based Inventory Alert* — `REQ-FUNC-006` / `REQ-RULE-01`)**: Klasifikasi deterministik status stok menjadi `"Habis"`, `"Segera restock"`, atau `"Aman"` beserta defisit $D_i = \max(0, M_i - S_i)$.
2. **Model Prediksi Permintaan (*Simple Moving Average* 3 Periode — `REQ-FUNC-006` / `REQ-RULE-02` / `TMG-121`)**: Estimasi kuantitas *restock* mingguan berbasis rata-rata bergerak penjualan riil 21 hari terakhir ($\text{SMA}_3$).
3. **Model Pemeringkatan Skor Penjualan (*Top-5 Product Scoring* — `REQ-FUNC-012` / `REQ-REP-02`)**: Agregasi deterministik total unit terjual & pendapatan kotor lintas kanal POS dan online dengan urutan deterministik stabil.

#### 3.6.2 Data Management
- Sumber data masukan terbatas murni pada catatan transaksi kasir sah (`transactions.status <> 'cancelled'`) dan pesanan online terbayar (`orders.status IN ('paid','processing','shipped','delivered')`) di PostgreSQL v18.
- Tidak ada pelatihan ulang model eksternal atau transfer data pelanggan ke layanan AI pihak ketiga; seluruh agregasi dilakukan secara lokal di database/backend dengan zona waktu `Asia/Jakarta`.

#### 3.6.3 Guardrails
- Output rekomendasi $\text{SMA}_3$ dan defisit stok selalu dibatasi nilai minimum non-negatif (`max(0, ...)`).
- Apabila histori penjualan produk baru belum tersedia ($W_1=W_2=W_3=0$), perhitungan mundur aman menggunakan ambang batas minimum $M_i$ tanpa menghasilkan angka rekomendasi `NaN` atau tak hingga.
- Harga jual/modal dan batas minimum tidak pernah dimodifikasi otomatis oleh algoritma.

#### 3.6.4 Ethics
- Pemeringkatan dan peringatan stok bersifat objektif terhadap kuantitas penjualan aktual per komoditas tanpa melibatkan data demografis atau profil sensitif pembeli maupun kasir (*privacy-preserving aggregation*).
- Seluruh rumus perhitungan (`Rule-Based`, $\text{SMA}_3$, Laba Historis, dan `Top-5`) didokumentasikan terbuka pada SRS ini agar transparan dan mudah diaudit oleh pemilik toko maupun penguji akademik.

#### 3.6.5 Human-in-the-Loop
- Keputusan pengadaan/pembelian stok (`AddStock`) maupun penyesuaian ambang batas minimum `min_stock` sepenuhnya berada di tangan **Pemilik Toko** (`role: pemilik`); komponen komputasional hanya berfungsi sebagai sistem pendukung keputusan (*decision support recommendation*) bukan pengorderan otomatis ke pemasok.

#### 3.6.6 Model Lifecycle and Operations
- Perubahan parameter kategori default `min_stock` maupun strategi agregasi mingguan berada di bawah kendali versi kode sumber Git dan harus lulus suite unit test deterministik (`low_stock_alert_test.go`, `restock_sma_test.go`, `top_products_test.go`) sebelum dirilis ke `main`.

---

## 4. Verification

Matriks berikut mendefinisikan verifikasi objektif untuk setiap kebutuhan pada Bagian 3 sesuai standar `jam01/SRS-Template`:

| Requirement ID | Verification Method | Test / Artifact Link | Status | Evidence |
| :--- | :--- | :--- | :---: | :--- |
| `REQ-INT-001` (`REQ-UI-01`) | Test & Demonstration | [`frontend/tomugo_app/test/widget/`](../../frontend/tomugo_app/test/widget/), [`uat-script.md`](../qa/uat-script.md) | **Passed (Widget) / Ready for Shop UAT** | `flutter test` (`359/359` pass, fail-closed saat server offline) & naskah `TMG-53`/`TMG-116` |
| `REQ-INT-002` | Demonstration & Inspection | [`BluetoothPrinterService`](../../frontend/tomugo_app/lib/), [`uat-script.md`](../qa/uat-script.md) | **Passed** | Struk 58mm/80mm & opsi PDF teruji di `UAT-02` |
| `REQ-INT-003` | Test & Integration | [`backend/test/integration/`](../../backend/test/integration/), [`media_upload_test.go`](../../backend/test/unit/media_upload_test.go) | **Passed** | `go test -count=1 -race ./...` seluruh paket lolos |
| `REQ-INT-004` | Inspection & Test | [`docs/openapi.yaml`](../openapi.yaml), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed** | Endpoint `/docs` & `TestE2E_FullAPIRegressionAndRBAC` lulus |
| `REQ-FUNC-001` (`REQ-AUTH-01`) | Test | [`auth_test.go`](../../backend/test/unit/auth_test.go), [`auth_integration_test.go`](../../backend/test/integration/auth_integration_test.go) | **Passed** | Unit + Integration + `auth_controller_test.dart` lulus |
| `REQ-FUNC-002` (`REQ-AUTH-02`) | Test | [`auth_role_test.go`](../../backend/test/unit/auth_role_test.go), [`product_rbac_test.go`](../../backend/test/unit/product_rbac_test.go), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed** | RBAC 401/403 & isolasi lintas peran teruji `-race` |
| `REQ-FUNC-003` (`REQ-STORE/USER`) | Test | [`store_test.go`](../../backend/test/unit/store_test.go), [`user_test.go`](../../backend/test/unit/user_test.go) | **Passed** | CRUD kasir, profil, & auto-attach R2 lulus |
| `REQ-FUNC-004` (`REQ-PROD-01/02`) | Test | [`catalog_test.go`](../../backend/test/unit/catalog_test.go), [`product_rbac_test.go`](../../backend/test/unit/product_rbac_test.go), [`media_upload_test.go`](../../backend/test/unit/media_upload_test.go) | **Passed** | Privasi `buy_price` & orphan cleanup worker teruji `-race` |
| `REQ-FUNC-005` (`REQ-STK-01/02`) | Test | [`stock_test.go`](../../backend/test/unit/stock_test.go), [`stock_integration_test.go`](../../backend/test/integration/stock_integration_test.go) | **Passed** | Anti-negatif & audit mutasi atomik teruji `-race` |
| `REQ-FUNC-006` (`REQ-RULE-01/02`) | Test | [`low_stock_alert_test.go`](../../backend/test/unit/low_stock_alert_test.go), [`restock_sma_test.go`](../../backend/test/unit/restock_sma_test.go) | **Passed** | Rule-based & rumus $\text{SMA}_3$ terverifikasi unit test |
| `REQ-FUNC-007` (`REQ-POS-01..03`) | Test | [`transaction_pos_test.go`](../../backend/test/unit/transaction_pos_test.go), [`transaction_integration_test.go`](../../backend/test/integration/transaction_integration_test.go) | **Passed** | Kalkulasi kembalian integer & validasi uang kurang lulus |
| `REQ-FUNC-008` (`REQ-ORD-01/02`) | Test | [`catalog_test.go`](../../backend/test/unit/catalog_test.go), [`order_test.go`](../../backend/test/unit/order_test.go) | **Passed** | Katalog publik + anti-IDOR pesanan teruji `-race` |
| `REQ-FUNC-009` (`REQ-PAY-01..05`) | Test | [`payment_duitku_test.go`](../../backend/test/unit/payment_duitku_test.go), [`payment_integration_test.go`](../../backend/test/integration/payment_integration_test.go) | **Passed** | MD5 callback idempoten & rollback stok gagal bayar lulus |
| `REQ-FUNC-010` (`REQ-ORD-03`) | Test | [`shipping_biteship_test.go`](../../backend/test/unit/shipping_biteship_test.go), [`tmg_78_waybill_widget_test.dart`](../../frontend/tomugo_app/test/widget/tmg_78_waybill_widget_test.dart), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed (Backend & Flutter UI)** | Ongkir desa Rp0, Biteship dinamis, resi manual Kasir & Pembeli (`TMG-77`, `TMG-78`) lulus |
| `REQ-FUNC-011` (`REQ-REP-01`) | Test | [`sales_report_test.go`](../../backend/test/unit/sales_report_test.go), [`owner_sales_analytics_test.dart`](../../frontend/tomugo_app/test/widget/owner_sales_analytics_test.dart), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed (Backend & Flutter UI)** | Laporan WIB `GET /api/v1/reports/sales`, HPP historis & `missing_cost_products` (`TMG-80`, `TMG-81`) lulus |
| `REQ-FUNC-012` (`REQ-REP-02`) | Test | [`top_products_test.go`](../../backend/test/unit/top_products_test.go), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed** | Top-5 terlaris gabungan POS+Online teruji `-race` |
| `REQ-PERF-001` | Analysis & Test | `go test -race ./...`, [`database_test.go`](../../backend/test/unit/database_test.go) | **Passed** | Bebas data race & koneksi terindeks |
| `REQ-SEC-001` | Inspection & Test | [`.github/workflows/security.yml`](../../.github/workflows/security.yml), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed** | `gitleaks detect` 214 commit `no leaks found`, `govulncheck` hijau |
| `REQ-REL-001` | Test | [`shipping_biteship_test.go`](../../backend/test/unit/shipping_biteship_test.go), [`payment_duitku_test.go`](../../backend/test/unit/payment_duitku_test.go) | **Passed** | Timeout 10s, idempotensi, & rollback atomik terverifikasi |
| `REQ-AVAIL-001` | Demonstration & Test | [`.github/workflows/cd.yml`](../../.github/workflows/cd.yml), [`api_rbac_regression_test.go`](../../backend/test/e2e/api_rbac_regression_test.go) | **Passed** | `/health` produksi HTTP 200 OK & `/healthz` tersedia di `develop` |
| `REQ-OBS-001` | Inspection | [`middleware`](../../backend/internal/handler/http/middleware/), [`media_worker.go`](../../backend/internal/service/media_worker.go) | **Passed** | Logging HTTP terstruktur & ringkasan cleanup worker |
| `REQ-COMP-001` | Inspection & Demo | [`uat-script.md`](../qa/uat-script.md) | **Verified / Pending UAT Toko** | Aturan bisnis `BR-01..BR-07` & skrip UAT siap |

---

## 5. Appendixes

### 5.1 Appendix A: Glossary

Daftar istilah ringkas mengacu pada Bagian 1.3 (*Definitions, Acronyms, and Abbreviations*) yang mencakup `ACID`, `API`, `Biteship`, `Bru`, `CDN`, `DoD`, `Duitku`, `ERD`, `ESC/POS`, `FSM`, `HPP`, `IDOR`, `JWT`, `MD5`, `OAuth 2.0`, `POS`, `Presigned URL`, `RBAC`, `REQ-x`, `SRS`, `TBD`, `TMG`, `UAT`, `WebP`, dan `WIB`.

---

### 5.2 Appendix B: Analysis Models

#### B.1. Diagram Use Case (Use Case Diagram)

```mermaid
flowchart LR
    PEMILIK(["Pemilik Toko"])
    KASIR(["Kasir"])
    PEMBELI(["Pembeli"])

    subgraph TOMUGO ["Sistem Informasi TOMUGO"]
        UC1["Login Google OAuth & RBAC"]
        UC2["Kelola Master Barang & Foto R2"]
        UC3["Kelola Akun Kasir & Profil Toko"]
        UC4["Pantau Stok, Mutasi & Peringatan/SMA-3 Restock"]
        UC5["Lihat Laporan Penjualan, Laba & Top-5 Produk"]
        UC6["Transaksi Kasir POS & Cetak Struk ESC/POS"]
        UC7["Proses Pesanan Online, Daftar Antar Desa & Input Resi Manual"]
        UC8["Jelajah Katalog Publik"]
        UC9["Keranjang, Checkout & Pilih Pengiriman/Ongkir"]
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

#### B.2. Alur Transaksi Kasir POS & Checkout Daring

##### 1. Alur Transaksi Kasir Fisik (POS)
```mermaid
sequenceDiagram
    actor K as Kasir / Pemilik
    participant F as Aplikasi Flutter (POS)
    participant B as Backend Go (Transaction Service)
    participant DB as PostgreSQL v18

    K->>F: Pilih barang, kuantitas & input uang diterima
    F->>B: POST /api/v1/transactions (JWT + items + paid_amount)
    B->>DB: BEGIN TRANSACTION
    B->>DB: SELECT stock, sell_price, buy_price FROM products FOR UPDATE
    alt Stok tidak cukup atau uang < total
        DB-->>B: Validasi gagal
        B-->>F: ROLLBACK & HTTP 400 (ERR_INSUFFICIENT_STOCK / uang kurang)
    else Validasi terpenuhi
        B->>DB: UPDATE products SET stock = stock - qty
        B->>DB: INSERT stock_movements (type='out')
        B->>DB: INSERT transactions & transaction_items (cost_price_snapshot int64)
        B->>DB: COMMIT
        B-->>F: HTTP 201 (Detail struk & kembalian)
        F-->>K: Tampilkan ReceiptDialog & cetak Bluetooth ESC/POS
    end
```

##### 2. Alur Checkout Pemesanan Daring & Penguncian Ongkir
```mermaid
sequenceDiagram
    actor P as Pembeli
    participant F as Aplikasi Flutter
    participant B as Backend Go (Order & Shipping Service)
    participant DB as PostgreSQL v18
    participant BS as Biteship Sandbox
    participant D as Duitku Sandbox

    P->>F: Isi alamat & cek opsi kirim
    F->>B: POST /api/v1/shipping/rates (items, alamat, kode pos)
    B->>BS: Query tarif luar desa dengan dimensi/berat produk (Timeout 10s)
    BS-->>B: Opsi kurir & tarif
    B-->>F: Opsi Pickup Rp0, Antar Desa Rp0, Kurir + rate_quote_id (TTL)

    P->>F: Checkout keranjang & pilih pengiriman
    F->>B: POST /api/v1/orders (items, delivery_type, rate_quote_id)
    B->>B: Validasi Zero-Trust & verifikasi rate_quote_id (+ GPS utk instant)
    B->>DB: BEGIN TRANSACTION, potong stok atomik, simpan orders & order_items
    B->>D: POST /v2/inquiry (MD5 Signature)
    D-->>B: paymentUrl & reference
    B->>DB: COMMIT
    B-->>F: HTTP 201 (Detail pesanan, label resi & tautan bayar)
```

#### B.3. Diagram Relasi Entitas Logis (10 Tabel PostgreSQL v18)

```mermaid
erDiagram
    store_settings {
        varchar id PK
        varchar name
        text address
        varchar phone
        varchar operating_hours
        text description
        text logo_url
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
        varchar image_path
        varchar category
        numeric sell_price
        numeric buy_price
        integer stock
        integer min_stock
        integer weight_gram
        integer length_cm
        integer width_cm
        integer height_cm
        varchar unit
        boolean is_active
        uuid created_by FK
        timestamptz created_at
        timestamptz updated_at
    }

    media_uploads {
        uuid id PK
        varchar object_key UK
        varchar bucket
        varchar asset_type
        varchar visibility
        varchar content_type
        bigint size_bytes
        varchar status
        uuid uploaded_by FK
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
        bigint total_amount
        bigint paid_amount
        bigint change_amount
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
        bigint unit_price
        bigint cost_price_snapshot
        bigint subtotal
    }

    orders {
        uuid id PK
        varchar order_number UK
        uuid buyer_id FK
        order_status status
        delivery_type delivery_type
        text shipping_address
        varchar destination_postal_code
        varchar courier_code
        varchar courier_service_code
        varchar courier_name
        varchar rate_quote_id
        varchar waybill_number
        varchar biteship_order_id
        varchar shipping_status
        integer shipping_status_weight
        bigint actual_shipping_cost
        bigint shipping_cost_diff
        bigint subtotal
        bigint shipping_cost
        bigint total_amount
        varchar payment_method
        varchar payment_ref
        text notes
        timestamptz created_at
        timestamptz updated_at
    }

    order_items {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        integer quantity
        bigint unit_price
        bigint cost_price_snapshot
        bigint subtotal
    }

    users ||--o{ sessions : "memiliki sesi"
    users ||--o{ products : "menginput produk"
    users ||--o{ media_uploads : "mengunggah media R2"
    users ||--o{ stock_movements : "mencatat mutasi"
    users ||--o{ transactions : "melayani transaksi kasir"
    users ||--o{ orders : "membuat pesanan online"

    products ||--o{ stock_movements : "mengalami mutasi stok"
    products ||--o{ transaction_items : "termuat pada transaksi"
    products ||--o{ order_items : "termuat pada pesanan"

    transactions ||--|{ transaction_items : "memuat item belanja"
    orders ||--|{ order_items : "memuat item pesanan"
```

#### B.4. Diagram State Machine & Alur Pembayaran

##### 1. State Machine Transaksi Kasir POS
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

##### 2. Sequence Diagram Pembayaran Duitku Sandbox (TMG-63)
```mermaid
sequenceDiagram
    autonumber
    actor Pembeli
    participant Flutter as Frontend Flutter App
    participant Backend as Backend Gin (Go API)
    participant DB as PostgreSQL v18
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
    Backend->>DB: Simpan payment_ref & metode bayar
    Backend-->>Flutter: 200 OK (Invoice Detail)
    Flutter-->>Pembeli: Tampilkan QRIS / Nomor VA & Batas Bayar

    Pembeli->>Duitku: Membayar Tagihan (Scan QRIS / Transfer VA)
    Duitku->>Backend: POST /api/v1/payments/duitku/callback
    Backend->>Backend: Verifikasi MD5 Callback Signature & Idempotensi
    alt Signature Valid & Status Sukses (resultCode == "00")
        Backend->>DB: UPDATE orders SET status='paid'
        Backend->>DB: INSERT audit mutasi pembayaran
        Backend-->>Duitku: 200 OK (SUCCESS)
    else Gagal / Kedaluwarsa (resultCode == "02" / "03")
        Backend->>DB: UPDATE orders SET status='cancelled'
        Backend->>DB: Rollback Stok Atomik (+qty) ke tabel products
        Backend-->>Duitku: 200 OK (SUCCESS)
    end
```

##### 3. State Machine Siklus Pesanan Daring & Resi (TMG-63, TMG-74, TMG-78)
```mermaid
stateDiagram-v2
    [*] --> pending_payment: Pembeli Checkout & Buat Pesanan
    pending_payment --> paid: Webhook Duitku (resultCode="00")
    pending_payment --> cancelled: Tagihan Kedaluwarsa / Gagal Bayar (Rollback Stok)
    pending_payment --> cancelled: Pembeli Membatalkan Sebelum Bayar
    paid --> processing: Kasir Menerima & Mengemas Barang / Booking Biteship
    paid --> shipped: Kasir Input Resi Manual (PATCH /orders/store/:id/waybill)
    paid --> cancelled: Kasir Membatalkan (Refund Manual)
    processing --> shipped: Kasir Menyerahkan ke Kurir / Input Resi Manual
    shipped --> delivered: Pembeli Konfirmasi Terima / Webhook delivered
    delivered --> [*]
    cancelled --> [*]
```

#### B.5. Matriks Keterlacakan (`PPL-xx`, `REQ-x`, `TMG-xx`, dan Pengujian) (`TMG-114`)

| User Story (`PPL-xx`) | ID Kebutuhan SRS | Kartu Jira (`TMG-xx`) | Modul Teknis | Skenario Pengujian / Test Suite | Status Siklus |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `PPL-01` | `REQ-INT-003` (`REQ-DB-01`) | `TMG-10`, `TMG-11`, `TMG-14` | Skema PostgreSQL v18 | `TC-DB-001` s.d. `TC-DB-010`, `database_integration_test.go` | **Done** |
| `PPL-02`, `PPL-03` | `REQ-FUNC-001` (`REQ-AUTH-01`) | `TMG-15`, `TMG-17`, `TMG-18` | Auth Service / Controller | `TC-AUTH-001`, `UAT-10`, `auth_integration_test.go`, `auth_controller_test.dart` | **Done** |
| `PPL-02`, `PPL-03` | `REQ-FUNC-002` (`REQ-AUTH-02`) | `TMG-15`, `TMG-19` | Middleware RBAC | `TC-AUTH-005`, `auth_role_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, `rbac_navigation_test.dart` | **Done** |
| `PPL-04` | `REQ-INT-001` (`REQ-UI-01`) | `TMG-20`, `TMG-52`, `TMG-53` | UI Sederhana & Usability | Uji Kemudahan Penggunaan (`TMG-53`), `rbac_navigation_test.dart` | **In Progress** |
| `PPL-01`–`PPL-04` | `REQ-FUNC-003` (`REQ-STORE/USER`) | `TMG-10`, `TMG-15`, `TMG-20` | Store & Cashier Service | `UAT-10`, `store_test.go`, `user_test.go`, `user_integration_test.go` | **Done** |
| `PPL-05` | `REQ-FUNC-004` (`REQ-PROD-01/02`) | `TMG-23`–`TMG-26`, `TMG-87`, `TMG-134`, `TMG-135` | Product RBAC & R2 Presigned + Worker | `UAT-03`, `product_rbac_test.go`, `media_upload_test.go`, `TestMediaWorker_PeriodicCleanupAndAutoAttachOnSave`, `cmd/migrate-r2` | **Done** |
| `PPL-06`, `PPL-07` | `REQ-FUNC-005` (`REQ-STK-01/02`) | `TMG-32`, `TMG-33`, `TMG-35`, `TMG-119` | Stock Repo Atomik & Audit | `TC-STK-001..003`, `UAT-04`, `stock_test.go`, `stock_integration_test.go` | **Done** |
| `PPL-08` | `REQ-FUNC-006` (`REQ-RULE-01/02`) | `TMG-36`, `TMG-37`, `TMG-121` | Rule Engine & SMA-3 Restock | `TC-STK-005`, `UAT-05`, `low_stock_alert_test.go`, `restock_sma_test.go` | **Done** |
| `PPL-09`, `PPL-10` | `REQ-FUNC-007` (`REQ-POS-01/02`) | `TMG-38`–`TMG-41` | Transaction POS Service | `TC-POS-001..002`, `UAT-01`, `transaction_pos_test.go`, `transaction_integration_test.go` | **Done** |
| `PPL-11` | `REQ-INT-002` (`REQ-POS-03`) | `TMG-42`, `TMG-43` | Thermal Printing ESC/POS | `TC-POS-005`, `UAT-02`, `ReceiptDialog`, `BluetoothPrinterService` | **Done** |
| `PPL-12`–`PPL-16` | `REQ-FUNC-008` (`REQ-ORD-01/02`) | `TMG-44`–`TMG-47`, `TMG-54`, `TMG-58`, `TMG-59` | Public Catalog & Online Orders | `UAT-06`, `UAT-07`, `catalog_test.go`, `order_test.go`, `cart_controller_test.dart` | **Done** |
| `PPL-17`–`PPL-20` | `REQ-FUNC-009` (`REQ-PAY-01..05`) | `TMG-62`, `TMG-63`, `TMG-64`, `TMG-111`, `TMG-120` | Duitku Sandbox & Rollback | `UAT-08`, `payment_duitku_test.go`, `payment_integration_test.go` | **Done** |
| `PPL-21`–`PPL-25` | `REQ-FUNC-010` (`REQ-ORD-03`) | `TMG-73`–`TMG-78`, `TMG-112`, `TMG-118` | Biteship Rates & Manual Waybill | `UAT-09`, `shipping_biteship_test.go`, `tmg_78_waybill_widget_test.dart`, `TestShippingService_ManualWaybillRecordingAndOwnership`, `TestE2E_FullAPIRegressionAndRBAC` | **Done (Backend & Flutter UI)** |
| `PPL-26`, `PPL-27` | `REQ-FUNC-011` (`REQ-REP-01`) | `TMG-79`–`TMG-82` | Laporan Penjualan & Laba WIB | `UAT-11`, `sales_report_test.go`, `owner_sales_analytics_test.dart`, `tmg_82_sales_report_integration_test.dart`, Bruno Reports | **Done (Backend & Flutter UI)** |
| `PPL-28` | `REQ-FUNC-012` (`REQ-REP-02`) | `TMG-83`, `TMG-84` | Produk Terlaris 5 Teratas | `UAT-12`, `top_products_test.go`, `TestE2E_FullAPIRegressionAndRBAC`, Bruno Reports | **Done (`TMG-84`) / In Review (`TMG-83`)** |
| `PPL-29`, `PPL-30` | `REQ-INT-004`, Template IEEE/MSRS | `TMG-30`, `TMG-50`, `TMG-69`, `TMG-70`, `TMG-92`–`TMG-94`, `TMG-101`, `TMG-114` | SRS `jam01/SRS-Template` & OpenAPI/Bruno | `docs/architecture/srs.md`, `export_srs_ieee.py`, `/docs`, `docs/api/bruno/` | **Done (`TMG-70`, `TMG-114`) / Review (`TMG-94`)** |
| `PPL-31`, `PPL-32` | `REQ-SEC-001`, `REQ-AVAIL-001` | `TMG-71`, `TMG-85`, `TMG-86`, `TMG-89`, `TMG-116`, `TMG-124`, `TMG-125` | QA Regresi, Video Iklan & UAT Toko | `UAT-01` s.d. `UAT-12` (`docs/qa/uat-script.md`), `TestE2E_FullAPIRegressionAndRBAC` | **API Regresi Done / UAT Toko Menunggu** |

#### B.6. Ringkasan Hasil Wawancara Pemilik Toko (Referensi Q1–Q23)

Wawancara mendalam dengan mitra pemilik Toko Muttoyah menghasilkan 23 butir pertanyaan (`Q1–Q23`):
- **Q5 (Kesalahan Hitung Kalkulator)**: Kasir kadang salah menghitung kembalian $\rightarrow$ diselesaikan lewat `REQ-FUNC-007` kalkulasi integer Rupiah otomatis.
- **Q8 (Deteksi Stok Habis)**: Pemilik baru sadar barang habis saat pembeli mencari $\rightarrow$ dijawab lewat `REQ-FUNC-006` *Rule-Based Alert* & $\text{SMA}_3$.
- **Q11 (Rekap Manual Malam Hari)**: Pemilik menghitung keuntungan manual setelah tutup $\rightarrow$ dijawab lewat `REQ-FUNC-011` Laporan Harian/Mingguan/Bulanan & HPP Snapshot.
- **Q14, Q16, Q20 (Belanja & Antar Desa)**: Pembeli menanyakan ketersediaan barang & ongkos antar $\rightarrow$ dijawab lewat katalog publik `REQ-FUNC-008` dan antar gratis satu desa $\le 3\text{ km}$ (`BR-04`).
- **Q22, Q23 (Literasi Digital & Prioritas)**: Pemilik belum terbiasa perangkat rumit $\rightarrow$ antarmuka sederhana Bahasa Indonesia (`REQ-INT-001`) dengan prioritas POS, stok, pesan online, lalu bayar/kirim (`TMG-116`).

---

### 5.3 Appendix C: TBD List (`TMG-113`)

Seluruh 6 butir *To Be Determined* (`TBD`) awal Sprint 1 telah dikonfirmasikan langsung kepada mitra pemilik Toko Muttoyah (`TMG-113`) dan berstatus terselesaikan:

| No | Butir Kebutuhan Terbuka | Keputusan Mitra Pemilik Toko | Dampak Teknis & Realisasi Sistem | Status |
| :-: | :--- | :--- | :--- | :---: |
| **1** | **Akses Katalog vs Keranjang** | Katalog bebas dilihat tanpa login; keranjang & checkout wajib login Google. | `GET /api/v1/catalog` publik tanpa JWT; `POST /api/v1/orders` wajib Bearer JWT. | **RESOLVED** |
| **2** | **Perangkat Keras Kasir** | Toko memakai tablet Android & WiFi (tanpa PC desktop). | UI kasir sentuh keypad besar (`pos_cashier_page.dart`). | **RESOLVED** |
| **3** | **Format Struk Nota** | Struk cetak Bluetooth thermal untuk kasir fisik + PDF/WhatsApp untuk online. | `ReceiptDialog` mendukung cetak ESC/POS 58mm/80mm & simpan PDF. | **RESOLVED** |
| **4** | **Batas Minimum Stok Default** | Sembako utama $\le 10$, bahan harian $\le 5$, camilan/mi $\le 20$, minuman $\le 10$; dapat diubah pemilik. | Aturan default `TMG-36` + kolom fleksibel `products.min_stock`. | **RESOLVED** |
| **5** | **Jam Buka & Batas Antar Gratis** | Jam 07.00–21.00 WIB; gratis antar dalam 1 desa ($\le 3\text{ km}$), luar desa pakai kurir/pick-up. | Pengiriman desa Rp0 (`BR-04`) vs kurir Biteship (`TMG-74`). | **RESOLVED** |
| **6** | **Kebijakan Refund Tunai** | Tidak ada *refund* otomatis di aplikasi v1.0; barang rusak ditukar fisik 1x24 jam di toko. | SOP penukaran di meja kasir (`BR-07`), di luar lingkup sistem v1.0. | **RESOLVED** |

---

### 5.4 Appendix D: Dokumentasi Manajemen Proyek & QA

Bagian ini mendokumentasikan praktik Agile/Scrum terintegrasi sesuai ketentuan **Panduan Spesifikasi Tugas Proyek Mata Kuliah PPL Semester Ganjil 2026/2027** (Bagian 4 & Bagian 6.1).

#### D.1 Pembagian Peran Anggota Kelompok
Setiap anggota memiliki peran utama yang terdokumentasi di papan Jira `TMG` dan repositori GitHub, dengan pemisahan tegas antara **Product Owner** dan **Scrum Master** (tidak dirangkap oleh satu orang):

| No | Nama Anggota | Akun GitHub | Peran Utama (Scrum & Teknis) | Peran Pendukung / Sekunder |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Aslih Maulana Syadat** | `@syadtt` | Product Owner & System Analyst (penghubung mitra UMKM, prioritas *backlog*, penyusunan Laporan SRS IEEE) | Backend Secondary & Riset API |
| **2** | **Rafli Khiyanuran B** | `@RafliKhiyanuranB` | Scrum Master / Project Manager & DevOps (fasilitator *planning*, *stand-up*, *review*, *retrospektif*, papan Jira) | Frontend Secondary |
| **3** | **Muhammad Fajar Nugroho** | `@hexfjr` | Backend & Database Engineer (PostgreSQL v18, Golang Gin, Duitku/Biteship, R2 Storage) & Backend QA | Integrasi CI/CD & Regresi End-to-End |
| **4** | **Zakaria Mujur Prasetyo** | `@ZekkCode` | UI/UX Designer (Figma Dev Mode) & Frontend Engineer (Flutter Clean Architecture) & Frontend QA | Penyusunan Skrip UAT & Media Visual |

#### D.2 Product Backlog & Manajemen Sprint (Pekan 9 – Pekan 15)
Seluruh *product backlog* dikelola di Jira Board `TMG` dan disinkronkan di [`docs/sprint/backlog.md`](../sprint/backlog.md) dalam bentuk *user story* (`Sebagai [peran], saya ingin [kebutuhan], agar [manfaat]`) beserta *acceptance criteria* dan **Definition of Done (DoD)** 4 poin ([`definition-of-done.md`](../sprint/definition-of-done.md)):
1. **Sprint 1 (Pekan 11, 2–7 Nov 2026)**: Fondasi sistem terpusat (ERD 10 tabel PostgreSQL v18, Golang Gin API, Google OAuth Only, RBAC, integrasi Jira-GitHub-Slack) — [`sprint-1.md`](../sprint/sprint-1.md).
2. **Sprint 2 (Pekan 12, 9–16 Nov 2026)**: Manajemen stok atomik anti-negatif, Rule-Based Restock Alert, Kasir POS integer Rupiah, cetak nota Bluetooth ESC/POS, katalog publik, & spike Duitku Sandbox (`TMG-111`) — [`sprint-2.md`](../sprint/sprint-2.md).
3. **Sprint 3 (Pekan 13–14, 17–25 Nov 2026)**: Checkout online, integrasi Duitku API v2 (`SP`, `BC`, `M2`, `BR`, `I1`), Biteship tarif kurir & pengiriman desa $\le 3\text{ km}$, serta unggah WebP Cloudflare R2 (`TMG-134`).
4. **Sprint 4 (Pekan 14–15, 26 Nov–1 Des 2026)**: Pencatatan resi manual (`TMG-77`, `TMG-78`), laporan penjualan & laba historis WIB (`TMG-80`, `TMG-81`), Top-5 produk terlaris (`TMG-84`), pengetatan *fail-closed* & keamanan rilis (`TMG-89`), serta finalisasi SRS & verifikasi perangkat fisik.

#### D.3 Rekap Rencana vs Realisasi per Sprint (Tabel 7 Panduan PPL)

| Sprint | Tujuan Sprint | User Story Direncanakan | User Story Selesai (Done) | Tindakan Perbaikan dari Retrospektif |
| :--- | :--- | :---: | :---: | :--- |
| **Sprint 1** | Fondasi DB terpusat, Google OAuth, RBAC, & integrasi board-repo-chat | 5 Story (`TMG-10`, `TMG-15`, `TMG-20`, `TMG-23`, `TMG-27`) | **5 / 5 (100%)** | Menetapkan konvensi kode tiket `TMG-xx` pada setiap nama branch, commit, dan PR sebelum *merge*. |
| **Sprint 2** | Stok atomik, Rule-Based Alert, Kasir POS, struk ESC/POS, katalog, & spike Duitku | 5 Story (`TMG-32`, `TMG-36`, `TMG-38`, `TMG-42`, `TMG-44`) | **5 / 5 (100%)** | Mengunci seluruh aritmetika keuangan ke `int64` & menambah uji race condition database `go test -race`. |
| **Sprint 3** | E-commerce checkout, Duitku callback idempoten, Biteship rates, & media R2 | 4 Story (`TMG-54`, `TMG-58`, `TMG-63`, `TMG-74`) | **4 / 4 (100%)** | Memisahkan migrasi DDL otomatis di server (`000001..000012`) agar skema produksi selalu sinkron saat rilis. |
| **Sprint 4** | Resi manual (`TMG-77`/`78`), laporan WIB & Top-5 (`TMG-81`/`84`), SRS final & QA device | 5 Story (`TMG-77`, `TMG-78`, `TMG-80`, `TMG-84`, `TMG-94`) | **5 / 5 (100%)** | Menyinkronkan kode channel Duitku aktual (`BC`/`I1`), memblokir token mock pada `APP_ENV=production`, dan melakukan uji klik langsung pada perangkat Android fisik. |

#### D.4 Spesifikasi & Bukti 3 Integrasi Tools Wajib (`I-1` s.d. `I-3`)
Seluruh jejak kolaborasi antar-tools terhubung otomatis sebagaimana didokumentasikan pada [`docs/setup/integrations.md`](../setup/integrations.md):

| Kode Integrasi | Arah Integrasi | Mekanisme Teknis di Repositori | Hasil Verifikasi Otomatis |
| :---: | :--- | :--- | :--- |
| **I-1** | **GitHub $\rightarrow$ Slack** | Workflow [`slack.yml`](../../.github/workflows/slack.yml) & GitHub Slack app (`SLACK_WEBHOOK_PR`, `SLACK_WEBHOOK_CI`, `SLACK_WEBHOOK_DEPLOY`) | Aktivitas commit, PR dibuka/di-merge, status CI, dan rilis `main` terkirim otomatis ke kanal `#dev-prs`, `#dev-alerts`, & `#dev-deploy` (`#github-notif`). |
| **I-2** | **Jira $\leftrightarrow$ GitHub** | Aplikasi *GitHub for Jira* & workflow [`jira.yml`](../../.github/workflows/jira.yml) mendeteksi kode `TMG-xx` di branch, commit, dan PR | Panel *Development* pada kartu Jira menampilkan tautan branch/commit/PR (terbukti $>5$ kartu `Done` terhubung otomatis ke PR `#1` s.d. `#114`). |
| **I-3** | **Jira $\rightarrow$ Slack** | Aplikasi *Jira Cloud for Slack* menghubungkan proyek `TMG` | Perubahan status kartu (`To Do` $\rightarrow$ `In Progress` $\rightarrow$ `Review` $\rightarrow$ `Done`) muncul otomatis di kanal notifikasi board (`#board-notif`). |

*(Bukti tangkapan layar aktual kanal Slack `#dev-prs`/`#board-notif` dan kartu Jira dengan tautan PR dilampirkan tim pada berkas pengumpulan presentasi UAS).*

#### D.5 Ringkasan Verifikasi QA & Keamanan Sebelum Rilis Final
1. **Backend Golang**: `go vet ./...` & `go test -count=1 -race ./...` seluruh paket uji lulus 100% bebas *data race*, mencakup `TestE2E_FullAPIRegressionAndRBAC`, `payment_duitku_test.go`, `shipping_biteship_test.go`, dan `sales_report_test.go`.
2. **Frontend Flutter**: `dart format --output=none --set-exit-if-changed .`, `flutter analyze --no-fatal-infos` (0 issues), & `flutter test --reporter compact` (**359/359 tests passed**).
3. **Keamanan & Integritas Produksi**:
   - `gitleaks detect --source . --verbose`: bersih dari kebocoran kredensial (*no leaks found*).
   - `mock-google-*` dan fallback simulasi Duitku (`DS-MOCK`/`REF-MOCK`) serta booking resi placeholder Biteship (`BSHIP-SBX-`) ditolak (*fail-closed*) pada `APP_ENV=production`.
   - Kode channel Duitku `BC` (BCA VA), `I1` (BNI VA), `M2` (Mandiri VA), `BR` (BRI VA), dan `SP` (QRIS) telah diverifikasi langsung terhadap API Duitku (`HTTP 200`, `statusCode: "00"`).
   - Naskah & lembar observasi UAT toko tersedia pada [`docs/qa/uat-script.md`](../qa/uat-script.md) (`TMG-116`).

---

### 5.5 Appendix E: Daftar Tautan Artefak Proyek & Sign-Off

Tabel berikut disusun mengikuti format **Tabel 12 Panduan Proyek PPL** (seluruh tautan inti bersifat publik atau membagikan akses *observer* kepada dosen pengampu):

| No | Artefak | Keterangan | Tautan |
| :-: | :--- | :--- | :--- |
| **1** | **Repositori Kode** | Monorepo GitHub berisi README, source code Backend/Frontend, riwayat commit, CI/CD, & Pull Request (`#1`–`#114`) | `https://github.com/hexfjr/tomugo` |
| **2** | **Board Agile** | Papan Jira Proyek `TOMUGO` (Key: `TMG`, akses observer dosen) | `https://raflikhiyanuran.atlassian.net/jira/software/projects/TMG/boards/35` |
| **3** | **Workspace Komunikasi** | Workspace Slack tim TOMUGO (kanal diskusi, `#dev-prs`, `#dev-alerts`, `#dev-deploy`; konfigurasi pada [`integrations.md`](../setup/integrations.md)) | `Tersedia via undangan email dosen pengampu pada workspace Slack TOMUGO` |
| **4** | **Catatan Sprint** | Catatan backlog, DoD, Sprint Planning, Review, & Retrospektif di repositori | `https://github.com/hexfjr/tomugo/tree/main/docs/sprint` |
| **5** | **Aplikasi & API Docs** | Backend produksi aktif & dokumentasi interaktif OpenAPI 3.1 (Scalar `/docs`) + aset desain Figma UI/UX | `https://api-tomugo.zenx.my.id/docs` & [`Figma TOMUGO`](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM) |
| **6** | **Video Iklan / Branding** | Video promosi UMKM 16:9 (1–2 menit); skrip & konsep tersedia di [`docs/ads/`](../ads/) | `Menunggu unggahan final YouTube (Public/Unlisted) pada minggu ke-15` |
| **7** | **Artefak Kontrak & QA** | Spesifikasi OpenAPI 3.1, koleksi Bruno, naskah UAT, dan dokumen ekspor SRS `.docx`/`.pdf` | [`docs/openapi.yaml`](../openapi.yaml), [`docs/qa/uat-script.md`](../qa/uat-script.md), [`TOMUGO-SRS-IEEE830.pdf`](./TOMUGO-SRS-IEEE830.pdf) |

#### Sign-Off Dokumen Kebutuhan
- **Product Owner & System Analyst**: Aslih Maulana Syadat (`@syadtt`)
- **Project Manager / Scrum Master / DevOps**: Rafli Khiyanuran B (`@RafliKhiyanuranB`)
- **Backend & Database Engineer**: Muhammad Fajar Nugroho (`@hexfjr`)
- **UI/UX & Frontend Engineer**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Pembaruan Terakhir**: 1 Desember 2026 (Versi 4.2 — Diselaraskan dengan Panduan Proyek PPL & Template IEEE `jam01/SRS-Template`)
- **Status Dokumen**: **FINAL REVIEW SPRINT 4 (Siap Dikumpulkan & Dilengkapi Tautan YouTube/Screenshot Slide Presentasi)**
