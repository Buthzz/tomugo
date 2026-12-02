# Panduan Integrasi Alat Kolaborasi (Jira, GitHub, Slack, MCP)

Dokumen ini memuat konfigurasi integrasi resmi antara Jira Cloud, GitHub Actions, Slack, dan Antigravity MCP.

## Ringkasan Konfigurasi Resmi

| Layanan | Nilai Konfigurasi | Keterangan |
| --- | --- | --- |
| Jira Instance | `https://raflikhiyanuran.atlassian.net` | Domain Jira tim Tomugo |
| Jira Project Key | `TMG` | Kode prefix seluruh tiket |
| Jira Project Name | `TOMUGO` | Papan Scrum proyek |
| Jira Admin / PIC | `dev@tomugo.com` | Email akun Atlassian |
| GitHub Repository | `https://github.com/Buthzz/tomugo` | Repositori kode utama |
| Status Board Jira | `To Do`, `In Progress`, `Done` | Kolom status alur kerja |

## 1. Integrasi GitHub ke Jira

Setiap branch yang dibuat wajib mencantumkan kode tiket:
`feature/TMG-<id>-<deskripsi>`

### GitHub Secrets yang Dibutuhkan untuk GitHub Actions
Tambahkan secret di **GitHub Repo > Settings > Secrets and variables > Actions**:

- `JIRA_BASE_URL`: `https://raflikhiyanuran.atlassian.net`
- `JIRA_USER_EMAIL`: *(Email akun Atlassian Anda)*
- `JIRA_API_TOKEN`: *(Token API Atlassian)*
- `SLACK_WEBHOOK_PR`: Webhook untuk kanal `#dev-prs`
- `SLACK_WEBHOOK_CI`: Webhook untuk kanal `#dev-alerts`
- `SLACK_WEBHOOK_DEPLOY`: Webhook untuk kanal `#dev-deploy`

## 2. Integrasi Antigravity Assistant ke Jira (MCP)

Antigravity terhubung ke Jira menggunakan server MCP `mcp-atlassian`.
Lokasi berkas konfigurasi lokal: `~/.gemini/config/mcp_config.json`

```json
{
  "mcpServers": {
    "jira": {
      "command": "uvx",
      "args": [
        "mcp-atlassian"
      ],
      "env": {
        "JIRA_URL": "https://raflikhiyanuran.atlassian.net",
        "JIRA_USERNAME": "your-jira-email@example.com",
        "JIRA_API_TOKEN": "<ATLASSIAN_API_TOKEN>",
        "JIRA_TOKEN": "<ATLASSIAN_API_TOKEN>"
      }
    }
  }
}
```

## 3. Alur Status Tiket Otomatis

1. **Memulai Pekerjaan**: Pindahkan tiket dari `To Do` ke `In Progress` di Jira.
2. **Pengerjaan & Commit**: Buat branch `feature/TMG-<id>-<deskripsi>`, kerjakan, dan commit dengan pesan `feat(scope): deskripsi (TMG-<id>)`.
3. **Pull Request**: Buka PR ke branch `develop`. GitHub Actions akan mengirim notifikasi ke Slack `#dev-prs`.
4. **Review & Merge**: Setelah PR di-approve dan CI berhasil, merge ke `develop`.
5. **Penyelesaian**: Pindahkan tiket ke kolom `Done` di Jira setelah verifikasi pengujian.

## 4. Integrasi Object Storage (Cloudflare R2 sebagai S3 Bucket) & Konversi WebP Otomatis

Cloudflare R2 digunakan sebagai media storage S3-compatible untuk menampung gambar profil user, logo toko, foto produk, dan bukti transaksi.

