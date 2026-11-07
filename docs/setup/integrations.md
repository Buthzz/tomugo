# Panduan Integrasi Alat Kolaborasi (Jira, GitHub, Slack, MCP)

Dokumen ini memuat konfigurasi integrasi resmi antara Jira Cloud, GitHub Actions, Slack, dan Antigravity MCP.

## Ringkasan Konfigurasi Resmi

| Layanan | Nilai Konfigurasi | Keterangan |
| --- | --- | --- |
| Jira Instance | `https://raflikhiyanuran.atlassian.net` | Domain Jira tim Tomugo |
| Jira Project Key | `TMG` | Kode prefix seluruh tiket |
| Jira Project Name | `TOMUGO` | Papan Scrum proyek |
| Jira Admin / PIC | `mfajarninforutm@gmail.com` | Email akun Atlassian |
| GitHub Repository | `https://github.com/Buthzz/tomugo` | Repositori kode utama |
| Status Board Jira | `To Do`, `In Progress`, `Done` | Kolom status alur kerja |

## 1. Integrasi GitHub ke Jira

Setiap branch yang dibuat wajib mencantumkan kode tiket:
`feature/TMG-<id>-<deskripsi>`

### GitHub Secrets yang Dibutuhkan untuk GitHub Actions
Tambahkan secret di **GitHub Repo > Settings > Secrets and variables > Actions**:

- `JIRA_BASE_URL`: `https://raflikhiyanuran.atlassian.net`
- `JIRA_USER_EMAIL`: `mfajarninforutm@gmail.com`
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
        "JIRA_USERNAME": "mfajarninforutm@gmail.com",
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

## 4. Integrasi Object Storage (Cloudflare R2 sebagai S3 Bucket)

Cloudflare R2 digunakan sebagai media storage S3-compatible untuk menampung gambar produk dan bukti transaksi.

### Variabel Lingkungan R2 (Backend `.env`)
```bash
R2_ACCOUNT_ID="<cloudflare_account_id>"
R2_ACCESS_KEY_ID="<cloudflare_r2_access_key>"
R2_SECRET_ACCESS_KEY="<cloudflare_r2_secret_key>"
R2_BUCKET_NAME="tomugo-storage"
R2_ENDPOINT="https://<cloudflare_account_id>.r2.cloudflarestorage.com"
R2_PUBLIC_URL="https://pub-xxxxxx.r2.dev"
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
