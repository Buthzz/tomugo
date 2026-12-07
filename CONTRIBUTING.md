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
| **Aslih Maulana Syadat** | Aslih Maulana Syadat | Product Owner + System Analyst | Backend Secondary |
| **Zakaria Mujur Prasetyo** | Zakaria Mujur Prasetyo (Jek) | UI/UX Designer + Frontend + QA | - |
| **Muhammad Fajar Nugroho** | Muhammad Fajar Nugroho | Backend + QA | - |
| **Semua Anggota Tim** | - | Dokumentasi & Video Iklan | - |

> [!IMPORTANT]
> **Kebijakan QA & Pengujian Mandiri (Shift-Left Testing)**:
> Sebelum mengajukan Pull Request (PR) ke branch `develop`, setiap pengembang **WAJIB** melakukan pengujian mandiri (*self-QA*) secara menyeluruh di branch kerja sementara masing-masing (Backend QA oleh Fajar, Frontend QA oleh Zakaria). Tujuannya agar branch `develop` selalu berada dalam kondisi stabil dan siap rilis, sehingga beban verifikasi akhir sebelum merge ke `main` menjadi sangat ringan.

### Tech Stack & Tools Resmi

- **Frontend**: Flutter (Dart) - Khusus Aplikasi Mobile Android (Android-Only)
- **Backend**: Golang (Gin Framework)
- **Database**: PostgreSQL v18
- **Autentikasi**: Only Google OAuth (Google Sign-In)
- **S3 Storage Bucket**: Cloudflare R2 (S3-compatible object storage)
- **Desain UI/UX**: Figma
- **QA**: Balik ke devnya (pengujian otomatis dan manual oleh pembuat kode)
- **Dokumentasi API**: Scalar UI di `/docs` dengan prioritas spesifikasi OpenAPI 3.1 termutakhir (*latest openapi*)
- **Pengujian API**: Bruno (menggantikan Postman, koleksi `.bru` di `docs/api/bruno`)
- **Tools**: GitHub, Jira Cloud, Slack, Bruno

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
- Commit revisi (perbaikan dari hasil review) **tetap wajib** memakai kode tiket Jira yang sama dengan PR-nya. Jangan dihilangkan.

### Contoh Pesan Commit Benar vs Salah

| Status | Contoh Pesan Commit | Penjelasan |
| :--- | :--- | :--- |
| Benar | `feat(auth): tambah endpoint login jwt (TMG-17)` | Menggunakan kata kerja imperatif Bahasa Indonesia dan kode tiket Jira |
| Benar | `fix(db): perbaiki koneksi pool postgresql pgx (TMG-12)` | Bahasa Indonesia, ringkas, jelas |
| Benar | `docs(sprint): perbarui catatan sprint 1 planning (TMG-29)` | Menggunakan kata dasar imperatif |
| Benar | `chore: sesuaikan konfigurasi codeowners dengan akun tim` | Menggunakan Bahasa Indonesia |
| Salah | `feat(auth): added jwt login endpoint` | Menggunakan bahasa Inggris dan bentuk lampau (*added*) |
| Salah | `fix: memperbaiki bug login.` | Menggunakan imbuhan me-, ada tanda titik di akhir, tidak ada scope |
| Salah | `update file` | Tidak ada type, scope, maupun konteks tiket |

### Daftar Type

| Type | Kapan Digunakan | Contoh |
| :--- | :--- | :--- |
| feat | Penambahan fitur baru | feat(auth): buat endpoint register dan login JWT (TMG-17) |
| fix | Perbaikan bug atau error | fix(db): perbaiki koneksi pool PostgreSQL pgx (TMG-12) |
| docs | Perubahan dokumentasi | docs(sprint): catat hasil sprint 1 planning (TMG-29) |
| style | Format kode, spasi (tanpa ubah logika) | style(ui): sesuaikan padding tombol auth (TMG-18) |
| refactor | Refaktorisasi kode tanpa ubah fitur | refactor(api): ekstrak router Gin v1 (TMG-12) |
| test | Tambah atau perbaiki pengujian | test(auth): tambah unit test login usecase (TMG-17) |
| chore | Pembaruan build, tool, atau config | chore(deps): perbarui dependensi gin-gonic ke versi terbaru |
| build | Sistem build, Docker, atau CI | build(docker): optimasi Dockerfile multi-stage |

