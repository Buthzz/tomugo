# Spesifikasi Desain UI/UX: Pengaturan Pengantaran & Pemilihan Alamat (TMG-118)
*(Figma Mobile-First Design Specification & Handoff for SRS Bab 3.1)*

- **Tiket Jira Utama**: `TMG-118` (Desain Figma Layanan Checkout, Pembayaran, Status & Pengiriman)
- **Tiket Terkait**: `TMG-54` ([PPL-13] Pembeli dapat memesan melalui keranjang dan checkout), `TMG-56` (Frontend Keranjang & Checkout)
- **Desainer / Penanggung Jawab UI/UX**: Zakaria Mujur Prasetyo (`@ZekkCode`)
- **Tautan Berkas Master Figma**: [HAJJAH MUTTOYAH UMKM (Figma Dev Mode)](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM)
- **Halaman / Page Figma**: `05 | Pemesanan Online` — *Sub-alur 08: Cara Penerimaan & Alamat*
- **Baseline Viewport Mobile**: Android 393 × 852 dp (Material Design 3, Auto-Layout Responsive)
- **Prinsip Desain**: Mengadaptasi komposisi kartu & alur pemilihan referensi proyek secara proporsional tanpa menyalin data pribadi, tanpa warna merah, dan setia pada identitas brand **TOMUGO Biru `#019FDE`**.

---

## 1. Fondasi Sistem Desain & Token Visual (Design System Tokens)

### 1.1. Palet Warna (Color Palette)

| Token Desain | Nilai Hex | Peran Komponen |
| :--- | :--- | :--- |
| `AppColors.primary` | `#019FDE` | Warna utama TOMUGO, AppBar header, tab aktif "Diantar", border kartu terpilih, tombol CTA utama |
| `AppColors.primaryHover` | `#0188BD` | State tombol ditekan (pressed / splash) |
| `AppColors.primarySurface`| `#F0F9FD` | Latar belakang kartu terpilih (10% tint), badge info, wadah ikon toko |
| `AppColors.primaryBorder` | `#BAE6FD` | Garis tepi kartu info toko dan kartu terpilih |
| `AppColors.surface` | `#FFFFFF` | Latar kartu alamat tidak terpilih, formulir input, lembar dialog |
| `AppColors.scaffoldBackground` | `#F8FAFC` | Latar belakang halaman mobile (Slate 50) |
| `AppColors.textPrimary` | `#0F172A` | Teks utama, judul label alamat, nama penerima, nominal harga (Slate 900) |
| `AppColors.textSecondary` | `#475569` | Alamat lengkap, catatan patokan lokasi (Slate 600) |
| `AppColors.textMuted` | `#94A3B8` | Placeholder input, helper text, divider line (Slate 400) |
| `AppColors.border` | `#E2E8F0` | Border kartu netral, garis pembatas antar-item (Slate 200) |
| `AppColors.badgeUtamaBg` | `#E0F2FE` | Latar lencana status "Utama" (Sky 100) |
| `AppColors.badgeUtamaText` | `#0284C7` | Teks lencana status "Utama" (Sky 700) |
| `AppColors.error` | `#EF4444` | Pesan validasi error, border input cacat, tombol hapus alamat |
| `AppColors.errorSurface` | `#FEF2F2` | Latar belakang pesan error formulir (Red 50) |
| `AppColors.success` | `#16A34A` | Keterangan "Gratis (Rp0)" dan status toko buka (Green 600) |

### 1.2. Tipografi (Typography)

