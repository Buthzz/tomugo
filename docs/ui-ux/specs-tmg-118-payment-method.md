# Spesifikasi Desain UI/UX: Pemilihan Metode Pembayaran & Status Transaksi (TMG-118)
*(Figma Mobile-First Design Specification & Handoff for SRS Bab 3.1 & Bab 3.2.4)*

- **Tiket Jira Utama**: `TMG-118` (Desain Figma Pemesanan Online, Checkout, Status & Pengantaran - Sprint 3)
- **Tiket Terkait**:
  - `TMG-54`: [TMG-54] Pembeli dapat memesan melalui keranjang dan checkout
  - `TMG-56`: Implementasi Frontend Keranjang & Checkout
  - `TMG-111` / `ADR-006`: Spike & Pemilihan Payment Gateway Sandbox (Duitku)
  - `TMG-64` / `TMG-120`: Integrasi REST API Payment Gateway & Webhook Verification
- **Desainer / Lead Frontend**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Tautan Berkas Master Figma**: [HAJJAH MUTTOYAH UMKM (Figma Dev Mode)](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM) — `05 | Pemesanan Online`
- **Target Platform**: Android Mobile (Baseline: 393 × 852 dp, Material Design 3)
- **Tujuan Dokumen**: Panduan resmi antarmuka visual mobile untuk alur pemilihan pembayaran, instruksi bayar, dan transisi status transaksi untuk **SRS Bab 3.1 (User Interfaces)** dan **SRS Bab 3.2.4 (Payment Gateway Interfaces)**.

---

## 1. Fondasi Sistem Desain & Aturan Visual (Design Rules)

### 1.1. Aturan Transformasi Referensi
Berdasarkan screenshot referensi `frontend/refrence_alfagift/3.png`:
1. **Warna Dominan**: Dilarang menggunakan warna merah atau oranye referensi Alfagift. Seluruh antarmuka menggunakan **Biru TOMUGO `#019FDE`** sebagai warna utama dan sky blue `#00B6FF` sebagai aksen interaktif.
2. **Pembersihan Bloatware & Poin Loyalitas**: Menghilangkan field *A-Poin*, banner promo komersial, dan opsi pembiayaan pihak ketiga yang tidak relevan bagi UMKM (misal: *GoPay Later*, *Aladin Bank*).
3. **Kerahasiaan Data & Nilai Netral**: Tidak menggunakan nomor pesanan contoh dari screenshot (`O-261110-AGDLPRB`) atau nama pribadi. Menggunakan format standar TOMUGO: `ORD-YYYYMMDD-XXXXXX`.
4. **Metode Pembayaran Sesuai Rencana Resmi (ADR-006)**:
   - **QRIS Dinamis (Duitku Sandbox)**: Mendukung seluruh mobile banking & e-wallet berstandar QRIS nasional.
   - **Transfer Bank (Virtual Account)**: BCA, Mandiri, BRI, BNI, Permata via Duitku.
   - **Bayar Tunai di Tempat (COD)**: Ditampilkan sebagai varian dinonaktifkan / "Belum Tersedia" karena belum didukung pada kontrak aktif Sprint 3.
5. **Integritas Status Transaksi**: Status pembayaran tidak boleh ditentukan oleh aksi klik tombol semata. Status "Berhasil" hanya boleh ditampilkan jika server/backend mengonfirmasi penerimaan webhook resmi (`statusCode == '00'`).

### 1.2. Token Warna & Status Transaksi

