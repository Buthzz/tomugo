import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../profile/profile_page.dart';
import 'home_page.dart';

/// Shell Navigasi Bawah Khusus Pembeli TOMUGO (TMG-15 / TMG-15)
/// Memberikan bilah navigasi bawah resmi untuk peran Pembeli:
/// - Tab 0: Beranda (Katalog produk, pencarian, filter kategori, toggle Grid/List)
/// - Tab 1: Profil (Identitas pembeli, informasi toko, bantuan, dan logout aman)
/// Catatan: Tab Keranjang dan Pesanan ditunda secara resmi hingga endpoint transaksi tersedia.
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
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex >= 0 && widget.initialIndex < 2) {
      _currentIndex = widget.initialIndex;
    } else {
      _currentIndex = 0;
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      // Tab 0: Beranda Belanja Pembeli
      HomePage(
        onNavigateToProfile: () => _onTabSelected(1),
        showBottomNavInside: false,
      ),
      // Tab 1: Profil Pengguna Pembeli
      const ProfilePage(showBackButton: false),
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

    return Scaffold(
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
    );
  }
}
