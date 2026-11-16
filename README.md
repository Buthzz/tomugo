# TOMUGO (Toko Muttoyah Go)

TOMUGO (Toko Muttoyah Go) adalah aplikasi toko kelontong modern berbasis **Mobile App** (Flutter) dengan arsitektur backend terpusat berbasis **RESTful API** (Golang) dan **PostgreSQL**, dirancang untuk modernisasi operasional toko (kasir/POS, inventaris stok barang, dan pemesanan online pelanggan desa).

---

## 🛠️ Tech Stack

| Komponen | Teknologi | Keterangan |
| :--- | :--- | :--- |
| **Frontend** | **Flutter** (Dart) | Aplikasi mobile khusus Android (Android-Only, target APK & AAB) dengan Clean Architecture & State Management |
| **Backend** | **Golang** (Gin Gonic) | RESTful API terpusat, modular architecture, performa tinggi |
| **Database** | **PostgreSQL v18** | Basis data relasional terpusat dengan driver pgx v5 |
| **Autentikasi** | **Only Google OAuth** | Masuk aplikasi eksklusif menggunakan Google Sign-In (tanpa username/password) |
| **S3 Storage Bucket** | **Cloudflare R2** | Penyimpanan file/gambar produk berbasis S3-compatible object storage (bebas biaya egress) |
| **Desain UI/UX** | **Figma** | Desain antarmuka, design system, dan prototipe alur interaksi pengguna |
| **QA (Quality Assurance)** | **Balik ke masing-masing dev** | Pengujian unit test & integration test dilakukan mandiri oleh developer terkait (Backend QA oleh Fajar, Frontend QA oleh Zakaria) |
| **Dokumentasi API** | **Scalar & OpenAPI 3.1** | Dokumentasi interaktif modern via Scalar (`/docs`) dengan prioritas spesifikasi OpenAPI 3.1 termutakhir (*latest openapi*) |
| **Pengujian API** | **Bruno** | Client pengujian REST API offline-first & version-controlled (menggantikan Postman) |

> [!IMPORTANT]
> **Kebijakan Autentikasi Tunggal (Only Google OAuth)**:
> Masuk aplikasi hanya menggunakan **Google Sign-In**. Tidak disediakan metode login dengan username, password, atau metode alternatif lainnya.

---

## 👥 Pembagian Peran Tim

| Nama Lengkap | Akun Jira | GitHub | Peran Utama | Peran Pendukung (Second Role) |
| :--- | :--- | :--- | :--- | :--- |
| **Rafli Khiyanuran B** | Rafli Khiyanuran B | `@RafliKhiyanuranB` | Scrum Master + Catatan Sprint | Frontend Secondary |
| **Aslih Maulana Syadat** | TMG-DEV Aslih Maulana Syadat | `@syadtt` | Product Owner + System Analyst | Backend Secondary |
| **Zakaria Mujur Prasetyo** | Zakaria Mujur Prasetyo (Jek) | `@ZekkCode` | UI/UX Designer + Frontend + QA | - |
| **Muhammad Fajar Nugroho** | TMG-OWN MUHAMMAD FAJAR NUGROHO | `@hexfjr` (`@hexfjr`) | Backend Engineer + QA Backend | - |
| **Seluruh Anggota** | - | - | Dokumentasi & Video Iklan Proyek | - |

---

## 🚀 Cara Menjalankan Secara Lokal (Local Development)

### 1. Prasyarat Sistem
* **Go**: Versi 1.23+
* **Flutter SDK**: Versi 3.24+ (Channel Stable)
* **Dart SDK**: Versi 3.5+
* **PostgreSQL / Podman / Docker**: PostgreSQL v18 (port `5432`)
* **Android Studio / VS Code**: Ekstensi Flutter & Go

---

### 2. Menjalankan Backend (Golang & PostgreSQL)
1. Salin template variabel lingkungan dan sesuaikan jika diperlukan:
   ```bash
   cp backend/.env.example backend/.env
   ```