| Token Desain | Nilai Hex | Peran Antarmuka |
| :--- | :--- | :--- |
| `AppColors.primary` | `#019FDE` | Warna brand utama TOMUGO, AppBar, border kartu terpilih, tombol CTA utama |
| `AppColors.primarySurface`| `#F0F9FD` | Latar kartu metode terpilih, wadah QRIS, background info tagihan |
| `AppColors.primaryBorder` | `#BAE6FD` | Garis tepi kartu terpilih dan container instruksi |
| `AppColors.surface` | `#FFFFFF` | Latar kartu metode tidak terpilih, bottom bar, modal dialog |
| `AppColors.scaffoldBackground` | `#F8FAFC` | Slate 50 latar belakang layar |
| `AppColors.textPrimary` | `#0F172A` | Judul metode, nominal tagihan, nomor VA (Slate 900) |
| `AppColors.textSecondary` | `#475569` | Deskripsi metode pembayaran, teks bantuan (Slate 600) |
| `AppColors.textMuted` | `#94A3B8` | Subtitle metode tidak aktif, garis divider (Slate 400) |
| `AppColors.border` | `#E2E8F0` | Garis pembatas kartu netral (Slate 200) |
| `AppColors.statusPendingBg`| `#FFF7ED` | Latar badge "Menunggu Pembayaran" (Orange 50) |
| `AppColors.statusPendingText`|`#C2410C` | Teks badge "Menunggu Pembayaran" (Orange 700) |
| `AppColors.statusSuccessBg`| `#DCFCE7` | Latar status "Pembayaran Berhasil" (Green 100) |
| `AppColors.statusSuccessText`|`#16A34A`| Teks status "Pembayaran Berhasil" (Green 600) |
| `AppColors.statusFailedBg` | `#FEE2E2` | Latar status "Pembayaran Gagal" (Red 100) |
| `AppColors.statusFailedText`| `#DC2626` | Teks status "Pembayaran Gagal" (Red 600) |

---

## 2. Diagram Alur Prototipe Pembayaran (Prototype Flow)

```mermaid
flowchart TD
    Checkout["05-04: Ringkasan Checkout\n(CheckoutPage)"] -->|Klik 'Pilih Metode Pembayaran'| F01["Frame 01: Pilih Metode Pembayaran\n(QRIS, VA Bank, COD Disabled)"]
    
    F01 -->|Pilih QRIS & Simpan| Checkout
    F01 -->|Pilih VA Bank & Simpan| Checkout
    
    Checkout -->|Klik 'Buat Pesanan'| F04A["Frame 04: Status Awal\n'Menunggu Pembayaran'"]
    
    F04A -->|Buka Instruksi QRIS| F02["Frame 02: Instruksi QRIS\n(QR Code + Panduan Scan)"]
    F04A -->|Buka Instruksi VA| F03["Frame 03: Instruksi Virtual Account\n(Nomor VA + Salin + Panduan Bank)"]
    
    F02 -->|Klik 'Cek Status'| F04B["Frame 04B: Sedang Diverifikasi\n(Polling Server / In-Flight)"]
    F03 -->|Klik 'Cek Status'| F04B
    
    F04B -->|Webhook Lunas (00)| F05A["Frame 05A: Pembayaran Berhasil!\n(Confirmed by Server)"]
    F04B -->|Batas Waktu Habis| F05C["Frame 05C: Pembayaran Kedaluwarsa\n(Expired State)"]
    F04B -->|Dibatalkan / Tolak| F05B["Frame 05B: Pembayaran Gagal\n(Retry Flow)"]
```

---

## 3. Spesifikasi Rinci 5 Frame Wajib