| Skala Tipografi | Ukuran (sp) | Bobot (Weight) | Penerapan |
| :--- | :--- | :--- | :--- |
| `TitleMedium` | 18 sp | SemiBold (600) | Judul AppBar "Cara Menerima Pesanan", "Tambah Alamat" |
| `TitleSmall` | 15 sp | SemiBold (600) | Label judul kartu alamat ("Rumah", "Kost", "Toko") |
| `BodyMedium` | 14 sp | Medium (500) | Nama penerima, judul formulir input |
| `BodySmall` | 13 sp | Regular (400) | Alamat lengkap jalan, nomor rumah, deskripsi instruksi |
| `LabelMedium` | 12 sp | Medium (500) | Catatan patokan kurir, jam buka toko, teks tombol kecil |
| `LabelSmall` | 11 sp | SemiBold (600) | Lencana "[ Utama ]", badge "[ Alamat Terpilih ]" |

### 1.3. Spacing & Elevasi (Spacing & Elevation)
- **Margin Horizontal Layar**: 16 dp (Padding kiri dan kanan halaman).
- **Jarak Antar Kartu**: 12 dp (Vertical list item spacing).
- **Corner Radius**:
  - Kartu alamat: 16 dp.
  - Segmented control / Tab toggle: 24 dp (Pill shape).
  - Tombol CTA Sticky: 12 dp.
  - Form TextField: 10 dp.
  - Lencana badge: 6 dp.
- **Touch Target**: Minimum tinggi 48 dp untuk seluruh elemen interaktif (tombol, input, switch).
- **Sticky Bottom Action**: Dibungkus `SafeArea` dengan latar putih `#FFFFFF`, border-top 1 dp `#E2E8F0`, padding 16 dp.

---

## 2. Diagram Alur Interaksi Pengguna (User Interaction Flow)

```mermaid
flowchart TD
    Start["05-04: Checkout Ringkasan\n(CheckoutPage)"] -->|Klik 'Ubah Cara Menerima'| F01["05-08A: Layar Cara Menerima Pesanan\n(Delivery / Pickup Switcher)"]
    
    F01 -->|Pilih Tab 'Diantar'| ViewDelivery["Tampilkan Daftar Alamat Tersimpan\n& Alamat Terpilih"]
    F01 -->|Pilih Tab 'Ambil di Toko'| ViewPickup["Tampilkan Info Lokasi Toko Muttoyah\n& Panduan Pengambilan (Rp0)"]
    
    ViewDelivery -->|Klik '+ Tambah Alamat'| FormAdd["05-08C: Formulir Tambah Alamat Baru"]
    ViewDelivery -->|Klik 'Ubah' pada Kartu Alamat| FormEdit["05-08D: Formulir Ubah Alamat"]
    ViewDelivery -->|Pilih Kartu Alamat Lain| UpdateSelect["Border Biru #019FDE Aktif\nBadge 'Alamat Terpilih' Pindah"]
    ViewDelivery -->|Klik 'Gunakan Alamat Ini'| ReturnCheckout["Kembali ke CheckoutPage\n(Data Pengantaran Diperbarui)"]
    
    ViewPickup -->|Klik 'Pilih Ambil di Toko'| ReturnCheckoutPickup["Kembali ke CheckoutPage\n(Metode: Pickup, Ongkir: Rp0)"]
    
    FormAdd -->|Simpan Berhasil| ViewDelivery
    FormEdit -->|Simpan Berhasil| ViewDelivery
    FormEdit -->|Hapus Alamat| ConfirmDelete["Dialog Konfirmasi Hapus"] --> ViewDelivery
    
    ViewDelivery -->|Jika Data 0 Alamat| StateEmpty["05-08E1: Empty State\nBelum Ada Alamat"]
    ViewDelivery -->|Jika Gagal Koneksi| StateError["05-08E2: Error State\nGagal Memuat Alamat"]
```

---

## 3. Spesifikasi Rinci Frame Desain (Frame Specifications)