### Scope yang Berlaku

| Scope | Area Terkait |
| :--- | :--- |
| auth | Modul autentikasi pengguna dan peran (TMG-15) |
| store | Modul manajemen toko dan inventaris (TMG-23, TMG-32) |
| pos | Modul kasir dan transaksi point of sale (TMG-38, TMG-42) |
| order | Modul pemesanan dan checkout online (TMG-54, TMG-58) |
| report | Modul laporan penjualan dan laba (TMG-8) |
| api | Lapisan handler HTTP dan routing backend Gin |
| db | Migrasi skema database PostgreSQL dan query |
| ui | Komponen antarmuka atau widget Flutter |
| router | Routing dan navigasi aplikasi Flutter atau Gin |
| infra | Konfigurasi Docker, Makefile, dan otomasi skrip |
| docs | Berkas dokumentasi dan SRS |

## Strategi Percabangan (Branching Sesuai Jira)

Alur kode di Tomugo selalu satu arah: **branch kerja (sementara) -> `develop` -> `main`**. Tidak ada push langsung ke `develop` maupun `main`; semua perubahan masuk lewat Pull Request.

```
branch kerja  --PR (squash merge)-->  develop  --PR rilis (merge commit)-->  main
```

Setiap pengerjaan tiket Jira wajib dibuatkan branch kerja tersendiri dengan menyertakan kode tiket `TMG-<id>`. Branch kerja bersifat sementara dan dihapus setelah PR di-merge:

```
main                          <- branch produksi (terlindungi, hanya via PR dari develop)
develop                       <- branch integrasi (terlindungi, hanya via PR dari branch kerja)
feature/TMG-<id>-<deskripsi>  <- branch kerja: pengembangan fitur atau story
fix/TMG-<id>-<deskripsi>      <- branch kerja: perbaikan bug
docs/TMG-<id>-<deskripsi>     <- branch kerja: pembaruan dokumentasi
```

### Contoh Penamaan Branch Sesuai Tiket Jira

- `feature/TMG-12-backend-basis-data-toko` (Muhammad Fajar Nugroho)
- `feature/TMG-13-skema-database-postgresql` (Muhammad Fajar Nugroho)
- `feature/TMG-17-backend-auth-jwt` (Muhammad Fajar Nugroho)
- `feature/TMG-18-frontend-auth-ui` (Zakaria Mujur Prasetyo)
- `feature/TMG-28-setup-integrasi-board-agile` (Rafli Khiyanuran B)
- `docs/TMG-31-srs-bab-1-dan-2` (Aslih Maulana Syadat)

## Alur Status Tiket Jira

1. Ambil tiket dari kolom `To Do` di Jira board dan pindahkan ke `In Progress`.
2. Buat branch kerja dari branch `develop` terbaru dengan format `feature/TMG-<id>-<deskripsi>` (atau `fix/` dan `docs/` sesuai jenis pekerjaan).
3. Kerjakan task, buat commit dengan mencantumkan kode tiket di pesan commit.
4. **Wajib QA & Pengujian Mandiri di Branch Kerja (Shift-Left Testing)**:
   Sebelum membuka Pull Request (PR) ke `develop`, pengembang WAJIB melakukan pengujian di lokal:
   - **Backend**: Jalankan `go test -v ./...` dan `go vet ./...` (wajib lolos 100%).
   - **Frontend**: Jalankan `flutter test` dan `flutter analyze` (wajib lolos 100% tanpa error/warning).
   - **Pengujian Fungsional (Manual QA)**: Uji langsung alur fitur sesuai kriteria penerimaan pada kartu Jira.
   - *Prinsip:* Jangan melempar kode mentah/belum diuji ke PR. Branch `develop` adalah cabang integrasi yang harus selalu sehat untuk meringankan beban pengujian sebelum merge ke `main`.
