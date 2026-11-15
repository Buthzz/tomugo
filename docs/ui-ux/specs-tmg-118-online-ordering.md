# Spesifikasi Desain Figma: Alur Pemesanan Online TOMUGO (TMG-118)
*(Figma Mobile-First Design Specification & Handoff for SRS Bab 3.1)*

- **Tiket Jira**: `TMG-118` (Desain Figma Layanan Checkout, Pembayaran, Status & Pengiriman)
- **Parent Story / Epic**: `TMG-54` [PPL-13] & `TMG-5` (Pemesanan Online)
- **Desainer / Penanggung Jawab UI/UX**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Tautan Berkas Master Figma**: [HAJJAH MUTTOYAH UMKM (Figma Dev Mode)](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM)
- **Halaman / Page Figma**: `05 | Pemesanan Online`
- **Target Platform**: Android Mobile (Viewport Standar: 360 × 800 dp, Auto-Layout Adaptif)
- **Tujuan Dokumen**: Panduan baku penerjemahan desain ke kode Flutter (`frontend/tomugo_app`) dan materi spesifikasi visual untuk **SRS Bab 3.1 (User Interfaces)**.

---

## 1. Fondasi Sistem Desain (Design System Foundations)

### 1.1. Token Warna Resmi TOMUGO (Berdasarkan `docs/ui-ux/design-system.md`)
| Token Warna | Nilai Hex | Peran Antarmuka (UI Role) |
| :--- | :--- | :--- |
| `AppColors.primary` | `#019FDE` | Brand primer TOMUGO, AppBar, CTA Utama ("+ Keranjang", "Checkout", "Bayar") |
| `AppColors.secondary` | `#00B6FF` | Sky blue aksen, badge pengiriman, sorotan interaktif |
| `AppColors.backgroundLight` | `#F0F9FD` | Latar belakang chip filter, wadah counter kuantitas, icon container |
| `AppColors.scaffoldBackground` | `#F8FAFC` | Slate 50 latar belakang halaman mobile |
| `AppColors.surface` | `#FFFFFF` | Latar kartu produk, bottom sheet modal, dialog, formulir input |
| `AppColors.textPrimary` | `#0F172A` | Slate 900 untuk judul, nama barang, nominal harga |
| `AppColors.textSecondary` | `#64748B` | Slate 500 untuk satuan barang, deskripsi bantuan, timestamp |
| `AppColors.border` | `#E2E8F0` | Slate 200 garis pembatas kartu, separator, form border |

### 1.2. Status Inventaris & Transaksi
| Status | Latar (Background) | Teks / Border | Contoh Penggunaan |
| :--- | :--- | :--- | :--- |
| **Tersedia** | `#E8F5E9` (Green 50) | `#2E7D32` (Green 800) | Stok > 5, Pesanan Selesai / Terkirim |
| **Menipis** | `#FFF8E1` (Amber 50) | `#E65100` (Orange 900) | Stok ≤ 5, Menunggu Konfirmasi Toko |
| **Habis / Batal**| `#FFEBEE` (Red 50) | `#C62828` (Red 800) | Stok 0 (Tombol disabled), Pesanan Dibatalkan |
| **Menunggu Bayar**| `#FFF7ED` (Orange 50) | `#C2410C` (Orange 700) | Menunggu Pembayaran QRIS / VA |
| **Sedang Diantar**| `#EFF6FF` (Blue 50) | `#1D4ED8` (Blue 700) | Kurir toko sedang menuju alamat |

### 1.3. Prinsip Desain
1. **Mobile-First & One-Handed Reach**: Aksi kritis (tombol Tambah Keranjang, Ubah Kuantitas, Checkout) diletakkan pada area jangkauan jempol bawah (*bottom app bar / sticky bar*).
2. **Anti-Slop & Zero Distortion**: Foto sembako memakai rasio persegi proporsional dengan `BoxFit.contain` dan latar putih bersih. Dilarang menggunakan efek gradien neon, drop shadow berlebihan, atau ornamen visual buatan.
3. **Format Finansial Konsisten**: Seluruh nilai uang diformat dalam integer Rupiah baku `Rp` tanpa desimal (contoh: `Rp14.000`, `Rp75.000`).

---

