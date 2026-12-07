import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/store_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/product_controller.dart';
import '../../controllers/store_controller.dart';
import '../../widgets/guided_tour_scope.dart';
import '../auth/access_denied_page.dart';
import 'add_product_page.dart';
import 'edit_product_page.dart';
import 'store_orders_page.dart';
import 'widgets/delete_product_dialog.dart';
import 'widgets/owner_header.dart';
import 'widgets/owner_product_detail_sheet.dart';
import 'widgets/owner_product_grid_card.dart';
import 'widgets/product_card.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final _searchController = TextEditingController();
  final _controller = ProductController();
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    _searchController.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    final role = auth.userRole;
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(role, '/owner/products')) {
      return const AccessDeniedPage(
        featureName: 'Manajemen Barang & Stok Toko',
        requiredRole: 'Kasir / Pemilik Toko',
      );
    }

    final products = _controller.filteredProducts;
    final isOwner = RouteGuard.canManageCashiers(role);
    final storeCtrl = StoreController();
    final storeName =
        storeCtrl.hasSyncedFromServer && storeCtrl.store.name.trim().isNotEmpty
            ? storeCtrl.store.name.trim()
            : StoreModel.defaultStoreName;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: RefreshIndicator(
        color: AppColors.primary,
        notificationPredicate: (notification) => notification.depth <= 1,
        onRefresh: () => _controller.fetchCatalogProducts(forceRefresh: true),
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            // Header Barang & Stok dengan Tombol "+ Tambah" (Khusus Owner)
            SliverToBoxAdapter(
              child: OwnerHeader(
                title: isOwner ? 'Barang & Stok' : 'Katalog Toko',
                subtitle: isOwner
                    ? '$storeName · Data barang'
                    : '$storeName · Cek stok & harga barang',
                actionButton: isOwner
                    ? ElevatedButton.icon(
                        key: GuidedTourScope.keyOf(
                          context,
                          TourTargetId.ownerAddProductButton,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const AddProductPage()),
                          );
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Tambah'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      )
                    : ElevatedButton.icon(
                        key: const ValueKey('kasir_pesanan_toko_button'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const StoreOrdersPage(showBackButton: true),
                            ),
                          );
                        },
                        icon: const Icon(Icons.assignment_outlined, size: 16),
                        label: const Text('Pesanan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
              ),
            ),

            // Area Pencarian & Filter
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Input Pencarian
                    TextField(
                      key: !isOwner
                          ? GuidedTourScope.keyOf(
                              context,
                              TourTargetId.cashierCatalogSearch,
                            )
                          : null,
                      controller: _searchController,
                      onChanged: (val) => _controller.setSearchQuery(val),
                      decoration: InputDecoration(
                        hintText: 'Cari nama barang...',
                        prefixIcon: const Icon(Icons.search,
                            color: AppColors.textSecondary, size: 22),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _controller.clearSearch();
                                },
                              )
                            : null,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Filter Kategori Stok
                    SingleChildScrollView(
                      key: isOwner
                          ? GuidedTourScope.keyOf(
                              context,
                              TourTargetId.ownerStockFilters,
                            )
                          : null,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            label: 'Semua (${_controller.totalProductCount})',
                            filter: ProductStockFilter.all,
                            activeBg: AppColors.primary.withValues(alpha: 0.12),
                            activeText: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            label: 'Menipis ≤ 5 (${_controller.lowStockCount})',
                            filter: ProductStockFilter.lowStock,
                            activeBg: AppColors.warningLight,
                            activeText: AppColors.warningText,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            label: 'Habis (${_controller.outOfStockCount})',
                            filter: ProductStockFilter.outOfStock,
                            activeBg: AppColors.dangerLight,
                            activeText: AppColors.dangerText,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Batas stok menipis: 5 barang atau kurang.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            // Subheader Info Hitungan Barang & Toggle Tampilan Grid / List
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Menampilkan ${products.length} dari ${_controller.totalProductCount} barang${isOwner ? ' · Harga beli hanya pemilik' : ''}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Toggle Grid / List View Organizer (TMG-23 / TMG-117)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: const ValueKey('view_mode_grid'),
                            icon: const Icon(Icons.grid_view_rounded, size: 18),
                            color: _isGridView
                                ? AppColors.primary
                                : AppColors.textMuted,
                            tooltip: 'Tampilan Grid (2 kolom)',
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              if (!_isGridView)
                                setState(() => _isGridView = true);
                            },
                          ),
                          Container(
                              width: 1, height: 18, color: AppColors.border),
                          IconButton(
                            key: const ValueKey('view_mode_list'),
                            icon: const Icon(Icons.view_list_rounded, size: 20),
                            color: !_isGridView
                                ? AppColors.primary
                                : AppColors.textMuted,
                            tooltip: 'Tampilan Daftar (List)',
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              if (_isGridView)
                                setState(() => _isGridView = false);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Daftar Produk / Grid Produk / State Kosong
          body: products.isEmpty
              ? SingleChildScrollView(child: _buildEmptyState())
              : _isGridView
                  ? GridView.builder(
                      key: const ValueKey('owner_product_grid_view'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 245 +
                            ((MediaQuery.textScalerOf(context).scale(14.0) /
                                            14.0 -
                                        1.0)
                                    .clamp(0.0, 2.0) *
                                110.0),
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return OwnerProductGridCard(
                          product: product,
                          onTap: () {
                            OwnerProductDetailSheet.show(
                              context,
                              product: product,
                              onEdit: () => _openEditProduct(product),
                            );
                          },
                          onEdit: () => _openEditProduct(product),
                          onDelete: () => _confirmDeleteProduct(product),
                        );
                      },
                    )
                  : ListView.builder(
                      key: const ValueKey('owner_product_list_view'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return ProductCard(
                          product: product,
                          onTap: () {
                            OwnerProductDetailSheet.show(
                              context,
                              product: product,
                              onEdit: () => _openEditProduct(product),
                            );
                          },
                          onEdit: () => _openEditProduct(product),
                          onDelete: () => _confirmDeleteProduct(product),
                        );
                      },
                    ),
        ),
      ),
    );
  }

  void _openEditProduct(ProductModel product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditProductPage(product: product),
      ),
    );
  }

  void _confirmDeleteProduct(ProductModel product) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    DeleteProductDialog.show(context, product, () async {
      final success = await _controller.deleteProduct(product.id);
      if (!mounted) return;
      final serverErr = _controller.errorMessage?.trim();
      messenger?.showSnackBar(
        SnackBar(
          backgroundColor: success ? AppColors.danger : AppColors.warning,
          content: Text(
            success
                ? 'Barang "${product.name}" berhasil dihapus'
                : (serverErr != null && serverErr.isNotEmpty
                    ? 'Gagal menghapus barang "${product.name}" dari server: $serverErr'
                    : 'Gagal menghapus barang "${product.name}" dari server.'),
          ),
        ),
      );
    });
  }

  Widget _buildFilterChip({
    required String label,
    required ProductStockFilter filter,
    required Color activeBg,
    required Color activeText,
  }) {
    final isSelected = _controller.currentFilter == filter;

    return InkWell(
      onTap: () => _controller.setFilter(filter),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? activeText.withValues(alpha: 0.3)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? activeText : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Barang tidak ditemukan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _controller.searchQuery.isNotEmpty
                  ? 'Tidak ada barang bernama "${_controller.searchQuery}". Coba kata kunci lain.'
                  : 'Belum ada barang di kategori ini.',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                _searchController.clear();
                _controller.clearSearch();
                _controller.setFilter(ProductStockFilter.all);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Hapus filter / pencarian'),
            ),
          ],
        ),
      ),
    );
  }
}
