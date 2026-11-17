# Spesifikasi Desain UI/UX: Keranjang Belanja & Checkout (TMG-118 / TMG-54 / TMG-56)
*(Figma Mobile-First Design Specification & Handoff for SRS Bab 3.1)*

- **Tiket Jira**:
  - `TMG-118`: Desain Figma Layanan Pemesanan Online, Keranjang, Checkout, & Pengantaran (Sprint 3)
  - `TMG-54`: [TMG-54] Pembeli dapat memesan melalui keranjang dan checkout
  - `TMG-56`: Implementasi Frontend Keranjang & Checkout
  - `TMG-55`: Dependensi Kontrak Backend REST API
- **Desainer / Lead Frontend**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Tautan Berkas Master Figma**: [HAJJAH MUTTOYAH UMKM (Figma Dev Mode)](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM) — `05 | Pemesanan Online`
- **Target Platform**: Android Mobile (Baseline: 393 × 852 dp, Material Design 3)
- **Tujuan Dokumen**: Panduan resmi antarmuka visual mobile, layout auto-layout, token warna, status interaktif, dan referensi implementasi Flutter (`frontend/tomugo_app`) untuk **SRS Bab 3.1 (User Interfaces)**.

---

## 1. Fondasi Sistem Desain & Visual Rules

### 1.1. Prinsip Utama Transformasi Referensi
Berdasarkan screenshot referensi proyek (`frontend/refrence_alfagift/1.png`, `2.png`, `3.png`):
1. **Identitas Warna**: Mengganti total warna merah Alfagift (`#D90000`) dengan **Biru TOMUGO `#019FDE`** sebagai warna primer dan sky blue `#00B6FF` sebagai aksen.
2. **Anti-Slop & Zero-Bloat**: Menghilangkan seluruh ornamen komersial e-commerce besar seperti promo *Tebus Murah*, koin poin loyalitas, kupon bertumpuk, atau banner iklan. Menjaga antarmuka tetap bersih, fokus, dan ringan.
3. **Privasi & Data Netral**: Seluruh data nama pembeli, alamat, dan nomor kontak menggunakan data placeholder netral yang aman untuk dipublikasikan pada SRS Bab 3.1 (`Budi Santoso`, `0812-3456-7890`, `Desa Kamal RT 02 / RW 01`).
4. **Katalog Produk Sembako Asli**: Menggunakan katalog produk resmi TOMUGO (Indomie Mi Goreng, Minyak Goreng 1L, Beras Pulen 5kg, Gula Pasir 1kg, Telur Ayam 1kg) berformat foto WebP proporsional (`BoxFit.contain`).
5. **Kebijakan Pengantaran UMKM Desa (SRS Q20)**: Kurir Toko untuk area dalam desa ($\le$ 3 km) adalah **Rp0 (Gratis Ongkir Desa)** dan Ambil di Toko adalah **Rp0**.

### 1.2. Token Warna Resmi

| Token Desain | Nilai Hex | Peran Antarmuka |
| :--- | :--- | :--- |
| `AppColors.primary` | `#019FDE` | Brand primer TOMUGO, AppBar, CTA "Lanjut ke Checkout", "Buat Pesanan", stepper `[+]` |
| `AppColors.primarySurface`| `#F0F9FD` | Latar kartu ringkasan alamat, wadah counter kuantitas, icon container |
| `AppColors.primaryBorder` | `#BAE6FD` | Border kartu alamat pengantaran dan callout info toko |
| `AppColors.surface` | `#FFFFFF` | Latar kartu produk, dialog konfirmasi, bottom sticky bar |
| `AppColors.scaffoldBackground` | `#F8FAFC` | Slate 50 latar belakang halaman |
| `AppColors.textPrimary` | `#0F172A` | Judul produk, nama toko, nominal harga Rupiah (Slate 900) |
| `AppColors.textSecondary` | `#64748B` | Satuan barang, deskripsi stok, subtotal item (Slate 500) |
| `AppColors.border` | `#E2E8F0` | Garis pembatas kartu, separator list (Slate 200) |
| `AppColors.badgeUtamaBg` | `#E0F2FE` | Latar badge "[ Utama ]" (Sky 100) — *bukan merah* |
| `AppColors.badgeUtamaText` | `#0284C7` | Teks badge "[ Utama ]" (Sky 700) |
| `AppColors.badgeHabisBg` | `#FEE2E2` | Latar badge "Stok Kosong" (Red 100) |
| `AppColors.badgeHabisText` | `#DC2626` | Teks badge "Stok Kosong" (Red 600) |
| `AppColors.statusPendingBg`| `#FFF7ED` | Latar badge status "Menunggu Pembayaran" (Orange 50) |
| `AppColors.statusPendingText`|`#C2410C` | Teks badge status "Menunggu Pembayaran" (Orange 700) |