## 2. Diagram Alur Navigasi & Prototipe (Prototype Flow)

```mermaid
flowchart TD
    F01["05-01: Katalog ke Keranjang\n(HomePage)"]
    F02["05-02: Keranjang Belanja Terisi\n(CartPage)"]
    F03["05-03: Keranjang Kosong\n(Empty State)"]
    F04["05-04: Ringkasan Checkout\n(CheckoutPage)"]
    F08["05-08: Pilihan Pengiriman\n(Pickup / Antar Desa Q20)"]
    F05["05-05: Metode Pembayaran\n(QRIS / VA Duitku)"]
    F06["05-06: Status & Lacak Pesanan\n(OrderTrackingPage)"]
    F07["05-07: Riwayat Pesanan\n(OrderHistoryPage)"]
    F09["05-09: Daftar Perlu Diantar\n(Kasir/Pengantar Toko)"]
    F10["05-10: Keadaan Galat & Khusus\n(Edge States)"]

    F01 -->|Klik '+ Keranjang' / Buka Cart Icon| F02
    F01 -->|Buka Cart saat 0 Item| F03
    F03 -->|Klik 'Lihat Katalog'| F01
    F02 -->|Klik 'Lanjut ke Checkout'| F04
    F04 -->|Pilih Opsi Pengiriman| F08
    F08 -->|Kembali ke Ringkasan| F04
    F04 -->|Klik 'Buat Pesanan & Bayar'| F05
    F05 -->|Pembayaran Berhasil / Cek Status| F06
    F06 -->|Lihat Daftar Belanjaan| F07
    F07 -->|Buka Detail Pesanan Tertentu| F06
    F06 -.->|Sinkronisasi Pengantaran Toko| F09
    F04 -.->|Stok Habis / Jaringan Putus| F10
```

---

## 3. Spesifikasi Lengkap 10 Frame Wajib Figma

### Frame 01: `05 — 01 Katalog ke Keranjang (Buyer Home)`
- **Node Naming**: `05 — 01 Katalog ke Keranjang`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `TopAppBar` (Tinggi 56dp, padding H:16, V:8, Row space-between):
    - `TomugoLogo` (Tinggi 28dp).
    - `ActionsRow`: `DebugTestModeButton` (Debug) $\rightarrow$ `StoreInfoButton` $\rightarrow$ `CartIconButton` (dengan red badge `Positioned` top-right berisi teks jumlah item, e.g. "3") $\rightarrow$ `ProfileIconButton`.
  - `SearchBarSticky` (Tinggi 48dp, radius 12dp, border `#E2E8F0`, icon cari & clear).
  - `CategoryFilterChips` (Horizontal scroll, item padding 8×16, chip aktif berlatar `#F0F9FD`, teks `#019FDE`).
  - `ProductCatalogGrid` (2 kolom, rasio kartu 1:1.35, mainAxisExtent 240dp):
    - `BuyerProductCard`:
      - Thumbnail persegi (112dp, `BoxFit.contain`, latar `#FFFFFF`, badge stok di pojok kanan atas).
      - Nama barang (maks 2 baris, 13sp Bold, `#0F172A`).
      - Satuan barang (11sp Regular, `#64748B`).
      - Baris Bawah: Harga Jual (`Rp14.000`, 14sp Extrabold, `#019FDE`) + Tombol `+ Keranjang` (Tinggi 32dp, radius 8dp, background `#019FDE`, teks putih 12sp Bold). Jika item sudah di keranjang, bertransformasi menjadi stepper kuantitas `[-] 2 [+]`.

```text
+------------------------------------------+
| [TOMUGO]        (Store) [Cart: 3] (User) |
+------------------------------------------+
| [ 🔍 Cari beras, minyak, gula...      ]  |
| [Semua] [Sembako] [Minuman] [Bumbu]      |
+------------------------------------------+
| +------------------+ +-----------------+ |
| | [Foto: Minyak]   | | [Foto: Beras]   | |
| | [Stok: 12]       | | [Sisa 3]        | |
| | Minyak Goreng 1L | | Beras Pulen 5kg | |
| | Pouch            | | Karung          | |
| | Rp14.000         | | Rp68.000        | |
| | [+ Keranjang]    | | [-]  1  [+]     | |
| +------------------+ +-----------------+ |
| +------------------+ +-----------------+ |
| | [Foto: Gula]     | | [Foto: Sabun]   | |
| | [Stok: 25]       | | [Habis]         | |
| | Gula Pasir 1kg   | | Sabun Mandi 80g | |
| | Bungkus          | | Batang          | |
| | Rp17.500         | | Rp4.000         | |
| | [+ Keranjang]    | | [Stok Habis]    | |
| +------------------+ +-----------------+ |
+------------------------------------------+
```

