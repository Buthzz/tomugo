---
name: flutter-design-fidelity
description: Standar penerjemahan referensi Figma TOMUGO menjadi Flutter native UI berkualitas tinggi. Mengatur kepatuhan token warna #019FDE, tipografi, curved background, ikon, aset asli, Safe Area, larangan frame mockup ponsel, dan visual regression testing.
---

# Flutter Design Fidelity Skill — TOMUGO

Skill resmi untuk merekonstruksi, memvalidasi, dan menjaga fidelitas visual desain antarmuka mobile Flutter agar 100% presisi terhadap spesifikasi resmi Figma **TOMUGO (Toko Kelontong Modern)**.

---

## 1. Kapan Menggunakan Skill Ini

Gunakan skill ini setiap kali:
- Menerjemahkan frame atau node baru dari Figma TOMUGO ke dalam kode Flutter.
- Menyusun layout, tata letak, padding, margin, radius sudut, dan hierarki visual antarmuka.
- Membangun komponen header bukit melengkung (`CurvedWaveHeader`), kartu produk, form input, dan modal dialog.
- Mengintegrasikan aset gambar master logo, ikon SVG/vektor, dan ilustrasi karakter TOMUGO.
- Melakukan audit ketepatan warna, tipografi, dan kontras terhadap `docs/ui-ux/design-system.md`.
- Memperbaiki masalah responsivitas, overflow pixel kuning-hitam, atau pemotongan area oleh notch/kamera punch-hole.

---

## 2. Batasan & Aturan Desain Baku (Strict Constraints)

1. **LARANGAN KERAS: Frame Mockup Ponsel**:
   - DILARANG menggunakan gambar screenshot mockup smartphone (gambar yang memiliki bezel HP, kamera notch tiruan, atau tombol volume) sebagai aset UI di dalam aplikasi Flutter.
   - Screenshot Figma hanyalah **panduan acuan desain (design reference)**.
   - Seluruh elemen visual (background lengkungan biru, logo, teks, tombol, kartu barang, dan indikator) WAJIB direkonstruksi secara native menggunakan widget Flutter (`Container`, `CustomClipper`, `Text`, `ElevatedButton`, `Card`).
