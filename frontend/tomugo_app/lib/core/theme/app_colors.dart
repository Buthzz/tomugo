import 'package:flutter/material.dart';

/// Palet warna resmi Tomugo berdasarkan brand identity dan desain Figma
class AppColors {
  // Brand Colors (dari COLORPALLETE-TOMUGO.png)
  static const Color primary = Color(0xFF019FDE); // Biru Tomugo
  static const Color primaryDark = Color(0xFF0077A8);
  static const Color secondary = Color(0xFF00B6FF); // Sky blue aksen
  static const Color primaryLight =
      Color(0xFFE0F2FE); // Soft primary background
  static const Color backgroundLight = Color(0xFFF0F9FD); // Ice blue lembut
  static const Color scaffoldBackground = Color(0xFFF8FAFC); // Slate 50

  // Surface & Neutral
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF64748B); // Slate 500
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
  static const Color border = Color(0xFFE2E8F0); // Slate 200
  static const Color inputBackground = Color(0xFFFFFFFF);

  // Status & Alerts
  static const Color danger = Color(0xFFC62828); // Merah hapus / habis
  static const Color dangerLight = Color(0xFFFFEBEE);
  static const Color dangerText = Color(0xFFB71C1C);

  static const Color warning = Color(0xFFE65100); // Oranye/kuning menipis
  static const Color warningLight = Color(0xFFFFF8E1);
  static const Color warningText = Color(0xFFBF360C);

  static const Color success = Color(0xFF2E7D32); // Hijau sukses
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color successText = Color(0xFF1B5E20);

  // Badges & Tag
  static const Color ownerBadgeBg = Color(0xFF0077A8);
  static const Color ownerBadgeText = Colors.white;
  static const Color onlyOwnerBadgeBg = Color(0xFFE0F2FE);
  static const Color onlyOwnerBadgeText = Color(0xFF0284C7);
}