### 3.1. Frame 01: `05 — 08A: Pilih Pengantaran (Mode Diantar)`
- **Tujuan**: Memungkinkan pembeli memilih metode pengiriman ke rumah/tujuan, melihat daftar alamat tersimpan, membedakan alamat utama dan alamat terpilih, serta menambahkan alamat baru.
- **Baseline Viewport**: 393 × 852 dp.
- **Struktur Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded` (24 dp, `#0F172A`).
     - Judul: `"Cara Menerima Pesanan"` (TitleMedium 18 sp, `#0F172A`).
     - Divider bawah: 1 dp `#E2E8F0`.
  2. **Segmented Control / Tab Switcher (48 dp)**:
     - Wadah kapsul abu-abu muda (`#F1F5F9`), padding 4 dp, margin 16 dp horizontal.
     - **Tab 1: "Diantar" (Aktif)**:
       - Latar: `#019FDE` (Biru TOMUGO), sudut rounded 20 dp.
       - Ikon: `Icons.local_shipping_outlined` (18 dp, putih).
       - Teks: `"Diantar"` (SemiBold 14 sp, putih).
     - **Tab 2: "Ambil di Toko" (Tidak Aktif)**:
       - Latar: transparan.
       - Ikon: `Icons.storefront_outlined` (18 dp, `#64748B`).
       - Teks: `"Ambil di Toko"` (Medium 14 sp, `#64748B`).
  3. **Banner Edukasi Kurir Toko (Policy Callout)**:
     - Container dengan border 1 dp `#BAE6FD`, latar `#F0F9FD`, radius 12 dp, margin 16 dp horizontal.
     - Ikon info: `Icons.info_outline` (20 dp, `#019FDE`).
     - Teks: *"Pengantaran gratis oleh kurir toko khusus warga dalam 1 desa (radius $\le$ 3 km dari Toko Muttoyah). Luar desa menggunakan kurir reguler."* (BodySmall 12 sp, line-height 1.4).
  4. **Subheader Daftar Alamat**:
     - Row dengan `MainAxisAlignment.spaceBetween`:
       - Teks: `"Daftar Alamat"` (SemiBold 15 sp, `#0F172A`).
       - Tombol aksi: `"+ Tambah Alamat"` (TextButton `#019FDE`, SemiBold 13 sp).
  5. **Kartu Alamat 1: Alamat Terpilih & Utama (Selected State)**:
     - Container: border 2 dp `#019FDE`, latar `#F0F9FD`, radius 16 dp, padding 16 dp.
     - Header baris 1:
       - Tag kiri: Judul `"Rumah Utama"` (SemiBold 15 sp, `#0F172A`) + Lencana `"[ Utama ]"` (Latar `#E0F2FE`, teks `#0284C7`, radius 4 dp, 11 sp).
       - Badge kanan atas: `"[ ✓ Alamat Terpilih ]"` (Latar `#019FDE`, teks `#FFFFFF`, radius 20 dp, padding 4x10 dp).
     - Baris kontak:
       - Teks: `"Budi Santoso • 0812-3456-7890"` (Medium 13 sp, `#334155`).
     - Baris alamat lengkap:
       - Teks: `"Jl. Melati No. 14, RT 02 / RW 01, Dusun Barat, Desa Kamal, Kec. Kamal, Kab. Bangkalan, Madura 69162"` (Regular 13 sp, `#475569`, maxLines: 3).
     - Baris catatan patokan:
       - Ikon catatan: `Icons.edit_note_rounded` (16 dp, `#64748B`).
       - Teks: `"Catatan: Pagar hitam depan pos ronda RT 02, cat rumah warna biru muda"` (Italic 12 sp, `#64748B`).
     - Baris aksi kartu:
       - Tombol: `[ Ubah Alamat ]` (OutlinedButton `#019FDE`, radius 8 dp, tinggi 32 dp).
  6. **Kartu Alamat 2: Alamat Tersimpan Lainnya (Unselected State)**:
     - Container: border 1 dp `#E2E8F0`, latar `#FFFFFF`, radius 16 dp, padding 16 dp.
     - Header baris:
       - Tag kiri: `"Toko Cabang / Tempat Usaha"` (SemiBold 15 sp, `#0F172A`).
       - Tombol kanan: `[ Pilih ]` (OutlinedButton border `#019FDE`, teks `#019FDE`, radius 8 dp, tinggi 32 dp).
     - Baris kontak: `"Budi Santoso • 0812-3456-7890"` (Medium 13 sp, `#334155`).
     - Baris alamat: `"Jl. Raya Telang No. 8, Perumahan Telang Indah, Kec. Kamal, Bangkalan 69162"`.
     - Baris aksi bawah (Row):
       - `[ Jadikan Alamat Utama ]` (TextButton `#019FDE`, 12 sp)
       - Divider vertikal: 1 dp `#E2E8F0`, tinggi 16 dp.
       - `[ Hapus ]` (TextButton `#EF4444`, 12 sp)
       - Divider vertikal: 1 dp `#E2E8F0`, tinggi 16 dp.
       - `[ Ubah ]` (TextButton `#64748B`, 12 sp)
  7. **Bottom Sticky Bar (SafeArea)**:
     - Tombol CTA: `[ Gunakan Alamat Ini ]` (ElevatedButton `#019FDE`, teks `#FFFFFF`, tinggi 48 dp, radius 12 dp).