### 3.1. Frame 01: Pilih Metode Pembayaran (`Payment Method Selection`)
- **Tujuan**: Memungkinkan pembeli memilih metode bayar yang didukung TOMUGO dengan informasi jelas dan radio selection kartu.
- **Baseline Viewport**: 393 × 852 dp.
- **Struktur Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded` (`#0F172A`).
     - Judul: `"Metode Pembayaran"` (TitleMedium 18 sp).
  2. **Ringkasan Tagihan (Order Summary Banner)**:
     - Container: border 1 dp `#BAE6FD`, latar `#F0F9FD`, radius 12 dp, padding 12x16 dp, margin 16 dp horizontal.
     - Row 1: `"Total Pembayaran"` (Medium 13 sp, `#64748B`) $\rightarrow$ `"Rp38.500"` (Bold 16 sp, `#019FDE`).
     - Row 2: `"Pesanan"` $\rightarrow$ `"2 Barang • Kurir Toko (Desa Kamal)"` (Regular 12 sp, `#475569`).
  3. **Daftar Pilihan Metode (Radio Card List)**:
     - **Kartu 1: QRIS Dinamis (Terpilih Default)**:
       - Container: border 2 dp `#019FDE`, latar `#F0F9FD`, radius 16 dp, padding 16 dp.
       - Row atas:
         - Ikon wadah: Lingkaran 40 dp `#E0F2FE` dengan ikon `Icons.qr_code_2_rounded` (24 dp, `#019FDE`).
         - Judul: `"QRIS Dinamis"` (Bold 15 sp, `#0F172A`) + Lencana `[ Rekomendasi ]` (`#0284C7` pada `#E0F2FE`).
         - Radio button: Terpilih (lingkaran luar `#019FDE`, titik dalam `#019FDE`).
       - Teks penjelasan: *"Scan instan menggunakan BCA Mobile, Livin' Mandiri, BRImo, BNI, GoPay, OVO, DANA, ShopeePay. Tanpa biaya admin tambahan."* (Regular 12 sp, `#475569`, line-height 1.4).
     - **Kartu 2: Transfer Bank (Virtual Account)**:
       - Container: border 1 dp `#E2E8F0`, latar `#FFFFFF`, radius 16 dp, padding 16 dp.
       - Row atas:
         - Ikon wadah: Lingkaran 40 dp `#F1F5F9` dengan ikon `Icons.account_balance_outlined` (22 dp, `#334155`).
         - Judul: `"Virtual Account Bank"` (SemiBold 14.5 sp, `#0F172A`) + Lencana `[ Otomatis ]` (`#16A34A` pada `#DCFCE7`).
         - Radio button: Tidak terpilih (lingkaran abu-abu `#CBD5E1`).
       - Teks penjelasan: *"Verifikasi pembayaran otomatis tanpa perlu unggah bukti transfer. Mendukung BCA, Mandiri, BRI, BNI, Permata."* (Regular 12 sp, `#64748B`).
     - **Kartu 3: Bayar Tunai di Tempat (COD) — Nonaktif**:
       - Container: border 1 dp dashed `#CBD5E1`, latar `#F8FAFC`, radius 16 dp, padding 16 dp, opacity 0.6.
       - Row atas:
         - Ikon: `Icons.payments_outlined` (22 dp, `#94A3B8`).
         - Judul: `"Bayar di Tempat (COD)"` (Medium 14 sp, `#64748B`) + Lencana `[ Segera Hadir ]` (`#64748B` pada `#E2E8F0`).
         - Radio button: Dinonaktifkan (disabled).
       - Teks penjelasan: *"Layanan bayar tunai saat pengantaran sedang disiapkan untuk rute kurir toko."* (Regular 12 sp, `#94A3B8`).
  4. **Sticky Bottom CTA (SafeArea)**:
     - Row:
       - Kolom kiri: Label `"Total Tagihan"` + Nominal `"Rp38.500"` (Bold 16 sp, `#019FDE`).
       - Tombol kanan: `[ Pilih Metode Ini ]` (ElevatedButton `#019FDE`, tinggi 48 dp, teks putih, radius 12 dp).

```text
+-------------------------------------------------------+
| (<-)  Metode Pembayaran                               |
+-------------------------------------------------------+
| Total Pembayaran                             Rp38.500 |
| Pesanan: 2 Barang • Kurir Toko (Desa Kamal)           |
+-------------------------------------------------------+
| PILIH CARA BAYAR                                      |
|                                                       |
| +---------------------------------------------------+ |
| | [🔲] QRIS Dinamis  [ Rekomendasi ]            (o) | |
| |      Scan via BCA, Mandiri, BRI, GoPay, OVO,      | |
| |      DANA, ShopeePay. Tanpa biaya admin.          | |
| +---------------------------------------------------+ |
|                                                       |
| +---------------------------------------------------+ |
| | [🏛️] Virtual Account Bank  [ Otomatis ]        ( ) | |
| |      Verifikasi otomatis tanpa kirim bukti.       | |
| |      BCA, Mandiri, BRI, BNI, Permata.             | |
| +---------------------------------------------------+ |
|                                                       |
| + - - - - - - - - - - - - - - - - - - - - - - - - - + |
| : [💵] Bayar di Tempat (COD)  [ Segera Hadir ]  ( ) : |
| :      Layanan tunai sedang dalam pengembangan.     : |
| + - - - - - - - - - - - - - - - - - - - - - - - - - + |
+-------------------------------------------------------+
| Total Tagihan:                                        |
| Rp38.500                   [   Pilih Metode Ini   ]   |
+-------------------------------------------------------+
```

