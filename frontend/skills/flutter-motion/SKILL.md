---
name: flutter-motion
description: Panduan baku motion design dan animasi Flutter Mobile untuk TOMUGO. Meliputi implicit animations, explicit animations, staggered transitions, Hero transitions, PageView horizontal swipe hero, bottom sheet transitions, button feedback, dan AnimatedSwitcher dengan prinsip anti-jank serta kepatuhan reduced-motion.
---

# Flutter Motion & Animation Skill — TOMUGO

Skill resmi untuk merancang, mengimplementasikan, dan mengoptimalkan animasi serta transisi antarmuka mobile Flutter pada aplikasi **TOMUGO (Toko Kelontong Modern)**.

---

## 1. Kapan Menggunakan Skill Ini

Gunakan skill ini setiap kali:
- Mengimplementasikan alur swipeable entrance dan onboarding (misal: slide 1-3).
- Membuat transisi perubahan halaman atau pergantian tab navigasi.
- Menambahkan micro-interactions pada tombol (button tap ripple, elevation scale).
- Merancang pembukaan dialog, modal confirmation, atau bottom sheet transaksi kasir.
- Menerapkan transisi status dinamis (loading spinner, error shake/banner, success checkmark).
- Melakukan transisi antar-elemen bersama (*Shared Element Transition*) menggunakan `Hero`.
- Menganimasikan list item yang muncul secara bertahap (*staggered animation*).

---

## 2. Batasan & Aturan Baku (Strict Constraints)

1. **Flutter Built-in First**: Prioritaskan selalu widget animasi bawaan Flutter:
   - *Implicit Animations*: `AnimatedContainer`, `AnimatedOpacity`, `AnimatedCrossFade`, `AnimatedSwitcher`, `AnimatedPositioned`, `AnimatedPadding`.
   - *Explicit Animations*: `AnimationController`, `CurvedAnimation`, `SlideTransition`, `FadeTransition`, `ScaleTransition`.
   - Gunakan package eksternal (misal `flutter_animate`) hanya bila efek koreografi sangat kompleks dan telah disetujui Codeowner (`@ZekkCode`).
2. **Durasi Singkat & Konsisten**:
   - Micro-interaction (tombol, checkbox, switch): `100ms - 200ms`.
   - Transisi elemen UI lokal (banner feedback, accordion): `200ms - 300ms`.
   - Transisi halaman, BottomSheet, dan dialog: `300ms - 350ms` (maksimal `400ms`).
3. **Kurva Easing Alami**:
   - Masuk (Enter/In): `Curves.easeOutCubic`, `Curves.easeOutQuad`, atau `Curves.decelerate`.
   - Keluar (Exit/Out): `Curves.easeInCubic` atau `Curves.easeInQuad`.
   - Bergerak di dalam layar: `Curves.easeInOutCubic` atau `Curves.fastOutSlowIn`.
   - Hindari kurva `Curves.linear` untuk elemen visual organik.
4. **Disiplin Motion (Anti-Overkill)**:
   - DILARANG menganimasikan semua elemen dalam satu layar secara bersamaan karena memicu disorientasi visual.
   - DILARANG menggunakan animasi looping terus-menerus tanpa henti, kecuali untuk indikator proses aktif (seperti loading spinner).
5. **Aksesibilitas (Reduced-Motion)**:
   - Wajib memeriksa preferensi sistem pengguna:
     ```dart
     final bool reduceMotion = MediaQuery.of(context).disableAnimations;
     ```
   - Jika `disableAnimations == true`, hilangkan durasi atau lompat langsung ke state akhir (`Duration.zero`).
6. **Integritas Tata Letak (Zero Layout Jump)**:
   - Animasi tidak boleh menyebabkan elemen tetangga meloncat mendadak (*layout jumping*).
   - Selalu sediakan ruang tetap atau gunakan `SizeTransition` / `ClipRect` jika mengubah ukuran secara dinamis.
7. **Non-Blocking Interaction**:
   - Animasi transisi tidak boleh mengunci input pengguna atau memperlambat responsivitas tap.
8. **Aturan Khusus Onboarding TOMUGO**:
   - **HANYA area hero / konten tengah yang boleh bergerak horizontal (`PageView`)**.
   - Header atas (logo TOMUGO, tombol Lewati) dan Bottom Navigation (indikator titik, tombol aksi 'Mulai/Lanjut/Masuk', link Masuk) **WAJIB TETAP DIAM (Persistent/Stationary)** dan tidak ikut bergeser saat layar di-swipe.
9. **Manajemen Memori Bersih**:
   - Setiap `AnimationController` yang dialokasikan WAJIB di-dispose di dalam method `dispose()`.

---

## 3. Langkah Kerja Implementasi Animasi

### Langkah 1: Tentukan Kategori Animasi
- Apakah animasi hanya mengubah satu/dua properti visual (warna, ukuran, transparansi)?
  👉 Gunakan **Implicit Animation** (`AnimatedContainer`, `AnimatedOpacity`).
- Apakah animasi membutuhkan kontrol play, reverse, repeat, atau orkestrasi timeline?
  👉 Gunakan **Explicit Animation** (`AnimationController` + `SingleTickerProviderStateMixin`).
- Apakah animasi mengganti satu widget dengan widget lain pada tempat yang sama?
  👉 Gunakan **`AnimatedSwitcher`** dengan transisi fade/scale.

### Langkah 2: Contoh Pola Implementasi Baku

#### A. Micro-Interaction Umpan Balik Tombol (Scale Down on Press)
```dart
class AnimatedPressButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;

  const AnimatedPressButton({super.key, required this.child, required this.onPressed});

  @override
  State<AnimatedPressButton> createState() => _AnimatedPressButtonState();
}

class _AnimatedPressButtonState extends State<AnimatedPressButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
```

#### B. AnimatedSwitcher untuk Pergantian Status Loading & Konten
```dart
AnimatedSwitcher(
  duration: const Duration(milliseconds: 250),
  transitionBuilder: (child, animation) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
        child: child,
      ),
    );
  },
  child: isLoading
      ? const SizedBox(
          key: ValueKey('loading'),
          width: 24,
          height: 24,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
        )
      : const Text(
          'Simpan Perubahan',
          key: ValueKey('text'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
)
```

#### C. BottomSheet Transition yang Mulus (Modal Kasir & Filter)
```dart
showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  transitionAnimationController: AnimationController(
    vsync: navigator,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 240),
  ),
  builder: (ctx) => const PosPaymentSheet(),
);
```

---

## 4. Acceptance Criteria

- [ ] Seluruh animasi berjalan mulus pada 60 FPS (target 120 FPS pada layar berkemampuan ProMotion/120Hz).
- [ ] Tidak ada frame drop signifikan (jank bar merah pada DevTools Performance Profiler).
- [ ] Onboarding mempertahankan arsitektur: konten tengah swipeable, header & navigation bar bawah persistent.
- [ ] Semua `AnimationController` memiliki pemanggilan `dispose()`.
- [ ] Aplikasi tetap berfungsi secara proporsional saat mode *disable animations* diaktifkan di Android.
