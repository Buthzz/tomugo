# Catatan Sprint 2 Tomugo

Sprint 2 berfokus pada penyelesaian alur transaksi kasir (POS) dengan perhitungan otomatis total dan kembalian (TMG-38, TMG-39), manajemen stok dan mutasi barang otomatis berbasis transaksi atomik (TMG-35, TMG-33 / TMG-119), modul peringatan stok menipis dashboard Owner (TMG-36 / TMG-36, TMG-37), katalog online publik untuk pembeli (TMG-44 / TMG-44, TMG-45, TMG-46, TMG-47), serta penyelesaian riset dan spike integrasi payment gateway Duitku Sandbox (TMG-111).

- **Rentang Waktu**: 9 November 2026 – 14 November 2026 (Pekan 12)
- **Sprint Goal**: Mengimplementasikan alur kasir POS (perhitungan total & kembalian akurat integer Rupiah), manajemen dan pengurangan stok otomatis anti-negatif, peringatan dini stok menipis owner, katalog produk online pembeli, serta validasi spike payment gateway Duitku Sandbox.
- **Sprint Board ID**: 35 (TMG board) | **Sprint ID**: 43 (TOMUGO Sprint 2)
- **Scrum Master**: Rafli Khiyanuran B
- **Product Owner & System Analyst**: Aslih Maulana Syadat
- **Backend & QA Lead**: Muhammad Fajar Nugroho
- **UI/UX & Frontend Lead**: Zakaria Mujur Prasetyo (Jek)

---

## 🛠️ Keputusan Arsitektur & Aturan Rekayasa Perangkat Lunak (Sprint 2)
1. **Perhitungan Finansial Integer Rupiah (TMG-38, TMG-39)**:
   - Seluruh kalkulasi harga barang, subtotal, total belanja, uang diterima, dan kembalian kasir menggunakan tipe bilangan bulat (`int64` / integer Rupiah).
   - Menghindari penggunaan tipe `float` untuk mencegah kesalahan presisi desimal (*rounding error*) pada transaksi kasir.
2. **Atomisitas Pengurangan Stok & Anti-Negatif (TMG-35, TMG-33 / TMG-119)**:
   - Pemotongan kuantitas stok produk dilakukan secara atomik dalam satu blok transaksi database PostgreSQL (`UPDATE products SET stock = stock - $1 WHERE id = $2 AND stock >= $1`).
   - Riwayat mutasi keluar (`type = 'out'`, `reference_type = 'pos_transaction'`) dicatat secara otomatis dalam transaksi yang sama.
   - Jika stok tidak mencukupi, transaksi dibatalkan (*rollback*) dengan pesan galat ramah dalam Bahasa Indonesia (`INSUFFICIENT_STOCK`).
3. **Peringatan Dini Stok Menipis Rule-Based (TMG-36 / TMG-36, TMG-37)**:
   - Menggunakan evaluasi komputasional berbasis aturan (*rule-based*) `stock <= min_stock`.
   - Mengembalikan ringkasan status (`total_low_stock`, `total_out_of_stock`, `total_alerts`) serta kuantitas defisit stok untuk restock Owner.
4. **Katalog Produk Publik (TMG-44 / TMG-45)**:
   - Endpoint `/api/v1/catalog` dapat diakses secara publik tanpa token autentikasi.
   - Menjaga kerahasiaan data toko dengan tidak mengekspos harga beli (`buy_price`) dan ambang batas internal (`min_stock`) kepada publik.
5. **Keputusan Spike Payment Gateway Sandbox (TMG-111 / ADR-006)**:
   - Memilih Duitku Sandbox untuk pembayaran daring (QRIS dinamis, Virtual Account, E-Wallet).
   - Seluruh dokumentasi teknis, koleksi Bruno, dan arsitektur disinkronkan secara konsisten.

---

## 📋 Matriks Status Tiket Sprint 2

