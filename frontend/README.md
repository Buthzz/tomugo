# Panduan & Aturan Main Frontend TOMUGO (Toko Muttoyah Go - Flutter)

Dokumen ini adalah **pedoman resmi dan aturan main baku** untuk seluruh pengembangan antarmuka (frontend) aplikasi mobile TOMUGO berbasis Flutter.

> [!IMPORTANT]
> **DOKUMEN KEBENARAN TUNGGAL (ANTI-REGRESI & ANTI-HALUSINASI AGENT):**
> Untuk status arsitektur terkini, aturan login resmi (Google Sign-In + Email/Password, **DILARANG menggunakan OTP / Nomor HP / tombol Daftar di login**), identitas Pemilik Toko (Ibu Muttoyah), dan peta percabangan branch, wajib membaca:
> 👉 **[`FRONTEND_STATE_OF_TRUTH.md`](./FRONTEND_STATE_OF_TRUTH.md)** sebelum melakukan modifikasi berkas apapun.

---

## 1. Kepemilikan Kode (Code Ownership)

Sesuai berkas konvensi repository [`.github/CODEOWNERS`](../.github/CODEOWNERS):

| Peran                 | Akun GitHub         | Nama Anggota               | Tanggung Jawab Utama                                     |
| --------------------- | ------------------- | -------------------------- | -------------------------------------------------------- |
| **Primary Codeowner** | **`@ZekkCode`**     | **Zakaria Mujur Prasetyo** | **UI/UX Designer, Lead Frontend Engineer & QA Frontend** |
| Secondary Reviewer    | `@RafliKhiyanuranB` | Rafli Khiyanuran B         | Scrum Master & Secondary Frontend                        |

### Hak & Otoritas Codeowner (`@ZekkCode`):

1. **Otoritas Desain & UI/UX**: Seluruh tata letak, komponen visual, skema warna, tipografi, dan aset branding berada di bawah pengawasan langsung `@ZekkCode`.
2. **Review Wajib**: Setiap Pull Request (PR) yang menambahkan, mengubah, atau menghapus berkas di dalam:
   - `/frontend/`
   - `/frontend/tomugo_app/lib/presentation/`
   - `/frontend/tomugo_app/lib/core/theme/`
   - `/frontend/tomugo_app/test/`
   - `/docs/ui-ux/`
     **WAJIB menyertakan `@ZekkCode` sebagai reviewer dan mendapatkan approval** sebelum dapat digabungkan (_merge_).

---

## 2. Aturan Main Berkolaborasi (Rules of Engagement)

Bagi seluruh anggota tim pengembang (Backend Engineer, QA, Scrum Master, maupun kontributor lain), perhatikan aturan berikut saat berinteraksi dengan modul frontend:

### A. Larangan Keras (Strict Constraints)

- **DILARANG MERGE LANGSUNG KE `main`**: Branch `main` adalah branch produksi yang dilindungi. Semua pekerjaan fitur dan perbaikan bug wajib melalui branch `develop`.
- **DILARANG COMMIT LANGSUNG KE `develop`**: Tidak boleh melakukan push langsung (_direct push_) ke `develop`. Seluruh perubahan wajib diajukan melalui Pull Request.
- **DILARANG MENGGUNAKAN FRAME MOCKUP PONSEL SEBAGAI ASET UI**: Screenshot Figma atau mockup smartphone hanyalah referensi desain. Seluruh elemen antarmuka (background kubah, bukit lengkung, tombol, logo, kartu produk) wajib direkonstruksi menggunakan Flutter Widgets native.
- **DILARANG MENGUBAH WARNA ATAU TEMA TANPA PERSETUJUAN**: Warna resmi TOMUGO adalah `#019FDE` (Biru TOMUGO) dan palet turunannya yang telah dibakukan di `lib/core/theme/app_colors.dart`.

### B. Prosedur Jika Tim Backend Ingin Menghubungkan API ke Frontend

Jika tim Backend (Fajar / Syadat) ingin mengintegrasikan endpoint REST API Gin atau model DTO ke dalam Flutter:

1. Koordinasikan terlebih dahulu dengan `@ZekkCode` mengenai skema request, response JSON, dan state loading/error.
2. Buat branch baru dari branch `develop` terbaru dengan format:
   ```bash
   git switch develop
   git pull origin develop
   git switch -c feature/TMG-<id>-integrasi-api-<nama-fitur>
   ```