---

## 2. Alur Prototipe & Navigasi (Prototype Flow)

```mermaid
flowchart TD
    Catalog["Katalog Produk\n(HomePage)"] -->|Klik '+ Keranjang'| PopulatedCart["Frame 02: Keranjang Terisi\n(CartPage)"]
    Catalog -->|Buka Keranjang saat 0 Item| EmptyCart["Frame 01: Keranjang Kosong\n(Empty State)"]
    
    PopulatedCart -->|Klik 'Ganti / Ubah'| AddressModal["Pilih Cara Menerima\n(Diantar / Ambil di Toko)"]
    AddressModal -->|Pilih Alamat Baru / Pickup| PopulatedCart
    
    PopulatedCart -->|Klik 'Lanjut ke Checkout'| CheckAuth{"Pengguna Sudah\nLogin?"}
    CheckAuth -->|Belum Login| LoginDialog["Dialog Masuk Akun\n(Guest Guard)"]
    CheckAuth -->|Sudah Login| CheckoutScreen["Frame 03: Ringkasan Checkout\n(CheckoutPage)"]
    
    CheckoutScreen -->|Pilih Pembayaran| PaymentModal["Pilih Metode Pembayaran\n(QRIS / VA Duitku)"]
    PaymentModal --> CheckoutScreen
    
    CheckoutScreen -->|Klik 'Buat Pesanan'| ServerCall{"Koneksi Server\n& Stok Valid?"}
    ServerCall -->|Gagal / Stok Habis / Error| CheckoutFailed["Frame 04: Checkout Gagal\n(Error Banner & Dialog)"]
    ServerCall -->|Berhasil (HTTP 201)| OrderCreated["Frame 05: Pesanan Berhasil\n(Status: Menunggu Pembayaran)"]
```

---

## 3. Spesifikasi Rinci 5 Frame Wajib

### 3.1. Frame 01: Keranjang Kosong (`Cart Empty State`)
- **Tujuan**: Menyajikan tampilan yang ramah, informatif, dan tidak membingungkan saat pengguna membuka keranjang tanpa barang.
- **Dimensi**: 393 × 852 dp.
- **Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded` (`#0F172A`).
     - Judul: `"Keranjang Belanja"` (TitleMedium 18 sp, `#0F172A`).
  2. **Empty Illustration & Copy (Center)**:
     - Lingkaran ilustrasi: Container 96 dp berlatar `#F0F9FD` dengan ikon `Icons.shopping_cart_outlined` (48 dp, `#019FDE`).
     - Judul: `"Keranjang Belanja Masih Kosong"` (Bold 18 sp, `#0F172A`).
     - Deskripsi: *"Yuk, isi keranjangmu dengan kebutuhan sembako segar dan berkualitas dari Toko Muttoyah!"* (Regular 13.5 sp, `#64748B`, textAlign: center, line-height: 1.4, max-width: 280 dp).
  3. **Call-to-Action (CTA)**:
     - Tombol: `[ Mulai Belanja Sekarang ]` (ElevatedButton `#019FDE`, teks `#FFFFFF`, tinggi 48 dp, radius 12 dp).
     - Aksi: Kembali ke halaman katalog pembeli (`HomePage`).