```text
+-------------------------------------------------------+
| (<-)  Cara Menerima Pesanan                           |
+-------------------------------------------------------+
| [        (Diantar)       |     Ambil di Toko        ] |
+-------------------------------------------------------+
| ℹ️ Pengantaran gratis khusus warga dalam 1 desa       |
|    (radius <= 3 km). Operasional: 07.00 - 21.00 WIB   |
+-------------------------------------------------------+
| Daftar Alamat                       + Tambah Alamat   |
|                                                       |
| +---------------------------------------------------+ |
| | Rumah Utama  [ Utama ]        [ ✓ Alamat Terpilih]| |
| |                                                   | |
| | Budi Santoso • 0812-3456-7890                     | |
| | Jl. Melati No. 14, RT 02 / RW 01, Desa Kamal,     | |
| | Kec. Kamal, Kab. Bangkalan, Madura 69162          | |
| |                                                   | |
| | 📝 Catatan: Pagar hitam depan pos ronda RT 02     | |
| |                                                   | |
| | [ Ubah Alamat ]                                   | |
| +---------------------------------------------------+ |
|                                                       |
| +---------------------------------------------------+ |
| | Tempat Usaha                            [ Pilih ] | |
| |                                                   | |
| | Budi Santoso • 0812-3456-7890                     | |
| | Jl. Raya Telang No. 8, Perum. Telang Indah, Kamal | |
| |                                                   | |
| | [Jadikan Alamat Utama]   |   [Hapus]   |   [Ubah] | |
| +---------------------------------------------------+ |
+-------------------------------------------------------+
| [                 Gunakan Alamat Ini                ] |
+-------------------------------------------------------+
```

---