2. Jalankan database PostgreSQL lokal atau via container (Docker/Podman):
   ```bash
   podman run --name tomugo-postgres -e POSTGRES_USER=tomugo -e POSTGRES_PASSWORD=password -e POSTGRES_DB=tomugo_db -p 5432:5432 -d docker.io/library/postgres:18-alpine
   ```
3. Jalankan migrasi basis data dan seeding data awal (pengguna & 120+ produk riil):
   ```bash
   cd backend
   # Jalankan migrasi tabel
   ./scripts/db/migrate.sh up
   # Jalankan seeding data awal
   ./scripts/db/seed.sh
   ```
4. Jalankan server backend HTTP RESTful API:
   ```bash
   go run cmd/server/main.go
   # Server berjalan di http://localhost:8888
   # Dokumentasi interaktif Scalar tersedia di: http://localhost:8888/docs
   ```

---

### 3. Menjalankan Frontend (Flutter Android App)
1. Masuk ke direktori aplikasi mobile:
   ```bash
   cd frontend/tomugo_app
   ```
2. Unduh paket dependensi:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi pada emulator Android atau perangkat fisik:
   ```bash
   flutter run
   ```

---

### 4. Menjalankan Seluruh Quality Gates & Pengujian
* **Backend Test Suite (Unit, Integration, E2E)**:
  ```bash
  cd backend
  go test -v -count=1 ./...
  ```
* **Frontend Test Suite (178/178 Widget & Unit Tests Pass)**:
  ```bash
  cd frontend/tomugo_app
  dart format --output=none --set-exit-if-changed lib test
  flutter analyze
  flutter test
  ```

---

## 🧰 Tools Kolaborasi

* **GitHub**: Repositori monorepo, version control, PR review, dan CI/CD automation via GitHub Actions.
* **Jira Cloud**: Manajemen sprint, backlog, issue tracking, dan keterlacakan tugas (`TMG`).
* **Slack**: Notifikasi webhook otomatis (PR, CI alert, deploy) dan saluran komunikasi asinkron tim.
* **Bruno**: Pengujian interaktif endpoint RESTful API terpusat, version-controlled collection (.bru) langsung di repositori Git tanpa cloud lock-in.

---

## 📂 Struktur Repositori

```text
tomugo/
├── backend/          # REST API Golang (Gin, domain logic, database migration, tests)
├── frontend/         # Aplikasi Mobile Flutter (tomugo_app: UI, BLoC, models, assets)
├── docs/             # Dokumentasi proyek lengkap
│   ├── ads/          # Creative brief, storyboard, dan naskah video iklan
│   ├── api/          # Spesifikasi OpenAPI & koleksi Bruno
│   ├── architecture/ # System overview, ADR, ERD, data flow
│   ├── qa/           # Test plan, kasus uji, bug report template
│   ├── setup/        # Panduan integrasi Jira, GitHub, Slack, MCP, & R2
│   ├── sprint/       # Backlog, sprint notes, Definition of Done, retrospektif
│   └── ui-ux/        # Design system, user flow, link Figma
├── .github/          # CI workflows, issue templates, PR template
├── CONTRIBUTING.md   # Panduan kontribusi, konvensi commit, dan aturan git
└── README.md         # Dokumentasi utama proyek
```

---

## 📖 Dokumentasi Terkait
- [Spesifikasi Kebutuhan Perangkat Lunak IEEE Std 830-1998 (SRS.md)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/SRS.md)
- [Panduan Kontribusi & Aturan Kerja (CONTRIBUTING.md)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/CONTRIBUTING.md)
- [Gambaran Umum Sistem](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/architecture/system-overview.md)
- [Entity Relationship Diagram (ERD)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/architecture/erd.md)
- [Architecture Decision Records (ADR)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/architecture/adr.md)
- [Catatan Sprint 1 (100% Selesai)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/sprint/sprint-1.md)
- [Catatan Sprint 2 (100% Selesai)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/sprint/sprint-2.md)
- [Matriks Kasus Uji (Test Cases)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/qa/test-cases.md)
- [Panduan Deployment Arcane & Docker (TMG-100, TMG-107)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/setup/deploy-arcane.md)
- [Panduan Integrasi Alat (Jira, GitHub, Slack, MCP)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/setup/integrations.md)
