import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../auth/access_denied_page.dart';
import '../../widgets/cart_feedback_snackbar.dart';
import '../../widgets/guided_tour_overlay.dart';
import '../../widgets/guided_tour_scope.dart';
import '../profile/profile_page.dart';
import 'owner_report_page.dart';
import 'owner_summary_page.dart';
import 'pos_cashier_page.dart';
import 'product_list_page.dart';
import 'store_orders_page.dart';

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
  late int _tabBeforeTour;
  final GuidedTourTargetRegistry _tourRegistry = GuidedTourTargetRegistry();
  final ValueNotifier<int> _summaryRefreshTrigger = ValueNotifier<int>(0);
  final ValueNotifier<int> _ordersRefreshTrigger = ValueNotifier<int>(0);
  final ValueNotifier<int> _reportRefreshTrigger = ValueNotifier<int>(0);

  @override
  void dispose() {
    _summaryRefreshTrigger.dispose();
    _ordersRefreshTrigger.dispose();
    _reportRefreshTrigger.dispose();
    super.dispose();
  }

  Set<TourRole> _allowedRolesFor(UserRole? role) {
    if (role == UserRole.cashier) {
      return const {TourRole.cashier};
    }
    if (role == UserRole.owner || role == UserRole.admin) {
      return const {TourRole.owner};
    }
    return const {};
  }

  @override
  void initState() {
    super.initState();
    final auth = AuthController();
    final role = auth.userRole;
    final canAccessPortal = auth.isAuthenticated &&
        (role == UserRole.cashier ||
            role == UserRole.owner ||
            role == UserRole.admin);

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
    _tabBeforeTour = _currentIndex;

    if (!canAccessPortal) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = AuthController().accessToken;
      PosController().loadTransactions(token: token);
      // Segarkan katalog produk terautentikasi (/api/v1/products) agar stok terbaru & HPP Owner langsung sinkron.
      if (token != null && token.trim().isNotEmpty) {
        ProductController().fetchCatalogProducts(forceRefresh: true);
      }
    });

    final isProfileTab = (role == UserRole.cashier && _currentIndex == 2) ||
        (role != UserRole.cashier && _currentIndex == 4);
    if (!isProfileTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        GuidedTourController().maybeAutoStart(
          allowedShellRoles: _allowedRolesFor(AuthController().userRole),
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

    final auth = AuthController();
    final token = auth.accessToken?.trim();
    if (!auth.isAuthenticated || token == null || token.isEmpty) {
      return;
    }

    if (auth.userRole == UserRole.cashier) {
      if (index == 0) {
        ProductController().fetchCatalogProducts(forceRefresh: true);
      } else if (index == 1) {
        ProductController().fetchCatalogProducts(forceRefresh: true);
        if (!PosController().isLoadingTransactions) {
          PosController().loadTransactions(token: token);
        }
      }
    } else {
      if (index == 0) {
        _summaryRefreshTrigger.value++;
        ProductController().fetchCatalogProducts(forceRefresh: true);
        if (!PosController().isLoadingTransactions) {
          PosController().loadTransactions(token: token);
        }
      } else if (index == 1) {
        ProductController().fetchCatalogProducts(forceRefresh: true);
      } else if (index == 2) {
        _ordersRefreshTrigger.value++;
      } else if (index == 3) {
        _reportRefreshTrigger.value++;
      }
    }
  }

  void _replayGuidedTour() {
    final role = AuthController().userRole;
    _tabBeforeTour = _currentIndex;
    _onTabSelected(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GuidedTourController().startManualReplay(
        allowedShellRoles: _allowedRolesFor(role),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    final role = auth.userRole;
    final isCashier = role == UserRole.cashier;
    final isAuthorizedOwner = role == UserRole.owner || role == UserRole.admin;

    if (!auth.isAuthenticated || (!isCashier && !isAuthorizedOwner)) {
      return const AccessDeniedPage(
        featureName: 'Portal Pengelola Toko',
        requiredRole: 'Pemilik Toko / Kasir',
      );
    }
    final allowedTourRoles = _allowedRolesFor(role);

    // 1. Konfigurasi halaman berdasarkan peran pengguna (Phase 4 & Phase 5)
    final List<Widget> pages = isCashier
        ? [
            // Tab 0: Beranda (Katalog & pencarian produk kasir tanpa harga beli)
            const ProductListPage(),
            // Tab 1: Kasir (POS Transaksi)
            PosCashierPage(
              showBackButton: false,
              onOpenGuidedTour: _replayGuidedTour,
            ),
            // Tab 2: Profil Kasir
            ProfilePage(
              showBackButton: false,
              onReplayGuidedTour: _replayGuidedTour,
            ),
          ]
        : [
            // Tab 0: Ringkasan
            RouteGuard.protect(
              context: context,
              routeKey: '/owner/dashboard',
              featureName: 'Ringkasan Omzet Toko',
              requiredRoleName: 'Pemilik Toko',
              child: OwnerSummaryPage(
                onNavigateToTab: _onTabSelected,
                onOpenGuidedTour: _replayGuidedTour,
                refreshTrigger: _summaryRefreshTrigger,
              ),
            ),
            // Tab 1: Barang & Stok
            const ProductListPage(),
            // Tab 2: Pesanan Masuk (Online & Toko)
            StoreOrdersPage(
              showBackButton: false,
              refreshTrigger: _ordersRefreshTrigger,
            ),
            // Tab 3: Laporan Penjualan & Laba Usaha
            RouteGuard.protect(
              context: context,
              routeKey: '/owner/report',
              featureName: 'Laporan Penjualan & Laba Usaha',
              requiredRoleName: 'Pemilik Toko',
              child: OwnerReportPage(
                refreshTrigger: _reportRefreshTrigger,
              ),
            ),
            // Tab 4: Profil Pemilik Toko
            ProfilePage(
              showBackButton: false,
              onReplayGuidedTour: _replayGuidedTour,
            ),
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

    return GuidedTourOverlay(
      registry: _tourRegistry,
      allowedRoles: allowedTourRoles,
      onSwitchTab: _onTabSelected,
      onTourFinished: () {
        if (mounted && _currentIndex != _tabBeforeTour) {
          _onTabSelected(_tabBeforeTour);
        }
      },
      child: Scaffold(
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
      ),
    );
  }
}