### 3.2. Frame 02: `05 — 08B: Pilih Pengambilan di Toko (Mode Pickup)`
- **Tujuan**: Memungkinkan pembeli mengambil pesanan secara mandiri langsung di Toko Muttoyah tanpa memerlukan alamat kirim dan tanpa biaya ongkir (Rp0).
- **Baseline Viewport**: 393 × 852 dp.
- **Struktur Komponen Auto-Layout**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded` (24 dp).
     - Judul: `"Cara Menerima Pesanan"`.
  2. **Segmented Control (48 dp)**:
     - **Tab 1: "Diantar" (Tidak Aktif)**: Latar transparan, teks `#64748B`.
     - **Tab 2: "Ambil di Toko" (Aktif)**: Latar `#019FDE`, ikon toko putih, teks putih.
  3. **Identitas Toko Fisik (Store Identification Card)**:
     - Container: border 1.5 dp `#BAE6FD`, latar `#F0F9FD`, radius 16 dp, padding 16 dp.
     - Baris 1 (Header Toko):
       - CircleAvatar: 44 dp `#019FDE` dengan ikon toko `Icons.storefront_rounded` putih.
       - Kolom informasi:
         - Nama toko: `"Toko Muttoyah"` (Bold 16 sp, `#0F172A`).
         - Lencana: `"[ Mitra Resmi TOMUGO ]"` (Latar `#E0F2FE`, teks `#0284C7`, radius 4 dp, 11 sp).
         - Penanggung jawab: `"Pemilik: Ibu Muttoyah"` (Regular 12 sp, `#64748B`).
     - Divider horizontal: 1 dp `#E2E8F0`, margin 12 dp vertical.
     - Baris 2 (Lokasi Toko):
       - Ikon: `Icons.location_on_outlined` (18 dp, `#019FDE`).
       - Teks: `"Jl. Raya Kamal No. 15, Desa Kamal, Kec. Kamal, Kabupaten Bangkalan, Madura, Jawa Timur 69162"` (Regular 13 sp, `#334155`).
     - Baris 3 (Jam Operasional):
       - Ikon: `Icons.access_time_rounded` (18 dp, `#019FDE`).
       - Teks: `"Buka Setiap Hari: 07.00 – 21.00 WIB"` (Medium 13 sp, `#0F172A`).
     - Baris 4 (Kontak Toko):
       - Ikon: `Icons.phone_outlined` (18 dp, `#019FDE`).
       - Teks: `"0812-3456-7890"` (Medium 13 sp, `#334155`).
  4. **Kartu Panduan Pengambilan Pesanan (Step-by-Step Guide)**:
     - Container: border 1 dp `#E2E8F0`, latar `#FFFFFF`, radius 16 dp, padding 16 dp.
     - Judul: `"Panduan Pengambilan di Toko"` (SemiBold 14 sp, `#0F172A`).
     - Langkah 1: `"1. Selesaikan pembayaran pesanan online via QRIS atau Virtual Account."`
     - Langkah 2: `"2. Tunggu status pesanan berubah menjadi 'Siap Diambil'."`
     - Langkah 3: `"3. Kunjungi Toko Muttoyah dan tunjukkan Kode Pesanan (contoh: ORD-YYYYMMDD-XXXXXX) atau nomor HP Anda kepada kasir."`
     - Langkah 4: `"4. Kasir akan menyerahkan belanjaan yang telah disiapkan tanpa perlu antre belanja fisik."`
  5. **Ringkasan Biaya Pengambilan**:
     - Row dengan border 1 dp `#DCFCE7`, latar `#F0FDF4`, radius 10 dp, padding 12 dp.
     - Ikon: `Icons.check_circle_outline_rounded` (18 dp, `#16A34A`).
     - Teks: `"Biaya Pengambilan: Gratis (Rp0)"` (SemiBold 14 sp, `#16A34A`).
  6. **Bottom Sticky Bar (SafeArea)**:
     - Tombol CTA: `[ Pilih Ambil di Toko ]` (ElevatedButton `#019FDE`, tinggi 48 dp, radius 12 dp).

```text
+-------------------------------------------------------+
| (<-)  Cara Menerima Pesanan                           |
+-------------------------------------------------------+
| [        Diantar         |    (Ambil di Toko)       ] |
+-------------------------------------------------------+
| +---------------------------------------------------+ |
| | [🏪] Toko Muttoyah  [ Mitra Resmi TOMUGO ]        | |
| |      Pemilik: Ibu Muttoyah                        | |
| | ------------------------------------------------- | |
| | 📍 Jl. Raya Kamal No. 15, Desa Kamal,             | |
| |    Kec. Kamal, Kab. Bangkalan, Madura 69162       | |
| | 🕒 Buka Setiap Hari: 07.00 – 21.00 WIB            | |
| | 📞 0812-3456-7890                                 | |
| +---------------------------------------------------+ |
|                                                       |
| +---------------------------------------------------+ |
| | Panduan Pengambilan di Toko:                      | |
| | 1. Selesaikan pembayaran online hingga terverifikasi|
| | 2. Tunggu status pesanan menjadi 'Siap Diambil'   | |
| | 3. Datang ke toko & tunjukkan Kode Pesanan ke kasir|
| | 4. Ambil barang langsung tanpa antre fisik belanja | |
| +---------------------------------------------------+ |
|                                                       |
| [✓] Biaya Pengambilan: Gratis (Rp0)                   |
+-------------------------------------------------------+
| [               Pilih Ambil di Toko                 ] |
+-------------------------------------------------------+
```

