# Catatan Sprint 1 Tomugo

Sprint 1 berfokus pada penyelesaian fondasi arsitektur, setup kolaborasi terintegrasi, dan spesifikasi kebutuhan awal sistem.

- **Sprint Goal**: Membangun fondasi sistem (database PostgreSQL v18, backend Gin, auth, arsitektur Flutter) serta menyelesaikan integrasi kolaborasi tim (GitHub, Jira, CI/CD).
- **Epic Acuan**: `TMG-2` (Fondasi Sistem)
- **Scrum Master**: Rafli Khiyanuran B

## Tech Stack & Tools Resmi
- **Frontend**: Flutter (Dart) - Android APK
- **Backend**: Golang (Gin Framework)
- **Database**: PostgreSQL v18 (driver pgx v5)
- **Autentikasi**: Only Google OAuth (Google Sign-In, tanpa username/password atau metode lain)
- **S3 Storage Bucket**: Cloudflare R2 (S3-compatible object storage)
- **Desain UI/UX**: Figma
- **QA**: Balik ke masing-masing dev (Backend QA oleh Fajar, Frontend QA oleh Zakaria)
- **Pengujian API**: Bruno (menggantikan Postman, koleksi `.bru` di `docs/api/bruno`)
- **Tools**: GitHub, Jira Cloud, Slack, Bruno

## Pembagian Peran Tim
- **Peran Utama**:
  - **Rafli Khiyanuran B**: Scrum Master + Catatan Sprint
  - **Aslih Maulana Syadat**: Product Owner + System Analyst
  - **Zakaria Mujur Prasetyo**: UI/UX + Frontend + QA
  - **Muhammad Fajar Nugroho**: Backend + QA
  - **Semua**: Dokumentasi & Video Iklan
- **Peran Second (Pendukung)**:
  - **Frontend Secondary**: Rafli Khiyanuran B
  - **Backend Secondary**: Aslih Maulana Syadat

## Target User Story & Task Sprint 1

| Kode Tiket | Item Pekerjaan | PIC (Assignee) | Status Jira |
| --- | --- | --- | --- |
| TMG-10 | Data toko tersimpan terpusat dalam satu basis data | Muhammad Fajar Nugroho | Done |
| TMG-11 | Desain & skema ERD basis data terpusat | Aslih Maulana Syadat | Done |
| TMG-12 | Implementasi API backend basis data terpusat (Gin) | Muhammad Fajar Nugroho | Done |
| TMG-13 | Implementasi migrasi database PostgreSQL v18 | Muhammad Fajar Nugroho | Done |
| TMG-14 | Unit & Integration testing basis data | Aslih Maulana Syadat | Done |
| TMG-15 | Autentikasi masuk sesuai peran (Owner, Kasir, Pembeli) | Zakaria Mujur Prasetyo | In Progress |
| TMG-16 | Desain UI/UX alur autentikasi dan peran | Zakaria Mujur Prasetyo | In Progress |
| TMG-17 | Implementasi endpoint API login, register, JWT (Gin) | Muhammad Fajar Nugroho | Done |
| TMG-18 | Implementasi halaman login dan register (Flutter) | Zakaria Mujur Prasetyo | To Do |
| TMG-27 | Kolaborasi tim terintegrasi dan sprint terdokumentasi | Rafli Khiyanuran B | In Progress |
| TMG-28 | Setup board Agile, GitHub, chat & otomatisasi Jira | Rafli Khiyanuran B | In Progress |
| TMG-29 | Catatan Sprint 1 (Planning, Review, Retrospektif) | Rafli Khiyanuran B | To Do |
| TMG-30 | Laporan Requirement IEEE tersusun bertahap | Aslih Maulana Syadat | Done |
| TMG-31 | Penyusunan SRS Bab 1 & Bab 2 | Aslih Maulana Syadat | Done |

## Pembagian Kerja Anggota

1. **Muhammad Fajar Nugroho (Backend + QA)**:
   - Menyiapkan koneksi database PostgreSQL v18 dan migrasi skema tabel dasar (`TMG-13`).
   - Mengembangkan endpoint API autentikasi dan otorisasi JWT berbasis Gin (`TMG-12`, `TMG-17`).
   - Menyediakan spesifikasi OpenAPI 3.1 dan halaman Scalar docs (`/docs`).

2. **Zakaria Mujur Prasetyo (UI/UX + Frontend + QA)**:
   - Merancang antarmuka login, register, dan navigasi peran di Figma (`TMG-16`).
   - Mengimplementasikan halaman antarmuka Flutter menggunakan BLoC dan Clean Architecture (`TMG-18`).

3. **Aslih Maulana Syadat (Product Owner + System Analyst)**:
   - Merumuskan dokumen SRS / IEEE requirement (`TMG-30`, `TMG-31`).
   - Menyusun skema relasi data (ERD) dan validasi acceptance criteria (`TMG-11`, `TMG-14`).

4. **Rafli Khiyanuran B (Scrum Master + Frontend Secondary)**:
   - Mengelola board sprint Jira dan memfasilitasi daily standup serta review (`TMG-27`, `TMG-29`).
   - Memastikan branch protection, CI/CD pipeline, dan integrasi GitHub-Jira berjalan lancar (`TMG-28`).

5. **Seluruh Anggota Tim (Kolaborasi Bersama)**:
   - Penyusunan dan pemutakhiran dokumentasi proyek (arsitektur, backlog, sprint report).
   - Perencanaan dan produksi video iklan aplikasi Tomugo.