| Kode Tiket | Tipe | Judul Pekerjaan | PIC (Assignee) | Status Jira | Bukti Verifikasi / PR |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TMG-32** | Story | [TMG-35, TMG-33] Stok barang tercatat dan berkurang otomatis | Muhammad Fajar Nugroho | **In Progress** | PR #45, #46, #54, #55 |
| **TMG-33** | Subtask | Implementasi Backend/API - Manajemen Stok | Muhammad Fajar Nugroho | **Done** | PR #55 (`stock_handler.go`, `stock_service.go`) |
| **TMG-35** | Subtask | Unit & Integration Testing - Manajemen Stok | Zakaria Mujur Prasetyo | **Done** | PR #45, #46 (`stock_test.go`, Bruno Stock) |
| **TMG-36** | Story | [TMG-36] Owner mendapat peringatan saat stok hampir habis | Aslih Maulana Syadat | **In Progress** | PR #54 |
| **TMG-37** | Subtask | Implementasi & Unit Testing - Peringatan Stok Menipis | Aslih Maulana Syadat | **Done** | PR #54 (`low_stock_alert_test.go`) |
| **TMG-38** | Story | [TMG-38, TMG-39] Kasir dapat bertransaksi dengan total & kembalian | Muhammad Fajar Nugroho | **In Progress** | PR #49, #55 |
| **TMG-39** | Subtask | Implementasi Backend/API - Transaksi Kasir (POS) & Kembalian | Muhammad Fajar Nugroho | **Done** | PR #55 (`transaction_handler.go`, `transaction_service.go`) |
| **TMG-40** | Subtask | Implementasi Frontend - Transaksi Kasir (POS) & Kembalian | Zakaria Mujur Prasetyo | **Done** | PR #49 (`pos_cashier_page.dart`) |
| **TMG-41** | Subtask | Unit & Integration Testing - Transaksi Kasir (POS) & Kembalian | Muhammad Fajar Nugroho | **Done** | PR #55 (`transaction_pos_test.go`, 14 tests pass) |
| **TMG-44** | Story | [TMG-44] Pembeli dapat melihat harga dan ketersediaan barang | Zakaria Mujur Prasetyo | **Done** | PR #47, #50, #53 |
| **TMG-45** | Subtask | Implementasi Backend/API - Katalog Produk Online | Aslih Maulana Syadat | **Done** | PR #53 (`/api/v1/catalog`) |
| **TMG-46** | Subtask | Implementasi Frontend - Katalog Produk Online | Zakaria Mujur Prasetyo | **Done** | PR #50 (`product_repository_impl.dart`) |
| **TMG-47** | Subtask | Unit & Integration Testing - Katalog Produk Online | Muhammad Fajar Nugroho | **Done** | PR #53 (`catalog_test.go`, 551 baris uji) |
| **TMG-111** | Task | [Spike] Pilih API pembayaran sandbox + akun sandbox | Aslih Maulana Syadat | **Done** | PR #51, #52 (Duitku Sandbox ADR-006) |
| **TMG-113** | Task | Konfirmasi asumsi dan pertanyaan terbuka ke pemilik toko | Aslih Maulana Syadat | **Done** | PR #50 (SRS Appendix C) |
| **TMG-117** | Task | Figma: komponen dasar, layar kasir/nota, stok, dan katalog | Zakaria Mujur Prasetyo | **Done** | Desain Sistem Figma v2 |
| **TMG-119** | Task | Transaksi atomik stok: cegah stok negatif + uji konkurensi | Muhammad Fajar Nugroho | **Done** | PR #55 (`stock_test.go`, `stock_repo.go`) |
| **TMG-139** | Task | [Keputusan] Target platform: Android-only (APK/AAB) | Zakaria Mujur Prasetyo | **Done** | Keputusan terekam di SRS Bab 2.4 |
| **TMG-140** | Task | [Keputusan] Google OAuth vs TMG-19 manual | Muhammad Fajar Nugroho | **Done** | SRS v1.2.0 Appendix C #1 |
| **TMG-122** | Task | [Evaluasi & Rilis] Sprint 2: QA regresi, review, deploy prod | Muhammad Fajar Nugroho | **In Progress** | Jadwal Sabtu 14 Nov 2026 |
| **TMG-127** | Subtask | QA regresi UI end-to-end di server uji (Sprint 2) | Muhammad Fajar Nugroho | **In Progress** | Persiapan evaluasi Sabtu |