```text
+-------------------------------------------------------+
| (<-)  Keranjang Belanja                               |
+-------------------------------------------------------+
|                                                       |
|                                                       |
|                        [ 🛒 ]                         |
|                                                       |
|             Keranjang Belanja Masih Kosong            |
|                                                       |
|        Yuk, isi keranjangmu dengan kebutuhan sembako  |
|         segar berkualitas dari Toko Muttoyah!         |
|                                                       |
|         [       Mulai Belanja Sekarang        ]       |
|                                                       |
|                                                       |
+-------------------------------------------------------+
```

---

### 3.2. Frame 02: Keranjang Terisi (`Cart Populated State`)
- **Tujuan**: Menampilkan seluruh item belanja aktif, ringkasan pengantaran/pengambilan, pengaturan kuantitas, validasi batas stok, dan total belanja real-time.
- **Dimensi**: 393 × 852 dp (Scrollable List).
- **Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded`.
     - Judul: `"Keranjang Belanja (3)"` (TitleMedium 18 sp).
     - Aksi kanan: Tombol teks `"Hapus Semua"` (TextButton `#EF4444`, 13 sp, memicu dialog konfirmasi pembersihan keranjang).
  2. **Delivery & Address Header Banner (Sesuai Referensi Proyek Gambar 1)**:
     - Container: latar `#FFFFFF`, border-bottom 1 dp `#E2E8F0`, padding 12x16 dp.
     - Mode Pengantaran Aktif:
       - Row kiri: Ikon motor kurir biru (`#019FDE`) + Teks label `"Rumah Utama"` (Bold 13.5 sp) + Badge `[ Utama ]` (`#0284C7` pada latar `#E0F2FE`).
       - Teks alamat ringkas: `"Desa Kamal RT 02 / RW 01 • Budi Santoso"` (Regular 12 sp, `#64748B`, ellipsis).
       - Tombol kanan: `[ Ganti ]` (OutlinedButton border `#019FDE`, teks `#019FDE`, tinggi 30 dp, radius 8 dp).
     - *Jika Mode Ambil di Toko*:
       - Ikon toko `Icons.storefront_rounded` + Teks `"Ambil di Toko Muttoyah (Gratis Rp0)"` + Tombol `[ Ganti ]`.
  3. **Identitas Toko Mitra**:
     - Row: Ikon toko `Icons.storefront_rounded` (`#019FDE`) + Teks `"Toko Muttoyah • Mitra Resmi TOMUGO"` (SemiBold 12.5 sp, `#0F172A`).
  4. **Daftar Kartu Produk Keranjang (`ListView`)**:
     - **Item 1 (Stok Cukup / Normal)**:
       - Foto produk: Thumbnail persegi 64x64 dp, `BoxFit.contain`, foto WebP resmi Indomie Mi Goreng.
       - Kolom info:
         - Nama: `"Indomie Mi Goreng Original"` (SemiBold 14 sp, `#0F172A`).
         - Satuan: `"per bungkus (85g)"` (Regular 12 sp, `#64748B`).
         - Harga: `"Rp3.500"` (Bold 14.5 sp, `#019FDE`).
       - Stepper kuantitas (Row kanan bawah):
         - Tombol minus: Container 28x28 dp `[-]` (Ikon minus `#019FDE`). Jika kuantitas = 1, ikon berubah menjadi ikon tempat sampah `Icons.delete_outline` (`#EF4444`).
         - Angka kuantitas: Text `"3"` (SemiBold 14 sp, `#0F172A`, lebar 28 dp, textAlign: center).
         - Tombol plus: Container 28x28 dp `[+]` (Ikon plus `#FFFFFF`, latar `#019FDE`, radius 6 dp).
     - **Item 2 (Batas Maksimal Stok Tercapai)**:
       - Produk: Minyak Goreng 1L (Harga Rp14.000).
       - Kuantitas saat ini: 4 unit. Sisa stok toko = 4 unit.
       - Indikator peringatan: Teks oranye kecil `"Sisa stok tinggal 4"` (`#D97706`).
       - Tombol `[+]` dinonaktifkan (latar abu-abu `#CBD5E1`, ikon abu-abu).
     - **Item 3 (Stok Habis / Out of Stock)**:
       - Produk: Beras Pulen 5kg (Stok toko = 0).
       - Badge merah: `[ Stok Kosong ]` (Latar `#FEE2E2`, teks `#DC2626`).
       - Opacity kartu: 0.6. Stepper kuantitas terkunci.
       - Aksi: Tombol hapus item `[ Hapus ]` (`#EF4444`).
  5. **Bottom Sticky Bar (SafeArea)**:
     - Container putih berbayang tipis, padding 12x16 dp.
     - Row ringkasan:
       - Kolom kiri: Label `"Total Belanja:"` (12 sp, `#64748B`) + Nominal `"Rp38.500"` (Bold 18 sp, `#019FDE`).
       - Tombol kanan: `[ Lanjut ke Checkout ]` (ElevatedButton `#019FDE`, tinggi 48 dp, teks putih, radius 12 dp).

