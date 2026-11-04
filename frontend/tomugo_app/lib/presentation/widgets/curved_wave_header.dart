import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'tomugo_logo.dart';

/// Header melengkung khas Tomugo sesuai desain Figma (03 Masuk seluler & 03 Daftar pembeli)
class CurvedWaveHeader extends StatelessWidget {
  final double height;
  final Widget? centerWidget;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final Color backgroundColor;

  const CurvedWaveHeader({
    super.key,
    this.height = 200,
    this.centerWidget,
    this.showBackButton = false,
    this.onBackPressed,
    this.backgroundColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        // Background melengkung dengan ClipPath
        ClipPath(
          clipper: _WaveHeaderClipper(),
          child: Container(
            height: height + topPadding,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  backgroundColor,
                  backgroundColor == AppColors.primary
                      ? const Color(0xFF0088BF)
                      : backgroundColor,
                ],
              ),
            ),
          ),
        ),

        // Konten Header (Logo & Tombol Kembali)
        SafeArea(
          bottom: false,
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                // Tombol Back opsional
                if (showBackButton)
                  Positioned(
                    left: 16,
                    top: 12,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 22),
                      onPressed:
                          onBackPressed ?? () => Navigator.of(context).pop(),
                      splashRadius: 24,
                    ),
                  ),

                // Logo Tomugo di tengah
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: centerWidget ??
                        const TomugoLogo(
                          height: 52,
                          isWhite: true,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Clipper untuk menghasilkan lekukan kurva gelombang yang halus di bagian bawah
class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 38);

    // Titik kontrol lengkungan kurva
    final firstControlPoint = Offset(size.width / 2, size.height + 15);
    final firstEndPoint = Offset(size.width, size.height - 38);

    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
