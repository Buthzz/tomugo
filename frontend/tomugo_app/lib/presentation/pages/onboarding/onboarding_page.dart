import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/tomugo_logo.dart';
import '../auth/login_page.dart';
import '../auth/register_page.dart';

/// Halaman Onboarding & Entrance resmi TOMUGO
/// Arsitektur: Swipeable Content di atas + Persistent Fixed Bottom Navigation di bawah
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  String get _buttonLabel {
    switch (_currentPage) {
      case 0:
        return 'Mulai';
      case 1:
        return 'Lanjut';
      case 2:
      default:
        return 'Daftar';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handlePrimaryAction() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _navigateToRegister();
    }
  }

  void _navigateToLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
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
        backgroundColor: AppColors.primary,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF019FDE),
                Color(0xFF008CC4),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // 1. TOP BAR TETAP (Fixed Header: Logo TOMUGO & Tombol Lewati)
                _buildTopBar(),

                // 2. KONTEN SWIPEABLE (Hanya konten ini yang bergeser horizontal saat swipe)
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    children: [
                      // Slide 1: Entrance (Node 50-564)
                      _buildSlideContent(
                        illustrationAsset: 'assets/images/Belanja bersama.png',
                        badge: null,
                        headline: 'Belanja harian, dekat dari rumah',
                        description:
                            'Temukan kebutuhan sehari-hari dari toko di sekitarmu bersama TOMUGO.',
                        isWide: true,
                      ),

                      // Slide 2: Onboarding Belanja (Node 50-350)
                      _buildSlideContent(
                        illustrationAsset:
                            'assets/images/Pembeli dengan keranjang.png',
                        badge: null,
                        headline: 'Cek Stok, Keranjangin Belanja bisa Kirim!',
                        description:
                            'Lihat barang yang tersedia dan harganya sebelum memasukkan ke keranjang.',
                        isWide: false,
                      ),

                      // Slide 3: Onboarding Toko (Node 50-692)
                      _buildSlideContent(
                        illustrationAsset:
                            'assets/images/Belanja bersama-1.png',
                        badge: 'Ambil di toko • Diantar',
                        headline: 'Dari toko sekitar, sesuai caramu',
                        description:
                            'Ambil pesanan di toko atau pilih diantar sesuai layanan yang tersedia.',
                        isWide: true,
                      ),
                    ],
                  ),
                ),

                // 3. PERSISTENT FIXED BOTTOM AREA (Tetap diam saat swipe, tidak ikut bergerak)
                _buildFixedBottomArea(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Konten per slide di dalam PageView (Hanya teks & ilustrasi)
  Widget _buildSlideContent({
    required String illustrationAsset,
    required String? badge,
    required String headline,
    required String description,
    required bool isWide,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final availableWidth = constraints.maxWidth;
        final sceneHeight = (availableHeight * 0.58).clamp(180.0, 320.0);

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: availableHeight),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Hero Scene Ilustrasi dengan Kubah & Bukit Ground
                  _buildIllustrationScene(
                    assetPath: illustrationAsset,
                    height: sceneHeight,
                    width: availableWidth,
                    isWide: isWide,
                  ),

                  const SizedBox(height: 16),

                  // Badge chip opsional (Ambil di toko • Diantar)
                  if (badge != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Headline
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.4,
                      height: 1.25,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Description
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Text(
                      description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Scene ilustrasi dengan kubah cahaya dan bukit alas lengkung
  Widget _buildIllustrationScene({
    required String assetPath,
    required double height,
    required double width,
    required bool isWide,
  }) {
    return SizedBox(
      height: height,
      width: width,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Kubah latar belakang halus (Sky-blue dome)
          Positioned(
            bottom: 18,
            child: Container(
              width: isWide ? width * 0.82 : width * 0.68,
              height: height * 0.76,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.8,
                  colors: [
                    const Color(0xFF6EDDFF).withValues(alpha: 0.42),
                    const Color(0xFF38B6FF).withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(height * 0.45),
                  bottom: const Radius.circular(20),
                ),
              ),
            ),
          ),

          // 2. Bukit alas lengkung (Ground mound) tempat karakter berdiri
          Positioned(
            bottom: 2,
            child: ClipPath(
              clipper: _GroundMoundClipper(),
              child: Container(
                width: width * 0.88,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                ),
              ),
            ),
          ),

          // 3. Karakter ilustrasi asli
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6.0, top: 4.0),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.shopping_bag_rounded,
                    size: 85,
                    color: Colors.white.withValues(alpha: 0.9),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Fixed Top Bar: Logo TOMUGO di tengah, tombol Lewati di kanan
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Center(
              child: TomugoLogo(
                height: 44,
                isWhite: true,
              ),
            ),
            Positioned(
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _currentPage > 0 ? 1.0 : 0.0,
                child: TextButton(
                  onPressed: _currentPage > 0 ? _navigateToLogin : null,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  child: Text(
                    'Lewati',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Fixed Persistent Bottom Area: Dots + Primary Button + Link Masuk (Tetap diam saat swipe)
  Widget _buildFixedBottomArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Pagination Indicators (3 Dots)
          _buildPageIndicators(),

          const SizedBox(height: 18),

          // 2. Primary Action Button (Tinggi & koordinat tetap, label berubah halus)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _handlePrimaryAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Text(
                  _buttonLabel,
                  key: ValueKey<int>(_currentPage),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 3. Link Masuk (Tetap diam)
          GestureDetector(
            onTap: _navigateToLogin,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Sudah punya akun? ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const Text(
                    'Masuk',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  /// Indikator halaman satu set (3 dots putih halus sesuai Figma)
  Widget _buildPageIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = _currentPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 7,
          width: isActive ? 24 : 7,
          decoration: BoxDecoration(
            color:
                isActive ? Colors.white : Colors.white.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

/// Clipper untuk menghasilkan lekukan bukit alas tempat karakter berpijak
class _GroundMoundClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.quadraticBezierTo(
      size.width / 2,
      0,
      size.width,
      size.height,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
