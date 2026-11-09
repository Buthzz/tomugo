# 🛡️ PANDUAN KEBENARAN TUNGGAL & ANTI-REGRESI FRONTEND TOMUGO
*(SINGLE SOURCE OF TRUTH — ANTI-HALUSINASI AGENT)*

> **PENTING UNTUK SELURUH AI AGENT & DEVELOPER:**
> Dokumen ini adalah **referensi mutlak tingkat tertinggi** untuk status arsitektur, antarmuka (UI), alur pengguna (UX), dan data mock frontend TOMUGO.
> **DILARANG MENGEMBALIKAN (REVERT) KODE KE VERSI LAMA SPRINT 1.** Bacalah dokumen ini sebelum membuat atau mengedit berkas apapun di folder `frontend/`.

---

## 1. Identitas Proyek & Otoritas

- **Nama Aplikasi**: TOMUGO (Toko Kelontong Madura On-the-Go)
- **Primary Codeowner Frontend**: **Zakaria Mujur Prasetyo (`@ZekkCode`)**
- **Pemilik Toko Resmi**: **Ibu Muttoyah (`Toko Muttoyah`)**
- **Warna Utama (Primary Brand)**: `#019FDE` (Biru TOMUGO)

---

## 2. Status Autentikasi & Login (TMG-18 / ADR-003) — ATURAN MUTLAK

Banyak agen AI mengalami halusinasi karena melihat sisa-sisa branch lama atau kode warisan di `develop`. Pahami tabel kebenaran mutlak berikut:

| Aspek Autentikasi | ❌ STATUS KUNO (DILARANG KERAS DIKEMBALIKAN!) | ✅ STATUS RESMI TERKINI (KONTRAK AKTIF) |
| :--- | :--- | :--- |
| **Metode Masuk** | Login Nomor HP / Ponsel | **HANYA DUA CARA MASUK:**<br>1. Masuk dengan Email (`owner@tomugo.com`, `buyer@tomugo.com`)<br>2. Masuk dengan Google (OAuth) |
| **Verifikasi OTP** | Kode OTP via SMS / WhatsApp | **TIDAK ADA OTP.** Alur OTP telah resmi dihapus permanen. |
| **Pendaftaran di Login** | Link "Belum punya akun? Daftar" / Form registrasi manual di halaman login | **TIDAK BOLEH ADA TOMBOL DAFTAR.** Halaman login khusus untuk masuk akun yang sudah ada atau onboarding Google baru. |
| **Pendaftaran Mandiri Google** | Bisa pilih peran Owner secara mandiri | **Akun Google baru OTOMATIS peran Pembeli (`UserRole.buyer`).** Owner (Muttoyah) dan Kasir tidak dapat didaftarkan mandiri. |
| **CTA Slide Terakhir Onboarding** | Tombol "Daftar" | Tombol **"Masuk"** (mengarahkan ke `LoginPage`). |
| **Logo Google** | Ikon generik atau teks saja | Logo resmi multicolor Google 4-warna (20–24 dp) pada latar putih berbingkai rapi. |

---

## 3. Spesifikasi UI/UX Halaman Masuk (`login_page.dart`)

Antarmuka halaman `LoginPage` dirancang dengan arsitektur **dua langkah interaktif (Two-Step Decision Flow)**:

```
[ CurvedWaveHeader + Logo TOMUGO ]
          ↓
Judul: "Selamat Datang!"
Deskripsi: "Pilih cara masuk ke akun TOMUGO"
          ↓
[ Opsi 1: Tombol "Masuk dengan Email" (ElevatedButton Primary #019FDE) ]
[ Divider: "atau" ]
[ Opsi 2: Tombol "Masuk dengan Google" (GoogleSignInButton Outline) ]
          ↓
(Jika pengguna menekan "Masuk dengan Email")
          ↓
Tampilan Berganti ke Formulir Email:
  • Bar navigasi atas: "Masuk dengan Email" + Tombol "Ganti cara"
  • Input: "Alamat Email" (`nama@email.com`)
  • Input: "Kata Sandi" (`••••••••`) + Tombol intip sandi (visibility toggle)
  • Teks link: "Lupa kata sandi?" -> Menampilkan AlertDialog resmi dukungan backend
  • Tombol Submit: "Masuk"
  • Divider "atau"
  • Tombol Sekunder "Masuk dengan Google" (tetap dapat diakses)
```

