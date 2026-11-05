# Panduan Kontribusi Tomugo

Dokumen ini berisi standar konvensi commit, alur percabangan (branching), dan aturan kolaborasi terintegrasi dengan Jira untuk seluruh tim pengembang Tomugo.

## Informasi Proyek & Tim

- Instance Jira: `https://raflikhiyanuran.atlassian.net`
- Project Name: `TOMUGO`
- Project Key: `TMG`
- Status Alur Kerja Jira: `To Do` -> `In Progress` -> `Done`

### Pembagian Peran Tim

| Nama | Akun Jira | Peran Utama | Peran Second (Pendukung) |
| :--- | :--- | :--- | :--- |
| **Rafli Khiyanuran B** | Rafli Khiyanuran B | Scrum Master + Catatan Sprint | Frontend Secondary |
| **Aslih Maulana Syadat** | 24-166 Aslih Maulana Syadat | Product Owner + System Analyst | Backend Secondary |
| **Zakaria Mujur Prasetyo** | Zakaria Mujur Prasetyo (Jek) | UI/UX Designer + Frontend + QA | - |
| **Muhammad Fajar Nugroho** | 24-103 MUHAMMAD FAJAR NUGROHO | Backend + QA | - |
| **Semua Anggota Tim** | - | Dokumentasi & Video Iklan | - |

> [!IMPORTANT]
> **Kebijakan QA & Pengujian Mandiri (Shift-Left Testing)**:
> Sebelum mengajukan Pull Request (PR) ke branch `develop`, setiap pengembang **WAJIB** melakukan pengujian mandiri (*self-QA*) secara menyeluruh di branch sementara masing-masing (Backend QA oleh Fajar, Frontend QA oleh Zakaria). Tujuannya agar branch `develop` selalu berada dalam kondisi stabil dan siap rilis, sehingga beban verifikasi akhir sebelum merge ke `main` menjadi sangat ringan.

### Tech Stack & Tools Resmi

- **Frontend**: Flutter (Dart)
- **Backend**: Golang (Gin Framework)
- **Database**: PostgreSQL v18
- **Autentikasi**: Only Google OAuth (Google Sign-In)
- **S3 Storage Bucket**: Cloudflare R2 (S3-compatible object storage)
- **Desain UI/UX**: Figma
- **QA**: Balik ke devnya (pengujian otomatis dan manual oleh pembuat kode)
- **Tools**: GitHub, Jira Cloud, Slack

## Konvensi Pesan Commit (Conventional Commits)

Format standar pesan commit:

```
<type>(<scope>): <deskripsi singkat>

[penjelasan detail jika diperlukan]

[referensi tiket Jira, contoh: TMG-12]
```

### Aturan Penulisan Pesan Commit
- **Wajib menggunakan Bahasa Indonesia** pada bagian deskripsi dan isi pesan commit.
- `type` dan `scope` tetap mengikuti standar Conventional Commits (huruf kecil / lowercase).
- Gunakan bentuk kata kerja imperatif aktif (contoh: **tambah**, **perbaiki**, **sesuaikan**, **hapus**, **perbarui**, **optimasi**).
- **Hindari** kata kerja pasif atau bentuk lampau (contoh salah: *menambahkan*, *sudah diperbaiki*, *added*, *fixed*).
- Judul commit tidak diakhiri tanda titik, panjang maksimal 72 karakter.
- Wajib menyertakan kode tiket Jira terkait di judul atau baris penutup (contoh: `TMG-12`).

### Contoh Pesan Commit Benar vs Salah

| Status | Contoh Pesan Commit | Penjelasan |
| --- | --- | --- |
| Benar | `feat(auth): tambah endpoint login jwt (TMG-17)` | Menggunakan kata kerja imperatif Bahasa Indonesia dan kode tiket Jira |
| Benar | `fix(db): perbaiki koneksi pool postgresql pgx (TMG-12)` | Bahasa Indonesia, ringkas, jelas |
| Benar | `docs(sprint): perbarui catatan sprint 1 planning (TMG-29)` | Menggunakan kata dasar imperatif |
| Benar | `chore: sesuaikan konfigurasi codeowners dengan akun tim` | Menggunakan Bahasa Indonesia |
| Salah | `feat(auth): added jwt login endpoint` | Menggunakan bahasa Inggris dan bentuk lampau (*added*) |
| Salah | `fix: memperbaiki bug login.` | Menggunakan imbuhan me-, ada tanda titik di akhir, tidak ada scope |
| Salah | `update file` | Tidak ada type, scope, maupun konteks tiket |

### Daftar Type

| Type | Kapan Digunakan | Contoh |
| --- | --- | --- |
| feat | Penambahan fitur baru | feat(auth): buat endpoint register dan login JWT (TMG-17) |
| fix | Perbaikan bug atau error | fix(db): perbaiki koneksi pool PostgreSQL pgx (TMG-12) |
| docs | Perubahan dokumentasi | docs(sprint): catat hasil sprint 1 planning (TMG-29) |
| style | Format kode, spasi (tanpa ubah logika) | style(ui): sesuaikan padding tombol auth (TMG-18) |
| refactor | Refaktorisasi kode tanpa ubah fitur | refactor(api): ekstrak router Gin v1 (TMG-12) |
| test | Tambah atau perbaiki pengujian | test(auth): tambah unit test login usecase (TMG-17) |
| chore | Pembaruan build, tool, atau config | chore(deps): pasang dependensi gin-gonic v1.10.0 |
| build | Sistem build, Docker, atau CI | build(docker): optimasi Dockerfile multi-stage |

