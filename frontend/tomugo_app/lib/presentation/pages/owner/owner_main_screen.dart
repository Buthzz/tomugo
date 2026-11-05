import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/product_controller.dart';
import 'owner_cashier_settings_page.dart';
import 'owner_report_page.dart';
import 'owner_summary_page.dart';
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
      _buildCashierView(),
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
        decoration: BoxDecoration(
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

  /// Tampilan Kasir (Memvalidasi Kriteria Penerimaan 3: Perubahan langsung tampil di kasir)
  Widget _buildCashierView() {
    final controller = ProductController();
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final products = controller.allProducts;
        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: Column(
            children: [
              const OwnerHeader(
                title: 'Halaman Kasir',
                subtitle:
                    'Katalog barang aktif kasir · Sinkron langsung dengan data owner',
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.sync_rounded,
                          color: AppColors.success, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kriteria Penerimaan 3: Setiap perubahan harga & stok di tab Barang langsung otomatis tampil di sini.',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.successText,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.backgroundLight,
                          child: Icon(Icons.inventory_2_outlined,
                              color: AppColors.primary, size: 20),
                        ),
                        title: Text(
                          '${item.name} ${item.unit}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Stok: ${item.stock}'),
                        trailing: Text(
                          item.formattedSellingPrice,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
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
