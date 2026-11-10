import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../controllers/auth_controller.dart';
import '../profile/profile_page.dart';
import 'owner_report_page.dart';
import 'owner_summary_page.dart';
import 'pos_cashier_page.dart';
import 'product_list_page.dart';
import 'widgets/owner_header.dart';

/// Shell Navigasi Berbasis Peran TOMUGO V2 (Phase 4, Phase 5, Phase 7)
/// Owner memiliki tepat 5 tab (Ringkasan, Barang, Pesanan, Laporan, Profil)
/// Kasir memiliki tepat 3 tab (Beranda, Kasir POS, Profil)
class OwnerMainScreen extends StatefulWidget {
  final int initialIndex;

  const OwnerMainScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final role = AuthController().userRole;
    if (role == UserRole.cashier) {
      // Kasir: 3 tab (0: Beranda, 1: Kasir POS, 2: Profil)
      // Jika diarahkan dengan index 1 (seperti dari login), langsung buka Tab 1 (POS)
      if (widget.initialIndex >= 0 && widget.initialIndex < 3) {
        _currentIndex = widget.initialIndex;
      } else {
        _currentIndex = 1; // Default ke Kasir POS
      }
    } else {
      // Pemilik: 5 tab (0: Ringkasan, 1: Barang, 2: Pesanan, 3: Laporan, 4: Profil)
      if (widget.initialIndex >= 0 && widget.initialIndex < 5) {
        _currentIndex = widget.initialIndex;
      } else {
        _currentIndex = 0; // Default ke Ringkasan
      }
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = AuthController().userRole;
    final isCashier = role == UserRole.cashier;

    // 1. Konfigurasi halaman berdasarkan peran pengguna (Phase 4 & Phase 5)
    final List<Widget> pages = isCashier
        ? [
            // Tab 0: Beranda (Katalog & pencarian produk kasir tanpa harga beli)
            const ProductListPage(),
            // Tab 1: Kasir (POS Transaksi)
            const PosCashierPage(showBackButton: false),
            // Tab 2: Profil Kasir
            const ProfilePage(showBackButton: false),
          ]
        : [
            // Tab 0: Ringkasan
            RouteGuard.protect(
              context: context,
              routeKey: '/owner/dashboard',
              featureName: 'Ringkasan Omzet Toko',
              requiredRoleName: 'Pemilik Toko',
              child: OwnerSummaryPage(onNavigateToTab: _onTabSelected),
            ),
            // Tab 1: Barang & Stok
            const ProductListPage(),
            // Tab 2: Pesanan Masuk
            _buildOrdersView(),
            // Tab 3: Laporan Penjualan & Laba Usaha
            RouteGuard.protect(
              context: context,
              routeKey: '/owner/report',
              featureName: 'Laporan Penjualan & Laba Usaha',
              requiredRoleName: 'Pemilik Toko',
              child: const OwnerReportPage(),
            ),
            // Tab 4: Profil Pemilik Toko
            const ProfilePage(showBackButton: false),
          ];

    // Lindungi indeks agar selalu berada dalam jangkauan daftar tab
    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    // 2. Item navigasi BottomNavigationBar (Refinement V2 / Keputusan Desain Final)
    final List<BottomNavigationBarItem> navItems = isCashier
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart_rounded),
              label: 'Kasir (POS)',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Ringkasan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Barang',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment),
              label: 'Pesanan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.insert_chart_outlined),
              activeIcon: Icon(Icons.insert_chart),
              label: 'Laporan',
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

  /// Tampilan Pesanan Placeholder
  Widget _buildOrdersView() {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: const [
          OwnerHeader(
            title: 'Pesanan Masuk',
            subtitle: 'Daftar pesanan pembeli',
          ),
          Expanded(
            child: Center(
              child: Text(
                'Belum ada pesanan baru hari ini.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