---

### 3.2. Frame 02: Instruksi Pembayaran QRIS (`QRIS Instruction Screen`)
- **Tujuan**: Menampilkan placeholder barcode QRIS, batas waktu hitung mundur, nominal tagihan, dan instruksi scan aplikasi pembayaran.
- **Dimensi**: 393 × 852 dp.
- **Struktur Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**: Ikon kembali, Judul `"Instruksi Pembayaran QRIS"`.
  2. **Banner Countdown & Status**:
     - Container: border 1 dp `#FFEDD5`, latar `#FFF7ED`, radius 12 dp, padding 10x16 dp.
     - Row: Ikon `Icons.hourglass_top_rounded` (`#C2410C`) + Teks `"Menunggu Pembayaran"` + Timer `[ Sisa Waktu 59:42 ]` (Bold 13 sp, `#C2410C`).
  3. **Wadah Kode QR (Center Placement)**:
     - Container putih: 240x240 dp, border 1 dp `#E2E8F0`, radius 16 dp, padding 16 dp.
     - Placeholder QR grafis bersih dengan logo TOMUGO di tengah (*Catatan: murni placeholder visual, bukan QR live bayar*).
     - Label bawah QR: `"NMID: ID1020000000001 • TOKO MUTTOYAH"`.
     - Tombol: `[ Unduh Gambar QR ]` (OutlinedButton `#019FDE`, tinggi 36 dp, ikon download).
  4. **Ringkasan Tagihan & Nomor Pesanan**:
     - No. Pesanan: `ORD-20261114-0001` (Bold 13 sp, tombol Salin).
     - Total Tagihan: `Rp38.500` (ExtraBold 22 sp, `#019FDE`).
  5. **Panduan Cara Bayar QRIS**:
     - Container: latar `#FFFFFF`, border 1 dp `#E2E8F0`, radius 12 dp, padding 14 dp.
     - Judul: `"Cara Melakukan Pembayaran:"` (SemiBold 13.5 sp).
     - Langkah 1: Buka aplikasi mobile banking atau e-wallet pilihan Anda.
     - Langkah 2: Pilih fitur **Scan QR / Bayar dengan QRIS**.
     - Langkah 3: Arahkan kamera ke QR Code di atas atau unggah hasil unduhan QR.
     - Langkah 4: Pastikan nama merchant adalah **TOKO MUTTOYAH / TOMUGO RETAIL** dan nominal pas `Rp38.500`.
     - Langkah 5: Masukkan PIN Anda. Notifikasi lunas akan otomatis diterima sistem.
  6. **Bottom Sticky Bar (SafeArea)**:
     - Tombol Primer: `[ Sudah Bayar ]` (ElevatedButton `#019FDE`, tinggi 48 dp, teks putih; memanggil `POST /api/v1/orders/:id/verify-payment` dengan `confirm_sandbox: true` pada mode Sandbox sehingga pesanan tercatat `paid` dan langsung masuk ke antrean Kasir/Owner).
     - Tombol Sekunder: `[ Lihat Rincian Pesanan ]` / `[ Batal & Kembali ke Beranda ]` (TextButton `#64748B`, 13 sp).

```text
+-------------------------------------------------------+
| (<-)  Instruksi Pembayaran QRIS                       |
+-------------------------------------------------------+
| ⏳ Menunggu Pembayaran           Sisa Waktu: 59:42    |
+-------------------------------------------------------+
| No. Pesanan: ORD-20261114-0001              [Salin]   |
| Total Tagihan: Rp38.500                               |
|                                                       |
|                  +-----------------+                  |
|                  |  ###############|                  |
|                  |  ## [TOMUGO] ###|                  |
|                  |  ###############|                  |
|                  +-----------------+                  |
|              NMID: ID1020000000001                    |
|             TOKO MUTTOYAH (TOMUGO)                    |
|                                                       |
|           [ 📥 Simpan QR ]    [ Salin NMID ]          |
+-------------------------------------------------------+
| Cara Pembayaran:                                      |
| 1. Buka aplikasi mobile banking / e-wallet Anda       |
| 2. Pilih menu Scan QR / QRIS                          |
| 3. Scan kode QR di atas atau unggah dari galeri       |
| 4. Periksa nama merchant: TOKO MUTTOYAH               |
| 5. Masukkan PIN dan selesaikan pembayaran             |
+-------------------------------------------------------+
| [                   Sudah Bayar                     ] |
|                 Lihat Rincian Pesanan                 |
+-------------------------------------------------------+
```

