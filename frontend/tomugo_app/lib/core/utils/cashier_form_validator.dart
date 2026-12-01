import 'package:flutter/services.dart';

/// Validator dan normalizer terpadu untuk formulir akun kasir Google-only (TMG-88).
/// Menyelaraskan validasi frontend dengan kontrak backend `CreateCashierRequest`
/// & `UpdateCashierRequest` (`name: 2..100`, `email: valid`, `phone: 8..20`).
class CashierFormValidator {
  CashierFormValidator._();

  static final RegExp _emailPattern = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$",
  );

  static final RegExp _phoneSeparatorPattern = RegExp(r'[\s\-().]+');
  static final RegExp _normalizedPhonePattern = RegExp(r'^\+?[0-9]+$');

  /// Input formatter yang hanya mengizinkan angka, spasi, tanda hubung, dan '+'
  /// hingga maksimal 20 karakter sesuai batas kontrak backend.
  static List<TextInputFormatter> get phoneInputFormatters => [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-]')),
        LengthLimitingTextInputFormatter(20),
      ];

  /// Membersihkan spasi, tanda hubung, tanda kurung, dan titik dari nomor HP
  /// sebelum validasi dan pengiriman payload API.
  static String normalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(_phoneSeparatorPattern, '');
  }

  /// Validasi nama lengkap kasir sesuai kontrak backend (`min=2, max=100`).
  static String? validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return 'Nama lengkap kasir wajib diisi.';
    }
    if (name.length < 2) {
      return 'Nama lengkap kasir minimal 2 karakter.';
    }
    if (name.length > 100) {
      return 'Nama lengkap kasir maksimal 100 karakter.';
    }
    return null;
  }

  /// Validasi email akun Google kasir (format valid, bukan email Owner aktif,
  /// dan tidak duplikat dengan kasir lain yang sudah terdaftar).
  static String? validateGoogleEmail(
    String? value, {
    String? ownerEmail,
    Iterable<String> existingEmails = const [],
    String? ignoreEmail,
  }) {
    final email = (value ?? '').trim().toLowerCase();
    if (email.isEmpty) {
      return 'Email akun Google wajib diisi.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Format email akun Google tidak valid.';
    }

    final cleanOwner = ownerEmail?.trim().toLowerCase() ?? '';
    if (cleanOwner.isNotEmpty && email == cleanOwner) {
      return 'Email milik Pemilik Toko tidak dapat didaftarkan sebagai akun kasir.';
    }

    final cleanIgnored = ignoreEmail?.trim().toLowerCase() ?? '';
    for (final existing in existingEmails) {
      final normalized = existing.trim().toLowerCase();
      if (normalized.isEmpty || normalized == cleanIgnored) continue;
      if (normalized == email) {
        return 'Email akun Google tersebut sudah terdaftar sebagai kasir.';
      }
    }

    return null;
  }

  /// Validasi nomor HP kasir berdasarkan nilai terbaru setelah normalisasi whitespace.
  /// Selaras dengan batas backend (`min=8, max=20`) serta menolak karakter non-digit.
  static String? validatePhone(String? value) {
    final normalized = normalizePhone(value ?? '');
    if (normalized.isEmpty) {
      return 'Nomor HP wajib diisi.';
    }
    if (!_normalizedPhonePattern.hasMatch(normalized)) {
      return 'Nomor HP hanya boleh berisi angka.';
    }
    if (normalized.contains('+') && !normalized.startsWith('+')) {
      return 'Format awalan nomor HP tidak valid.';
    }

    final digitsOnly =
        normalized.startsWith('+') ? normalized.substring(1) : normalized;
    if (digitsOnly.length < 8) {
      return 'Nomor HP minimal 8 digit angka.';
    }
    if (digitsOnly.length > 15 || normalized.length > 20) {
      return 'Nomor HP maksimal 15 digit angka.';
    }
    return null;
  }
}