```text
+-------------------------------------------------------+
| (<-)  Keranjang Belanja (3)              Hapus Semua  |
+-------------------------------------------------------+
| [🛵] Rumah Utama [ Utama ]                  [ Ganti ] |
|      Desa Kamal RT 02 / RW 01 • Budi Santoso          |
+-------------------------------------------------------+
| 🏪 Toko Muttoyah • Mitra Resmi TOMUGO                 |
|                                                       |
| +---------------------------------------------------+ |
| | [Foto]  Indomie Mi Goreng Original                | |
| |         per bungkus                               | |
| |         Rp3.500                   [-]  3  [+]     | |
| +---------------------------------------------------+ |
|                                                       |
| +---------------------------------------------------+ |
| | [Foto]  Minyak Goreng 1L                          | |
| |         per botol                                 | |
| |         Rp14.000                  [-]  4  [+]     | |
| |         ⚠️ Sisa stok tinggal 4                     | |
| +---------------------------------------------------+ |
|                                                       |
| +---------------------------------------------------+ |
| | [Foto]  Beras Pulen 5kg                           | |
| |         [ Stok Kosong ]                  [🗑️ Hapus]| |
| |         Rp68.000                                  | |
| +---------------------------------------------------+ |
+-------------------------------------------------------+
| Total Belanja:                                        |
| Rp38.500                  [   Lanjut ke Checkout   ]  |
+-------------------------------------------------------+
```

---