3. Implementasikan integrasi di lapisan data/service tanpa merusak struktur visual di `presentation/`.
4. Buka Pull Request ke branch **`develop`** dan tandai **`@ZekkCode`** sebagai reviewer utama.

---

## 3. Struktur Direktori & Arsitektur Frontend

Aplikasi Flutter TOMUGO berada pada direktori `frontend/tomugo_app` dengan struktur modular yang bersih:

```
frontend/
├── README.md                       # Pedoman & aturan main baku frontend (Dokumen ini)
├── CHANGELOG.md                    # Catatan perubahan berkala frontend
└── tomugo_app/
    ├── android/                    # Konfigurasi native Android & Adaptive Launcher Icons
    ├── assets/                     # Aset visual resmi TOMUGO
    │   ├── icons/                  # Ikon master launcher
    │   └── images/                 # Ilustrasi transparan & 120 foto produk .webp (products/)
    ├── lib/
    │   ├── core/
    │   │   ├── constants/          # Nilai konstanta aplikasi
    │   │   └── theme/              # Desain sistem: AppColors (#019FDE), AppTheme
    │   ├── data/
    │   │   └── models/             # Data model (ProductModel, CartItemModel, TransactionModel)
    │   ├── presentation/
    │   │   ├── controllers/        # In-memory controllers (ProductController, PosController)
    │   │   ├── pages/              # Halaman aplikasi per modul (splash, onboarding, auth, home, owner)
    │   │   └── widgets/            # Reusable components (AppButton, AppTextField, CurvedWaveHeader)
    │   └── main.dart               # Entry point aplikasi TOMUGO
    └── test/
        ├── integration/            # Pengujian alur integrasi aplikasi
        ├── unit/                   # Pengujian unit logic & regresi model produk
        └── widget/                 # Pengujian komponen antarmuka Flutter (Pembeli, Owner, Kasir, Auth)
```

> [!IMPORTANT]
> **Kebijakan Platform Khusus Android (Android-Only)**:
> Sesuai ruang lingkup proyek dan prinsip *lean mobile engineering*, aplikasi mobile TOMUGO dikembangkan **khusus untuk platform Android**. Seluruh direktori platform iOS (`ios/`) dan dependensi `cupertino_icons` ditiadakan untuk menjaga repositori dan bundle aplikasi tetap ramping, bebas dari artefak Xcode yang tidak terpakai, serta 100% konsisten mengadopsi standar *Material Design 3*.

---

## 4. Alur Percabangan & Pembuatan Pull Request

### Format Penamaan Branch Sesuai Tiket Jira

Setiap pekerjaan wajib memiliki tiket Jira di board TOMUGO (`https://raflikhiyanuran.atlassian.net`):

- **Fitur Baru**: `feature/TMG-<id>-<deskripsi-singkat>`
  *Contoh*: `feature/TMG-18-frontend-auth-ui` (Auth & Onboarding)
  *Contoh*: `feature/TMG-23-owner-product-ui` (Kelola Barang Owner)
  *Contoh*: `feature/TMG-23-foto-produk-owner` (Foto Produk Asli pada Kelola Barang Owner)
  *Contoh*: `feature/TMG-44-katalog-pembeli-ui` (Katalog Produk Pembeli & 120 Foto WebP)
  *Contoh*: `feature/TMG-20-frontend-owner-ui` (Simulasi Kasir POS & Usability)
- **Perbaikan Bug**: `fix/TMG-<id>-<deskripsi-singkat>`
  _Contoh_: `fix/TMG-18-perbaiki-validasi-password`

### Konvensi Commit Pesan (Conventional Commits)

- **Wajib menggunakan Bahasa Indonesia** dengan bentuk kata kerja imperatif aktif (tanpa imbuhan me- dan tanpa bentuk lampau).
- Wajib menyertakan kode tiket Jira terkait:
  * `feat(ui): perbarui branding logo dan app launcher icon tomugo (TMG-18)`
  * `feat(auth): buat tampilan entrance onboarding dan autentikasi (TMG-18)`
  * `feat(store): buat antarmuka kelola barang dan navigasi owner (TMG-23)`
  * `feat(ui): tambah foto produk asli webp pada katalog pembeli [TMG-44]`
  * `feat(store): tampilkan foto produk asli pada kelola barang owner [TMG-23]`
  * `feat(pos): implementasi transaksi kasir interaktif dan sinkronisasi stok in-memory (TMG-20, TMG-38)`
  * `feat(auth): selaraskan antarmuka login masuk dengan email dan google (TMG-18)`