### Penanganan Status Autentikasi Google:
1. `AuthStatus.authenticated`: Pengguna lama masuk -> Navigasi otomatis sesuai peran (Owner Muttoyah ke `OwnerMainScreen`, Kasir ke POS, Pembeli ke `HomePage`).
2. `AuthStatus.profileIncomplete`: Akun Google baru -> Buka `CompleteProfilePage` (Email read-only, nama terisi otomatis dari Google, peran otomatis `Pembeli`, nomor HP via prefix `+62`, persetujuan S&K).
3. `AuthStatus.accountLinkRequired`: Email Google sudah terdaftar via email/password -> Buka `AccountLinkBottomSheet` untuk memasukkan password verifikasi penautan akun.
4. `AuthStatus.cancelled`: Pengguna membatalkan dialog Google -> Tetap di halaman login, hilangkan loading state, tampilkan banner info tanpa crash.
5. `AuthStatus.networkError`: Tampilkan banner umpan balik koneksi internet terganggu.
6. `AuthStatus.sessionExpired`: Tampilkan banner sesi Google telah berakhir dan minta masuk ulang.

---

## 4. Akun & Kredensial Uji Coba Resmi (Mock In-Memory)

Gunakan kredensial resmi berikut untuk pengujian dan evaluasi:

| Peran | Nama Pengguna | Email | Kata Sandi | Provider | Tujuan Halaman |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Pemilik Toko (Owner)** | Ibu Muttoyah | `owner@tomugo.com` | `password123` | Email/Password | `OwnerMainScreen(initialIndex: 0)` |
| **Pemilik Toko (Owner)** | Ibu Muttoyah | `muttoyah@gmail.com` | *(Google OAuth)* | Google Sign-In | `OwnerMainScreen(initialIndex: 0)` |
| **Pembeli (Buyer)** | Rina Pembeli | `buyer@tomugo.com` | `password123` | Email/Password | `HomePage()` |
| **Pembeli (Buyer)** | Rina Pembeli | `rina.pembeli@gmail.com`| *(Google OAuth)* | Google Sign-In | `HomePage()` |
| **Kasir (Cashier)** | Dewi Kasir | `kasir@tomugo.com` | `password123` | Email/Password | `OwnerMainScreen(initialIndex: 1)` |

> [!CAUTION]
> **JANGAN PERNAH MENGGANTI IDENTITAS OWNER:**
> Pemilik tunggal toko kelontong mitra TOMUGO adalah **Ibu Muttoyah (`Toko Muttoyah`)**. Jangan mengganti nama pemilik menjadi entitas fiktif lain.

---

## 5. Status Percabangan Git (Branch Map & Anti-Confusion)

Mengapa terkadang AI melihat kode lama?
- Branch `develop` (`650b474`) belum di-merge dengan branch fitur revisi TMG-18 dan TMG-23.
- **Jangan pernah menyalin file dari `develop` untuk menimpa pekerjaan di branch fitur!**

### Peta Branch:
- `feature/TMG-46-frontend-katalog-api`: **[BRANCH AKTIF INTEGRASI API KATALOG]** Berisi implementasi live API katalog pembeli `GET /api/v1/products`, safe mapping model, offline banner & error handling, serta 99/99 test cases lulus.
- `feature/TMG-18-revisi-auth-email-google`: Berisi implementasi final `LoginPage`, `GoogleSignInButton`, `CompleteProfilePage`, dan 16 test cases `login_page_test.dart`.
- `feature/TMG-23-foto-produk-owner`: Berisi foto produk asli katalog Owner.
- `feature/TMG-44-katalog-pembeli-ui`: Berisi foto produk asli katalog Pembeli.
- `feature/TMG-20-frontend-owner-ui`: Berisi antarmuka Kasir POS interaktif in-memory.
- `develop`: Branch integrasi bersama. Menunggu PR revisi digabungkan.