### Pipeline Konversi WebP Otomatis di Backend
Untuk memastikan performa aplikasi mobile tetap maksimal, ringan, dan cepat (menghemat bandwidth pengguna):
- Seluruh berkas gambar yang diunggah (`POST /api/v1/users/me/avatar`, `POST /api/v1/store/logo`, `POST /api/v1/products/upload`) **wajib dikonversi otomatis ke format `.webp`** menggunakan utilitas `imageutil.ConvertToWebP` (berbasis `cwebp -q 85`).
- Image Docker backend menyertakan dependensi sistem `libwebp-tools` pada base Alpine Linux.
- Jika pengguna mengunggah gambar dengan format PNG, JPEG, atau BMP, backend secara otomatis mengubahnya menjadi file WebP terkompresi sebelum dikirim ke Cloudflare R2 bucket.

### Integrasi Avatar Karakter DiceBear Notionists
Selain unggah langsung dari galeri atau kamera ponsel, TOMUGO menyediakan kurasi avatar visual Notionists yang dapat langsung dipilih:
- **Base URL DiceBear Notionists**: `https://api.dicebear.com/9.x/notionists/png?seed=<nama_karakter>`
- Karakter kurasi: `Fajar`, `Muttayah`, `Zakaria`, `Budi`, `Siti`, `Dewi`, `Alex`, `Sam`, `Charlie`, `Jordan`.

### Variabel Lingkungan R2 (Backend `.env`)
```bash
R2_ACCOUNT_ID="e2f5dd1d88ee4e696a9ecf75e007051d"
R2_ACCESS_KEY_ID="<cloudflare_r2_access_key>"
R2_SECRET_ACCESS_KEY="<cloudflare_r2_secret_key>"
R2_BUCKET_NAME="tomugo-storage"
R2_ENDPOINT="https://e2f5dd1d88ee4e696a9ecf75e007051d.r2.cloudflarestorage.com"
R2_PUBLIC_URL="https://r2-tomugo.zenx.my.id"
```

### Catatan Keamanan
- Seluruh kredensial R2 dikonfigurasi melalui environment variable di server dan `.env`.
- Jangan pernah melakukan commit berkas `.env` atau kunci API ke repositori GitHub.

## 5. Alat Pengujian REST API Resmi: Bruno (Menggantikan Postman)

Tim Tomugo menggunakan **Bruno** sebagai REST API Client resmi untuk pengujian interaktif endpoint backend, verifikasi kontrak API, dan debugging integrasi dengan Flutter.

### Mengapa Menggunakan Bruno?
- **Git-Native**: Seluruh request tersimpan sebagai file `.bru` di folder `docs/api/bruno/` dan ikut terlacak di Git (version-controlled).
- **Offline-First & Bebas Cloud Lock-In**: Tidak memerlukan pendaftaran akun cloud, data rahasia tidak dikirim ke pihak ketiga.
- **Dukungan Lingkungan**: Dilengkapi konfigurasi environment lokal dan server staging.

### Panduan Membuka Koleksi di Aplikasi Bruno:
1. Buka aplikasi **Bruno** (tersedia sebagai Flatpak `com.usebruno.Bruno` di sistem).
2. Klik tombol **Open Collection**.
3. Navigasikan ke direktori repositori: `docs/api/bruno`.
4. Pilih environment **Local** di pojok kanan atas aplikasi.
5. Koleksi siap digunakan untuk pengujian endpoint Health, Autentikasi Google, Profil User, dan CRUD Produk.

## 6. Dokumentasi API Interaktif: Scalar & OpenAPI 3.1 (Latest)

Dokumentasi API disajikan secara interaktif melalui antarmuka **Scalar**:
- **Scalar Docs URL**: `http://localhost:8080/docs` (atau `https://<host-server-uji>/docs`).
- **Prioritas Spesifikasi**: Menggunakan standar **OpenAPI 3.1** yang secara dinamis memprioritaskan berkas spesifikasi termutakhir (*latest openapi*) dari repositori.
- **Rute Ekspor Spesifikasi**: `GET /api/v1/openapi.yaml`, `GET /docs/openapi.yaml`, dan `GET /openapi.yaml`.