---

### Frame 02: `05 — 02 Keranjang Terisi (Cart Populated)`
- **Node Naming**: `05 — 02 Keranjang Terisi`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Keranjang Belanja (3 Item)", aksi "Hapus Semua" (teks merah 12sp).
  - `StoreIdentityBanner`: Ikon toko kelontong, teks "Toko Muttoyah • Mitra Resmi TOMUGO".
  - `CartItemList` (Vertical Auto Layout, spacing 12dp):
    - `CartItemCard`:
      - Thumbnail produk (64 × 64 dp, radius 8dp, border `#E2E8F0`).
      - Info Kolom: Nama Produk (14sp Bold), Satuan, Harga Satuan (`@ Rp14.000`).
      - Baris Aksi Kuantitas: Tombol Stepper `[-]` (abu-abu/merah jika qty=1), Angka Kuantitas `2`, Tombol `[+]` (biru `#019FDE`), Subtotal item (`Rp28.000` tebal di sisi kanan).
  - `BottomStickyBar` (Elevation 8, background putih, border-top `#E2E8F0`):
    - Kolom Ringkasan: "Total Belanja" (12sp abu-abu), Nominal `Rp113.500` (18sp ExtraBold `#0F172A`).
    - Tombol Utama: `Lanjut ke Checkout (3)` (Tinggi 48dp, radius 12dp, background `#019FDE`, full width).

```text
+------------------------------------------+
| (<-) Keranjang Belanja (3)   [Hapus Semua]|
+------------------------------------------+
| 🏬 Toko Muttoyah • Mitra Resmi TOMUGO    |
+------------------------------------------+
| [Foto] Minyak Goreng 1L                  |
| 1L     @ Rp14.000                        |
|        [-]  2  [+]            Rp28.000   |
| ---------------------------------------- |
| [Foto] Beras Pulen 5kg                   |
| 5kg    @ Rp68.000                        |
|        [-]  1  [+]            Rp68.000   |
| ---------------------------------------- |
| [Foto] Gula Pasir 1kg                    |
| 1kg    @ Rp17.500                        |
|        [-]  1  [+]            Rp17.500   |
+------------------------------------------+
| Total Belanja:              Rp113.500    |
| [        Lanjut ke Checkout (3)        ] |
+------------------------------------------+
```

---

### Frame 03: `05 — 03 Keranjang Kosong (Cart Empty State)`
- **Node Naming**: `05 — 03 Keranjang Kosong`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Keranjang Belanja".
  - `CenterContent` (Auto Layout Center, spacing 16dp, padding 32dp):
    - Ikon ilustrasi keranjang belanja kosong (`Icons.remove_shopping_cart_outlined`, ukuran 80dp, warna `#94A3B8`).
    - Judul: "Keranjang Belanja Masih Kosong" (18sp Bold `#0F172A`).
    - Deskripsi: "Yuk, isi keranjangmu dengan sembako segar dan kebutuhan harian dari Toko Muttoyah!" (13sp Regular `#64748B`, center aligned).
    - Tombol CTA: `Mulai Belanja Sekarang` (Tinggi 46dp, radius 12dp, background `#019FDE`, padding H:24, teks putih Bold).

```text
+------------------------------------------+
| (<-) Keranjang Belanja                   |
+------------------------------------------+
|                                          |
|                                          |
|                  🛒                      |
|                                          |
|      Keranjang Belanja Masih Kosong      |
|                                          |
|   Yuk, isi keranjangmu dengan sembako    |
|   segar dan kebutuhan harian dari        |
|            Toko Muttoyah!                |
|                                          |
|       [   Mulai Belanja Sekarang   ]     |
|                                          |
|                                          |
+------------------------------------------+
```

---

