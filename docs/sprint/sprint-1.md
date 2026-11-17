# Catatan Sprint 1 TOMUGO (Toko Muttoyah Go)

Sprint 1 berfokus pada penyelesaian fondasi arsitektur sistem, basis data terpusat, autentikasi terisolasi per peran, antarmuka dasar Flutter, manajemen produk owner & katalog pembeli, serta setup kolaborasi tim terintegrasi (GitHub, Jira, CI/CD, Slack).

- **Rentang Waktu**: 2 November 2026 – 7 November 2026 (Pekan 11, Pertemuan 11)
- **Sprint Goal**: Membangun fondasi sistem (database PostgreSQL v18, backend Gin, auth Google OAuth, arsitektur Flutter) serta menyelesaikan integrasi kolaborasi tim (GitHub, Jira, CI/CD).
- **Epic Acuan**: `TMG-2` (Fondasi Sistem)
- **Scrum Master**: Rafli Khiyanuran B
- **Product Owner & System Analyst**: Aslih Maulana Syadat

---

## 🛠️ Tech Stack & Tools Resmi
- **Frontend**: Flutter (Dart) — Aplikasi Android (Android-Only, APK/AAB) dengan Clean Architecture
- **Backend**: Golang (Gin Framework) — Arsitektur RESTful modular dalam kontainer Docker
- **Database**: PostgreSQL v18 (driver `pgx/v5`) terpusat
- **Autentikasi**: Only Google OAuth (Google Sign-In, tanpa username/password)
- **S3 Storage Bucket**: Cloudflare R2 (S3-compatible object storage)
- **Desain UI/UX**: Figma
- **QA**: Balik ke masing-masing dev (Backend QA oleh Fajar, Frontend QA oleh Zakaria)
- **Payment Gateway**: Duitku (Mode Sandbox untuk pembayaran online QRIS dinamis, VA, dan E-Wallet)
- **Ongkir & Pengiriman**: Biteship (Sandbox / Mode Testing untuk kalkulasi ongkir real-time & kurir)
- **Dokumentasi API**: Scalar UI di `/docs` dengan spesifikasi termutakhir OpenAPI 3.1
- **Pengujian API**: Bruno (menggantikan Postman, koleksi `.bru` di `docs/api/bruno`)
- **Tools**: GitHub, Jira Cloud, Slack, Bruno

---

## 👥 Pembagian Peran Tim
- **Peran Utama**:
  - **Rafli Khiyanuran B**: Scrum Master + Catatan Sprint
  - **Aslih Maulana Syadat**: Product Owner + System Analyst
  - **Zakaria Mujur Prasetyo**: UI/UX + Frontend + QA
  - **Muhammad Fajar Nugroho**: Backend + QA
  - **Semua Anggota Tim**: Dokumentasi & Video Iklan
- **Peran Second (Pendukung)**:
  - **Frontend Secondary**: Rafli Khiyanuran B
  - **Backend Secondary**: Aslih Maulana Syadat

---

## 📋 Target User Story & Task Sprint 1 (Realisasi 100% Done)

| Kode Tiket | Item Pekerjaan | PIC (Assignee) | Status Jira | PR GitHub |
| :--- | :--- | :--- | :--- | :--- |
| **TMG-10** | [TMG-14] Data toko tersimpan terpusat dalam satu basis data | Muhammad Fajar Nugroho | **Done** | PR #3, #5 |
| **TMG-11** | Desain & skema ERD basis data terpusat | Aslih Maulana Syadat | **Done** | PR #5 |
| **TMG-12** | Implementasi API backend basis data terpusat (Gin) | Muhammad Fajar Nugroho | **Done** | PR #3 |
| **TMG-13** | Implementasi migrasi database PostgreSQL v18 | Muhammad Fajar Nugroho | **Done** | PR #3 |
| **TMG-14** | Unit & Integration testing basis data | Aslih Maulana Syadat | **Done** | PR #5 |
| **TMG-15** | [TMG-18, TMG-19] Autentikasi masuk sesuai peran (Owner, Kasir, Pembeli) | Zakaria Mujur Prasetyo | **Done** | PR #1, #6, #11 |
| **TMG-16** | Desain UI/UX alur autentikasi dan peran (Figma) | Zakaria Mujur Prasetyo | **Done** | Desain Figma |
| **TMG-17** | Implementasi endpoint API login Google OAuth, register, JWT (Gin) | Muhammad Fajar Nugroho | **Done** | PR #3, #6 |
| **TMG-18** | Implementasi antarmuka login masuk dengan email dan Google (Flutter) | Zakaria Mujur Prasetyo | **Done** | PR #1, #11, #12 |
| **TMG-20** | [TMG-22] Antarmuka dasbor owner dan kasir POS yang mudah digunakan | Zakaria Mujur Prasetyo | **Done** | PR #7 |
| **TMG-23** | [TMG-23] Owner dapat mengelola data barang dan foto produk | Zakaria Mujur Prasetyo | **Done** | PR #2, #10 |
| **TMG-44** | Katalog produk dan informasi stok untuk pembeli | Zakaria Mujur Prasetyo | **Done** | PR #9 |
| **TMG-27** | [TMG-90] Kolaborasi tim terintegrasi dan sprint terdokumentasi | Rafli Khiyanuran B | **Done** | PR #4, #8 |
| **TMG-28** | Setup board Agile, GitHub, chat & otomatisasi Jira | Rafli Khiyanuran B | **Done** | PR #4, #8 |
| **TMG-29** | Catatan Sprint 1 (Planning, Review, Retrospektif) | Rafli Khiyanuran B | **Done** | PR #16 |
| **TMG-30** | [TMG-91] Laporan Requirement IEEE tersusun bertahap | Aslih Maulana Syadat | **Done** | Dokumen SRS |
| **TMG-31** | Penyusunan SRS Bab 1 & Bab 2 | Aslih Maulana Syadat | **Done** | Dokumen SRS |
| **TMG-99** | [Enabler] Setup repo monorepo GitHub, CI, dan aturan PR | Muhammad Fajar Nugroho | **Done** | Repo Setup |
| **TMG-100** | [Enabler] Deploy server uji dengan URL publik HTTPS | Muhammad Fajar Nugroho | **Done** | Server Prod |
| **TMG-101** | [Enabler] Kontrak API (OpenAPI 3.1), Scalar Docs, & Bruno Collection | Aslih Maulana Syadat | **Done** | PR #6, #13 |
| **TMG-102** | [Enabler] Aturan kerja tim: CONTRIBUTING.md, template PR, Definition of Done | Rafli Khiyanuran B | **Done** | PR #8, #16 |
| **TMG-103** | [Release] v0.1.0 — QA regresi di develop, merge develop ke main, tag, deploy | Muhammad Fajar Nugroho | **Done** | PR #14, #15 |