---

### 3.3. Frame 03: `05 — 08C: Formulir Tambah Alamat Baru`
- **Tujuan**: Memungkinkan pembeli menambahkan lokasi pengantaran baru dengan validasi data yang bersih dan mudah dioperasikan dengan satu tangan.
- **Baseline Viewport**: 393 × 852 dp (Scrollable Form).
- **Form Structure & Input Specs**:
  1. **Top AppBar (56 dp)**:
     - Ikon kembali: `Icons.arrow_back_rounded` (24 dp).
     - Judul: `"Tambah Alamat Baru"` (TitleMedium 18 sp).
  2. **Field 1: Label Kategori Alamat**:
     - Label: `"Label Alamat *"` (Medium 13 sp, `#334155`).
     - Choice Chips:
       - `[ Rumah ]` (Aktif default: bg `#019FDE`, teks `#FFFFFF`, ikon check).
       - `[ Tempat Usaha / Toko ]` (Tidak aktif: border 1 dp `#CBD5E1`, teks `#475569`).
       - `[ Kos / Kontrakan ]` (Tidak aktif: border 1 dp `#CBD5E1`, teks `#475569`).
       - `[ Lainnya ]` (Tidak aktif: border 1 dp `#CBD5E1`, teks `#475569`).
  3. **Field 2: Nama Penerima**:
     - Label: `"Nama Lengkap Penerima *"` (Medium 13 sp, `#334155`).
     - Input: `TextFormField` (hint: `"Contoh: Budi Santoso"`, prefixIcon: `Icons.person_outline`).
     - Validasi: Wajib diisi, minimal 3 karakter.
  4. **Field 3: Nomor HP / WhatsApp**:
     - Label: `"Nomor Telepon / WhatsApp *"` (Medium 13 sp, `#334155`).
     - Input: `TextFormField` (keyboardType: `TextInputType.phone`, hint: `"Contoh: 081234567890"`, prefixIcon: `Icons.phone_outlined`).
     - Helper: `"Digunakan kurir toko untuk konfirmasi pengantaran"`.
     - Validasi: Wajib diisi, numerik, minimal 10 digit, maksimal 14 digit.
  5. **Field 4: Wilayah / Kecamatan Operasional**:
     - Label: `"Kecamatan & Wilayah *"` (Medium 13 sp, `#334155`).
     - Dropdown / Selector: `"Kec. Kamal, Kab. Bangkalan, Jawa Timur"` (Opsi wilayah radius pelayanan Toko Muttoyah).
     - Validasi: Wajib memilih wilayah yang didukung sistem.
  6. **Field 5: Alamat Lengkap**:
     - Label: `"Alamat Lengkap Jalan, RT/RW, Dusun *"` (Medium 13 sp, `#334155`).
     - Input: `TextFormField` (maxLines: 3, hint: `"Tuliskan nama jalan, nomor rumah, blok, RT/RW, atau dusun"`, prefixIcon: `Icons.home_outlined`).
     - Validasi: Minimal 10 karakter agar lokasi akurat.
  7. **Field 6: Catatan Patokan Lokasi (Opsional)**:
     - Label: `"Catatan Patokan untuk Kurir (Opsional)"` (Medium 13 sp, `#334155`).
     - Input: `TextFormField` (hint: `"Contoh: Pagar hijau seberang musala, cat rumah krem"`, prefixIcon: `Icons.edit_note_rounded`).
  8. **Field 7: Toggle Jadikan Alamat Utama**:
     - SwitchListTile dengan latar `#F8FAFC`, border 1 dp `#E2E8F0`, radius 12 dp:
       - Judul: `"Jadikan sebagai alamat utama"` (SemiBold 14 sp, `#0F172A`).
       - Subtitle: `"Otomatis terpilih saat melakukan pesanan berikutnya."` (Regular 12 sp, `#64748B`).
       - Switch: `#019FDE` aktif / nonaktif.
  9. **Bottom Sticky Bar (SafeArea)**:
     - Tombol CTA: `[ Simpan Alamat ]` (ElevatedButton `#019FDE`, tinggi 48 dp, radius 12 dp).