### Frame 04: `05 — 04 Checkout & Ringkasan Pesanan`
- **Node Naming**: `05 — 04 Checkout`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Konfirmasi Pesanan".
  - `RecipientCard`:
    - Label "Penerima Pesanan", Nama Pembeli (`Zakaria Mujur`), No. Telepon (`0812-3456-7890`), Alamat Rumah (Desa Muttoyah RT 02 / RW 01).
  - `DeliveryOptionSelector`:
    - Pilihan Radio 1: "Ambil Sendiri di Toko" (Gratis, siap diambil 15 menit).
    - Pilihan Radio 2: "Antar ke Rumah (Kurir Toko)" (Gratis radius ≤ 3 km desa yang sama - Q20).
  - `OrderSummarySection`:
    - Mini item list (3 produk) dengan thumbnail 36dp, nama, qty, dan harga.
  - `NotesInputField`: "Catatan untuk Toko (opsional, contoh: titip di teras samping)".
  - `CostBreakdownCard`:
    - Subtotal Produk: `Rp113.500`
    - Biaya Pengiriman: `Rp0 (Gratis Wilayah Desa)`
    - Total Pembayaran: `Rp113.500`
  - `BottomBar`: Tombol `Pilih Pembayaran & Pesan` (Tinggi 48dp, `#019FDE`).

```text
+------------------------------------------+
| (<-) Konfirmasi Pesanan                  |
+------------------------------------------+
| 👤 Penerima: Zakaria (0812-3456-7890)    |
| 📍 Desa Muttoyah RT 02 / RW 01           |
+------------------------------------------+
| Metode Pengiriman:                       |
| ( ) Ambil di Toko Muttoyah (Gratis)      |
| (*) Antar Kurir Toko (Gratis Jarak <=3km)|
+------------------------------------------+
| Ringkasan Produk (3):                    |
| - Minyak Goreng 1L (x2)       Rp28.000   |
| - Beras Pulen 5kg (x1)        Rp68.000   |
| - Gula Pasir 1kg (x1)         Rp17.500   |
| Catatan: [Pagar hitam sebelah musholla ] |
+------------------------------------------+
| Subtotal Produk:             Rp113.500   |
| Ongkos Kirim:                      Rp0   |
| Total Pembayaran:            Rp113.500   |
+------------------------------------------+
| [       Pilih Pembayaran & Pesan       ] |
+------------------------------------------+
```

---

### Frame 05: `05 — 05 Metode Pembayaran (QRIS & VA Duitku Sandbox)`
- **Node Naming**: `05 — 05 Metode Pembayaran`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Pembayaran Pesanan".
  - `TimerBanner`: Latar `#FFF7ED`, teks "Selesaikan pembayaran dalam 23:59:12".
  - `TotalAmountBanner`: "Total Tagihan", `Rp113.500` (22sp ExtraBold `#0F172A`).
  - `PaymentTabs / MethodSelector`:
    - Tab 1: **QRIS Dinamis (Rekomendasi Instan)**.
      - Tampilan Mockup QR Code terpusat (200 × 200 dp) dengan logo QRIS resmi.
      - Keterangan: "Dapat dipindai menggunakan GoPay, OVO, Dana, BCA, Livin, dll.".
      - Tombol: "Simpan Gambar QR".
    - Tab 2: **Transfer Bank (Virtual Account)**:
      - Pilihan Bank: BCA, Mandiri, BRI, BNI.
      - Nomor VA: `8801 2026 1114 0019` + Tombol Salin (*Copy Button*).
  - `PaymentInstructions`: Accordion "Petunjuk Cara Pembayaran".
  - `SandboxNoticeBanner`: "Mode Uji Coba (Duitku Sandbox) — Tidak memotong uang nyata".
  - `BottomBar`: Tombol `Saya Sudah Membayar` (`#019FDE`).

```text
+------------------------------------------+
| (<-) Pembayaran Pesanan                  |
+------------------------------------------+
| ⏱️ Selesaikan pembayaran dalam 23:59:12   |
| Total Tagihan:               Rp113.500   |
+------------------------------------------+
| [  * QRIS Dinamis  ] [ Transfer Bank VA ]|
|                                          |
|             +--------------+             |
|             |  [QR CODE]   |             |
|             |    QRIS      |             |
|             +--------------+             |
|    Scan via GoPay, BCA, Dana, OVO, dll   |
|           [ Simpan Gambar QR ]           |
+------------------------------------------+
| > Petunjuk Pembayaran QRIS               |
| ℹ️ Mode Uji Coba: Duitku Sandbox         |
+------------------------------------------+
| [          Saya Sudah Membayar         ] |
+------------------------------------------+
```