### 3.3. Frame 03: Ringkasan Checkout (`Checkout Page`)
- **Tujuan**: Memverifikasi rincian pesanan, memilih metode pengiriman, mengonfirmasi identitas penerima, dan memilih metode pembayaran sebelum membuat pesanan resmi.
- **Dimensi**: 393 × 852 dp (Scrollable Form).
- **Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded`.
     - Judul: `"Ringkasan Checkout"` (TitleMedium 18 sp).
  2. **Seksi 1: Cara Penerimaan Pesanan**:
     - Segmented Button / Selector: `[ Diantar ]` atau `[ Ambil di Toko ]`.
     - Jika "Diantar": Menampilkan kartu alamat pengiriman lengkap, penerima `Budi Santoso (0812-3456-7890)`, tombol `[ Ganti Alamat ]`, dan opsi kurir:
       - Kurir Toko (Area Desa $\le$ 3 km): `Rp0 (Gratis Ongkir Desa)`.
       - Kurir Reguler / Ekspedisi (Luar Desa): `Rp10.000 flat`.
     - Jika "Ambil di Toko": Menampilkan kartu info Toko Muttoyah (Jl. Raya Kamal No. 15, 07.00–21.00 WIB) dan instruksi pengambilan. Biaya: `Rp0`.
  3. **Seksi 2: Rincian Barang yang Dipesan**:
     - Container putih, border 1 dp `#E2E8F0`, radius 12 dp, padding 12 dp.
     - Header seksi: `"Daftar Belanja (2 Barang)"` (SemiBold 13.5 sp).
     - Item ringkas: Nama barang, kuantitas (`x3`, `x2`), dan subtotal terhitung.
  4. **Seksi 3: Catatan Pesanan untuk Toko (Opsional)**:
     - Input field teks pendek (hint: `"Contoh: Mohon dikemas plastik rapat"`).
  5. **Seksi 4: Metode Pembayaran (Sesuai Referensi Gambar 3)**:
     - Container dengan border 1.5 dp `#019FDE` (terpilih), latar `#F0F9FD`, radius 12 dp, padding 14 dp.
     - Row: Ikon QRIS / Logo VA + Teks `"QRIS Dinamis (Duitku Sandbox)"` + Badge `[ Otomatis ]` + Tombol `[ Ganti ]`.
     - Helper text: *"Bisa dibayar menggunakan BCA, Mandiri, BRI, BNI, GoPay, OVO, DANA, ShopeePay."*
  6. **Seksi 5: Rincian Pembayaran (Payment Breakdown)**:
     - Total Harga Barang (2 item): `Rp38.500`
     - Biaya Pengiriman (Kurir Toko Desa): `Rp0 (Gratis)`
     - Biaya Layanan / Aplikasi: `Rp0`
     - Divider 1 dp `#E2E8F0`.
     - **Total Tagihan**: `Rp38.500` (Bold 16 sp, `#019FDE`).
  7. **Bottom Sticky Bar (SafeArea)**:
     - Row:
       - Kolom total: `"Total Pembayaran"` + `"Rp38.500"`.
       - Tombol: `[ Buat Pesanan ]` (ElevatedButton `#019FDE`, tinggi 48 dp, teks putih).

```text
+-------------------------------------------------------+
| (<-)  Ringkasan Checkout                              |
+-------------------------------------------------------+
| Cara Penerimaan:  [ (Diantar) | Ambil di Toko ]       |
|                                                       |
| Alamat Pengantaran:                         [ Ganti ] |
| Budi Santoso • 0812-3456-7890                         |
| Jl. Melati No. 14, RT 02 / RW 01, Desa Kamal          |
| Pilihan: Kurir Toko (Radius <= 3 km) - Gratis (Rp0)   |
+-------------------------------------------------------+
| Rincian Barang (2 Item)                               |
| • Indomie Mi Goreng (x3)                     Rp10.500 |
| • Minyak Goreng 1L (x2)                      Rp28.000 |
+-------------------------------------------------------+
| Catatan Pesanan (Opsional)                            |
| [ Mohon titipkan di teras rumah bila sepi           ] |
+-------------------------------------------------------+
| Metode Pembayaran                           [ Ganti ] |
| [🔲] QRIS Dinamis (Duitku Sandbox)        [ Otomatis ]|
|      Mendukung semua e-wallet & mobile banking        |
+-------------------------------------------------------+
| Rincian Pembayaran:                                   |
| Subtotal Produk                              Rp38.500 |
| Biaya Pengiriman (Kurir Toko)                Rp0      |
| Total Tagihan:                               Rp38.500 |
+-------------------------------------------------------+
| Total Tagihan:                                        |
| Rp38.500                     [     Buat Pesanan    ]  |
+-------------------------------------------------------+
```

---