---

## 7. Integrasi Payment Gateway: Duitku (Mode Sandbox)

Untuk pemrosesan pembayaran online non-tunai (QRIS Dinamis, Virtual Account Bank, E-Wallet) pada pemesanan POS Kasir dan order pembeli, TOMUGO menggunakan **Duitku Payment Gateway (Sandbox)**.

### Konfigurasi Lingkungan (Backend `.env`)
```bash
# Payment Gateway (Duitku Sandbox Resmi)
DUITKU_MERCHANT_CODE="DS37759"
DUITKU_API_KEY="your-duitku-sandbox-api-key"
DUITKU_ENV="sandbox" # Nilai: sandbox | production
DUITKU_CALLBACK_URL="https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback"
```

### Karakteristik & Alur Integrasi:
1. **Duitku Sandbox Endpoint**: `https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry` (tanpa ekstensi `.php` sesuai spesifikasi API v2 Duitku).
2. **Kalkulasi Signature MD5**:
   Setiap permintaan transaksi dan verifikasi callback webhook menghitung hash:
   ```text
   signature = MD5(merchantCode + merchantOrderId + paymentAmount + apiKey)
   ```
3. **POS Cashier QRIS Interaktif**:
   - POS Kasir secara langsung melakukan permintaan invoice QRIS ke Gateway Duitku.
   - String EMVCo QRIS resmi (`qrString`) dirender secara native di aplikasi kasir menggunakan widget `QrImageView`.
   - Kasir dapat menekan tombol **"Cek Status Pembayaran (Duitku)"** untuk memverifikasi apakah pembeli telah menyelesaikan pembayaran sebelum mencetak struk.
4. **Notifikasi Webhook Server-to-Server**:
   Saat pembeli menyelesaikan pembayaran melalui QRIS atau Virtual Account, Duitku mengirim HTTP POST ke callback URL TOMUGO. Backend memverifikasi signature dan memperbarui status transaksi menjadi `paid`.

---

## 8. Integrasi Google Cloud OAuth 2.0 (Mobile & Web)

Aplikasi TOMUGO mengadopsi mekanisme *single-role RBAC* berbasis Google Sign-In eksklusif (*Only Google Sign-In*).

### Konfigurasi OAuth Client ID (Google Cloud Console):
- **Project Name**: `tomugo`
- **Android Client**:
  - **Client ID**: `592491258182-fugvvhcl90obphnsgf6q8q381mbb9ot1.apps.googleusercontent.com`
  - **Package Name**: `id.tomugo.app`
  - **SHA-1 Fingerprint (Developer 1 / Referensi)**: `5B:C3:B1:F0:D9:33:A4:5A:8B:33:67:07:53:8B:0B:08:1B:8F:AE:6B`
- **Web Application Client (untuk Backend Token Verification)**:
  - **Client ID**: `592491258182-ht6vi96lq2l5f6l3eim3d5f50228340m.apps.googleusercontent.com`
- **Standar Industri SHA-1 untuk Tim (2+ Developer Uji Debug & Produksi)**:
  - **Pendekatan Utama (Multi-Client SHA-1 di GCP — Direkomendasikan)**:
    1. Developer kedua menjalankan `cd frontend/tomugo_app/android && ./gradlew signingReport` (atau `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`) untuk menyalin `SHA1` lokalnya.
    2. Tambahkan **OAuth 2.0 Client ID (Android)** baru di Google Cloud Console (`APIs & Services -> Credentials`) dengan `Package name: id.tomugo.app` + `SHA-1` milik developer tersebut (Google Cloud mengizinkan banyak Android Client ID dengan package yang sama; semua tetap memakai `Web Client ID` yang sama untuk backend).
  - **Pendekatan Alternatif Debug (Shared Debug Keystore Lokal)**: `build.gradle.kts` mendukung override `TOMUGO_DEBUG_STORE_FILE` (atau file `android/app/debug.keystore` lokal yang sudah di-ignore Git) khusus untuk mode `debug` agar seluruh developer berbagi satu SHA-1 debug tanpa mengubah `~/.android/debug.keystore`.
  - **Rilis Produksi (Upload Keystore Terpisah)**: Rilis Play Store / produksi wajib memakai `android/key.properties` atau env `TOMUGO_UPLOAD_*` (tidak pernah di-commit ke Git) dan mendaftarkan SHA-1 **App Signing / Upload Keystore** tersebut di Google Cloud Console.