---

### Frame 06: `05 — 06 Status & Pelacakan Pesanan (Order Tracking)`
- **Node Naming**: `05 — 06 Status Pesanan`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Detail Pesanan #TMG-ORD-001".
  - `StatusCardBanner`:
    - Status Utama: `Sedang Diantar Kurir Toko` (Latar `#EFF6FF`, teks `#1D4ED8`, ikon motor).
    - Estimasi Sampai: `15 - 30 Menit ke alamat penerima`.
  - `TimelineTrackingStepper`:
    - [x] Pesanan Dibuat (14 Nov 2026, 14:10)
    - [x] Pembayaran Terverifikasi (14 Nov 2026, 14:12)
    - [x] Disiapkan oleh Toko Muttoyah (14 Nov 2026, 14:20)
    - [x] Sedang Diantar oleh Kurir Toko (14 Nov 2026, 14:35)
    - [ ] Pesanan Diterima Pembeli
  - `DeliveryInfoCard`: Nama Kurir Toko: "Pak Slamet (Karyawan Toko Muttoyah)", No Telp dengan tombol panggil/WA.
  - `SummaryItemsCard`: Rincian 3 barang belanjaan dan total tagihan `Rp113.500`.
  - `BottomBar`: Tombol Outlined "Hubungi Toko" + Tombol Elevated "Pesanan Diterima".

```text
+------------------------------------------+
| (<-) Pesanan #TMG-ORD-001                |
+------------------------------------------+
| 🛵 SEDANG DIANTAR KURIR TOKO             |
| Estimasi sampai: 15-30 menit lagi        |
+------------------------------------------+
| Pelacakan Status:                        |
| (v) Pesanan Dibuat             14:10 WIB |
| (v) Pembayaran Diterima        14:12 WIB |
| (v) Disiapkan Toko Muttoyah    14:20 WIB |
| (v) Sedang Diantar Kurir Toko  14:35 WIB |
| ( ) Pesanan Diterima                     |
+------------------------------------------+
| Pengantar: Pak Slamet (Toko Muttoyah)    |
| Alamat: Desa Muttoyah RT 02 / RW 01      |
| Total Pembayaran (Lunas):    Rp113.500   |
+------------------------------------------+
| [ Hubungi Toko ]   [  Pesanan Diterima ] |
+------------------------------------------+
```

---

### Frame 07: `05 — 07 Riwayat Pesanan Pembeli (Order History)`
- **Node Naming**: `05 — 07 Riwayat Pesanan`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Judul "Pesanan Saya".
  - `StatusFilterTabs`: `[Semua]` `[Berlangsung (1)]` `[Selesai (4)]` `[Batal (0)]`.
  - `OrderCardsList` (Vertical list spacing 12dp):
    - `OrderHistoryCard`:
      - Header Kartu: Ikon belanja, Tanggal "14 Nov 2026", Badge Status "Sedang Diantar" (Biru).
      - Body Kartu: Thumbnail item pertama (Minyak Goreng), Nama Produk "Minyak Goreng 1L (+2 produk lainnya)", Total Kuantitas: 4 barang.
      - Footer Kartu: "Total Tagihan", `Rp113.500`, Tombol kecil "Lacak Pesanan" (`#019FDE`).

```text
+------------------------------------------+
| Pesanan Saya                             |
+------------------------------------------+
| [Semua] [* Berlangsung (1)] [Selesai (4)]|
+------------------------------------------+
| +--------------------------------------+ |
| | 14 Nov 2026        [Sedang Diantar]  |
| | ------------------------------------ | |
| | [Foto] Minyak Goreng 1L              | |
| |        +2 produk lainnya (Total 4)   | |
| |                                      | |
| | Total: Rp113.500     [Lacak Pesanan] | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | 10 Nov 2026        [Selesai]         | |
| | ------------------------------------ | |
| | [Foto] Beras Pulen 5kg               | |
| |        Total 1 barang                | |
| | Total: Rp68.000      [Beli Lagi]     | |
| +--------------------------------------+ |
+------------------------------------------+
```