---

## 6. Standar Foto Produk & Katalog (TMG-44 & TMG-23)

1. **Prinsip Single Reference**:
   Foto produk untuk Katalog Pembeli dan Pengelolaan Barang Owner **wajib menggunakan sumber gambar yang sama** berdasarkan Product ID. Dilarang menduplikasi aset ke folder berbeda untuk peran yang berbeda.
2. **Penanganan Gambar (Fit)**:
   Gunakan `BoxFit.contain` pada tampilan detail atau kartu agar proporsi kemasan produk tidak terdistorsi atau terpotong.
3. **Fallback Placeholder**:
   Jika foto produk lokal/remote tidak tersedia atau rusak, sediakan container fallback elegan dengan ikon kemasan dan warna netral `AppColors.border`.

---

## 7. Quality Gates Wajib Sebelum Melaporkan Pekerjaan

Setiap perubahan kode di `frontend/tomugo_app` **wajib** lulus tiga gerbang kualitas tanpa pengecualian:

```bash
# 1. Pastikan seluruh berkas Dart terformat rapi sesuai style guide
dart format --output=none --set-exit-if-changed lib test

# 2. Pastikan compiler bersih dari segala error, warning, dan deprecation hint
flutter analyze

# 3. Pastikan 100% tes otomatis lulus (104/104 passed)
flutter test
```

Jika salah satu dari ketiga perintah di atas gagal, **perbaiki kodenya terlebih dahulu**. Jangan pernah mengabaikan kegagalan tes atau menghapus tes yang sudah ada tanpa izin dari Primary Codeowner (`@ZekkCode`).

---

## 8. Standar Navigasi Berbasis Peran & Profil V2 (TMG-20-15 / TMG-117)

Perubahan navigasi Owner dan Kasir V2 menyederhanakan tab navigasi bawah dan menegakkan pemisahan wewenang operasional:

| Peran | Jumlah Tab Bawah | Daftar Tab Resmi | Akses POS | Akses Pengaturan |
| :--- | :--- | :--- | :--- | :--- |
| **Owner / Pemilik** | **5 Tab** | `Ringkasan` (0), `Barang` (1), `Pesanan` (2), `Laporan` (3), `Profil` (4) | Via tombol shortcut **"Buka Kasir"** pada `OwnerSummaryPage` (dengan tombol kembali) | Ikon gear di sudut kanan atas header (`OwnerHeader`) |
| **Kasir / Cashier** | **3 Tab** | `Beranda` (0), `Kasir (POS)` (1), `Profil` (2) | Tab utama ke-2 (`Kasir (POS)`) | Tidak memiliki akses pengaturan administratif/toko |

### Aturan Baku Navigasi & Profil V2:
1. **Tidak Ada Tab Kasir di Navbar Owner**: Tab Kasir dihapus dari bottom navigation Owner. Owner membuka POS melalui kartu Ringkasan ("Buka Kasir") dan kembali via tombol back header.
2. **Pengaturan Berpindah ke Header**: Pengaturan toko & kasir diakses dari icon gear kanan atas pada `OwnerHeader` (hanya tampil untuk peran Pemilik/Owner).
3. **Katalog Kasir Bersih**: Tab Beranda Kasir menampilkan katalog barang (`Katalog Toko`) tanpa tombol "+ Tambah", tanpa tombol "Ubah/Hapus", dan tanpa harga modal/beli (`costPrice`).
4. **Halaman Profil Terpadu (`ProfilePage`)**:
   - Memadukan hierarki visual Alfagift yang bersih dengan identitas warna `#019FDE` TOMUGO.
   - Header kartu identitas toko/pengguna dengan role badge (`Pemilik Toko` / `Kasir`).
   - Kartu informasi akun pribadi (Nama, Email, Peran, Status).
   - Menu aksi & pengaturan operasional sesuai peran.
   - Tombol keluar aman dengan dialog konfirmasi (`AlertDialog`).
5. **Branch Fitur Aktif**: `feature/TMG-20-15-navigasi-owner-kasir`.