5. Buat Pull Request (PR) ke branch `develop` dan lengkapi bukti checklist QA di deskripsi PR.
6. Mintalah review dari rekan setim sesuai pembagian tugas.
7. Setelah PR di-merge ke `develop` dan diuji, tiket dipindahkan ke `Done`, lalu branch kerja dihapus.
8. Perubahan di `develop` naik ke `main` lewat PR rilis (lihat bagian **Rilis ke main**).

## Standar Kesiapan: Definition of Done (DoD)

Setiap tiket pekerjaan dan Pull Request wajib memenuhi **4 poin utama Definition of Done (DoD)** sebelum dinyatakan *Done*:

1. **Kriteria Penerimaan Terpenuhi**: Seluruh *Acceptance Criteria* pada tiket Jira telah terimplementasi dan terverifikasi secara fungsional.
2. **Pengujian Mandiri Lulus 100% & Linter Bersih**:
   - Backend: `go test -v ./...` lulus dan `go vet ./...` bersih (0 warning/error).
   - Frontend: `flutter test` lulus dan `flutter analyze` bersih (no issues).
   - Keamanan & Anti-OSINT: Kunci API/rahasia tidak pernah di-commit (wajib `.env` ter-ignore), `./scripts/ci/osint-guard.sh` lulus (0 pelanggaran PII/OSINT), dan seluruh commit memakai email `@users.noreply.github.com`.
3. **Review & Approval Minimal 2 Anggota Tim**:
   - PR ditinjau dan disetujui minimal oleh dua *reviewer* sesuai aturan `.github/CODEOWNERS`.
   - Bebas dari *merge conflict* dengan branch tujuan.
4. **CI/CD Hijau & Keterlacakan Jira**:
   - Seluruh pipeline GitHub Actions (`CI`, `Lint`, dan `Security`) berstatus hijau (*Pass*).
   - PR di-merge (*squash merge* ke `develop`), branch kerja dihapus, dan tiket Jira diperbarui ke *Done* dengan mencantumkan tautan PR.

Dokumentasi lengkap DoD dapat dilihat di [`docs/sprint/definition-of-done.md`](docs/sprint/definition-of-done.md).

## Aturan Pull Request (PR)

1. **Wajib Lolos QA Mandiri di Lokal**: Pengembang dilarang membuka PR jika pengujian unit/linter di lokal masih gagal.
2. **Minimal Dua Approval**: Minimal dua anggota tim menyetujui (approve) sebelum PR dapat di-merge ke branch `develop` atau `main` (ditegakkan via GitHub Ruleset).
3. **Seluruh Status Check CI Wajib Hijau**: Seluruh checks CI (pengujian Flutter, Go, dan linter) wajib berstatus pass.
4. **Keterlacakan Tiket Jira**: Judul PR wajib menyertakan kode tiket Jira (contoh: `feat(auth): buat halaman login [TMG-18]`). Pengecualian: PR rilis ke `main` (lihat bagian **Rilis ke main**).
5. **Squash Merge**: Gunakan squash merge untuk menggabungkan branch kerja ke `develop`.
6. **Satu PR Satu Tujuan**: Satu PR untuk satu tujuan. Jelaskan apa yang diubah di deskripsi PR.
7. **Hapus Branch Kerja**: Hapus branch kerja setelah PR di-merge.

## Penyelesaian Conflict

