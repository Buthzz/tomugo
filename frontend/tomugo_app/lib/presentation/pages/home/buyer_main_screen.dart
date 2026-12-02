import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/guided_tour_model.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../widgets/cart_feedback_snackbar.dart';
import '../../widgets/guided_tour_overlay.dart';
import '../../widgets/guided_tour_scope.dart';
import '../profile/profile_page.dart';
import 'home_page.dart';

/// Shell Navigasi Bawah Khusus Pembeli TOMUGO (TMG-15 / TMG-19)
/// Memberikan bilah navigasi bawah resmi untuk peran Pembeli:
/// - Tab 0: Beranda (Katalog produk, pencarian, filter kategori, toggle Grid/List)
/// - Tab 1: Profil (Identitas pembeli, informasi toko, bantuan, dan logout aman)
class BuyerMainScreen extends StatefulWidget {
  final int initialIndex;

  const BuyerMainScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<BuyerMainScreen> createState() => _BuyerMainScreenState();
}

class _BuyerMainScreenState extends State<BuyerMainScreen> {
  static const Set<TourRole> _allowedTourRoles = {
    TourRole.guest,
    TourRole.buyer,
  };

  late int _currentIndex;
  int _tabBeforeTour = 0;
  final GuidedTourTargetRegistry _tourRegistry = GuidedTourTargetRegistry();

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex >= 0 && widget.initialIndex < 2) {
      _currentIndex = widget.initialIndex;
    } else {
      _currentIndex = 0;
    }
    _tabBeforeTour = _currentIndex;

    if (_currentIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        GuidedTourController().maybeAutoStart(
          allowedShellRoles: _allowedTourRoles,
        );
      });
    }
  }

  void _onTabSelected(int index) {
    CartFeedbackSnackBar.dismiss(context);
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  void _replayGuidedTour() {
    _tabBeforeTour = _currentIndex;
    _onTabSelected(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GuidedTourController().startManualReplay(
        allowedShellRoles: _allowedTourRoles,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      // Tab 0: Beranda Belanja Pembeli (tanpa nested Scaffold agar SnackBar melayang di atas navbar)
      HomePage(
        onNavigateToProfile: () => _onTabSelected(1),
        onOpenGuidedTour: _replayGuidedTour,
        showBottomNavInside: false,
        embedInShell: true,
      ),
      // Tab 1: Profil Pengguna Pembeli
      ProfilePage(
        showBackButton: false,
        embedInShell: true,
        onReplayGuidedTour: _replayGuidedTour,
      ),
    ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    final List<BottomNavigationBarItem> navItems = const [
      BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home_rounded),
        label: 'Beranda',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.person_outline_rounded),
        activeIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ];

    return GuidedTourOverlay(
      registry: _tourRegistry,
      allowedRoles: _allowedTourRoles,
      onSwitchTab: _onTabSelected,
      onTourFinished: () {
        if (mounted && _currentIndex != _tabBeforeTour) {
          _onTabSelected(_tabBeforeTour);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: IndexedStack(
          index: safeIndex,
          children: pages,
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border, width: 1)),
          ),
          child: BottomNavigationBar(
            key: const ValueKey('buyer_bottom_navigation_bar'),
            currentIndex: safeIndex,
            onTap: _onTabSelected,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
            elevation: 0,
            items: navItems,
          ),
        ),
      ),
    );
  }
}
