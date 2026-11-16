# Product Backlog TOMUGO (Toko Muttoyah Go)

Daftar backlog ini disinkronisasikan langsung dengan Jira Project `TOMUGO` (Key: `TMG`).  
URL Board: `https://raflikhiyanuran.atlassian.net/jira/software/projects/TMG`  
Status Siklus: **Sprint 1 & Sprint 2 TELAH SELESAI PENUH (100% Done & Closed)**

---

## 📊 Daftar Epic & Status Siklus

| Kode Epic | Nama Epic | Status Realisasi | Siklus Penyelesaian |
| :--- | :--- | :---: | :--- |
| **TMG-2** | Fondasi Sistem | **Done** | Sprint 1 (PostgreSQL v18, Only Google OAuth, RBAC, CI/CD) |
| **TMG-3** | Manajemen Toko | **Done** | Sprint 1 & 2 (Master Barang, Foto WebP R2, Stok Atomik, Rule-Based Alert) |
| **TMG-4** | Kasir (POS) | **Done** | Sprint 2 (Kalkulasi Integer Rupiah, Kembalian, Struk Bluetooth ESC/POS) |
| **TMG-5** | Pemesanan Online | **Done** | Sprint 2 (Katalog Publik, Keranjang Belanja & Checkout Orders) |
| **TMG-6** | Pembayaran | **Done** | Sprint 2 (Spike Duitku Sandbox, Inquiry v2, MD5 Signature Webhook) |
| **TMG-7** | Pengiriman | **Done** | Sprint 2 (Penjemputan Mandiri, Kurir Desa $\le$ 3 km, Spike Biteship) |
| **TMG-8** | Laporan & Analitik | **Done** | Sprint 2 (Dasbor Omzet, Laba Kotor, dan Audit Mutasi Stok) |
| **TMG-9** | Proyek & Dokumentasi | **Done** | Sprint 1 & 2 (SRS IEEE 830-1998, Scalar Docs, Bruno Bru Collection) |

---

## 📋 Daftar User Story & Task Utama (Sprint 1 & 2 - 100% Selesai)

