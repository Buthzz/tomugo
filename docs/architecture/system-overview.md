# Gambaran Umum Sistem TOMUGO (Toko Muttoyah Go)

Dokumen ini menjelaskan arsitektur sistem, komponen teknologi, pembagian peran tim, dan alat kerja yang digunakan dalam pengembangan aplikasi **TOMUGO (Toko Muttoyah Go)**.

- **Status Siklus Proyek**: **Sprint 1 & Sprint 2 TELAH SELESAI (100% Done & Closed)**
- **Versi**: 2.0.0
- **Tanggal Pembaruan**: 16 November 2026

---

## 1. Arsitektur Sistem

TOMUGO mengadopsi arsitektur **Client-Server terpusat** dengan aplikasi mobile Android sebagai antarmuka pengguna tunggal untuk seluruh peran (Pemilik, Kasir, Pembeli), berkomunikasi melalui RESTful API berbasis HTTPS dengan backend Go Fiber.

```mermaid
flowchart TD
    subgraph Client ["Client Layer (Mobile App)"]
        A["Flutter Android App\n(Pemilik / Kasir / Pembeli)"]
    end

    subgraph API ["Backend API Layer (Golang Fiber)"]
        B["API Gateway / Router (Fiber)\nhttps://api-tomugo.zenx.my.id"]
        C["Auth Service (Google OAuth & JWT)"]
        D["Product & Stock Service (Atomik & Rule-Based)"]
        E["Transaction & POS Service (Integer Rupiah)"]
        F["Order & Checkout Service (Ecommerce)"]
        G["Storage Service (S3 Client R2)"]
        H["Scalar API Docs Engine (/docs)"]
    end

    subgraph Data ["Data & Storage Layer"]
        I[("PostgreSQL v18\n(9 Tabel Relasional Terpusat)")]
        J[("Cloudflare R2 Bucket\nhttps://r2-tomugo.zenx.my.id")]
    end

    subgraph External ["External Services"]
        K["Payment Gateway: Duitku Sandbox\n(Webhook Notifikasi MD5, QRIS/VA)"]
        L["Google OAuth 2.0 Server\n(Verifikasi ID Token)"]
        M["Printer Thermal Bluetooth (ESC/POS)"]
    end

    A <-->|HTTPS REST API & Bearer JWT| B
    A -.->|Direct Print Bluetooth ESC/POS| M
    B --> C & D & E & F & G & H

    C & D & E & F <--> I
    G <-->|Upload / Fetch WebP Assets| J

    C -->|Verifikasi ID Token| L
    K -->|Webhook POST /api/v1/payments/duitku/callback| B
    F -->|Inquiry v2 Tagihan| K
```

---

## 2. Tech Stack Resmi

| Kategori | Teknologi | Deskripsi & Peran |
| :--- | :--- | :--- |
| **Frontend** | **Flutter** (Dart) | Aplikasi mobile Android (Android-Only, target APK & AAB). Menggunakan Clean Architecture & Provider/ChangeNotifier state management. |
| **Backend** | **Golang** (Fiber Framework) | RESTful API terpusat dengan arsitektur modular, routing cepat, dan performa tinggi. |
| **Database** | **PostgreSQL v18** | Basis data relasional ACID untuk integritas data toko, transaksi POS, dan pesanan online. Driver: `pgx/v5` (`pgxpool`). |
| **Autentikasi** | **Only Google OAuth** | Masuk sistem tunggal menggunakan Google Sign-In (verifikasi Google ID Token & terbitan JWT internal). Bebas kata sandi lokal (*passwordless*). |
| **Payment Gateway** | **Duitku** (Mode Sandbox) | Gerbang pembayaran resmi untuk memproses QRIS dinamis, Virtual Account bank, E-Wallet, dan verifikasi signature webhook MD5. |
| **S3 Storage Bucket** | **Cloudflare R2** | Object storage kompatibel S3 API (`https://r2-tomugo.zenx.my.id`) untuk menyimpan aset gambar produk terkompresi WebP dan logo toko tanpa biaya egress. |
| **Dokumentasi API** | **Scalar API Reference** | Dokumentasi interaktif visual modern di `/docs` dan `/scalar` yang membaca spesifikasi kontrak OpenAPI 3.1 (`docs/openapi.yaml`). |
| **API Client & QA** | **Bruno** | REST API Client git-native resmi (`docs/api/bruno/`) dengan format `.bru` standar Bru Markup Language untuk pengujian interaktif endpoint. |
| **Desain UI/UX** | **Figma** | Desain antarmuka, design system komponen (warna, tipografi), dan prototipe interaktif. |
| **QA (Quality Assurance)**| **Shift-Left QA Mandiri** | Kebijakan pengujian terdistribusi: developer backend menguji logika/API backend (unit & integration test Go), dan developer frontend menguji antarmuka/widget Flutter (178 test passed). |

---

## 3. Pembagian Peran Tim

### Peran Utama
1. **Rafli Khiyanuran B**: Scrum Master + Catatan Sprint
2. **Aslih Maulana Syadat**: Product Owner + System Analyst
3. **Zakaria Mujur Prasetyo**: UI/UX Designer + Frontend + QA
4. **Muhammad Fajar Nugroho**: Backend + QA
5. **Semua Anggota Tim**: Dokumentasi & Video Iklan Proyek

### Peran Second (Pendukung)
* **Frontend Secondary**: Rafli Khiyanuran B (membantu pengembangan antarmuka Flutter)
* **Backend Secondary**: Aslih Maulana Syadat (membantu pengembangan endpoint backend Golang)

---

## 4. Tools Kolaborasi & Manajemen Proyek

* **GitHub**: Repositori monorepo (`https://github.com/hexfjr/tomugo` & mirror `Buthzz/tomugo`), branch protection rules, code review, dan CI/CD automation via GitHub Actions.
* **Jira Cloud**: Scrum board proyek `TOMUGO` (Key: `TMG`), sprint backlog, pelacakan tiket per user story / subtask, dan integrasi dengan commit/PR.
* **Slack**: Notifikasi real-time dari GitHub Actions (PR alerts, CI status, deployment) dan kanal koordinasi tim.