---

## 🧪 Hasil Quality Gates (Sprint 2)
1. **Backend Go Quality Gates**:
   - `go test -count=1 ./...` $\rightarrow$ **100% Passed** (`test/unit`, `test/integration`, `test/e2e`).
   - `go vet ./...` $\rightarrow$ **0 Issues**.
2. **Frontend Flutter Quality Gates**:
   - `dart format --output=none --set-exit-if-changed lib test` $\rightarrow$ **118 files formatted (0 changed)**.
   - `flutter analyze` $\rightarrow$ **No issues found (0 issues)**.
   - `flutter test` $\rightarrow$ **142/142 tests passed (100% Passed)**.
3. **Local Docker & OCI Container**:
   - Container Image: `localhost/tomugo-backend:test` (Alpine Linux runtime).
   - Server Health Check: HTTP 200 OK (`http://localhost:8888/health`).
   - PostgreSQL v18 Integration Test: Live database transaction & constraints passed.
4. **Security & Secrets Audit**:
   - Total secrets / credentials / tokens committed: **0 issues found**.
   - Aturan `.gitignore` tervalidasi ketat terhadap seluruh file environment dan kunci privat.

---

## 🎯 Notula Sprint Planning (Pekan 12 - 9 Nov 2026)
- **Fokus Utama**: Mengintegrasikan modul kasir POS (perhitungan total belanja & kembalian), manajemen stok atomik, peringatan dini restock, katalog online publik, dan spike payment gateway Duitku Sandbox.
- **Kapasitas Tim**: 4 pengembang (Rafli, Syadat, Zakaria, Fajar) masing-masing 20 jam kerja per sprint.
- **Kesepakatan Teknis**: Seluruh kalkulasi finansial di kasir dan basis data menggunakan integer Rupiah (`int64`), tidak menggunakan tipe float desimal. Pengurangan stok dibungkus transaksi database ACID.

---

## 🔍 Notula Sprint Review & Demo (Pekan 12 - 14 Nov 2026)
- **Peserta**: Seluruh anggota tim pengembang dan perwakilan mitra toko.
- **Fitur yang Didemokan**:
  1. *Transaksi Kasir POS*: Pemilihan barang, kalkulasi total dan kembalian instan, penolakan otomatis uang kurang, dan pencetakan nota digital/fisik (`ReceiptDialog` resmi TOKO MUTTOYAH).
  2. *Manajemen & Mutasi Stok*: Restock barang masuk, pemotongan stok otomatis saat penjualan kasir, dan penolakan overselling/stok negatif.
  3. *Peringatan Stok Menipis*: Tampilan banner peringatan dan ringkasan defisit barang di dashboard Owner.
  4. *Katalog Publik*: Etalase produk pembeli daring tanpa login tanpa membocorkan harga modal.
- **Umpan Balik Pemilik Toko**: Sangat puas dengan kecepatan perhitungan kasir dan kemudahan membaca struk nota. Alur kasir dinyatakan siap operasional.
- **Status Penerimaan**: 100% User Stories Sprint 2 diterima (*Accepted*).

---

## 🔄 Notula Sprint Retrospective (Pekan 12 - 14 Nov 2026)
- **What Went Well (Yang Berjalan Baik)**:
  - Kebijakan Shift-Left QA berjalan optimal: seluruh unit test dan integrasi lolos hijau sebelum PR diajukan.
  - Implementasi integer Rupiah terbukti mengeliminasi potensi bug desimal pada kembalian kasir.
  - CI/CD GitHub Actions berjalan stabil dan cepat (~1-2 menit per commit).
- **What Could Be Improved (Yang Perlu Ditingkatkan)**:
  - Koordinasi sinkronisasi model data antara frontend dan backend contract-first perlu dimulai lebih awal di hari Senin.
- **Action Items untuk Sprint 3**:
  1. Melanjutkan pemesanan online pembeli (`orders`), keranjang belanja (`cart`), dan integrasi webhook Duitku.
  2. Menjaga standar 100% pass pada seluruh test suite backend dan frontend.