Jika PR mengalami merge conflict dengan `develop` (atau `main` pada PR rilis), conflict **hanya boleh diselesaikan oleh penanggung jawab (role utama) di area yang konflik**. Anggota yang mengerjakan sebagai role second (pendukung) tidak ikut menyelesaikan conflict-nya. Tujuannya supaya conflict diselesaikan oleh orang yang paling paham konteks kodenya dan tidak ada kode yang tertimpa.

| Area | Penanggung jawab (role utama) | Role second (tidak menyelesaikan conflict) |
| :--- | :--- | :--- |
| Frontend (Flutter) di `frontend/` | Zakaria Mujur Prasetyo | Rafli Khiyanuran B |
| Backend (Golang) dan database di `backend/` | Muhammad Fajar Nugroho | Aslih Maulana Syadat |
| Infrastruktur, Docker, dan CI/CD (`Makefile`, `scripts/`, `.github/`, `docker-compose*.yml`) | Muhammad Fajar Nugroho | Rafli Khiyanuran B |

Untuk dokumentasi, conflict diselesaikan oleh pemilik dokumennya:

| Dokumen | Penanggung jawab |
| :--- | :--- |
| UI/UX (`docs/ui-ux/`) | Zakaria Mujur Prasetyo |
| Catatan sprint (`docs/sprint/`) | Rafli Khiyanuran B |
| SRS dan spesifikasi API (`docs/architecture/`, `docs/api/`) | Aslih Maulana Syadat |
| QA (`docs/qa/`) | Zakaria Mujur Prasetyo (frontend) dan Muhammad Fajar Nugroho (backend) |
| Dokumen bersama (`README.md`, `CONTRIBUTING.md`, `docs/ads/`) | Penulis PR menyelesaikan sendiri, karena kepemilikannya semua anggota tim |

Langkah penanganannya:

1. Jika PR yang dikerjakan sebagai role second terkena conflict, beri tahu penanggung jawab lewat komentar PR atau Slack beserta link PR-nya. Jangan diselesaikan sendiri, termasuk lewat tombol resolve conflict di GitHub.
2. Penanggung jawab menyelesaikan conflict di **branch kerja yang sama** (ambil perubahan terbaru dari `develop`, selesaikan conflict, lalu push). PR yang sama ter-update, tidak perlu PR baru, dan kode Jira tetap sama.
3. Setelah conflict selesai, pastikan status check CI hijau dan minta review ulang jika perlu.
4. Jika PR dikerjakan langsung oleh penanggung jawab areanya, conflict diselesaikan oleh yang bersangkutan.

## Rilis ke main

Perubahan di `develop` dirilis ke `main` lewat PR tersendiri:

1. Buat PR dari `develop` ke `main` saat perubahan sudah diuji dan tiket terkait sudah `Done`.
2. Judul PR rilis tidak memakai satu kode tiket, contoh: `release: rilis sprint 2`. Daftar kode tiket yang ikut rilis ditulis di deskripsi PR.
3. Aturan approval dan CI sama seperti PR lain (minimal dua approval, status check hijau).
4. Gunakan **merge commit** (bukan squash) agar riwayat `develop` dan `main` tidak bercabang.

## Penanganan Revisi dan Bug

### Revisi hasil review (PR masih open)

- Push commit revisi ke **branch kerja yang sama**. PR otomatis ter-update, jangan buat PR baru.
- Tetap gunakan **kode Jira tiket yang sama**. Revisi tidak membutuhkan tiket Jira baru karena masih bagian dari pekerjaan di tiket tersebut.
- Setelah push, balas komentar reviewer dan minta review ulang. Status tiket tetap `In Progress`.

### PR sudah closed (belum merged)

- Jika branch kerja masih ada dan PR ditutup bukan karena ditolak, **reopen** PR lalu push pembaruan.
- Jika PR tidak bisa di-reopen atau branch perlu dibuat ulang dari `develop` terbaru, buat **PR baru** dan cantumkan link PR lama di deskripsi. Kode Jira dan tiket tetap sama.