### Checklist Wajib Sebelum Mengajukan Pull Request (Quality Gates)

Sebelum membuat PR ke `develop`, jalankan tiga pengujian wajib ini dari folder `frontend/tomugo_app`:

```bash
# 1. Pastikan seluruh format kode rapi sesuai standar Dart
dart format --output=none --set-exit-if-changed lib test

# 2. Pastikan tidak ada satupun warning atau error dari compiler
flutter analyze

# 3. Pastikan 100% tes lolos tanpa kegagalan (seluruh widget & unit tests lolos)
flutter test
```

---

## 5. Prosedur Penanganan Masalah Saat Testing di `develop`

Jika saat integrasi tim di branch `develop` ditemukan isu pada antarmuka frontend:

1. **Jangan panik dan jangan lakukan force commit langsung ke `develop`**.
2. Tarik kode `develop` terbaru ke branch lokal Anda:
   ```bash
   git switch develop
   git pull origin develop
   ```
3. Pindah ke branch fitur terkait atau buat branch perbaikan:
   ```bash
   git switch feature/TMG-20-frontend-owner-ui
   # atau
   git switch -c fix/TMG-20-<deskripsi-bug>
   ```
4. Lakukan perbaikan pada widget yang bermasalah, jalankan `flutter test` dan `flutter analyze`.
5. Commit dengan pesan jelas dan push ke remote.
6. Buat PR baru ke branch **`develop`** dengan reviewer `@ZekkCode` dan Scrum Master `@RafliKhiyanuranB`.

---

## 6. Catatan Perubahan (Changelog Frontend)

Seluruh riwayat penambahan fitur dan perubahan frontend dicatat terpusat di:
👉 **[`frontend/CHANGELOG.md`](./CHANGELOG.md)**

---

## 7. Kontak & Persetujuan

Untuk pertanyaan seputar aset desain, token warna, mockup Figma, dan standar UI/UX TOMUGO:

- **Lead Designer & Frontend**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Referensi Desain**: Direktori [`docs/ui-ux/`](../docs/ui-ux/) dan berkas `design-system.md`.

---

## 8. Proposal Kontrak API Autentikasi Google & Email (Untuk Tim Backend Go/Gin)

Sesuai hasil revisi autentikasi frontend (TMG-18), alur OTP konvensional telah dihapus dan digantikan dengan integrasi Google Sign-In & Email Password. Berikut spesifikasi antarmuka yang siap dikonsumsi frontend:

### A. `POST /api/v1/auth/login`

- **Request Body**:
  ```json
  {
    "email": "owner@tomugo.com",
    "password": "password123"
  }
  ```
- **Responses**:
  - `200 OK`: Mengembalikan access token, refresh token, dan data user.
  - `401 Unauthorized`: Pesan umum `"Alamat email atau kata sandi tidak sesuai"` (tanpa membocorkan eksistensi akun).

### B. `POST /api/v1/auth/google`

- **Request Body**:
  ```json
  {
    "id_token": "<google_id_token>"
  }
  ```
- **Responses Status Bisnis**:
  - `AUTHENTICATED` (200 OK): Akun sudah terdaftar dan profil lengkap -> langsung terbitkan token sesi.
  - `PROFILE_INCOMPLETE` (200 / 202): Akun Google valid tetapi profil TOMUGO belum lengkap -> kembalikan `onboarding_token` jangka pendek (berlaku 15 menit) dan profil parsial Google (`email`, `name`).
  - `ACCOUNT_LINK_REQUIRED` (409 Conflict): Email Google ini sudah terdaftar via email/password -> minta pembuktian kata sandi lama via alur `link-account`.
  - `AUTH_FAILED` (401 Unauthorized): Token Google tidak valid / kadaluarsa.

### C. `POST /api/v1/auth/complete-profile`

- **Headers**: `Authorization: Bearer <onboarding_token>`
- **Request Body**:
  ```json
  {
    "name": "Zakaria Mujur Prasetyo",
    "phone": "081234567890",
    "role": "owner",
    "agreed_to_terms": true
  }
  ```
