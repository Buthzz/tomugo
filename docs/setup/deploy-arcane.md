# Panduan Deployment Tomugo Backend & Database ke Arcane

Dokumen ini adalah panduan teknis bagi Backend Engineer (**Muhammad Fajar Nugroho**) untuk melakukan deployment kontainer backend Golang dan database PostgreSQL v18 ke platform manajemen Docker **Arcane** ([getarcane.app](https://getarcane.app)), memenuhi kriteria tugas **TMG-100** dan **TMG-107**.

---

## 1. Mengenal Arcane
**Arcane** adalah platform web UI open-source modern untuk orkestrasi dan manajemen Docker / Docker Compose (alternatif ringan untuk Portainer dan Dockge). Arcane mendukung alur GitOps: dapat langsung menarik kode dari repositori GitHub, membaca `docker-compose.yml`, membangun image Docker, dan mengelola kontainer serta variabel lingkungan secara terpusat melalui antarmuka web.

---

## 2. Prasyarat Deployment
1. Server VPS uji aktif dengan Docker & Arcane berjalan (akses web Arcane biasanya di `http://<IP_SERVER>:3552` atau domain HTTPS Arcane Anda).
2. Repositori GitHub: `https://github.com/hexfjr/tomugo.git`.
3. Branch target: `develop` (untuk verifikasi staging) atau `main` (untuk rilis `v0.1.0`).

---

## 3. Langkah-Langkah Deploy via Arcane Dashboard (Alur GitOps)

### Langkah 1: Buka Web Dashboard Arcane
Buka browser dan login ke dashboard Arcane server Anda:
```
http://<IP_VPS_ANDA>:3552
```

### Langkah 2: Tambahkan Git Sync Baru
1. Di bilah navigasi kiri, pilih menu **Projects** (atau **Git Sync**).
2. Klik tombol **Add Git Sync**.
3. Pada modal **Add Git Sync**, pastikan tab **Pull** aktif (*Configuration lives in the repository; Arcane pulls it in*).

### Langkah 3: Konfigurasi Field Modal "Add Git Sync"
Sesuaikan kolom formulir sebagai berikut:
- **Sync Name**: `tomugo-backend` (atau nama penanda bebas)
- **Target Type**: `Project`
- **Project**: `Create a new project` (atau sambungkan ke project tomugo yang sudah ada)
- **Git Repository**: Pilih repositori GitHub `hexfjr/tomugo` (atau `Buthzz/tomugo`)
- **Branch**: `main` (untuk versi rilis stabil `v0.1.0`) atau `develop`
- **Compose File Path**: `docker-compose.yml`
- **Auto Sync**: Aktifkan (ON), misalnya interval setiap `5` menit
- **Sync Files**: ⚠️ **WAJIB DIAKTIFKAN (TURN ON)**!
  > [!IMPORTANT]
  > Opsi **Sync Files** wajib aktif agar Arcane tidak hanya menarik berkas `docker-compose.yml`, tetapi juga menduplikasi folder `./backend` (konteks build Dockerfile) dan `./backend/internal/infrastructure/database/migrations` (skrip SQL migrasi PostgreSQL). Tanpa ini, build image backend akan gagal.
- **Pull Image After Sync**: Disarankan aktif (ON) agar base image PostgreSQL v18 dan Golang Alpine selalu diperbarui.
- **Redeploy After Sync**: Disarankan aktif (ON) agar kontainer otomatis direka ulang dengan image segar setiap kali ada commit/merge baru pada branch.

---

## 4. Konfigurasi Domain Publik (Reverse Proxy ke Port 8080)
Layanan backend Tomugo mengekspos port `8080:8080`. Untuk mengarahkan domain publik **`https://api-tomugo.zenx.my.id`**:
Arahkan reverse proxy (Nginx, Caddy, atau Cloudflare Tunnel) ke `http://127.0.0.1:8080`.

Contoh konfigurasi Nginx:
```nginx
server {
    server_name api-tomugo.zenx.my.id;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

---

## 5. Masukkan Environment Variables (.env) di Arcane
Pada tab **Environment** / **Secrets** di Arcane Project, salin dan sesuaikan variabel lingkungan produksi (mengacu pada `.env.example` repositori):

```env
# PostgreSQL v18 (digunakan oleh service postgres)
POSTGRES_USER=tomugo
POSTGRES_PASSWORD=GantiDenganPasswordAmanDB123!
POSTGRES_DB=tomugo_db

# Backend Gin (digunakan oleh service backend)
APP_ENV=production
APP_PORT=8080
APP_NAME=Tomugo API
GIN_MODE=release

# Koneksi Database (sesuaikan password dengan di atas)
DATABASE_URL=postgres://tomugo:GantiDenganPasswordAmanDB123!@postgres:5432/tomugo_db?sslmode=disable
DB_MAX_CONNS=25
DB_MIN_CONNS=5
DB_MAX_CONN_LIFETIME_MINUTES=30
DB_MAX_CONN_IDLE_TIME_MINUTES=5

# JWT Secret (Wajib minimal 32 karakter acak)
JWT_SECRET=tomugo-super-secret-jwt-key-production-32-chars-long
JWT_ACCESS_EXPIRES_MINUTES=60
JWT_REFRESH_EXPIRES_DAYS=30

# Google OAuth (Only Google Sign-In)
GOOGLE_CLIENT_ID=592491258182-ht6vi96lq2l5f6l3eim3d5f50228340m.apps.googleusercontent.com
GOOGLE_ANDROID_CLIENT_ID=592491258182-fugvvhcl90obphnsgf6q8q381mbb9ot1.apps.googleusercontent.com
OWNER_EMAILS=mfajarninforutm@gmail.com

# Cloudflare R2 Storage (S3-Compatible Object Storage with Auto-WebP Conversion)
R2_ACCOUNT_ID=e2f5dd1d88ee4e696a9ecf75e007051d
R2_ACCESS_KEY_ID=your-r2-access-key-id
R2_SECRET_ACCESS_KEY=your-r2-secret-access-key
R2_BUCKET_NAME=tomugo-storage
R2_ENDPOINT=https://e2f5dd1d88ee4e696a9ecf75e007051d.r2.cloudflarestorage.com
R2_PUBLIC_URL=https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev

# Payment Gateway (Duitku Sandbox - ADR-006)
DUITKU_MERCHANT_CODE=DS37759
DUITKU_API_KEY=c22e9c516bfd10f80a4cdf5178174f7c
DUITKU_ENV=sandbox
DUITKU_CALLBACK_URL=https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback

# Kurir & Logistik (Biteship Testing Mode)
BITESHIP_API_KEY=biteship_test.your-biteship-test-api-key
BITESHIP_ENV=sandbox
BITESHIP_ORIGIN_POSTAL_CODE=69112
```

> [!IMPORTANT]
> **Konfigurasi Dashboard Merchant Portal Duitku**:
> Pada menu **Proyek Saya -> Edit Proyek** di portal Duitku (Sandbox maupun Production):
> - **Nama Proyek**: `TOMUGO`
> - **Website Proyek**: `https://tomugo.zenx.my.id`
> - **Url Callback Proyek**: `https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback`
> *(Pastikan path endpoint `/api/v1/payments/duitku/callback` disertakan lengkap agar pengiriman webhook callback dari server Duitku tidak mengembalikan galat HTTP 404).*

---

## 6. Opsi Alternatif: Deploy via Host Server (Direct / Terminal)
Jika Arcane dikonfigurasi untuk memonitor folder lokal pada server (misal `/opt/stacks`):

```bash
# 1. Masuk ke server via SSH
ssh user@<IP_SERVER>

# 2. Masuk ke folder stacks Arcane
cd /opt/stacks

# 3. Clone atau pull repositori
git clone -b main https://github.com/hexfjr/tomugo.git tomugo
cd tomugo

# 4. Buat file .env produksi dari template
cp .env.example .env
nano .env   # Masukkan kredensial dan password asli

# 5. Jalankan stack kontainer
docker compose up -d --build
```
Setelah dijalankan di host, kontainer akan otomatis muncul dan dapat dipantau di dashboard Arcane.

---

## 7. Verifikasi & Smoke Test Pasca-Deploy (TMG-107)

Lakukan pengujian cepat (*smoke test*) untuk memastikan kedua kontainer berjalan normal:

### 1. Cek Status di Dashboard Arcane
- **`tomugo_postgres`**: Status `healthy` / `running`.
- **`tomugo_backend`**: Status `running` (port `8080:8080`).

### 2. Cek Log Kontainer di Arcane
- Buka tab **Logs** pada `tomugo_postgres`: Pastikan skema tabel (`users`, `products`, dll.) berhasil dimigrasi tanpa error.
- Buka tab **Logs** pada `tomugo_backend`: Pastikan server Gin aktif (`Listening and serving HTTP on :8080`).

### 3. Uji Endpoint Publik via Browser / Terminal
- **Health Check via Domain Publik**:
  ```bash
  curl -i https://api-tomugo.zenx.my.id/health
  ```
  *Respon yang diharapkan:* `HTTP/1.1 200 OK` dengan `"status": "ok"` dan `"database": "connected"`.

- **Dokumentasi API Scalar**:
  Buka di browser:
  ```
  https://api-tomugo.zenx.my.id/docs
  ```
  Halaman interaktif Scalar akan menampilkan seluruh kontrak endpoint OpenAPI 3.1 Tomugo.

- **Uji Katalog Produk**:
  ```bash
  curl -i https://api-tomugo.zenx.my.id/api/v1/products
  ```

---

## 8. Penyelesaian Tiket Jira
Setelah server terverifikasi:
1. Masuk ke tiket Jira [TMG-107](https://raflikhiyanuran.atlassian.net/browse/TMG-107).
2. Tambahkan komentar berisi URL publik endpoint `https://api-tomugo.zenx.my.id/health`, versi tag `v0.1.0`, dan hasil smoke test.
3. Transisikan tiket **TMG-107** ke **Done**.