---

### 3.3. Frame 03: Instruksi Pembayaran Transfer Bank (`VA Instruction Screen`)
- **Tujuan**: Menampilkan nomor rekening virtual account resmi, batas waktu transfer, tombol salin instan, dan instruksi per saluran bank.
- **Dimensi**: 393 × 852 dp.
- **Struktur Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**: Ikon kembali, Judul `"Instruksi Virtual Account"`.
  2. **Banner Countdown**:
     - Sisa Waktu: `23 Jam 59 Menit` (Batas bayar 24 jam).
  3. **Kartu Nomor Virtual Account**:
     - Container: border 1.5 dp `#BAE6FD`, latar `#F0F9FD`, radius 16 dp, padding 16 dp.
     - Nama Bank: `"BCA Virtual Account (Duitku Sandbox)"` (Bold 15 sp, `#0F172A`).
     - Nomor VA:
       - Label: `"Nomor Virtual Account"` (Regular 12 sp, `#64748B`).
       - Row: `"8888 0123 4567 8901"` (Bold 18 sp monospaced, `#019FDE`) + Tombol `[ Salin ]` (`#019FDE`).
     - Nominal Wajib Pas:
       - Row: `"Rp38.500"` + Tombol `[ Salin ]`.
       - Helper text: *"Wajib transfer sesuai nominal hingga digit terakhir agar otomatis terverifikasi."*
  4. **Panduan Transfer Bank (Accordion Tab: m-BCA, ATM, KlikBCA)**:
     - Panduan m-BCA:
       1. Masuk ke aplikasi BCA Mobile, pilih menu **m-Transfer**.
       2. Pilih menu **BCA Virtual Account**.
       3. Masukkan nomor Virtual Account `8888 0123 4567 8901`.
       4. Pastikan nama tertera: **TOMUGO - Budi Santoso** dan nominal pas `Rp38.500`.
       5. Masukkan PIN m-BCA untuk menyelesaikan transaksi.
  5. **Bottom Sticky Bar (SafeArea)**:
     - Tombol Primer: `[ Sudah Bayar ]` (ElevatedButton `#019FDE`, tinggi 48 dp).

```text
+-------------------------------------------------------+
| (<-)  Instruksi Virtual Account                       |
+-------------------------------------------------------+
| ⏳ Menunggu Pembayaran        Sisa Waktu: 23:59:12    |
+-------------------------------------------------------+
| +---------------------------------------------------+ |
| | BCA Virtual Account (Duitku Sandbox)              | |
| |                                                   | |
| | Nomor Virtual Account:                            | |
| | 8888 0123 4567 8901                       [Salin] | |
| |                                                   | |
| | Total Tagihan:                                    | |
| | Rp38.500                                  [Salin] | |
| |                                                   | |
| | ℹ️ Verifikasi otomatis tanpa kirim bukti struk     | |
| +---------------------------------------------------+ |
|                                                       |
| Panduan Pembayaran via m-BCA:                         |
| 1. Buka aplikasi BCA Mobile, pilih m-Transfer         |
| 2. Pilih menu BCA Virtual Account                     |
| 3. Masukkan nomor VA 8888 0123 4567 8901              |
| 4. Periksa nama: TOMUGO - Budi Santoso                |
| 5. Masukkan PIN m-BCA untuk menyelesaikan             |
+-------------------------------------------------------+
| [                   Sudah Bayar                     ] |
+-------------------------------------------------------+
```

---

