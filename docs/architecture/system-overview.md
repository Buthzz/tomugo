# Gambaran Umum Sistem Tomugo

Dokumen ini menjelaskan arsitektur sistem, komponen teknologi, pembagian peran tim, dan alat kerja yang digunakan dalam pengembangan aplikasi **Tomugo (Toko Kelontong Modern)**.

---

## 1. Arsitektur Sistem

Tomugo mengadopsi arsitektur **Client-Server terpusat** dengan aplikasi mobile sebagai antarmuka pengguna tunggal untuk seluruh peran (Owner, Kasir, Pembeli), berkomunikasi melalui RESTful API berbasis HTTPS dengan backend Go.

```mermaid
flowchart TD
    subgraph Client ["Client Layer (Mobile App)"]
        A["Flutter Android App\n(Owner / Kasir / Pembeli)"]
    end

    subgraph API ["Backend API Layer (Golang Gin)"]
        B["API Gateway / Router (Gin)"]
        C["Auth Service (JWT)"]
        D["Product & Stock Service"]
        E["Transaction & POS Service"]
        F["Order & Shipping Service"]
        G["Storage Service (S3 Client)"]
    end

    subgraph Data ["Data & Storage Layer"]
        H[("PostgreSQL v18\n(Basis Data Relasional)")]
        I[("Cloudflare R2\n(S3-Compatible Object Storage)")]
    end

    subgraph External ["External Services"]
        J["Payment Gateway: Duitku Sandbox\n(Webhook Notifikasi & QRIS/VA)"]
        K["Shipping Aggregator: Biteship Sandbox\n(Cek Ongkir & Pelacakan Kurir)"]
    end

    A -->|HTTPS / REST API| B
    B --> C
    B --> D
    B --> E
    B --> F
    B --> G

    C --> H
    D --> H
    E --> H
    F --> H
    G -->|Upload / Presigned URL / Fetch Assets| I

    J -->|Webhook POST /api/v1/payments/duitku/callback| B
    F -->|Cek Ongkir & Pesan Kurir /v1/rates| K
    K -->|Webhook Status Pengiriman /api/v1/shipping/biteship/webhook| B
```

---

## 2. Tech Stack Resmi

| Kategori | Teknologi | Deskripsi & Peran |
| :--- | :--- | :--- |
| **Frontend** | **Flutter** (Dart) | Aplikasi mobile Android (Android-Only, target APK & AAB). Menggunakan Clean Architecture & BLoC state management. |
| **Backend** | **Golang** (Gin Gonic) | RESTful API terpusat dengan arsitektur modular, routing cepat, dan performa tinggi. |
| **Database** | **PostgreSQL v18** | Basis data relasional ACID untuk integritas data toko, transaksi, dan stok. Driver: `pgx/v5`. |
| **Autentikasi** | **Only Google OAuth** | Masuk sistem tunggal menggunakan Google Sign-In (verifikasi Google ID Token & terbitan JWT internal). Tidak ada username/password konvensional. |
| **Payment Gateway** | **Duitku** (Sandbox / Prod) | Gerbang pembayaran resmi untuk memproses QRIS dinamis, Virtual Account bank, E-Wallet, dan verifikasi signature webhook MD5. |
| **Ongkir & Pengiriman** | **Biteship (Sandbox/Mode Testing)** | Agregator kurir logistik untuk kalkulasi ongkos kirim real-time (instant, same-day, reguler), pemesanan kurir, dan sinkronisasi tracking resi. |
| **S3 Storage Bucket** | **Cloudflare R2** | Object storage kompatibel S3 API untuk menyimpan aset gambar produk, bukti transaksi, dan file statis tanpa biaya egress bandwidth. |
| **Desain UI/UX** | **Figma** | Desain antarmuka, design system komponen (warna, tipografi), dan prototipe interaktif. |
| **API Client & QA** | **Bruno** | REST API Client git-native resmi (`docs/api/bruno/`) untuk pengujian interaktif endpoint tanpa cloud lock-in (menggantikan Postman). |
| **QA (Quality Assurance)**| **Balik ke devnya** | Kebijakan pengujian mandiri: developer backend menguji logika/API backend (unit & integration test Go), dan developer frontend menguji antarmuka/widget Flutter. |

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

* **GitHub**: Repositori monorepo (`https://github.com/Buthzz/tomugo`), branch protection rules, code review, dan CI/CD automation via GitHub Actions.
* **Jira Cloud**: Scrum board proyek `TOMUGO` (Key: `TMG`), sprint backlog, pelacakan tiket per user story / subtask, dan integrasi dengan commit/PR.
* **Slack**: Notifikasi real-time dari GitHub Actions (PR alerts, CI status, deployment) dan kanal koordinasi tim.