### 3.4. Frame 04: Checkout Gagal / Galat (`Checkout Failed State`)
- **Tujuan**: Menangani kegagalan saat membuat pesanan (stok mendadak habis, kendala jaringan, atau sesi kedaluwarsa) tanpa merusak keranjang belanja pengguna.
- **Varian Galat**:
  1. **Galat Stok Tidak Cukup (`INSUFFICIENT_STOCK`)**:
     - Dialog / Bottom Sheet modal berlatar putih, radius 16 dp.
     - Ikon: `Icons.inventory_2_outlined` (`#DC2626`, 44 dp).
     - Judul: `"Stok Produk Tidak Mencukupi"` (Bold 16 sp).
     - Pesan: *"Stok Minyak Goreng 1L saat ini tersisa 2 botol (Anda meminta 4). Kuantitas keranjang telah disesuaikan dengan stok yang ada."*
     - Tombol: `[ Sesuaikan & Periksa Keranjang ]` (ElevatedButton `#019FDE`).
  2. **Galat Koneksi / Server Timeout**:
     - Banner merah di bagian atas formulir: `Icons.wifi_off_rounded` + *"Koneksi terputus. Silakan periksa jaringan dan tekan tombol Buat Pesanan kembali."*
     - Tombol checkout tidak dinonaktifkan permanen, pengguna dapat menekan tombol kembali (*retry safe* dengan header `Idempotency-Key`).
  3. **Galat Sesi Belum Masuk (Guest Mode)**:
     - Bottom sheet konfirmasi: `"Masuk Akun Diperlukan"`.
     - Deskripsi: *"Untuk memastikan pesanan tersimpan dan dapat dilacak, silakan masuk ke akun TOMUGO terlebih dahulu."*
     - Tombol aksi: `[ Masuk dengan Akun TOMUGO ]` (Mengarahkan ke `LoginPage`).

```text
+-------------------------------------------------------+
|                   [ ⚠️ Peringatan ]                   |
|                                                       |
|             Stok Produk Tidak Mencukupi               |
|                                                       |
|   Stok Minyak Goreng 1L saat ini hanya tersisa 2 botol|
|       (Anda meminta 4 botol).                         |
|                                                       |
|    Kuantitas di keranjang telah disesuaikan secara    |
|             otomatis dengan stok yang ada.            |
|                                                       |
|         [     Periksa Keranjang Kembali       ]       |
+-------------------------------------------------------+
```

---

