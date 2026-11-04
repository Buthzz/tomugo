# Design System Tomugo

Dokumentasi standar sistem desain, token warna, tipografi, dan spesifikasi komponen antarmuka aplikasi Tomugo.

---

## 1. Palet Warna (Color Palette)

Berdasarkan berkas panduan `docs/ui-ux/assets/COLORPALLETE-TOMUGO.png`:

| Token | Nilai Hex | Pratinjau Visual | Penggunaan |
| --- | --- | --- | --- |
| `AppColors.primary` | `#019FDE` | 🟦 Biru Tomugo | Header utama, tombol CTA primer, navigasi aktif |
| `AppColors.secondary` | `#00B6FF` | 🔷 Sky Blue | Aksen gradasi, sorotan elemen interaktif |
| `AppColors.backgroundLight` | `#F0F9FD` | 🧊 Ice Blue | Latar belakang chip filter aktif, wadah thumbnail ikon |
| `AppColors.scaffoldBackground` | `#F8FAFC` | ⚪ Slate 50 | Latar belakang seluruh halaman |
| `AppColors.surface` | `#FFFFFF` | ⬜ Putih | Latar belakang Card, BottomSheet, formulir input |
| `AppColors.textPrimary` | `#0F172A` | ⬛ Slate 900 | Judul, label utama, nominal harga |
| `AppColors.textSecondary` | `#64748B` | 🔘 Slate 500 | Teks bantuan, subtitle, satuan barang |
| `AppColors.border` | `#E2E8F0` | ◽ Slate 200 | Border kartu, garis pembatas, garis input |

### Warna Status & Indikator Inventaris
| Status | Token Latar | Token Teks/Border | Keterangan |
| --- | --- | --- | --- |
| **Tersedia** | `#E8F5E9` (Green 50) | `#2E7D32` (Green 800) | Stok normal (> 5 barang) |
| **Menipis** | `#FFF8E1` (Amber 50) | `#E65100` (Orange 900) | Stok kritis (≤ 5 barang) |
| **Habis / Hapus** | `#FFEBEE` (Red 50) | `#C62828` (Red 800) | Stok kosong (0) / Tombol hapus |
| **Khusus Pemilik** | `#E0F2FE` (Sky 100) | `#0284C7` (Sky 600) | Label harga beli yang disembunyikan dari pembeli/kasir |

---

## 2. Tipografi (Typography)

Menggunakan font sistem material modern dengan penekanan hierarki:

- **H1 (Header Layar):** 24pt, SemiBold / ExtraBold (W800), warna putih pada latar primer.
- **H2 (Section Header):** 18pt, Bold (W700), warna `textPrimary`.
- **Title (Nama Produk):** 16pt, Bold (W700).
- **Price (Nominal Harga):** 15pt - 18pt, ExtraBold (W800).
- **Body & Input:** 14pt, Regular / Medium.
- **Helper & Caption:** 12pt - 13pt, Regular, warna `textSecondary`.
- **Badge / Tag:** 11pt - 12pt, Bold (W700).

---

## 3. Komponen Kunci (Components)

### A. Kartu Produk (Product Card)
- **Border Radius:** 16px
- **Border:** 1px solid `#E2E8F0`
- **Padding:** 16px
- **Elemen:** Thumbnail 56x56 (radius 12px), Nama produk, Satuan, Nominal Stok, Harga Jual, Harga Beli (Khusus Pemilik), Tombol Ubah (Outlined), dan Tombol Hapus (Elevated Merah).

### B. Formulir Input (Input Field)
- **Border Radius:** 12px
- **Background:** Putih
- **Active Border:** 1.5px `#019FDE`
- **Helper Text:** Berada tepat di bawah input dengan teks panduan jelas bagi pemilik warung.