### 3.4. Frame 04: Status Pembayaran — Menunggu & Sedang Diverifikasi
- **Tujuan**: Menampilkan state dinamis saat transaksi belum selesai atau saat aplikasi memverifikasi webhook server.
- **Dimensi**: 393 × 852 dp.
- **Komposisi Dua State Transisi**:
  1. **State A: Menunggu Pembayaran (Initial State)**:
     - Ikon jam pasir: Circle 72 dp `#FEF3C7` dengan `Icons.hourglass_top_rounded` (36 dp, `#D97706`).
     - Judul: `"Menunggu Pembayaran"` (Bold 18 sp, `#0F172A`).
     - Status Badge: `[ ⏳ Status: Menunggu Pembayaran ]` (Orange 700 pada Orange 50).
     - Rincian: No. Pesanan `ORD-20261114-0001`, Total `Rp38.500`.
     - CTA: `[ Buka Kode QR / Nomor VA ]` & `[ Cek Status Sekarang ]`.
  2. **State B: Pembayaran Sedang Diverifikasi (In-Flight Checking)**:
     - Ikon: `CircularProgressIndicator` biru `#019FDE` (36 dp) di dalam container lingkaran lembut `#E0F4FD`.
     - Judul: `"Sedang Memverifikasi Pembayaran..."` (Bold 18 sp, `#0F172A`).
     - Subtitle: *"Sistem sedang menyinkronkan status dengan jaringan perbankan. Halaman ini akan diperbarui otomatis dalam beberapa detik."*
     - Tombol: Dinonaktifkan sementara (loading state) untuk mencegah multi-request.

```text
+-------------------------------------------------------+
|                                                       |
|                       [ ⏳ ]                          |
|                                                       |
|                 Menunggu Pembayaran                   |
|                                                       |
|          [ ⏳ Status: Menunggu Pembayaran ]           |
|                                                       |
|   Tagihan sebesar Rp38.500 telah diterbitkan ke server|
|       gateway. Silakan selesaikan pembayaran.         |
|                                                       |
| +---------------------------------------------------+ |
| | No. Pesanan: ORD-20261114-0001            [Salin] | |
| | Total Tagihan: Rp38.500                           | |
| | Metode: QRIS Dinamis (Duitku Sandbox)             | |
| +---------------------------------------------------+ |
|                                                       |
|         [         Lihat Kode QR / VA          ]       |
|                                                       |
|         [             Sudah Bayar             ]       |
|                                                       |
+-------------------------------------------------------+
```

---

### 3.5. Frame 05: Status Pembayaran — Varian Berhasil & Gagal / Kedaluwarsa

#### Varian 5A: Pembayaran Berhasil (Payment Confirmed by Server)
- **Kondisi**: Hanya muncul jika backend mengonfirmasi `statusCode == '00'` atau `is_paid == true`.
- **Komponen Visual**:
  - Ikon centang hijau: Circle 72 dp `#DCFCE7` dengan `Icons.check_circle_rounded` (36 dp, `#16A34A`).
  - Judul: `"Pembayaran Berhasil!"` (Bold 20 sp, `#0F172A`).
  - Subtitle: *"Terima kasih! Pembayaran sebesar Rp38.500 telah berhasil diverifikasi oleh Toko Muttoyah."*
  - Kartu Rincian Transaksi Lunas:
    - No. Pesanan: `ORD-20261114-0001`
    - No. Referensi Duitku: `DS37759-20261114001`
    - Metode: `QRIS Dinamis`
    - Waktu Lunas: `14 Nov 2026, 21:55 WIB`
    - Status Pesanan: `[ Sedang Disiapkan Toko ]` (Badge Hijau `#16A34A`).
  - CTA Ganda:
    - Tombol Primer: `[ Lihat Detail Pesanan ]` (ElevatedButton `#019FDE`, tinggi 48 dp).
    - Tombol Sekunder: `[ Kembali ke Katalog ]` (OutlinedButton `#019FDE`, tinggi 44 dp).

#### Varian 5B: Pembayaran Gagal (Payment Failed)
- **Komponen Visual**:
  - Ikon silang merah: Circle 72 dp `#FEE2E2` dengan `Icons.cancel_rounded` (36 dp, `#EF4444`).
  - Judul: `"Pembayaran Gagal"` (Bold 20 sp, `#0F172A`).
  - Subtitle: *"Transaksi pembayaran tidak dapat diselesaikan oleh bank atau e-wallet Anda. Saldo Anda tidak terpotong."*
  - CTA: `[ Coba Bayar Kembali ]` (Kembali ke Frame 02/03) & `[ Ganti Metode Pembayaran ]`.