- **RBAC Redirection**:
  - Email Pemilik Toko (`OWNER_EMAILS=owner@example.com`): langsung diarahkan ke Dashboard Owner / Pemilik Toko.
  - Email Kasir Terdaftar: diarahkan ke Antarmuka POS Kasir.
  - Akun Baru / Belum Terdaftar: otomatis diarahkan ke alur pendaftaran Pembeli (*Buyer*).

---

## 9. Integrasi Layanan Ongkir & Pengiriman: Biteship (Sandbox / Mode Testing)

Untuk perhitungan ongkos kirim real-time dan pemesanan kurir pengantaran barang ke rumah pembeli, TOMUGO menggunakan **Biteship (Sandbox / Mode Testing)**.

### Konfigurasi Lingkungan (Backend `.env`)
```bash
# Shipping & Courier Aggregator (Biteship Testing Mode)
BITESHIP_API_KEY="biteship_test.your-biteship-test-api-key"
BITESHIP_ENV="sandbox" # Nilai: sandbox | production
BITESHIP_ORIGIN_POSTAL_CODE="69112" # Kode pos fisik toko kelontong
```

### Fitur Utama yang Disediakan Biteship:
1. **Cek Ongkos Kirim Real-Time (`POST /v1/rates/couriers`)**:
   Menghitung tarif ongkir multi-ekspedisi berdasarkan berat barang, koordinat/kode pos toko asal, dan alamat pembeli.
2. **Pilihan Kurir Lengkap**:
   - Kurir Instan & Same-day: GrabExpress, GoSend (cocok untuk barang sembako cepat rusak).
   - Kurir Reguler: J&T, SiCepat, Anteraja, JNE.
3. **Pemesanan Kurir & Pelacakan Resi Otomatis (`POST /v1/orders`)**:
   Menerbitkan nomor resi kurir dan menerima update pergerakan paket secara real-time via webhook Biteship `POST /api/v1/shipping/biteship/webhook`.

---

## 9. Akses Dosen Pengampu & Checklist Kolaborasi (TMG-141)

Sesuai instruksi Panduan Pelaksanaan Proyek Perangkat Lunak, dosen pengampu diberikan hak akses transparansi penuh terhadap seluruh artefak kolaborasi tim:

| Platform | Bentuk Akses Dosen | Status Keterbukaan |
| :--- | :--- | :--- |
| **GitHub** (`hexfjr/tomugo`) | Repositori publik dengan jejak commit, PR, review, dan CI/CD actions transparan | **Publik / Akses Penuh** |
| **Jira Cloud** (`raflikhiyanuran.atlassian.net`) | Project `TMG` dengan akses kolaborator/observer untuk pemantauan sprint | **Terkonfigurasi** |
| **Slack Workspace** | Undangan ke saluran utama koordinasi tim `#dev-alerts`, `#dev-prs`, `#chat-project` | **Terkonfigurasi** |

### Konfirmasi Parameter Proyek dengan Dosen:
1. **Ukuran Tim 4 Orang**: Disetujui (Rafli Khiyanuran B, Aslih Maulana Syadat, Zakaria Mujur Prasetyo, Muhammad Fajar Nugroho).
2. **Batas Pengumpulan Luaran**: Rilis kandidat Pekan 14 (28 November 2026), rilis final dan laporan lengkap Pekan 15 (5 Desember 2026).

