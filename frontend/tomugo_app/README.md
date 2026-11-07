# TOMUGO App (Frontend Flutter)

Aplikasi mobile Android resmi TOMUGO berbasis Flutter untuk Pembeli dan Pemilik Toko UMKM. (Platform: **Android Only**).

> **PENTING**: Seluruh aturan kontribusi, arsitektur, standar UI/UX, dan hak kepemilikan kode (Codeowner) diatur secara terpusat dalam:
> 
> 👉 **[Panduan & Aturan Main Frontend TOMUGO](../README.md)**

---

## Memulai Aplikasi (Getting Started)

### Prasyarat
- Flutter SDK v3.x atau lebih baru
- Dart SDK v3.x
- Android Studio / VS Code dengan ekstensi Flutter & Dart
- Perangkat Android fisik atau Emulator Android (API 26+)

### Menjalankan Aplikasi
```bash
# Masuk ke direktori aplikasi
cd frontend/tomugo_app

# Pasang dependensi
flutter pub get

# Jalankan aplikasi ke perangkat terhubung
flutter run
```

### Menjalankan Pengujian (Quality Check)
```bash
# Format kode
dart format --output=none --set-exit-if-changed lib test

# Static analysis
flutter analyze

# Unit & Widget Testing
flutter test
```

---

## Tim Pengembang Frontend
- **Lead UI/UX & Frontend Engineer (Codeowner)**: Zakaria Mujur Prasetyo ([@ZekkCode](https://github.com/ZekkCode))
- **Scrum Master & Secondary Frontend**: Rafli Khiyanuran B ([@RafliKhiyanuranB](https://github.com/RafliKhiyanuranB))