---

### Frame 08: `05 — 08 Opsi Pengiriman & Jangkauan Desa (Q20)`
- **Node Naming**: `05 — 08 Opsi Pengiriman`
- **Dimensi**: 360 × 800 dp
- **Hirarki Auto Layout**:
  - `Header`: Tombol kembali, Judul "Pilih Pengiriman".
  - `PolicyBanner`:
    - Penjelasan aturan wawancara pemilik toko (**SRS Appendix C - Pertanyaan Q20**):
      "Pengantaran gratis khusus warga dalam 1 desa/kelurahan yang sama (radius ≤ 3 km dari Toko Muttoyah). Jam operasional: 07:00 – 21:00 WIB."
  - `OptionsList`:
    - **Opsi 1 (Ambil Sendiri / Pick-up)**:
      - Ikon toko fisik, "Ambil di Toko Muttoyah".
      - Alamat toko: Jl. Kenanga No. 12 (07:00 - 21:00 WIB).
      - Tarif: `Gratis (Rp0)`.
    - **Opsi 2 (Kurir Toko Muttoyah - Gratis Desa)**:
      - Ikon motor toko, "Kurir Karyawan Toko".
      - Radius valid: Khusus radius ≤ 3 km.
      - Estimasi: 30 - 60 Menit.
      - Tarif: `Gratis (Rp0)`.
    - **Opsi 3 (Ekspedisi Luar Desa - Biteship Sandbox)**:
      - Ikon ekspedisi kurir, "Ekspedisi Reguler (J&T / SiCepat / GoSend)".
      - Pilihan kurir resmi terhitung dari API kalkulasi ongkir.
      - Tarif: Sesuai hasil kalkulasi jarak (misal `Rp8.000` - `Rp12.000`).

```text
+------------------------------------------+
| (<-) Pilih Opsi Pengiriman               |
+------------------------------------------+
| ℹ️ Kebijakan Pengiriman Toko Muttoyah:    |
| Pengantaran gratis khusus radius <= 3 km |
| dalam 1 desa. Operasional: 07.00 - 21.00 |
+------------------------------------------+
| [x] Ambil Sendiri di Toko Muttoyah       |
|     Jl. Kenanga No. 12 (Siap 15 menit)   |
|     Biaya: Rp0 (Gratis)                  |
+------------------------------------------+
| [ ] Kurir Toko (Antar ke Rumah)          |
|     Khusus Desa Muttoyah (Radius <= 3km) |
|     Estimasi 30-60 menit                 |
|     Biaya: Rp0 (Gratis)                  |
+------------------------------------------+
| [ ] Kurir Ekspedisi (Biteship Sandbox)   |
|     Untuk alamat luar desa / luar kota   |
|     Pilihan: J&T / SiCepat / GoSend      |
|     Tarif: Dihitung otomatis per alamat  |
+------------------------------------------+
| [          Gunakan Pengiriman Ini      ] |
+------------------------------------------+
```

---

### Frame 09: `05 — 09 Daftar Perlu Diantar (Kasir/Pengantar Toko)`
- **Node Naming**: `05 — 09 Daftar Perlu Diantar`
- **Dimensi**: 360 × 800 dp
- **Role Akses**: Khusus Kasir (`UserRole.cashier`) & Pemilik Toko (`UserRole.owner`).
- **Hirarki Auto Layout**:
  - `Header`: "Pengantaran Pesanan Toko Muttoyah".
  - `FilterChips`: `[Perlu Diantar (2)]` `[Sedang Jalan (1)]` `[Selesai Hari Ini (5)]`.
  - `DeliveryTaskCard`:
    - No. Pesanan: `#TMG-ORD-001` (badge Lunas QRIS).
    - Nama Penerima: `Zakaria Mujur` (Privasi: data sensitif akun tidak ditampilkan).
    - Alamat Tujuan: `RT 02 / RW 01 Gang Melati (Pagar hitam)`.
    - Aksi Cepat: Tombol WhatsApp / Telepon Pengantar.
    - Ringkasan Paket: `Minyak 1L x2, Beras 5kg x1, Gula 1kg x1`.
    - Tombol Aksi Status:
      - State 1: `[Mulai Pengantaran]` $\rightarrow$ status berganti menjadi *Sedang Diantar*.
      - State 2: `[Tandai Telah Diterima]` $\rightarrow$ status selesai, stok tersinkronisasi.

