# Product Backlog Tomugo

Daftar backlog ini disinkronisasikan langsung dengan Jira Project `TOMUGO` (Key: `TMG`).
URL Board: `https://raflikhiyanuran.atlassian.net/jira/software/projects/TMG`

## Daftar Epic

| Kode | Nama Epic | Status |
| --- | --- | --- |
| TMG-2 | Fondasi Sistem | In Progress |
| TMG-3 | Manajemen Toko | To Do |
| TMG-4 | Kasir (POS) | To Do |
| TMG-5 | Pemesanan Online | To Do |
| TMG-6 | Pembayaran | To Do |
| TMG-7 | Pengiriman | To Do |
| TMG-8 | Laporan & Analitik | To Do |
| TMG-9 | Proyek & Dokumentasi | To Do |

## Daftar User Story & Task Utama

### 1. Epic TMG-2: Fondasi Sistem
- `TMG-10`: [TMG-14] Data toko tersimpan terpusat dalam satu basis data (Assignee: Muhammad Fajar Nugroho)
  - `TMG-11`: Desain / Rancangan Basis Data Terpusat (Aslih Maulana Syadat)
  - `TMG-12`: Implementasi Backend/API Basis Data Terpusat (Muhammad Fajar Nugroho)
  - `TMG-13`: Implementasi Database PostgreSQL Basis Data Terpusat (Muhammad Fajar Nugroho)
  - `TMG-14`: Unit & Integration Testing Basis Data Terpusat (Aslih Maulana Syadat)
- `TMG-15`: [TMG-18, TMG-19] Pengguna dapat masuk sesuai perannya (Owner, Kasir, Pembeli) (Assignee: Zakaria Mujur Prasetyo)
  - `TMG-16`: Desain / Rancangan Autentikasi & Manajemen Peran (Zakaria Mujur Prasetyo)
  - `TMG-17`: Implementasi Backend/API Autentikasi & Peran (Muhammad Fajar Nugroho)
  - `TMG-18`: Implementasi Frontend Autentikasi & Peran (Zakaria Mujur Prasetyo)
  - `TMG-19`: Unit & Integration Testing Autentikasi & Peran (Muhammad Fajar Nugroho)
- `TMG-20`: [TMG-22] Owner dan kasir dapat memakai aplikasi dengan mudah (Assignee: Zakaria Mujur Prasetyo)
- `TMG-27`: [TMG-90] Kolaborasi tim terintegrasi dan sprint terdokumentasi (Assignee: Rafli Khiyanuran B)
  - `TMG-28`: Setup Board Agile, GitHub, Chat & Integrasi (Rafli Khiyanuran B)
  - `TMG-29`: Catatan Sprint 1 - Planning, Review, Retrospektif (Rafli Khiyanuran B)
- `TMG-30`: [TMG-91] Laporan Requirement IEEE tersusun bertahap (Assignee: Aslih Maulana Syadat)
  - `TMG-31`: SRS Bab 1-2 (Introduction & Overall Description) (Aslih Maulana Syadat)

### 2. Epic TMG-3: Manajemen Toko
- `TMG-23`: [TMG-23] Owner dapat mengelola data barang (Assignee: Zakaria Mujur Prasetyo)
  - `TMG-24`: Implementasi Desain & UI Manajemen Produk (Zakaria Mujur Prasetyo)
  - `TMG-25`: Implementasi Backend Manajemen Produk (Muhammad Fajar Nugroho)
  - `TMG-26`: Testing Manajemen Produk (Rafli Khiyanuran B)
- `TMG-32`: [TMG-35, TMG-33] Stok barang tercatat dan berkurang otomatis (Assignee: Muhammad Fajar Nugroho)
  - `TMG-33`: Implementasi Backend/API Manajemen Stok (Muhammad Fajar Nugroho)
  - `TMG-34`: Implementasi Frontend Manajemen Stok (Zakaria Mujur Prasetyo)
  - `TMG-35`: Testing Manajemen Stok (Aslih Maulana Syadat)
- `TMG-36`: [TMG-36] Owner mendapat peringatan saat stok hampir habis (Assignee: Aslih Maulana Syadat)

### 3. Epic TMG-4: Kasir (POS)
- `TMG-38`: [TMG-38, TMG-39] Kasir dapat bertransaksi dengan total dan kembalian otomatis (Assignee: Muhammad Fajar Nugroho)
- `TMG-42`: [TMG-43] Pembeli mendapat nota untuk setiap transaksi (Assignee: Rafli Khiyanuran B)

### 4. Epic TMG-5: Pemesanan Online
- `TMG-44`: [TMG-44] Pembeli dapat melihat harga dan ketersediaan barang dari rumah (Assignee: Zakaria Mujur Prasetyo)
- `TMG-54`: [TMG-54] Pembeli dapat memesan melalui keranjang dan checkout (Assignee: Zakaria Mujur Prasetyo)
- `TMG-58`: [TMG-56 s.d. TMG-59] Pesanan, status, dan riwayat belanja dapat dipantau (Assignee: Aslih Maulana Syadat)

### 5. Epic TMG-6 & TMG-7: Pembayaran & Pengiriman
- `TMG-111`: [Spike] Pilih API pembayaran sandbox + akun sandbox + panggilan pertama (Assignee: Aslih Maulana Syadat) - **DONE** (Keputusan Resmi: Duitku Sandbox, ADR-006, SRS v1.2.0 Bab 3.2.4, PR #51)
- `TMG-63`: Desain / Rancangan - Payment Gateway & Verifikasi Otomatis (Assignee: Aslih Maulana Syadat)
- `TMG-64`: Implementasi Backend/API - Payment Gateway Duitku & Verifikasi Otomatis (Assignee: Muhammad Fajar Nugroho)
- `TMG-65`: Implementasi Frontend - Payment Gateway Duitku & Verifikasi Otomatis (Assignee: Zakaria Mujur Prasetyo)
- `TMG-66`: Unit & Integration Testing - Payment Gateway Duitku (Assignee: Zakaria Mujur Prasetyo)
- `TMG-120`: Webhook pembayaran aman: verifikasi signature MD5 Duitku, idempoten, uji gagal bayar (Assignee: Muhammad Fajar Nugroho)
- `TMG-118`: Desain Figma Layanan Checkout, Pembayaran, Status & Pengiriman (Assignee: Zakaria Mujur Prasetyo)
- Integrasi status pengiriman kurir toko / penjemputan mandiri & Biteship API.

### 6. Epic TMG-8: Laporan & Analitik
- `TMG-196`: [TMG-80, TMG-81] Owner dapat melihat laporan penjualan dan laba (Assignee: Aslih Maulana Syadat)

### 7. Epic TMG-9: Proyek & Dokumentasi
- `TMG-113`: Konfirmasi asumsi dan pertanyaan terbuka ke pemilik toko (Appendix C) (Assignee: Aslih Maulana Syadat)
- `TMG-95`: [TMG-31] Video iklan/branding selesai dan terunggah
  - `TMG-96`: Penyusunan Naskah & Konsep Video
  - `TMG-97`: Editing, Voice-over & Musik Bebas Hak Cipta (Rafli Khiyanuran B)
  - `TMG-98`: Review Bersama & Unggah ke YouTube