### Scope yang Berlaku

| Scope | Area Terkait |
| --- | --- |
| auth | Modul autentikasi pengguna dan peran (TMG-15) |
| store | Modul manajemen toko dan inventaris (TMG-23, TMG-32) |
| pos | Modul kasir dan transaksi point of sale (TMG-38, TMG-42) |
| order | Modul pemesanan dan checkout online (TMG-54, TMG-58) |
| report | Modul laporan penjualan dan laba (TMG-8) |
| api | Lapisan handler HTTP dan routing backend Gin |
| db | Migrasi skema database PostgreSQL dan query |
| ui | Komponen antarmuka atau widget Flutter |
| router | Routing dan navigasi aplikasi Flutter atau Gin |
| infra | Konfigurasi Docker, Kubernetes, dan Nginx |
| docs | Berkas dokumentasi dan SRS |

## Strategi Percabangan (Branching Sesuai Jira)

Setiap pengerjaan tiket Jira wajib dibuatkan branch tersendiri dengan menyertakan kode tiket `TMG-<id>`:

```
main                          <- branch produksi (terlindungi, hanya via PR)
develop                       <- branch integrasi (terlindungi, hanya via PR)
feature/TMG-<id>-<deskripsi>  <- branch pengembangan fitur atau story
fix/TMG-<id>-<deskripsi>      <- branch perbaikan bug
docs/TMG-<id>-<deskripsi>     <- branch pembaruan dokumentasi
```

### Contoh Penamaan Branch Sesuai Tiket Jira

- `feature/TMG-12-backend-basis-data-toko` (Muhammad Fajar Nugroho)
- `feature/TMG-13-skema-database-postgresql` (Muhammad Fajar Nugroho)
- `feature/TMG-17-backend-auth-jwt` (Muhammad Fajar Nugroho)
- `feature/TMG-18-frontend-auth-ui` (Zakaria Mujur Prasetyo)
- `feature/TMG-28-setup-integrasi-board-agile` (Rafli Khiyanuran B)
- `docs/TMG-31-srs-bab-1-dan-2` (Aslih Maulana Syadat)

## Alur Status Tiket Jira & Siklus Percabangan

Alur kerja wajib mengikuti pola: `branch sementara (fitur/fix) -> develop -> main`.

1. Ambil tiket dari kolom `To Do` di Jira board dan pindahkan ke `In Progress`.
2. Buat branch sesuai format `feature/TMG-<id>-<deskripsi>` (atau `fix/TMG-<id>-<deskripsi>`) ditarik dari branch `develop`.
3. Kerjakan task dan buat commit dengan mencantumkan nomor tiket di pesan commit.
4. **Wajib QA & Pengujian Mandiri di Branch Sementara (Shift-Left Testing)**:
   Sebelum membuka Pull Request (PR) ke `develop`, pengembang WAJIB melakukan pengujian di lokal:
   - **Backend**: Jalankan `go test -v ./...` dan `go vet ./...` (wajib lolos 100%).
   - **Frontend**: Jalankan `flutter test` dan `flutter analyze` (wajib lolos 100% tanpa error/warning).
   - **Pengujian Fungsional (Manual QA)**: Uji langsung alur fitur sesuai kriteria penerimaan pada kartu Jira.
   - *Prinsip:* Jangan melempar kode mentah/belum diuji ke PR. Branch `develop` adalah cabang integrasi yang harus selalu sehat untuk meringankan beban pengujian sebelum merge ke `main`.
5. Buat Pull Request (PR) ke branch `develop` dan lengkapi bukti checklist QA di deskripsi PR.
6. Mintalah review dari rekan setim (minimal 2 approvals).
7. Setelah PR di-merge ke `develop` dan diverifikasi pada branch integrasi, tiket dipindahkan ke `Done`.

## Aturan Pull Request (PR)

1. **Wajib Lolos QA Mandiri di Lokal**: Pengembang dilarang membuka PR jika pengujian unit/linter di lokal masih gagal.
2. **Minimal Dua Approval**: Minimal dua anggota tim menyetujui (approve) sebelum PR dapat di-merge ke branch `develop` atau `main` (ditegakkan via GitHub Ruleset).
3. **Seluruh Status Check CI Wajib Hijau**: Seluruh checks CI (pengujian Flutter, Go, dan linter) wajib berstatus pass.
4. **Keterlacakan Tiket Jira**: Judul PR wajib menyertakan kode tiket Jira (contoh: `feat(auth): implementasi login page [TMG-18]`).
5. **Squash Merge**: Gunakan squash merge untuk menggabungkan feature branch ke develop.