```text
+------------------------------------------+
| Pengantaran Toko Muttoyah                |
+------------------------------------------+
| [* Perlu Diantar (2)] [Sedang Jalan (1)] |
+------------------------------------------+
| +--------------------------------------+ |
| | Pesanan #TMG-ORD-001    [LUNAS QRIS] |
| | Penerima: Zakaria Mujur              |
| | Alamat  : RT 02 / RW 01 Gang Melati  |
| |           (Pagar hitam samping mush) |
| | Hubungi : [📞 Telp]  [💬 WhatsApp]   |
| | Barang  : 3 jenis sembako (4 total)  |
| |                                      |
| | [       Mulai Pengantaran      ]     |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | Pesanan #TMG-ORD-002    [LUNAS VA]   |
| | Penerima: Ibu Siti Aminah            |
| | Alamat  : RT 01 / RW 02 Depan Pos    |
| | [       Mulai Pengantaran      ]     |
| +--------------------------------------+ |
+------------------------------------------+
```

---

### Frame 10: `05 — 10 Keadaan Khusus & Galat (Edge States)`
- **Node Naming**: `05 — 10 Edge States`
- **Dimensi**: 360 × 800 dp (Kompilasi Modular State)
- **Komponen State**:
  1. **Loading State (Skeleton Shimmer)**:
     - Placeholder abu-abu beranimasi shimmer pada kartu produk katalog dan baris keranjang belanja.
  2. **Gagal Koneksi Jaringan (Network Offline)**:
     - Ikon wifi silang (`Icons.wifi_off_rounded`, warna `#64748B`).
     - Teks: "Koneksi Terputus. Periksa kembali sambungan internet Anda.".
     - Tombol: "Muat Ulang".
  3. **Stok Tidak Mencukupi (Insufficient Stock Alert)**:
     - Banner peringatan di atas item keranjang: "Stok Beras Pulen 5kg tersisa 2, tidak dapat memesan 3.".
     - Counter kuantitas otomatis mengunci di angka maksimal stok yang tersedia.
  4. **Sesi Pengguna Berakhir (Session Expired)**:
     - Dialog modal: "Sesi Anda telah berakhir demi keamanan. Silakan masuk kembali dengan Google.".
  5. **Gagal Checkout / Pembayaran Kedaluwarsa (Payment Timeout)**:
     - Banner merah: "Batas waktu pembayaran 24 jam telah berakhir. Pesanan otomatis dibatalkan.".
     - Tombol: "Belanja Ulang Barang".
  6. **Pesanan Berhasil Dibuat (Order Success Screen)**:
     - Ikon centang hijau besar (`Icons.check_circle_rounded`, 72dp, warna `#2E7D32`).
     - Teks: "Pesanan Berhasil Dibuat!".
     - Nomor Pesanan `#TMG-ORD-001`, Total Tagihan `Rp113.500`.
     - Tombol Primer: "Bayar Sekarang", Tombol Sekunder: "Kembali ke Beranda".

```text
+------------------------------------------+
|               EDGE STATES                |
+------------------------------------------+
| 1. LOADING (SHIMMER)                     |
| [░░░░░░░░] [░░░░░░░░░░░░░░] [░░░░░░]     |
+------------------------------------------+
| 2. GAGAL KONEKSI                         |
|      📡x Koneksi Terputus                |
|      [      Coba Lagi      ]             |
+------------------------------------------+
| 3. STOK TIDAK CUKUP                      |
| ⚠️ Stok Beras tersisa 2, kuantitas       |
|    disesuaikan ke batas maksimal.        |
+------------------------------------------+
| 4. PESANAN BERHASIL DIBUAT               |
|                    ✅                    |
|          Pesanan Berhasil Dibuat!        |
|          #TMG-ORD-20261114-001           |
|            Total: Rp113.500              |
|        [      Bayar Sekarang     ]       |
|        [    Kembali ke Beranda   ]       |
+------------------------------------------+
```

---

