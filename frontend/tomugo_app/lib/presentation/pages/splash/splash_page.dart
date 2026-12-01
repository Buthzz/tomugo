import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/auth_user_model.dart';
import '../../controllers/address_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../widgets/tomugo_logo.dart';
import '../home/buyer_main_screen.dart';
import '../onboarding/onboarding_page.dart';
import '../owner/owner_main_screen.dart';

/// Halaman Splash resmi Tomugo dengan transisi mulus ke Onboarding
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _animController.forward();

    _restoreAndNavigate();
  }

  Future<void> _restoreAndNavigate() async {
    final completer = Completer<void>();
    _timer = Timer(const Duration(milliseconds: 2000), completer.complete);

    final auth = AuthController();
    await Future.wait([
      completer.future,
      _hydratePersistedState(auth),
    ]);

    if (!mounted) return;

    Widget target = const OnboardingPage();
    if (auth.isAuthenticated) {
      final role = auth.userRole;
      if (role == UserRole.owner || role == UserRole.admin) {
        target = const OwnerMainScreen(initialIndex: 0);
      } else if (role == UserRole.cashier) {
        target = const OwnerMainScreen(initialIndex: 1);
      } else {
        target = const BuyerMainScreen();
      }
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  Future<void> _hydratePersistedState(AuthController auth) async {
    try {
      await auth.restoreSession();
      if (auth.isAuthenticated) {
        await auth.refreshProfile();
      }
      await CartController().restoreFromStorage();
      if (auth.isAuthenticated) {
        await AddressController().restoreFromStorage();
      }
    } catch (_) {
      // Abaikan kegagalan penyimpanan lokal agar alur masuk tetap berjalan sebagai tamu.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.primary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary,
                Color(0xFF0077A8),
              ],
            ),
          ),
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const TomugoLogo(
                      height: 72,
                      isWhite: true,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Belanja harian, dekat dari rumah',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