---

## 🔍 Sprint 1 Review (Demo & Evaluasi Product Owner)
- **Tanggal Evaluasi**: Sabtu, 7 November 2026
- **Tempat/Media**: Server Uji Terpusat & Pertemuan Evaluasi Tim
- **Product Owner**: Aslih Maulana Syadat

### Hasil Pemeriksaan Story oleh PO (TMG-110):

1. **TMG-10 (Basis Data Terpusat)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Seluruh data produk, pengguna, dan migrasi PostgreSQL v18 tersimpan konsisten dan data persisten saat server di-restart.
2. **TMG-15 (Autentikasi & RBAC)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Pembatasan peran (Owner, Kasir, Pembeli) berfungsi presisi pada level token JWT dan antarmuka. Kasir tidak bisa membuka menu owner.
3. **TMG-20 (Dasbor Sederhana)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Navigasi dasbor mudah dipahami, teks sepenuhnya Bahasa Indonesia, tombol besar dan ramah pengguna UMKM.
4. **TMG-23 (Kelola Data Barang Owner)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Owner berhasil melakukan Create, Read, Update, Delete produk beserta upload foto berbasis URL Cloudflare R2.
5. **TMG-44 (Katalog Pembeli)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Pembeli dapat melihat daftar katalog produk, harga jual, dan indikator sisa stok secara real-time.
6. **TMG-27 (Integrasi Tools & Kolaborasi)**: **DITERIMA (Accepted)**.
   - *Catatan PO*: Integrasi GitHub Actions, Slack webhook, Jira board, serta branch protection berjalan dengan disiplin 2 approval.

---

## 🔄 Sprint 1 Retrospektif (Agile Retrospective)

### 1. What Went Well (Continue)
- Disiplin *shift-left testing* (QA mandiri) sangat membantu menjaga branch `develop` tetap stabil.
- Penggunaan Bruno untuk pengujian API offline-first sangat cepat dan mudah di-version-control di repositori tanpa cloud lock-in.
- Dokumentasi Scalar interaktif mempermudah tim frontend memahami skema request/response secara visual.
- Semua 13 Pull Request berhasil di-merge tepat waktu sebelum jadwal evaluasi akhir.

### 2. What Could Be Improved (Stop)
- Menghindari hardcoded konfigurasi atau environment variable di file compose (sudah diperbaiki di PR #15).
- Memastikan spesifikasi versi Go di CI/CD Actions selalu identik dengan `backend/go.mod` sejak awal sprint.
- Mempercepat review PR agar branch tidak mengantre lama menunggu 2 approval.

### 3. Action Items for Sprint 2 (Start)
- **Implementasi Transaksi Atomik Stok**: Memastikan pengurangan stok kasir & pesanan online berbasis database transaction untuk mencegah stok negatif (`TMG-119`).
- **Fitur POS Kasir**: Menghitung total belanja dan kembalian otomatis serta pencetakan nota (`TMG-38`).
- **Otomasi Docker Deploy**: Menjadwalkan CD pipeline otomatis setiap merge rilis ke `main`.

---

## 📊 Rekap Rencana vs Realisasi Sprint 1

| Metrik | Rencana | Realisasi | Pencapaian |
| :--- | :---: | :---: | :---: |
| **Story / Task Selesai** | 22 | 22 | **100%** |
| **Story Points Selesai** | 42 | 42 | **100%** |
| **Pull Request Di-merge** | 13 | 15 | **115%** (termasuk perbaikan audit) |
| **Bug Prioritas Tinggi Terbuka** | 0 | 0 | **0 (Zero Defect)** |
| **Hasil QA Automated Tests** | 100% Pass | 100% Pass (Go + Flutter 80/80) | **Lulus Sempurna** |

---

## 🏷️ Release v0.1.0
- **Tag Git**: `v0.1.0`
- **Target Branch**: `main`
- **Lingkup**: Fondasi Sistem, PostgreSQL v18, Only Google OAuth, Manajemen Produk Owner, Katalog Pembeli, Scalar API Docs, Koleksi Bruno.
