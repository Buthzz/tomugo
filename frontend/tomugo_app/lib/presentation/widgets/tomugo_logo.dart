import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Widget logo resmi Tomugo dengan dukungan aset gambar dan fallback rendering aman.
class TomugoLogo extends StatelessWidget {
  final double height;
  final double? width;
  final bool isWhite;
  final bool showBadge;

  const TomugoLogo({
    super.key,
    this.height = 40,
    this.width,
    this.isWhite = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/Logo asli TOMUGO.webp',
      height: height,
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/images/tomugo_logo.webp',
          height: height,
          width: width,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return _buildFallbackLogo();
          },
        );
      },
    );
  }

  Widget _buildFallbackLogo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWhite
            ? Colors.white.withValues(alpha: 0.18)
            : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isWhite
              ? Colors.white.withValues(alpha: 0.35)
              : AppColors.primary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isWhite ? Colors.white : AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_bag_rounded,
              size: height * 0.45,
              color: isWhite ? AppColors.primary : Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'TOMUGO',
            style: TextStyle(
              fontSize: height * 0.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: isWhite ? Colors.white : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