- **Responses**:
  - `201 Created`: Profil berhasil disimpan, terbitkan full session token TOMUGO.

### D. `POST /api/v1/auth/link-account`

- **Request Body**:
  ```json
  {
    "email": "linkable@tomugo.com",
    "password": "password123",
    "id_token": "<google_id_token>"
  }
  ```
- **Responses**:
  - `200 OK`: Akun Google berhasil ditautkan ke akun eksisting.


---

## 9. Matriks Hak Akses Peran (Role-Based Access Control / RBAC)

Sesuai kriteria penerimaan sprint TMG-18 dan TMG-19, berikut matriks batasan hak akses frontend TOMUGO yang ditegakkan melalui RouteGuard:

| Fitur / Halaman | Pemilik (Owner) | Kasir (Cashier) | Pembeli (Buyer) | Catatan Keamanan / Privasi |
| :--- | :---: | :---: | :---: | :--- |
| **Ringkasan Omzet Toko** | ✅ Ya | ❌ Ditolak | ❌ Ditolak | Hanya untuk pemilik modal |
| **Laporan Penjualan & Laba** | ✅ Ya | ❌ Ditolak | ❌ Ditolak | Dilindungi RouteGuard |
| **Manajemen Akun Kasir** | ✅ Ya | ❌ Ditolak | ❌ Ditolak | Buat & nonaktifkan akun kasir |
| **Katalog Barang & Stok** | ✅ Ya | ✅ Ya | ❌ Ditolak | Kasir melayani pencarian barang |
| **Informasi Harga Beli (HPP)** | ✅ Ya | ❌ Disembunyikan | ❌ Disembunyikan | Rahasia dapur pemilik toko |
| **Point of Sale (POS Kasir)** | ✅ Ya | ✅ Ya | ❌ Ditolak | Transaksi kasir & cetak nota |
| **Katalog Belanja Pelanggan** | ✅ Ya | ❌ Ditolak | ✅ Ya | Beranda belanja pembeli |
| **Riwayat Pesanan Pribadi** | Sesuai kepemilikan | ❌ Ditolak | ✅ Ya | Terisolasi per pengguna |

> [!WARNING]
> **Penting Mengenai Penegakan Keamanan (Security Enforcement)**:
> Pemeriksaan akses di lapisan frontend (RouteGuard) semata-mata untuk kenyamanan pengalaman pengguna (UX). Tim Backend **wajib** menegakkan otorisasi berbasis klaim JWT / RBAC dan isolasi data kepemilikan pada seluruh endpoint REST API Gin.

---

## 10. Konsolidasi PR Tunggal & Ketergantungan Backend

- **Branch Integrasi Tunggal**: `fix/TMG-18-relokasi-mockup-login-settings` -> `develop` (mencakup revisi Auth/Guest `TMG-18`, Buyer UX Snackbar & Guided Tour, Upload Foto Produk Galeri `TMG-135`, dan Grafik Laporan Penjualan Owner).
- **Tiket Jira Belum Terbit**: Fitur *Role-Based Guided Tour* (`docs/ui-ux/specs-buyer-snackbar-and-guided-tour.md`) dan *Grafik Laporan Penjualan Owner* (`docs/ui-ux/specs-owner-sales-analytics.md`) belum memiliki nomor tiket `TMG-*` resmi dan perlu ditetapkan tim sebelum merge/rilis.
- **Ketergantungan Backend (`backend/` tidak disentuh di PR ini)**:
  1. **P0 Security Blocker**: `backend/internal/service/auth_service.go` masih mengizinkan token berawalan `mock-google-` tanpa pembatasan `APP_ENV` serta aturan role berbasis substring email.
  2. **Endpoint Agregasi Laporan**: `OwnerReportPage` saat ini menggabungkan `/transactions`, `/orders/store`, dan `/products` dengan batas paginasi klien (banner `Data parsial` ditampilkan otomatis jika tercapai) dan membutuhkan `GET /api/v1/reports/sales` di backend.
- **Laporan QA Konsolidasi**: Lihat [`docs/ui-ux/frontend-consolidation-qa-report.md`](../docs/ui-ux/frontend-consolidation-qa-report.md).