```text
+-------------------------------------------------------+
| (<-)  Tambah Alamat Baru                              |
+-------------------------------------------------------+
| Label Alamat *                                        |
| [ ✓ Rumah ]  [ Tempat Usaha ]  [ Kos ]  [ Lainnya ]   |
|                                                       |
| Nama Lengkap Penerima *                               |
| [ 👤 Budi Santoso                                   ] |
|                                                       |
| Nomor HP / WhatsApp *                                 |
| [ 📞 081234567890                                   ] |
| ℹ️ Digunakan kurir toko untuk konfirmasi pesanan       |
|                                                       |
| Kecamatan & Wilayah *                                 |
| [ 📍 Kec. Kamal, Kab. Bangkalan, Madura           (v) ] |
|                                                       |
| Alamat Lengkap *                                      |
| [ 🏠 Jl. Melati No. 14, RT 02 / RW 01, Dusun Barat, ] |
| [    Desa Kamal, 69162                              ] |
|                                                       |
| Catatan Patokan Kurir (Opsional)                      |
| [ 📝 Pagar hitam depan pos ronda RT 02              ] |
|                                                       |
| +---------------------------------------------------+ |
| | Jadikan sebagai alamat utama                  (o) | |
| | Otomatis terpilih saat checkout berikutnya        | |
| +---------------------------------------------------+ |
+-------------------------------------------------------+
| [                   Simpan Alamat                   ] |
+-------------------------------------------------------+
```

---

### 3.4. Frame 04: `05 — 08D: Formulir Ubah Alamat Tersimpan`
- **Tujuan**: Memungkinkan pembeli memperbarui rincian alamat atau menghapus alamat yang tidak lagi digunakan.
- **Baseline Viewport**: 393 × 852 dp.
- **Perbedaan dari Form Tambah**:
  1. **Top AppBar**: Dilengkapi tombol aksi `Icons.delete_outline` (22 dp, `#EF4444`) di sudut kanan atas dengan dialog konfirmasi sebelum penghapusan.
  2. **Field Data**: Seluruh field terisi data eksisting (`pre-filled`).
  3. **Proteksi Alamat Utama**: Jika alamat berstatus Alamat Utama, toggle switch dalam status terkunci (disabled) dengan pesan: *"Alamat utama aktif. Tentukan alamat lain sebagai utama jika ingin mengubah status ini."*
  4. **Aksi Bawah**:
     - OutlinedButton: `[ Hapus Alamat ]` (border 1 dp `#EF4444`, teks `#EF4444`, tinggi 48 dp, lebar ~35%).
     - ElevatedButton: `[ Simpan Perubahan ]` (bg `#019FDE`, teks `#FFFFFF`, tinggi 48 dp, flex 1).

---

### 3.5. Frame 05: `05 — 08E: Keadaan Khusus & Galat (Edge States)`

