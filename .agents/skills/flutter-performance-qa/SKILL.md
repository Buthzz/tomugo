---
name: flutter-performance-qa
description: Standar Quality Assurance (QA) performa, audit kode, dan pengujian Flutter Mobile TOMUGO. Meliputi optimasi rebuild widget, 60/120 FPS profiling, DevTools, pencegahan memory leak, audit layout overflow, serta eksekusi quality gates (dart format, flutter analyze, flutter test).
---

# Flutter Performance & Quality Assurance Skill — TOMUGO

Skill resmi untuk memandu proses penjaminan mutu (QA), optimalisasi performa rendering, profiling memori, dan eksekusi pengujian otomatis pada aplikasi Flutter **TOMUGO (Toko Kelontong Modern)**.

---

## 1. Kapan Menggunakan Skill Ini

Gunakan skill ini setiap kali:
- Menjalankan gerbang kualitas (*Quality Gates*) sebelum membuat Pull Request ke branch `develop`.
- Menemukan indikasi patah-patah (*jank*), lag saat scrolling daftar produk yang panjang, atau frame drop saat animasi berjalan.
- Mengaudit dan mencegah kebocoran memori (*memory leak*) pada controller, focus node, atau text editor.
- Memeriksa adanya *layout overflow* (garis kuning-hitam) saat keyboard virtual muncul atau pada layar sempit.
- Mengukur penggunaan CPU, konsumsi RAM, dan frame rendering rate pada perangkat Android fisik.
- Menulis dan menjalankan suite *Unit Tests*, *Widget Tests*, serta *Integration Tests*.

---

## 2. Standar Target & Aturan Baku Kualitas

1. **Target Frame Rate Rendering**:
   - Minimum: **60 FPS** stabil (batas alokasi waktu rendering maksimum 16.6ms per frame).
   - Target Layar Modern: **120 FPS** (maksimum 8.33ms per frame pada perangkat refresh rate tinggi).
2. **Prinsip Bebas Jank (Anti-Jank Rules)**:
   - DILARANG menempatkan kalkulasi komputasi berat, pemformatan teks kompleks berulang, atau I/O di dalam method `build()`.
   - Gunakan kata kunci **`const`** pada semua konstruktor widget yang statis untuk mencegah rekalkulasi dan rebuild pohon widget yang tidak perlu (*unnecessary rebuild*).
   - Gunakan `RepaintBoundary` di sekitar area yang sering dianimasikan secara lokal agar tidak memicu repaint seluruh layar.
3. **Optimasi Rendering Daftar Produk (ListView Optimization)**:
   - Selalu gunakan `ListView.builder` (bukan `SingleChildScrollView` + `Column`) untuk daftar data yang dinamis.
   - Tetapkan `itemExtent` atau `prototypeItem` bila tinggi kartu seragam untuk mempercepat penghitungan geometri viewport.
   - Gunakan `findChildIndexCallback` jika urutan list dapat berpindah.
4. **Pencegahan Kebocoran Memori (Memory Leak Hygiene)**:
   - Setiap objek yang memiliki method `dispose()` WAJIB dipanggil di dalam lifecycle `State.dispose()`:
     - `TextEditingController`
     - `FocusNode`
     - `ScrollController`
     - `PageController`
     - `AnimationController`
     - `StreamSubscription`
5. **Optimasi Aset & Image Memory**:
   - Selalu gunakan resolusi gambar yang proporsional terhadap ukuran tampilan layar Android.
   - Hindari penggunaan widget `Opacity` murni jika dapat digantikan dengan warna yang memiliki nilai alpha langsung (`color.withValues(alpha: 0.5)`). Widget `Opacity` memaksa Flutter membuat off-screen buffer yang boros memori GPU.
6. **Eksekusi Wajib Tiga Tahap Quality Gates**:
   Sebelum kode diajukan ke git atau dinyatakan selesai, wajib menjalankan tiga perintah bertahap:
   ```bash
   # 1. Pastikan seluruh formatting kode Dart rapi dan seragam
   dart format --output=none --set-exit-if-changed lib test

   # 2. Analisis statis tanpa satupun peringatan atau eror
   flutter analyze

   # 3. Seluruh unit & widget tests wajib 100% lulus
   flutter test
   ```

---

## 3. Langkah Kerja Pengujian & Profiling

### Langkah 1: Pengukuran DevTools Performance Profiler
Jalankan aplikasi pada mode profile di perangkat Android fisik:
```bash
flutter run --profile
```
Buka URL DevTools di browser:
1. Periksa tab **Performance**:
   - Amati grafik frame rendering (UI thread & Raster thread).
   - Pastikan tidak ada grafik batang yang menembus garis batas 16.6ms (*jank bar* berwarna merah).
2. Periksa tab **Memory**:
   - Lakukan navigasi bolak-balik antara halaman Onboarding, Login, Katalog, dan Kasir sebanyak 10 kali.
   - Tekan tombol **GC (Garbage Collection)**.
   - Verifikasi memori kembali ke baseline tanpa menyisakan penumpukan objek State atau Controller (*retain cycle*).

### Langkah 2: Audit Layout Overflow pada Berbagai Layar
Gunakan widget test dengan variasi konfigurasi layar mobile Android:
```dart
void configureTestScreen(WidgetTester tester, {Size size = const Size(360, 640)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
```
Uji skenario:
1. Layar sempit: `360 x 640`
2. Layar standar Android: `412 x 915` (Google Pixel)
3. Kemunculan keyboard virtual (`viewInsets.bottom > 0`)

### Langkah 3: Penulisan Pengujian Berkualitas Tinggi
1. **Unit Test**: Uji controller logika murni tanpa dependensi widget framework (`test/unit/`).
2. **Widget Test**: Uji interaksi pengguna, penampilan elemen, validasi form, dan perpindahan status layar (`test/widget/`).
3. **Integration Test**: Uji simulasi end-to-end user journey dari entrance hingga penyelesaian pesanan (`test/integration/`).

---

## 4. Acceptance Criteria

- [ ] `dart format --output=none --set-exit-if-changed lib test` keluar dengan exit code `0` (tidak ada file yang belum terformat).
- [ ] `flutter analyze` menghasilkan output **"No issues found!"** (0 warning, 0 error).
- [ ] `flutter test` menghasilkan status **"All tests passed!"** (100% lulus tanpa kegagalan).
- [ ] Profiling pada perangkat Android berjalan stabil 60 FPS tanpa jank visual yang mengganggu.
- [ ] Semua controller dan focus node di-dispose secara bersih tanpa memory leak.
