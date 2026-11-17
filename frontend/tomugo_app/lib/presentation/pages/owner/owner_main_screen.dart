import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/product_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/pos_controller.dart';
import '../profile/profile_page.dart';
import 'owner_report_page.dart';
import 'owner_summary_page.dart';
import 'pos_cashier_page.dart';
import 'product_list_page.dart';
import 'widgets/owner_header.dart';
import 'widgets/receipt_dialog.dart';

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
    PosController().loadTransactions();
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

  /// Tampilan Pesanan & Transaksi Dinamis
  Widget _buildOrdersView() {
    final pos = PosController();
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          const OwnerHeader(
            title: 'Pesanan Masuk',
            subtitle: 'Daftar transaksi kasir & pesanan',
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: pos,
              builder: (context, _) {
                final transactions = pos.transactions;
                if (transactions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.receipt_long_outlined,
                            size: 56, color: AppColors.border),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada pesanan baru hari ini.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Transaksi pembayaran POS & online akan muncul di sini.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final totalOmzet = transactions.fold<int>(
                    0, (sum, tx) => sum + tx.totalAmount);

                return RefreshIndicator(
                  onRefresh: () => pos.loadTransactions(),
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Ringkasan Cepat Pesanan
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.payments_outlined,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${transactions.length} Transaksi Berhasil',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Total Omzet: ${ProductModel.formatRupiah(totalOmzet)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Daftar Kartu Pesanan
                      ...transactions.map((tx) {
                        final isQris = tx.paymentMethod
                                .toLowerCase()
                                .contains('qris') ||
                            tx.paymentMethod.toLowerCase().contains('online');
                        final paymentBadge = isQris ? 'QRIS (Duitku)' : 'Tunai';

                        final itemsSummary = tx.items
                            .map((it) => '${it.product.name} (${it.quantity}x)')
                            .join(', ');

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => ReceiptDialog.show(context, tx),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        tx.id,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.successLight,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'Lunas / Selesai',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.successText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isQris
                                              ? const Color(0xFFEFF6FF)
                                              : AppColors.backgroundLight,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          paymentBadge,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: isQris
                                                ? const Color(0xFF2563EB)
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Oleh: ${tx.cashierName}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${tx.timestamp.hour.toString().padLeft(2, '0')}:${tx.timestamp.minute.toString().padLeft(2, '0')} WIB',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  const Divider(
                                      height: 1, color: AppColors.border),
                                  const SizedBox(height: 10),
                                  Text(
                                    itemsSummary.isNotEmpty
                                        ? itemsSummary
                                        : 'Belanja Kasir POS',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total Pembayaran',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        tx.formattedTotal,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
