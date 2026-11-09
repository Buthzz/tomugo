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

### Langkah 2: Buat Project / Stack Baru
1. Di bilah navigasi kiri, pilih menu **Projects** (atau **Stacks**).
2. Klik tombol **+ New Project** / **Add Stack**.
3. Pilih metode pembuatan: **From Git Repository** (GitOps).

### Langkah 3: Konfigurasi Sumber Repositori Git
Isi formulir integrasi Git sebagai berikut:
- **Project Name**: `tomugo` (atau `tomugo-backend`)
- **Repository URL**: `https://github.com/hexfjr/tomugo.git`
- **Branch**: `develop` (atau `main` untuk rilis produksi)
- **Compose Path**: `docker-compose.yml`

### Langkah 4: Masukkan Environment Variables (.env) di Arcane
Pada tab **Environment** / **Secrets** di Arcane, salin dan sesuaikan variabel lingkungan produksi (mengacu pada `.env.example` repositori):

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

# Google OAuth (Only Google Sign-In)
GOOGLE_CLIENT_ID=your-google-oauth-client-id.apps.googleusercontent.com

# Cloudflare R2 Storage (S3-Compatible Object Storage)
R2_ACCOUNT_ID=your-cloudflare-account-id
R2_ACCESS_KEY_ID=your-r2-access-key-id
R2_SECRET_ACCESS_KEY=your-r2-secret-access-key
R2_BUCKET_NAME=tomugo-storage
R2_ENDPOINT=https://your-cloudflare-account-id.r2.cloudflarestorage.com
R2_PUBLIC_URL=https://pub-xxxxxx.r2.dev
```

### Langkah 5: Eksekusi Deploy
1. Klik tombol **Deploy** / **Build and Start**.
2. Arcane akan:
   - Melakukan `git clone` atau `git pull` dari repositori Tomugo.
   - Mengunduh image `postgres:18-alpine` untuk basis data.
   - Menjalankan build image kontainer backend dari `backend/Dockerfile` multi-stage.
   - Menjalankan migrasi SQL otomatis pada database saat inisialisasi pertama via `/docker-entrypoint-initdb.d`.
   - Menjalankan health check kontainer.

---

## 4. Opsi Alternatif: Deploy via Host Server (Direct / Terminal)
Jika Arcane dikonfigurasi untuk memonitor folder lokal pada server (misal `/opt/stacks`):

```bash
# 1. Masuk ke server via SSH
ssh user@<IP_SERVER>

# 2. Masuk ke folder stacks Arcane
cd /opt/stacks

# 3. Clone atau pull repositori
git clone -b develop https://github.com/hexfjr/tomugo.git tomugo
cd tomugo

# 4. Buat file .env produksi dari template
cp .env.example .env
nano .env   # Masukkan kredensial dan password asli

# 5. Jalankan stack kontainer
docker compose up -d --build
```
Setelah dijalankan di host, kontainer akan otomatis muncul dan dapat dipantau di dashboard Arcane.

---

## 5. Verifikasi & Smoke Test Pasca-Deploy (TMG-107)

Lakukan pengujian cepat (*smoke test*) untuk memastikan kedua kontainer berjalan normal:

### 1. Cek Status di Dashboard Arcane
- **`tomugo_postgres`**: Status `healthy` / `running`.
- **`tomugo_backend`**: Status `running` (port `8080:8080`).

### 2. Cek Log Kontainer di Arcane
- Buka tab **Logs** pada `tomugo_postgres`: Pastikan skema tabel (`users`, `products`, dll.) berhasil dimigrasi tanpa error.
- Buka tab **Logs** pada `tomugo_backend`: Pastikan server Gin aktif (`Listening and serving HTTP on :8080`).

### 3. Uji Endpoint Publik via Browser / Terminal
- **Health Check**:
  ```bash
  curl -i http://<IP_SERVER_ATAU_DOMAIN>:8080/health
  ```
  *Respon yang diharapkan:* `HTTP/1.1 200 OK` dengan `"status": "ok"` dan `"database": "connected"`.

- **Dokumentasi API Scalar**:
  Buka di browser:
  ```
  http://<IP_SERVER_ATAU_DOMAIN>:8080/docs
  ```
  Halaman interaktif Scalar akan menampilkan seluruh kontrak endpoint OpenAPI 3.1 Tomugo.

---

## 6. Penyelesaian Tiket Jira
Setelah server terverifikasi:
1. Masuk ke tiket Jira [TMG-107](https://raflikhiyanuran.atlassian.net/browse/TMG-107).
2. Tambahkan komentar berisi URL publik endpoint `/health`, versi tag, dan hasil smoke test.
3. Transisikan tiket **TMG-107** ke **Done**.
