// Widget Tombol Resmi Google Sign-In sesuai Panduan Branding Google
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Tombol Resmi "Lanjutkan dengan Google"
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Lanjutkan dengan Google',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3C4043),
          disabledForegroundColor: Colors.grey[400],
          side: const BorderSide(color: Color(0xFFDADCE0), width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.primary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GoogleLogoIcon(size: 20),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3C4043),
                        letterSpacing: 0.1,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Ikon Vektor 4-Warna Resmi Google "G"
class GoogleLogoIcon extends StatelessWidget {
  final double size;

  const GoogleLogoIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = w / 2;

    // Cat warna resmi Google
    final redPaint = Paint()..color = const Color(0xFFEA4335);
    final yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final greenPaint = Paint()..color = const Color(0xFF34A853);
    final bluePaint = Paint()..color = const Color(0xFF4285F4);

    // Ketebalan cincin G
    final strokeW = radius * 0.42;
    final outerR = radius;
    final innerR = radius - strokeW;

    // 1. Busur Kuning (Kiri bawah ke kiri atas)
    final yellowPath = Path();
    yellowPath.arcTo(
      Rect.fromCircle(center: center, radius: outerR),
      2.356, // ~135 deg
      1.571, // 90 deg
      false,
    );
    yellowPath.arcTo(
      Rect.fromCircle(center: center, radius: innerR),
      2.356 + 1.571,
      -1.571,
      false,
    );
    yellowPath.close();
    canvas.drawPath(yellowPath, yellowPaint);

    // 2. Busur Merah (Kiri atas ke kanan atas)
    final redPath = Path();
    redPath.arcTo(
      Rect.fromCircle(center: center, radius: outerR),
      3.927, // ~225 deg
      1.571,
      false,
    );
    redPath.arcTo(
      Rect.fromCircle(center: center, radius: innerR),
      3.927 + 1.571,
      -1.571,
      false,
    );
    redPath.close();
    canvas.drawPath(redPath, redPaint);

    // 3. Busur Hijau (Bawah)
    final greenPath = Path();
    greenPath.arcTo(
      Rect.fromCircle(center: center, radius: outerR),
      0.785, // ~45 deg
      1.571,
      false,
    );
    greenPath.arcTo(
      Rect.fromCircle(center: center, radius: innerR),
      0.785 + 1.571,
      -1.571,
      false,
    );
    greenPath.close();
    canvas.drawPath(greenPath, greenPaint);

    // 4. Busur Biru + Bar horizontal kanan
    final bluePath = Path();
    bluePath.arcTo(
      Rect.fromCircle(center: center, radius: outerR),
      5.498, // ~315 deg
      1.571,
      false,
    );
    bluePath.arcTo(
      Rect.fromCircle(center: center, radius: innerR),
      5.498 + 1.571,
      -1.571,
      false,
    );
    bluePath.close();
    canvas.drawPath(bluePath, bluePaint);

    // Bar horizontal biru di tengah-kanan huruf G
    final barPaint = Paint()..color = const Color(0xFF4285F4);
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(center.dx - 1, center.dy - strokeW / 2, outerR * 2,
          center.dy + strokeW / 2),
      Radius.circular(strokeW * 0.2),
    );
    canvas.drawRRect(barRect, barPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