### 3.5. Frame 05: Pesanan Berhasil Dibuat (`Order Created - Menunggu Pembayaran`)
- **Tujuan**: Menampilkan bukti konfirmasi bahwa pesanan resmi telah dibuat sesuai kriteria **TMG-54 #3** dengan status **"Menunggu Pembayaran"** (`pending_payment`).
- **Dimensi**: 393 × 852 dp.
- **Komponen Auto-Layout**:
  1. **Header Konfirmasi**:
     - Ikon sukses: Circle 72 dp berlatar `#FEF3C7` (Amber 100) dengan ikon `Icons.hourglass_top_rounded` (36 dp, `#D97706` - Amber 600).
     - Judul: `"Pesanan Berhasil Dibuat!"` (Bold 20 sp, `#0F172A`).
     - Subtitle: `"Selesaikan pembayaran sebelum batas waktu berakhir agar pesanan segera diproses toko."` (Regular 13 sp, `#64748B`, textAlign: center).
  2. **Badge Status Resmi (TMG-54 #3)**:
     - Badge kapsul: Latar `#FFF7ED`, border 1 dp `#FFEDD5`, padding 6x14 dp.
     - Teks: `[ ⏳ Menunggu Pembayaran ]` (Bold 13 sp, `#C2410C`).
  3. **Kartu Rincian Pesanan**:
     - Container putih, border 1 dp `#E2E8F0`, radius 16 dp, padding 16 dp.
     - Nomor Pesanan: `ORD-20261114-0001` (Bold 14 sp, `#019FDE`, tombol Salin).
     - Total Tagihan: `Rp38.500` (ExtraBold 20 sp, `#0F172A`).
     - Batas Waktu Pembayaran: `23 Jam 59 Menit (s/d 15 Nov 2026, 21:00 WIB)`.
     - Metode Pembayaran: `QRIS Dinamis (Duitku)`.
     - Cara Penerimaan: `Kurir Toko Muttoyah (Gratis Ongkir Desa)`.
     - Alamat Pengiriman: `Desa Kamal RT 02 / RW 01 • Budi Santoso`.
  4. **Instruksi Pembayaran Singkat**:
     - Wadah abu-abu `#F8FAFC`, radius 10 dp, padding 12 dp.
     - Teks panduan: *"Tekan tombol Bayar Sekarang untuk membuka kode QRIS atau nomor Virtual Account pembayaran Anda."*
  5. **Bottom Sticky Bar (SafeArea)**:
     - Tombol Primer: `[ Bayar Sekarang ]` (ElevatedButton `#019FDE`, tinggi 48 dp, teks putih).
     - Tombol Sekunder: `[ Lihat Daftar Pesanan Saya ]` (OutlinedButton `#019FDE`, tinggi 44 dp).

```text
+-------------------------------------------------------+
|                                                       |
|                       [ ⏳ ]                          |
|                                                       |
|               Pesanan Berhasil Dibuat!                |
|                                                       |
|               [ Menunggu Pembayaran ]                 |
|                                                       |
| +---------------------------------------------------+ |
| | No. Pesanan: ORD-20261114-0001            [Salin] | |
| | ------------------------------------------------- | |
| | Total Tagihan:                                    | |
| | Rp38.500                                          | |
| |                                                   | |
| | Batas Waktu Bayar: 23 Jam 59 Menit                | |
| | Metode: QRIS Dinamis (Duitku Sandbox)             | |
| | Penerimaan: Kurir Toko (Desa Kamal RT 02 / RW 01) | |
| +---------------------------------------------------+ |
|                                                       |
| ℹ️ Tekan Bayar Sekarang untuk scan QRIS pembayaran    |
|                                                       |
|         [             Bayar Sekarang           ]      |
|                                                       |
|         [        Lihat Pesanan Saya            ]      |
|                                                       |
+-------------------------------------------------------+
```

---

## 4. Pemetaan Komponen Desain ke Kode Flutter

| Komponen Desain | Widget Flutter | Penempatan di `frontend/tomugo_app` |
| :--- | :--- | :--- |
| **Halaman Keranjang** | `CartPage` (Stateful / AnimatedBuilder) | `lib/presentation/pages/cart/cart_page.dart` |
| **Address Summary Bar** | `AddressSummaryBanner` (InkWell, Card) | `lib/presentation/pages/cart/widgets/cart_address_banner.dart` |
| **Stepper Kuantitas** | `QuantityStepper` (`[-]` Qty `[+]`, Delete icon) | `lib/presentation/pages/cart/widgets/quantity_stepper.dart` |
| **Badge Stok Kosong** | `StockBadge` (Latar `#FEE2E2`, Teks `#DC2626`) | `lib/presentation/pages/home/widgets/buyer_product_card.dart` |
| **Halaman Checkout** | `CheckoutPage` (Form, RadioListTile) | `lib/presentation/pages/checkout/checkout_page.dart` |
| **Status Menunggu Bayar**| `OrderStatusBadge` (`pending_payment`) | `lib/presentation/pages/checkout/widgets/order_status_badge.dart` |
| **Bottom Sticky Bar** | `BottomStickyBar` (`SafeArea`, Container, Total) | `lib/presentation/widgets/bottom_sticky_bar.dart` |

---

## 5. Ringkasan Kepatuhan SRS Bab 3.1 & DoD TMG-118

- [x] **Kepatuhan Brand TOMUGO**: Menggunakan palet resmi `#019FDE`, Material Design 3 Android, dan bahasa Indonesia baku.
- [x] **Pembersihan Elemen Referensi**: Tidak ada elemen *Tebus Murah*, koin poin loyalitas, kupon Alfagift, atau warna merah.
- [x] **Kerahasiaan Data**: Seluruh data nama, nomor telepon, dan alamat adalah placeholder aman tanpa ekspos data pribadi.
- [x] **Integritas Status TMG-54**: Status pesanan baru terverifikasi sebagai **"Menunggu Pembayaran"** (`pending_payment`). Tidak ada simulasi transaksi lunas sebelum konfirmasi server.
- [x] **Konsistensi Katalog**: Menggunakan entitas barang yang sama dengan katalog sembako TOMUGO.
