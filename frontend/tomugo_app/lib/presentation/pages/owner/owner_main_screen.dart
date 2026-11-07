import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../controllers/auth_controller.dart';
import 'owner_cashier_settings_page.dart';
import 'owner_report_page.dart';
import 'owner_summary_page.dart';
import 'pos_cashier_page.dart';
import 'product_list_page.dart';
import 'widgets/owner_header.dart';

class OwnerMainScreen extends StatefulWidget {
  final int initialIndex;

  const OwnerMainScreen({
    super.key,
    this.initialIndex = 2, // Default ke Tab 2 (Barang & Stok)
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
    // Kasir diarahkan default ke Tab 1 (POS Kasir) jika dipanggil dengan index 0
    if (role == UserRole.cashier && widget.initialIndex == 0) {
      _currentIndex = 1;
    } else {
      _currentIndex = widget.initialIndex;
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Definisi halaman dengan perlindungan RBAC (Phase 4 / PPL-02)
    final List<Widget> pages = [
      RouteGuard.protect(
        context: context,
        routeKey: '/owner/dashboard',
        featureName: 'Ringkasan Omzet Toko',
        requiredRoleName: 'Pemilik Toko',
        child: OwnerSummaryPage(onNavigateToTab: _onTabSelected),
      ),
      const PosCashierPage(),
      const ProductListPage(),
      _buildOrdersView(),
      RouteGuard.protect(
        context: context,
        routeKey: '/owner/report',
        featureName: 'Laporan Penjualan & Laba Usaha',
        requiredRoleName: 'Pemilik Toko',
        child: const OwnerReportPage(),
      ),
      RouteGuard.protect(
        context: context,
        routeKey: '/owner/cashier_settings',
        featureName: 'Manajemen Akun Kasir',
        requiredRoleName: 'Pemilik Toko',
        child: const OwnerCashierSettingsPage(),
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabSelected,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Ringkasan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calculate_outlined),
              label: 'Kasir',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Barang',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag_outlined),
              label: 'Pesanan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.insert_chart_outlined),
              label: 'Laporan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              label: 'Pengaturan',
            ),
          ],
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
