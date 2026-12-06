import 'package:flutter/material.dart';
import '../../../core/router/route_guard.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/guided_tour_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/store_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/product_controller.dart';
import '../../controllers/store_controller.dart';
import '../../widgets/cart_badge_button.dart';
import '../../widgets/guided_tour_scope.dart';
import '../../widgets/tomugo_logo.dart';
import '../owner/owner_main_screen.dart';
import '../profile/profile_page.dart';
import 'widgets/buyer_product_card.dart';
import 'widgets/buyer_product_list_card.dart';
import 'widgets/product_detail_bottom_sheet.dart';

/// Halaman Beranda & Katalog Produk Pembeli (TMG-45 / TMG-44, TMG-15)
/// Memungkinkan pembeli melihat daftar harga jual dan ketersediaan stok barang dari rumah.
class HomePage extends StatefulWidget {
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onOpenGuidedTour;
  final bool showBottomNavInside;
  final bool embedInShell;

  const HomePage({
    super.key,
    this.onNavigateToProfile,
    this.onOpenGuidedTour,
    this.showBottomNavInside = false,
    this.embedInShell = false,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ProductController _productController = ProductController();
  final StoreController _storeController = StoreController();
  final TextEditingController _searchController = TextEditingController();
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    _searchController.text = _productController.searchQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_productController.isFromApi && !_productController.isLoading) {
        _productController.fetchCatalogProducts();
      }
      if (!_storeController.hasSyncedFromServer &&
          !_storeController.isLoading) {
        _storeController.loadStoreInfo();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _productController.setSearchQuery(value);
  }

  void _clearSearch() {
    _searchController.clear();
    _productController.clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();

    return ListenableBuilder(
      listenable: Listenable.merge([authController, _storeController]),
      builder: (context, _) {
        final currentUser = authController.currentUser;
        final isAuthenticated =
            authController.isAuthenticated && currentUser != null;

        final appBar = AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          titleSpacing: 10,
          title: const TomugoLogo(height: 24),
          actions: [
            KeyedSubtree(
              key: GuidedTourScope.keyOf(context, TourTargetId.buyerCartBadge),
              child:
                  const CartBadgeButton(key: ValueKey('home_cart_badge_btn')),
            ),
            if (isAuthenticated &&
                RouteGuard.canManageCashiers(authController.userRole))
              IconButton(
                icon: const Icon(Icons.dashboard_rounded,
                    color: AppColors.primary, size: 21),
                tooltip: 'Mode Pemilik',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () {
                  RouteGuard.checkAccessOrDeny(
                    context,
                    routeKey: '/owner/dashboard',
                    destination: const OwnerMainScreen(initialIndex: 0),
                    featureName: 'Dashboard Pemilik Toko',
                    requiredRoleName: 'Pemilik Toko',
                  );
                },
              )
            else
              IconButton(
                icon: const Icon(Icons.storefront_rounded,
                    color: AppColors.primary, size: 21),
                tooltip: 'Informasi Toko',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () => _showStoreInfoDialog(context),
              ),
            IconButton(
              icon: const Icon(Icons.person_outline_rounded,
                  color: AppColors.textSecondary, size: 21),
              tooltip: 'Profil Saya',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
              padding: EdgeInsets.zero,
              onPressed: () {
                if (widget.onNavigateToProfile != null) {
                  widget.onNavigateToProfile!();
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ProfilePage(showBackButton: true),
                    ),
                  );
                }
              },
            ),
          ],
        );

        final body = RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              _productController.fetchCatalogProducts(forceRefresh: true),
          child: AnimatedBuilder(
            animation: Listenable.merge([_productController, _storeController]),
            builder: (context, _) {
              final products = _productController.filteredProducts;
              final hasNoProductsAtAll = _productController.allProducts.isEmpty;
              final categories = _productController.availableCategories;
              final selectedCategory = _productController.selectedCategory;
              final isLoading = _productController.isLoading;
              final errorMessage = _productController.errorMessage;
              final store = _storeController.store;
              final bannerStoreName = _storeController.hasSyncedFromServer &&
                      store.name.trim().isNotEmpty
                  ? store.name.trim()
                  : 'Toko Muttayah';
              final bannerStoreAddress = _storeController.hasSyncedFromServer &&
                      store.address.trim().isNotEmpty
                  ? store.displayAddress
                  : 'Pemilik: Muttayah';
              final bannerStoreHours = store.operatingHours.trim().isNotEmpty
                  ? store.operatingHours.trim()
                  : StoreModel.defaultOperatingHours;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // 1. Hero Storefront Warung Muttoyah (Foto Asli + Smart Lamongan Display + Keunggulan)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        elevation: 2,
                        shadowColor: AppColors.primary.withValues(alpha: 0.18),
                        child: InkWell(
                          key: const ValueKey('home_store_banner_card'),
                          onTap: () => _showStoreInfoDialog(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: 184,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      'assets/images/store_front_banner.webp',
                                      key: const ValueKey(
                                          'home_store_front_photo'),
                                      fit: BoxFit.cover,
                                      alignment: const Alignment(0, -0.15),
                                      cacheWidth: 900,
                                      errorBuilder: (_, __, ___) => Container(
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors.primary,
                                              Color(0xFF006D9C),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Scrim halus di atas & bawah agar teks putih tetap kontras WCAG AA+
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          stops: const [0.0, 0.42, 0.72, 1.0],
                                          colors: [
                                            Colors.black
                                                .withValues(alpha: 0.42),
                                            Colors.black
                                                .withValues(alpha: 0.08),
                                            const Color(0xFF004F75)
                                                .withValues(alpha: 0.78),
                                            const Color(0xFF003D5B)
                                                .withValues(alpha: 0.94),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(13),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: 0.48),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                    border: Border.all(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.25),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.circle,
                                                        color:
                                                            Color(0xFF4ADE80),
                                                        size: 8,
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Flexible(
                                                        child: Text(
                                                          _storeController
                                                                  .hasSyncedFromServer
                                                              ? 'Buka · $bannerStoreHours'
                                                              : 'Buka • Info Inventaris',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.storefront_rounded,
                                                      color: AppColors.primary,
                                                      size: 13,
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'Info Toko',
                                                      style: TextStyle(
                                                        color:
                                                            AppColors.primary,
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Spacer(),
                                          Text(
                                            bannerStoreName,
                                            key: const ValueKey(
                                                'home_store_banner_name'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Padding(
                                                padding:
                                                    EdgeInsets.only(top: 1.5),
                                                child: Icon(
                                                  Icons.location_on_rounded,
                                                  size: 13,
                                                  color: Color(0xFF7DD3FC),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  bannerStoreAddress,
                                                  key: const ValueKey(
                                                      'home_store_banner_address'),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.96),
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    height: 1.25,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Strip keunggulan ringkas di bawah foto warung
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.border
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _StoreHighlightBadge(
                                      icon: Icons.verified_rounded,
                                      label: 'Stok Real-Time',
                                    ),
                                    _StoreHighlightBadge(
                                      icon: Icons.delivery_dining_rounded,
                                      label: 'Antar Desa',
                                    ),
                                    _StoreHighlightBadge(
                                      icon: Icons.qr_code_2_rounded,
                                      label: 'QRIS & VA',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Kolom Pencarian Barang Real-Time
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        key: GuidedTourScope.keyOf(
                          context,
                          TourTargetId.buyerSearchBar,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Cari minyak, beras, gula, sabun...',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        color: AppColors.textSecondary,
                                        size: 20),
                                    onPressed: _clearSearch,
                                    tooltip: 'Hapus Pencarian',
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 11),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. Kategori Chips Filter Horizontal
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 6),
                      child: SizedBox(
                        key: GuidedTourScope.keyOf(
                          context,
                          TourTargetId.buyerCategoryChips,
                        ),
                        height: 38,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: categories.map((cat) {
                              final isSelected = cat == selectedCategory;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  selected: isSelected,
                                  showCheckmark: false,
                                  label: Text(cat),
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                  backgroundColor: Colors.white,
                                  selectedColor: AppColors.primary,
                                  side: BorderSide(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  onSelected: (_) {
                                    _productController.setSelectedCategory(cat);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 4. Header Daftar Produk, Jumlah Hasil & Toggle Grid/List
                  SliverToBoxAdapter(
                    child: Padding(
                      key: GuidedTourScope.keyOf(
                        context,
                        TourTargetId.buyerCatalogSection,
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Katalog Barang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            fit: FlexFit.loose,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${products.length} barang',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Toggle Grid / List View Organizer (TMG-44 / TMG-117)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          key: const ValueKey(
                                              'buyer_view_mode_grid'),
                                          icon: const Icon(
                                              Icons.grid_view_rounded,
                                              size: 16),
                                          color: _isGridView
                                              ? AppColors.primary
                                              : AppColors.textMuted,
                                          tooltip: 'Tampilan Grid (2 kolom)',
                                          padding: const EdgeInsets.all(5),
                                          constraints: const BoxConstraints(),
                                          onPressed: () {
                                            if (!_isGridView) {
                                              setState(
                                                  () => _isGridView = true);
                                            }
                                          },
                                        ),
                                        Container(
                                            width: 1,
                                            height: 16,
                                            color: AppColors.border),
                                        IconButton(
                                          key: const ValueKey(
                                              'buyer_view_mode_list'),
                                          icon: const Icon(
                                              Icons.view_list_rounded,
                                              size: 18),
                                          color: !_isGridView
                                              ? AppColors.primary
                                              : AppColors.textMuted,
                                          tooltip: 'Tampilan Daftar (List)',
                                          padding: const EdgeInsets.all(5),
                                          constraints: const BoxConstraints(),
                                          onPressed: () {
                                            if (_isGridView) {
                                              setState(
                                                  () => _isGridView = false);
                                            }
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
                      ),
                    ),
                  ),

                  // 5. Grid Produk Pembeli (2-Kolom), State Loading, Error, atau Kosong
                  if (isLoading && hasNoProductsAtAll)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.primary),
                            SizedBox(height: 16),
                            Text(
                              'Memuat katalog produk...',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (errorMessage != null && hasNoProductsAtAll)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildErrorState(errorMessage),
                    )
                  else if (products.isEmpty)
                    SliverToBoxAdapter(
                      child: _buildEmptyState(),
                    )
                  else ...[
                    if (errorMessage != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.cloud_off_rounded,
                                  size: 20,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Gagal memperbarui data server. Menampilkan katalog lokal.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF92400E),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _productController
                                      .fetchCatalogProducts(forceRefresh: true),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Coba Lagi',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: _isGridView
                          ? SliverGrid(
                              key: const ValueKey('buyer_product_grid_view'),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.62,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final product = products[index];
                                  final card = BuyerProductCard(
                                    product: product,
                                    onTap: () => _openProductDetail(product),
                                  );
                                  if (index == 0) {
                                    return KeyedSubtree(
                                      key: GuidedTourScope.keyOf(
                                        context,
                                        TourTargetId.buyerFirstProductAction,
                                      ),
                                      child: card,
                                    );
                                  }
                                  return card;
                                },
                                childCount: products.length,
                              ),
                            )
                          : SliverList(
                              key: const ValueKey('buyer_product_list_view'),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final product = products[index];
                                  final card = BuyerProductListCard(
                                    product: product,
                                    onTap: () => _openProductDetail(product),
                                  );
                                  if (index == 0) {
                                    return KeyedSubtree(
                                      key: GuidedTourScope.keyOf(
                                        context,
                                        TourTargetId.buyerFirstProductAction,
                                      ),
                                      child: card,
                                    );
                                  }
                                  return card;
                                },
                                childCount: products.length,
                              ),
                            ),
                    ),
                  ],

                  // 6. Catatan Kaki / Info Toko
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.info_outline_rounded,
                                color: AppColors.primary, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Harga dan stok diperbarui langsung dari catatan kasir Toko Muttayah.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );

        if (widget.embedInShell) {
          return ColoredBox(
            color: AppColors.scaffoldBackground,
            child: Column(
              children: [
                appBar,
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          appBar: appBar,
          body: body,
        );
      },
    );
  }

  Widget _buildErrorState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.dangerLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Gagal Memuat Katalog',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () =>
                  _productController.fetchCatalogProducts(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Barang Tidak Ditemukan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchController.text.isNotEmpty
                  ? 'Tidak ada barang dengan kata kunci "${_searchController.text}".'
                  : 'Tidak ada barang yang cocok dengan kategori yang dipilih.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () {
                _clearSearch();
                _productController.resetFilters();
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reset Pencarian & Filter'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openProductDetail(ProductModel product) {
    ProductDetailBottomSheet.show(context, product);
  }

  void _showStoreInfoDialog(BuildContext context) {
    if (!_storeController.isLoading) {
      _storeController.loadStoreInfo();
    }
    showDialog(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: _storeController,
        builder: (context, _) {
          final store = _storeController.store;
          final storeName = store.name.trim().isNotEmpty
              ? store.name.trim()
              : StoreModel.defaultStoreName;
          final storeAddress = store.displayAddress;
          final storePhone =
              store.phone.trim().isNotEmpty ? store.phone.trim() : '-';
          final storeHours = store.operatingHours.trim().isNotEmpty
              ? store.operatingHours.trim()
              : '-';
          final storeDescription = store.description.trim().isNotEmpty
              ? store.description.trim()
              : 'Mitra Resmi Kelontong TOMUGO';

          return AlertDialog(
            key: const ValueKey('home_store_info_dialog'),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.storefront_rounded,
                    color: AppColors.primary, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Informasi Toko',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_storeController.isLoading) ...[
                    const LinearProgressIndicator(minHeight: 2),
                    const SizedBox(height: 12),
                  ],
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 140,
                      child: Image.asset(
                        'assets/images/store_interior_banner.webp',
                        key: const ValueKey('store_info_dialog_interior_photo'),
                        fit: BoxFit.cover,
                        cacheWidth: 800,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Nama Toko:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    storeName,
                    key: const ValueKey('store_info_dialog_name'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text('Alamat Toko:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    storeAddress,
                    key: const ValueKey('store_info_dialog_address'),
                    style: const TextStyle(fontSize: 13, height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  const Text('Nomor Telepon:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    storePhone,
                    key: const ValueKey('store_info_dialog_phone'),
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  const Text('Jam Operasional:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    storeHours,
                    key: const ValueKey('store_info_dialog_hours'),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text('Kemitraan:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    storeDescription,
                    key: const ValueKey('store_info_dialog_description'),
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StoreHighlightBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StoreHighlightBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