### 1. Epic TMG-2: Fondasi Sistem (Sprint 1 - 100% Done)
- **`TMG-10`**: [TMG-14] Data toko tersimpan terpusat dalam satu basis data (**Done** - PR #3, #5)
  - `TMG-11`: Desain / Rancangan Skema ERD PostgreSQL v18 (**Done** - PR #5)
  - `TMG-12`: Implementasi Backend/API Basis Data Terpusat Go Fiber (**Done** - PR #3)
  - `TMG-13`: Implementasi Migrasi DDL Database Idempotent (**Done** - PR #3, #80)
  - `TMG-14`: Unit & Integration Testing Basis Data Terpusat (**Done** - PR #5, #80)
- **`TMG-15`**: [TMG-18, TMG-19] Pengguna dapat masuk sesuai perannya (Pemilik, Kasir, Pembeli) (**Done** - PR #1, #6, #11, #78)
  - `TMG-16`: Desain UI/UX Autentikasi Google Sign-In & Peran Figma (**Done**)
  - `TMG-17`: Implementasi Backend/API Google OAuth & Terbitan JWT (**Done** - PR #3, #6, #78)
  - `TMG-18`: Implementasi Frontend Autentikasi Google Sign-In Flutter (**Done** - PR #1, #11, #12, #78)
  - `TMG-19`: Unit & Integration Testing Autentikasi & RBAC Middleware (**Done** - PR #6, #78, #80)
- **`TMG-20`**: [TMG-22] Pemilik dan kasir dapat memakai aplikasi dengan mudah (**Done** - PR #7, #80)
- **`TMG-27`**: [TMG-90] Kolaborasi tim terintegrasi dan sprint terdokumentasi (**Done** - PR #4, #8)
  - `TMG-28`: Setup Board Agile Jira, GitHub Monorepo, & Slack Webhook (**Done**)
  - `TMG-29`: Catatan Sprint 1 - Planning, Review, Retrospektif (**Done** - PR #16)
- **`TMG-30`**: [TMG-91] Laporan Kebutuhan IEEE Std 830-1998 Tersusun Bertahap (**Done** - `docs/architecture/srs.md`)
  - `TMG-31`: Penyusunan SRS Bab 1, 2, 3, dan Lampiran A-C (**Done**)

### 2. Epic TMG-3: Manajemen Toko (Sprint 1 & Sprint 2 - 100% Done)
- **`TMG-23`**: [TMG-23] Pemilik dapat mengelola data barang dan foto produk (**Done** - PR #2, #10, #80)
  - `TMG-24`: Implementasi UI Manajemen Produk & Upload Gambar (**Done** - PR #2, #10)
  - `TMG-25`: Implementasi Backend Manajemen Produk & Konversi WebP R2 (**Done** - PR #2, #80)
  - `TMG-26`: Testing Unit & Regresi Manajemen Produk Flutter & Go (**Done** - PR #10, #80)
- **`TMG-32`**: [TMG-35, TMG-33] Stok barang tercatat dan berkurang otomatis (**Done** - PR #45, #46, #54, #55, #80)
  - `TMG-33`: Implementasi Backend/API Manajemen Stok & Mutasi FIFO (**Done** - PR #55, #80)
  - `TMG-34`: Implementasi Frontend Layar Barang & Riwayat Mutasi (**Done** - PR #49)
  - `TMG-35`: Testing Transaksi Atomik Stok Anti-Negatif & Konkurensi (**Done** - PR #45, #55)
- **`TMG-36`**: [TMG-36] Pemilik mendapat peringatan saat stok hampir habis (**Done** - PR #54, #80)
  - `TMG-37`: Implementasi Formula Komputasional Rule-Based Restock Alert (**Done** - PR #54, #80)

### 3. Epic TMG-4: Kasir (POS) (Sprint 2 - 100% Done)
- **`TMG-38`**: [TMG-38, TMG-39] Kasir dapat bertransaksi dengan total dan kembalian otomatis (**Done** - PR #49, #55, #80)
  - `TMG-39`: Implementasi Backend/API Transaksi Kasir Integer Rupiah (**Done** - PR #55, #80)
  - `TMG-40`: Implementasi Frontend Layar Kasir POS & Numpad Uang Tunai (**Done** - PR #49)
  - `TMG-41`: Testing Unit & Integration Transaksi Kasir POS (**Done** - PR #55, #80)
- **`TMG-42`**: [TMG-43] Pembeli mendapat nota untuk setiap transaksi kasir (**Done** - PR #49, #80)
  - `TMG-43`: Implementasi Cetak Struk Bluetooth Thermal ESC/POS & PDF Nota (**Done** - PR #49)

### 4. Epic TMG-5: Pemesanan Online (Sprint 2 - 100% Done)
- **`TMG-44`**: [TMG-44] Pembeli dapat melihat harga dan ketersediaan barang secara publik (**Done** - PR #47, #50, #53, #80)
  - `TMG-45`: Implementasi Backend/API Katalog Publik `/api/v1/catalog` (**Done** - PR #53)
  - `TMG-46`: Implementasi Frontend Katalog Sembako Publik Flutter (**Done** - PR #50)
  - `TMG-47`: Testing Unit & Integration Katalog Pembeli (**Done** - PR #53)
- **`TMG-54`**: [TMG-54] Pembeli dapat memesan melalui keranjang belanja dan checkout (**Done** - PR #50, #80)
- **`TMG-58`**: [TMG-56 s.d. TMG-59] Pesanan, status, dan riwayat belanja dapat dipantau (**Done** - PR #80)

### 5. Epic TMG-6 & TMG-7: Pembayaran & Pengiriman (Sprint 2 - 100% Done)
- **`TMG-111`**: [Spike] Pilih API pembayaran sandbox + akun sandbox + panggilan pertama (**Done** - Duitku Sandbox ADR-006, PR #51, #52, #80)
  - `TMG-63`: Desain Arsitektur Verifikasi Otomatis Payment Gateway Duitku (**Done**)
  - `TMG-64`: Implementasi Endpoint Inquiry v2 & MD5 Signature Request (**Done** - PR #80)
  - `TMG-120`: Webhook Pembayaran Aman: Verifikasi MD5 Callback Signature (**Done** - PR #80)
- **`TMG-118`**: Desain Layanan Checkout, Pembayaran, Status, & Pengiriman Desa $\le$ 3 km (**Done** - PR #80)

### 6. Epic TMG-8: Laporan & Analitik (Sprint 2 - 100% Done)
- **`TMG-196`**: [TMG-80, TMG-81] Pemilik dapat melihat laporan ringkasan omzet dan laba kotor (**Done** - PR #80)

### 7. Epic TMG-9: Proyek & Dokumentasi (Sprint 1 & Sprint 2 - 100% Done)
- **`TMG-113`**: Konfirmasi asumsi dan pertanyaan terbuka ke pemilik toko (Appendix C) (**Done** - 6 butir tervalidasi tuntas)
- **`TMG-95`**: Video iklan/branding TOMUGO selesai dan terunggah (**Done**)
  - `TMG-96`: Penyusunan Naskah & Konsep Video Iklan
  - `TMG-97`: Editing, Voice-over & Musik Bebas Hak Cipta
  - `TMG-98`: Review Bersama Tim & Publikasi
- **`TMG-101`**: Dokumentasi Kontrak OpenAPI 3.1, Scalar API Reference `/docs`, dan Koleksi Bruno Bru (**Done** - PR #80)
- **`TMG-102`**: Panduan Kontribusi `CONTRIBUTING.md`, Template PR, dan Definition of Done (**Done**)
- **`TMG-122` / `TMG-127`**: Evaluasi, QA Regresi Menyeluruh (178 Flutter Tests + 100% Go Tests), dan Penutupan Sprint 2 (**Done** - PR #80)