#### State E1: Belum Ada Alamat Tersimpan (Empty State)
- **Komposisi Visual**:
  - Center container: padding 32 dp.
  - Circle container: 88 dp, latar `#F0F9FD`, ikon `Icons.location_off_outlined` (44 dp, `#019FDE`).
  - Judul: `"Belum Ada Alamat Pengantaran"` (Bold 16 sp, `#0F172A`).
  - Deskripsi: `"Tambahkan alamat rumah atau tempat tinggal Anda agar kurir Toko Muttoyah dapat mengantarkan belanjaan ke tujuan."` (Regular 13 sp, `#64748B`, textAlign center).
  - CTA Button: `[ + Tambah Alamat Sekarang ]` (ElevatedButton `#019FDE`, tinggi 46 dp, radius 12 dp).

#### State E2: Gangguan Koneksi / Gagal Memuat (Error State)
- **Komposisi Visual**:
  - Ikon: `Icons.cloud_off_rounded` (44 dp, `#94A3B8`).
  - Judul: `"Gagal Memuat Daftar Alamat"` (Bold 16 sp, `#0F172A`).
  - Deskripsi: `"Koneksi internet terputus atau server sedang dalam pemeliharaan. Silakan coba kembali."` (Regular 13 sp, `#64748B`).
  - CTA Button: `[ Coba Lagi ]` (OutlinedButton `#019FDE`, radius 10 dp).

#### State E3: Sedang Menyimpan Data (Saving / Loading State)
- Seluruh input form diset `enabled: false` (opacity 0.7).
- Tombol CTA menampilkan `CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)` dengan teks `"Menyimpan Alamat..."`.

#### State E4: Validasi Formulir Gagal (Form Validation Error)
- Border input berubah menjadi `#EF4444` (Merah).
- Teks error merah di bawah field terkait:
  - Nama: *"Nama penerima minimal 3 karakter"*.
  - HP: *"Nomor HP tidak valid (minimal 10 digit angka)"*.
  - Alamat: *"Alamat lengkap minimal 10 karakter"*.

---

## 4. Pemetaan Komponen Desain ke Kode Flutter (`frontend/tomugo_app`)

| Komponen Desain | Widget Flutter Resmi | File Lokasi Terkait |
| :--- | :--- | :--- |
| **Segmented Switcher** | `SegmentedButton<DeliveryMethod>` / Custom Row Container | `presentation/pages/checkout/widgets/delivery_mode_selector.dart` |
| **Kartu Alamat** | `AddressCard` (InkWell, Card, AnimatedContainer) | `presentation/pages/checkout/widgets/address_card.dart` |
| **Kartu Info Toko** | `StoreIdentityCard` (Info Toko Muttoyah) | `presentation/pages/checkout/widgets/store_pickup_card.dart` |
| **Form Input Alamat** | `TextFormField`, `DropdownButtonFormField`, `SwitchListTile` | `presentation/pages/checkout/add_address_page.dart` |
| **Sticky Action Bar** | `SafeArea` + `Container` + `ElevatedButton` | `presentation/widgets/bottom_sticky_bar.dart` |
| **Empty State** | `EmptyStateWidget` (Ikon, Judul, Pesan, CTA) | `presentation/widgets/empty_state_widget.dart` |

---

## 5. Kepatuhan Standar Kualitas (Quality Compliance)

1. **Anti-Slop & Zero-Confusion**:
   - Tidak meniru tampilan promosi belanja e-commerce besar (tidak ada voucher tebus murah, koin reward, atau diskon bertumpuk).
   - Fokus murni pada utilitas belanja kelontong lokal Madura (Toko Muttoyah).
2. **Kerahasiaan Data & Privasi**:
   - Seluruh nama orang, nomor HP, dan alamat pada spesifikasi adalah data placeholder netral yang aman untuk dipublikasikan pada SRS Bab 3.1.
3. **Pemberlakuan Zero Ongkir Palsu**:
   - Sesuai wawancara pemilik toko (**SRS Q20**), pengantaran oleh kurir toko untuk area dalam desa $\le$ 3 km adalah **Rp0 (Gratis Ongkir Desa)**, dan Ambil di Toko adalah **Rp0**. Biaya lain hanya berlaku untuk kurir reguler luar desa.