#### Varian 5C: Pembayaran Kedaluwarsa (Payment Expired)
- **Komponen Visual**:
  - Ikon jam habis: Circle 72 dp `#F1F5F9` dengan `Icons.alarm_off_rounded` (36 dp, `#64748B`).
  - Judul: `"Batas Waktu Pembayaran Habis"` (Bold 20 sp, `#0F172A`).
  - Subtitle: *"Pesanan ORD-20261114-0001 telah dibatalkan otomatis karena melewati batas waktu pembayaran. Stok barang telah dikembalikan ke toko."*
  - CTA: `[ Belanja Ulang di Katalog ]` (ElevatedButton `#019FDE`).

---

## 4. Pemetaan Komponen Desain ke Kode Flutter

| Komponen Desain | Widget Flutter Resmi | Berkas di `frontend/tomugo_app` |
| :--- | :--- | :--- |
| **Radio Card Metode** | `RadioListTile` / Custom `InkWell` Card | `lib/presentation/pages/checkout/widgets/payment_method_card.dart` |
| **Wadah Barcode QRIS** | `Container`, `Image.memory` / `QrImageView` | `lib/presentation/pages/checkout/widgets/qris_display_widget.dart` |
| **Card Virtual Account**| `Container` (Border Biru, Icon Bank, Salin) | `lib/presentation/pages/checkout/widgets/va_display_widget.dart` |
| **Badge Status Transaksi**| `OrderStatusBadge` (`pending_payment`, `paid`) | `lib/presentation/pages/checkout/widgets/order_status_badge.dart` |
| **Tombol Salin Instan**| `IconButton` + `Clipboard.setData` + `SnackBar`| `lib/presentation/widgets/copy_text_button.dart` |
| **Sticky Action Bar** | `SafeArea` + `Container` + `ElevatedButton` | `lib/presentation/widgets/bottom_sticky_bar.dart` |

---

## 5. Klasifikasi Kesiapan Fitur (Feature Readiness Matrix)

| Fitur / Komponen | Kategori Status | Keterangan Teknis |
| :--- | :--- | :--- |
| **Spesifikasi 5 Frame Desain** | **Desain Siap (Figma Ready)** | Spesifikasi visual, copy teks, dan layout 393 × 852 siap di-handoff ke master Figma `TMG-118`. |
| **Pilihan Metode Radio Card** | **Tersedia di Flutter** | Komponen UI radio selection sudah diterapkan pada `CheckoutPage` (`qris`, `va`). |
| **Kalkulasi & Format Rupiah** | **Tersedia di Flutter** | Perhitungan integer Rupiah otomatis tanpa desimal via `CartController`. |
| **Status "Menunggu Pembayaran"**| **Tersedia di Flutter** | Status awal `pending_payment` terverifikasi pada `OrderModel` dan `FakeOrderRepository`. |
| **Penerbitan QRIS Live Duitku** | **Menunggu API Kontrak (TMG-64)** | Repositori Flutter (`PaymentRepositoryImpl`) sudah siap; menunggu aktivasi backend endpoint Gin `TMG-55`/`TMG-64`. |
| **Notifikasi Webhook Otomatis** | **Menunggu Backend (TMG-120)** | Handler Go `api/v1/payments/duitku/callback` dengan signature MD5 sedang dalam pengerjaan backend. |

---

## 6. Ringkasan Kepatuhan SRS Bab 3.1 & Bab 3.2.4

- [x] **Kepatuhan Brand TOMUGO**: Menggunakan warna primer `#019FDE`, tipografi Material Design 3, dan Bahasa Indonesia baku.
- [x] **Pembersihan Elemen Referensi**: Tidak ada elemen A-Poin, promo Alfagift, nama pemilik fiktif, atau warna merah.
- [x] **Integritas Status TMG-54**: Status pembayaran awal konsisten **"Menunggu Pembayaran"** (`pending_payment`). Status "Berhasil" hanya dapat dipicu oleh konfirmasi server.
- [x] **Kepatuhan ADR-006 (Duitku Sandbox)**: Metode pembayaran difokuskan secara presisi pada QRIS Dinamis dan Virtual Account Bank nasional.