## 4. Tabel Pemetaan Frame Figma $\rightarrow$ Requirement $\rightarrow$ Rute Flutter $\rightarrow$ Status Implementasi

| No | Nama Frame Figma | Kebutuhan SRS / Jira | Rute Flutter (`AppRouter`) | Komponen Widget Utama | Status Implementasi |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **01** | `05 — 01 Katalog ke Keranjang` | `TMG-54` / `PPL-13` | `/buyer/home` | `HomePage`, `BuyerProductCard`, `CartBadgeIcon` | **Live di Flutter (Catalog)**; Tombol `+ Keranjang` disiapkan Phase 3 |
| **02** | `05 — 02 Keranjang Terisi` | `TMG-54` / `PPL-13` | `/cart` | `CartPage`, `CartItemCard`, `CartController` | **Desain Siap (Draft)**; Masuk kode di Phase 3 |
| **03** | `05 — 03 Keranjang Kosong` | `TMG-54` / `PPL-13` | `/cart` | `EmptyCartView`, `AppButton` | **Desain Siap (Draft)**; Masuk kode di Phase 3 |
| **04** | `05 — 04 Checkout` | `TMG-54` / `PPL-13` | `/checkout` | `CheckoutPage`, `OrderSummarySection` | **Desain Siap (Draft)**; Masuk kode di Phase 3 |
| **05** | `05 — 05 Metode Pembayaran` | `TMG-65` / `ADR-006` | `/checkout/payment` | `PaymentMethodView`, `QrisView`, `VaView` | **Desain Siap (Konsep Duitku Sandbox)**; Backend TMG-64 |
| **06** | `05 — 06 Status Pesanan` | `TMG-58` / `PPL-14` | `/orders/:id` | `OrderTrackingPage`, `OrderStatusStepper` | **Desain Siap (Draft State Machine)**; Backend TMG-58 |
| **07** | `05 — 07 Riwayat Pesanan` | `TMG-58` / `PPL-16` | `/orders` | `OrderHistoryPage`, `OrderHistoryCard` | **Desain Siap (Draft)**; Backend TMG-58 |
| **08** | `05 — 08 Opsi Pengiriman` | `TMG-113` / `REQ-ORD-03` | Dialog / BottomSheet | `DeliveryOptionSelector` (Radius ≤ 3km Q20) | **Desain Siap (Draft)**; Integrasi Biteship TMG-112 |
| **09** | `05 — 09 Daftar Perlu Diantar` | `SRS Appendix C Q20` | `/owner/deliveries` | `DriverDeliveryPage`, `DeliveryTaskCard` | **Desain Siap (Khusus Kasir/Kurir)**; Role RBAC guarded |
| **10** | `05 — 10 Keadaan Khusus (Edge)`| DoD Quality Gates | Global App Widget | `Shimmer`, `NetworkErrorView`, `SuccessDialog` | **Desain Siap (Komponen Modular)** |

---

## 5. Catatan Serah Terima (Handoff Notes) untuk System Analyst & Frontend

1. **Untuk System Analyst (Aslih Maulana Syadat `@syadtt`)**:
   - Seluruh spesifikasi tata letak, hirarki teks, dan alur prototipe pada dokumen ini siap dikutip untuk **SRS Bab 3.1 (User Interfaces)** dan lampiran panduan pengguna aplikasi.
   - Status state machine pesanan telah diselaraskan dengan migrasi basis data PostgreSQL `000006_create_orders_table.up.sql` (`pending_payment`, `paid`, `processing`, `shipped`, `delivered`, `cancelled`).
   - Batas pengantaran gratis kurir toko resmi mengadopsi hasil konfirmasi pemilik toko pada **SRS Appendix C (Q20)**: radius maksimal 3 km dalam 1 desa/kelurahan yang sama.

2. **Untuk Frontend Developer & QA**:
   - Tidak ada ketergantungan paket pihak ketiga di luar yang sudah terdaftar di `pubspec.yaml`.
   - Menggunakan `CartItemModel` existing (`lib/data/models/cart_item_model.dart`) dan `ProductModel` existing.
   - Mengadopsi prinsip single source of truth: Aset foto sembako menggunakan path yang sama di `assets/images/products/` dan identitas nota/toko resmi adalah **Toko Muttoyah**.