### Bug atau error setelah PR di-merge

| Kondisi | Tindakan |
| :--- | :--- |
| Tiket belum `Done` (bug ditemukan saat pengujian di `develop`) | Buat branch `fix/TMG-<id>-<deskripsi>` dari `develop` terbaru dengan kode tiket yang sama, lalu PR baru ke `develop`. |
| Tiket sudah `Done`, atau bug ditemukan di `main` | Buat tiket Jira bug baru dan hubungkan (link) ke tiket asal. Gunakan kode tiket bug tersebut pada branch `fix/TMG-<id-baru>-<deskripsi>`, commit, dan PR. Alur: PR ke `develop`, lalu PR rilis ke `main`. |

Untuk bug mendesak di production: beri prioritas tinggi di Jira, kabari tim di Slack, dan percepat review. Alurnya tetap branch kerja -> `develop` -> `main`.

### Perubahan requirement (bukan bug)

Jika permintaan berubah setelah PR di-merge, itu dihitung sebagai scope baru. Buat tiket Jira baru, jangan digabung ke tiket lama.

## Aturan Pembaruan & Pencatatan Versi Lokal

Setiap pengembang yang mengubah codebase Frontend atau Backend **WAJIB** memperbarui nomor versi dan mencatatnya secara lokal sebelum PR diajukan:

1. **Frontend (`frontend/tomugo_app/`)**:
   - Perbarui `version: X.Y.Z+BUILD` pada `frontend/tomugo_app/pubspec.yaml`.
   - Samakan nilai `AppConfig.frontendVersion` dan `AppConfig.frontendBuildNumber` pada `frontend/tomugo_app/lib/core/config/app_config.dart` (dijaga otomatis oleh `test/unit/version_consistency_test.dart`).
2. **Backend (`backend/`)**:
   - Perbarui `defaultServiceVersion` di `backend/internal/handler/http/v1/health_handler.go` (atau set `APP_VERSION` pada environment deploy).
   - Sinkronkan `info.version` pada `docs/openapi.yaml`, `docs/api/openapi.yaml`, dan `backend/docs/openapi.yaml`.
3. **Catatan Lokal Terpusat**:
   - Catat versi terbaru Frontend & Backend beserta ringkasannya ke [`VERSIONS.md`](VERSIONS.md) dan [`CHANGELOG.md`](CHANGELOG.md).
   - Dialog **Tentang Aplikasi** di aplikasi Flutter otomatis menampilkan versi Frontend dan mengambil versi Backend secara langsung dari `GET /health`.

## Kebijakan Keamanan, Anti-OSINT, & Privasi Git

Setiap kontributor **WAJIB** mematuhi aturan pencegahan kebocoran secret, PII, dan metadata OSINT yang ditegakkan oleh pipeline CI/CD:

1. **Email Commit Git Wajib Noreply**: Konfigurasikan `git config user.email "<id>+<username>@users.noreply.github.com"`. Commit dengan email pribadi/kampus otomatis ditolak oleh job `OSINT, PII & Commit Privacy Guard` pada workflow `Security`.
2. **Dilarang Menaruh Secret, `.env`, `.history/`, atau Key**: Seluruh kredensial wajib via `.env` lokal (ter-ignore) dan environment variable.
3. **Dilarang Memuat PII/OSINT pada Kode, Seed, Mock, PR, atau Issue**: Gunakan email sintetis generik (`@tomugo.com` / `@example.com`), nomor telepon dummy (`0812-3456-7890`), serta placeholder konfigurasi.
4. **Pemindaian Lokal Wajib Sebelum Push**: Jalankan `./scripts/ci/osint-guard.sh` sebelum membuka PR.

Rincian aturan lengkap tercantum di [`SECURITY.md`](SECURITY.md) dan [`docs/setup/security-and-osint-policy.md`](docs/setup/security-and-osint-policy.md).