2. **Kepatuhan Palet Warna Resmi TOMUGO**:
   - Warna Brand Utama: **`#019FDE`** (`AppColors.primary`).
   - Warna Sekunder / Aksen Cerah: **`#38B6FF`** (`AppColors.secondary`).
   - Warna Gelap Brand: **`#008CC4`** (`AppColors.primaryDark`).
   - Palet Status:
     - Sukses: `#2E7D32` (Background: `#E8F5E9`)
     - Peringatan / Stok Menipis: `#ED6C02` (Background: `#FFF4E5`)
     - Bahaya / Stok Habis / Error: `#D32F2F` (Background: `#FFEBEE`)
   - Selalu ambil nilai warna dari konstanta baku di:
     [`lib/core/theme/app_colors.dart`](file:///E:/Kuliah/Semester%205/Pengembangan%20Perangkat%20Lunak%20A/ProjectPPL/Project/tomugo/frontend/tomugo_app/lib/core/theme/app_colors.dart).
   - JANGAN melakukan *hardcode* nilai warna hex acak di luar token tema yang disetujui.
3. **Proporsi dan Integritas Logo**:
   - Logo TOMUGO tidak boleh terdistorsi, gepeng, atau terpotong.
   - Gunakan selalu aspect ratio asli dari file master di `assets/images/Logo asli TOMUGO.png` atau widget `TomugoLogo`.
4. **Android Safe Area & Window Insets**:
   - Selalu gunakan `SafeArea` atau tangani `MediaQuery.of(context).padding` untuk melindungi konten dari status bar atas dan navigation bar bawah.
   - Atur `AnnotatedRegion<SystemUiOverlayStyle>` agar warna status bar dan navigation bar harmonis dengan latar belakang layar.
5. **Tipografi & Skala Teks**:
   - Gunakan skala tipografi TOMUGO:
     - Heading 1 (Entrance/Welcome): `24px - 28px`, `FontWeight.w800`, letter-spacing `-0.4`.
     - Heading 2 (Card Title / Section): `16px - 18px`, `FontWeight.w700`.
     - Body Text: `14px`, `FontWeight.w400 - w500`, line-height `1.4`.
     - Caption / Label Muted: `11px - 12px`, `FontWeight.w500`.
6. **Responsivitas Multi-Resolusi Tanpa Overflow**:
   - Antarmuka harus tampil sempurna tanpa overflow pada layar Android dari lebar 360dp (layar kecil) hingga 430dp (layar lebar).
   - Gunakan `SingleChildScrollView` untuk form input agar tidak terjadi `RenderFlex overflow` saat keyboard virtual Android muncul.
   - Gunakan `Flexible`, `Expanded`, atau `Wrap` pada baris teks yang berpotensi meluap.
7. **Anti-AI Slop**:
   - Hindari tampilan prototipe generik ala template umum. Pertahankan aksen khas TOMUGO:
     - Sudut melengkung halus: `BorderRadius.circular(12)` hingga `16`.
     - Bayangan lembut (*soft elevation*): elevasi rendah `0 - 2` dengan border tipis `#E0E0E0`.

---

## 3. Langkah Kerja Rekonstruksi Desain

### Langkah 1: Analisis Spesifikasi Figma
Buka dan pelajari:
1. `docs/ui-ux/design-system.md`: Spesifikasi token warna, tipografi, dan komponen dasar.
2. `docs/ui-ux/user-flow.md`: Alur navigasi dan status tampilan (loading, empty, success, error).
3. Screenshot referensi di folder `docs/ui-ux/assets/` untuk memverifikasi susunan layout.

### Langkah 2: Rekonstruksi Struktur Layar Native
Terapkan arsitektur layout hierarkis:
```text
Scaffold (Background White / ScaffoldBackground)
└── AnnotatedRegion<SystemUiOverlayStyle>
    └── SafeArea (top/bottom aware)
        └── Column / SingleChildScrollView
            ├── Header Layer (CurvedWaveHeader / AppBar)
            ├── Content Layer (Padding 20-24px, Form, List, Cards)
            └── Fixed Action Layer (ElevatedButton, Bottom Navigation)
```

### Langkah 3: Pola Pembuatan Background Bukit Melengkung (Curved Wave)
Gunakan `CustomClipper<Path>` untuk menghasilkan lekukan mulus khas TOMUGO:
```dart
class HeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 36);
    path.quadraticBezierTo(
      size.width / 2,
      size.height,
      size.width,
      size.height - 36,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
```

### Langkah 4: Validasi & Perbandingan Visual
Jika emulator atau perangkat fisik terhubung via ADB:
1. Ambil screenshot layar berjalan:
   ```bash
   adb exec-out screencap -p > screenshot_current.png
   ```
2. Bandingkan secara berdampingan dengan screenshot Figma di `docs/ui-ux/assets/`.
3. Verifikasi keselarasan margin, padding, ukuran ikon, dan keterbacaan teks.

---

## 4. Acceptance Criteria

- [ ] Seluruh warna dan token UI mengacu ke `AppColors` TOMUGO (`#019FDE`).
- [ ] 0 pixel error / `RenderFlex overflow` di semua ukuran layar pengujian Android (360x640, 390x844, 412x915).
- [ ] Tidak ada frame mockup ponsel fisik yang dijadikan gambar di dalam widget.
- [ ] Logo dan ilustrasi menggunakan file master beresolusi tinggi tanpa distorsi aspek rasio.
- [ ] Seluruh teks antarmuka menggunakan Bahasa Indonesia baku yang jelas dan ramah pengguna.
