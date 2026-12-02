import 'package:flutter/material.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../controllers/cart_controller.dart';
import 'cart_feedback_snackbar.dart';

/// Tombol Keranjang Belanja dengan Badge Dinamis untuk AppBar (TMG-54 / TMG-56)
class CartBadgeButton extends StatelessWidget {
  final VoidCallback? onTap;
  final Color iconColor;

  const CartBadgeButton({
    super.key,
    this.onTap,
    this.iconColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CartController(),
      builder: (context, _) {
        final count = CartController().itemCount;
        return IconButton(
          key: const ValueKey('cart_app_bar_button'),
          onPressed: () {
            CartFeedbackSnackBar.dismiss(context);
            if (onTap != null) {
              onTap!();
            } else {
              Navigator.of(context).pushNamed(AppRouter.cart);
            }
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.shopping_cart_outlined, color: iconColor),
              if (count > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    key: const ValueKey('cart_badge_container'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          tooltip: 'Keranjang Belanja ($count item)',
        );
      },
    );
  }
}
