# Tomugo (Toko Kelontong Modern)

Tomugo adalah aplikasi toko kelontong berbasis **Mobile App** (Flutter) dengan arsitektur backend terpusat berbasis **RESTful API** (Golang) dan **PostgreSQL**, dirancang untuk modernisasi operasional toko (kasir/POS, stok barang, dan pemesanan online).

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

### 1. Peran Utama
* **Rafli Khiyanuran B**: Scrum Master + Catatan Sprint
* **Aslih Maulana Syadat**: Product Owner + System Analyst
* **Zakaria Mujur Prasetyo**: UI/UX Designer + Frontend Engineer + QA Frontend
* **Muhammad Fajar Nugroho**: Backend Engineer + QA Backend
* **Semua Anggota Tim**: Dokumentasi & Video Iklan Proyek

### 2. Peran Pendukung (Second Role)
* **Frontend Secondary**: Rafli Khiyanuran B (membantu frontend Flutter)
* **Backend Secondary**: Aslih Maulana Syadat (membantu backend Golang)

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
- [Panduan Kontribusi & Aturan Kerja (CONTRIBUTING.md)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/CONTRIBUTING.md)
- [Gambaran Umum Sistem](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/architecture/system-overview.md)
- [Architecture Decision Records (ADR)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/architecture/adr.md)
- [Catatan Sprint 1](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/sprint/sprint-1.md)
- [Panduan Deployment Arcane & Docker (TMG-100, TMG-107)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/setup/deploy-arcane.md)
- [Panduan Integrasi Alat (Jira, GitHub, Slack, MCP)](file:///home/mfjrxn/Downloads/UTM/PPL/PROJECT/tomugo/docs/setup/integrations.md)
