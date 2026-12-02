import 'package:flutter/material.dart';

/// Peran yang didukung oleh panduan interaktif (Guided Tour) TOMUGO.
/// Ditentukan secara ketat dari sesi autentikasi terverifikasi (bukan role switcher).
enum TourRole {
  guest,
  buyer,
  cashier,
  owner;

  String get label {
    switch (this) {
      case TourRole.guest:
        return 'Tamu';
      case TourRole.buyer:
        return 'Pembeli';
      case TourRole.cashier:
        return 'Kasir';
      case TourRole.owner:
        return 'Pemilik Toko';
    }
  }
}

/// Identifier target UI yang benar-benar ada di layar untuk disorot oleh Guided Tour.
class TourTargetId {
  TourTargetId._();

  // Buyer & Guest (Katalog Pembeli)
  static const String buyerSearchBar = 'buyer_search_bar';
  static const String buyerCategoryChips = 'buyer_category_chips';
  static const String buyerCatalogSection = 'buyer_catalog_section';
  static const String buyerFirstProductAction = 'buyer_first_product_action';
  static const String buyerCartBadge = 'buyer_cart_badge';
  static const String buyerMyOrdersTile = 'buyer_my_orders_tile';
  static const String buyerDeliveryAddressTile = 'buyer_delivery_address_tile';

  // Kasir (Beranda Katalog & POS)
  static const String cashierCatalogSearch = 'cashier_catalog_search';
  static const String posSearchBar = 'pos_search_bar';
  static const String posProductArea = 'pos_product_area';
  static const String posCartBar = 'pos_cart_bar';
  static const String posBanner = 'pos_banner';
  static const String posStoreOrdersButton = 'pos_store_orders_button';

  // Pemilik Toko (Owner)
  static const String ownerSummarySalesCard = 'owner_summary_sales_card';
  static const String ownerAddProductButton = 'owner_add_product_button';
  static const String ownerStockFilters = 'owner_stock_filters';
  static const String ownerOrdersSection = 'owner_orders_section';
  static const String ownerReportSection = 'owner_report_section';
  static const String ownerSettingsButton = 'owner_settings_button';
}

/// Definisi satu langkah dalam Guided Tour interaktif.
@immutable
class GuidedTourStep {
  final String id;
  final String title;
  final String description;
  final String targetId;
  final String? fallbackTargetId;
  final int? requiredTabIndex;
  final IconData icon;

  const GuidedTourStep({
    required this.id,
    required this.title,
    required this.description,
    required this.targetId,
    this.fallbackTargetId,
    this.requiredTabIndex,
    required this.icon,
  });
}

/// Katalog langkah resmi Guided Tour per role dan versi panduan.
class GuidedTourCatalog {
  GuidedTourCatalog._();

  /// Versi panduan saat ini. Naikkan versi bila alur utama berubah signifikan
  /// agar pengguna melihat pembaruan panduan tanpa kehilangan riwayat versi lama.
  static const String currentVersion = 'v1';

  /// Versi fitur panduan per role; role yang mendapat menu baru dinaikkan ke versi baru.
  static String versionForRole(TourRole role) {
    switch (role) {
      case TourRole.owner:
        return 'v2';
      case TourRole.guest:
      case TourRole.buyer:
      case TourRole.cashier:
        return currentVersion;
    }
  }

  /// Tanggal rilis fitur/menu baru terakhir per role agar akun lama tanpa fitur baru
  /// tidak dipaksa melihat panduan otomatis berulang kali.
  static DateTime? featureIntroducedAt(TourRole role) {
    switch (role) {
      case TourRole.owner:
        // Tab Semua Akun & Atur Role ditambahkan untuk Pemilik Toko (2026-12-02)
        return DateTime.utc(2026, 12, 2, 0, 0);
      case TourRole.buyer:
      case TourRole.cashier:
        return DateTime.utc(2026, 11, 20, 0, 0);
      case TourRole.guest:
        return null;
    }
  }

  static List<GuidedTourStep> stepsForRole(TourRole role) {
    switch (role) {
      case TourRole.guest:
        return _guestSteps;
      case TourRole.buyer:
        return _buyerSteps;
      case TourRole.cashier:
        return _cashierSteps;
      case TourRole.owner:
        return _ownerSteps;
    }
  }

  /// Guest hanya menerima pengenalan katalog publik tanpa membuka fitur privat
  /// dan tanpa meminta autentikasi.
  static const List<GuidedTourStep> _guestSteps = [
    GuidedTourStep(
      id: 'guest_search',
      title: 'Cari Produk Lebih Cepat',
      description:
          'Ketik nama kebutuhan harian seperti beras, minyak goreng, atau gula untuk langsung menemukan produk yang Anda cari.',
      targetId: TourTargetId.buyerSearchBar,
      requiredTabIndex: 0,
      icon: Icons.search_rounded,
    ),
    GuidedTourStep(
      id: 'guest_category',
      title: 'Saring Berdasarkan Kategori',
      description:
          'Pilih kategori di sini untuk melihat daftar barang sesuai kelompok produk dan mengecek harga resmi Toko Muttoyah.',
      targetId: TourTargetId.buyerCategoryChips,
      requiredTabIndex: 0,
      icon: Icons.category_outlined,
    ),
    GuidedTourStep(
      id: 'guest_catalog',
      title: 'Cek Harga & Ketersediaan Stok',
      description:
          'Ketuk produk mana saja untuk melihat detail satuan, harga jual terbaru, dan status stok langsung dari katalog publik.',
      targetId: TourTargetId.buyerCatalogSection,
      requiredTabIndex: 0,
      icon: Icons.storefront_rounded,
    ),
  ];

  /// Tour Pembeli (7 langkah sesuai fitur aktif).
  static const List<GuidedTourStep> _buyerSteps = [
    GuidedTourStep(
      id: 'buyer_search',
      title: 'Cari Produk',
      description:
          'Gunakan kolom pencarian ini untuk menemukan barang sembako dan kebutuhan harian dengan cepat.',
      targetId: TourTargetId.buyerSearchBar,
      requiredTabIndex: 0,
      icon: Icons.search_rounded,
    ),
    GuidedTourStep(
      id: 'buyer_category',
      title: 'Pilih Kategori',
      description:
          'Ketuk kategori produk agar daftar katalog tersaring sesuai kebutuhan belanja Anda.',
      targetId: TourTargetId.buyerCategoryChips,
      requiredTabIndex: 0,
      icon: Icons.tune_rounded,
    ),
    GuidedTourStep(
      id: 'buyer_add_to_cart',
      title: 'Tambahkan ke Keranjang',
      description:
          'Tekan tombol + Keranjang pada kartu produk atau buka detail barang untuk mengatur jumlah belanjaan.',
      targetId: TourTargetId.buyerFirstProductAction,
      fallbackTargetId: TourTargetId.buyerCatalogSection,
      requiredTabIndex: 0,
      icon: Icons.add_shopping_cart_rounded,
    ),
    GuidedTourStep(
      id: 'buyer_view_cart',
      title: 'Lihat Keranjang',
      description:
          'Ketuk ikon keranjang di sudut kanan atas kapan saja untuk memeriksa daftar barang dan total belanja Anda.',
      targetId: TourTargetId.buyerCartBadge,
      requiredTabIndex: 0,
      icon: Icons.shopping_cart_outlined,
    ),
    GuidedTourStep(
      id: 'buyer_checkout',
      title: 'Checkout & Pembayaran',
      description:
          'Dari halaman keranjang, lanjutkan ke checkout untuk memilih Ambil di Toko atau pengantaran serta metode pembayaran.',
      targetId: TourTargetId.buyerCartBadge,
      requiredTabIndex: 0,
      icon: Icons.payments_outlined,
    ),
    GuidedTourStep(
      id: 'buyer_orders',
      title: 'Pantau Pesanan Saya',
      description:
          'Buka menu Pesanan Saya di tab Profil untuk memantau status pesanan dari pembayaran hingga selesai.',
      targetId: TourTargetId.buyerMyOrdersTile,
      requiredTabIndex: 1,
      icon: Icons.receipt_long_rounded,
    ),
    GuidedTourStep(
      id: 'buyer_profile_address',
      title: 'Kelola Profil & Alamat',
      description:
          'Atur nomor kontak dan alamat pengantaran Anda di tab Profil agar proses checkout berikutnya semakin praktis.',
      targetId: TourTargetId.buyerDeliveryAddressTile,
      requiredTabIndex: 1,
      icon: Icons.location_on_outlined,
    ),
  ];

  /// Tour Kasir (6 langkah sesuai menu operasional kasir).
  static const List<GuidedTourStep> _cashierSteps = [
    GuidedTourStep(
      id: 'cashier_home',
      title: 'Beranda Kasir',
      description:
          'Gunakan tab Beranda untuk mengecek ketersediaan stok dan harga jual barang di Toko Muttoyah.',
      targetId: TourTargetId.cashierCatalogSearch,
      requiredTabIndex: 0,
      icon: Icons.home_outlined,
    ),
    GuidedTourStep(
      id: 'cashier_pos_search',
      title: 'Cari & Pilih Produk POS',
      description:
          'Pada layar Kasir (POS), cari barang berdasarkan nama atau satuan agar pelayanan di meja kasir lebih cepat.',
      targetId: TourTargetId.posSearchBar,
      requiredTabIndex: 1,
      icon: Icons.search_rounded,
    ),
    GuidedTourStep(
      id: 'cashier_pos_add',
      title: 'Tambahkan ke Keranjang POS',
      description:
          'Ketuk tombol Tambah pada produk yang dibeli pelanggan, lalu sesuaikan jumlah item langsung di kartu produk.',
      targetId: TourTargetId.posProductArea,
      requiredTabIndex: 1,
      icon: Icons.add_shopping_cart_rounded,
    ),
    GuidedTourStep(
      id: 'cashier_pos_calc',
      title: 'Hitung Total & Kembalian',
      description:
          'Saat barang masuk keranjang POS, ketuk tombol Bayar di bawah layar untuk menghitung total belanja dan uang kembalian otomatis.',
      targetId: TourTargetId.posCartBar,
      fallbackTargetId: TourTargetId.posBanner,
      requiredTabIndex: 1,
      icon: Icons.calculate_outlined,
    ),
    GuidedTourStep(
      id: 'cashier_pos_process',
      title: 'Proses Transaksi',
      description:
          'Setiap transaksi yang selesai otomatis memotong stok toko dan menghasilkan nota bukti resmi Toko Muttoyah.',
      targetId: TourTargetId.posBanner,
      requiredTabIndex: 1,
      icon: Icons.point_of_sale_rounded,
    ),
    GuidedTourStep(
      id: 'cashier_online_orders',
      title: 'Konfirmasi Pesanan Online',
      description:
          'Ketuk tombol Pesanan untuk melihat pesanan online masuk, mengonfirmasi pembayaran, dan memperbarui status sesuai izin kasir.',
      targetId: TourTargetId.posStoreOrdersButton,
      requiredTabIndex: 1,
      icon: Icons.assignment_outlined,
    ),
  ];

  /// Tour Owner / Pemilik Toko (6 langkah sesuai menu 5 tab + Pengaturan Kasir).
  static const List<GuidedTourStep> _ownerSteps = [
    GuidedTourStep(
      id: 'owner_dashboard',
      title: 'Dashboard Ringkasan',
      description:
          'Pantau total penjualan hari ini, jumlah transaksi selesai, peringatan stok, dan tombol cepat Buka Kasir dari sini.',
      targetId: TourTargetId.ownerSummarySalesCard,
      requiredTabIndex: 0,
      icon: Icons.grid_view_rounded,
    ),
    GuidedTourStep(
      id: 'owner_products',
      title: 'Kelola Produk',
      description:
          'Di tab Barang, gunakan tombol Tambah untuk mendaftarkan barang baru, mengatur harga jual/beli, dan melengkapi foto produk.',
      targetId: TourTargetId.ownerAddProductButton,
      requiredTabIndex: 1,
      icon: Icons.inventory_2_outlined,
    ),
    GuidedTourStep(
      id: 'owner_stock',
      title: 'Kelola Stok',
      description:
          'Gunakan filter Semua, Menipis, dan Habis untuk segera memeriksa dan memperbarui persediaan stok toko.',
      targetId: TourTargetId.ownerStockFilters,
      requiredTabIndex: 1,
      icon: Icons.fact_check_outlined,
    ),
    GuidedTourStep(
      id: 'owner_orders',
      title: 'Pantau Transaksi & Pesanan',
      description:
          'Tab Pesanan menampilkan seluruh transaksi online pembeli agar Anda dapat memantau konfirmasi dan pengiriman.',
      targetId: TourTargetId.ownerOrdersSection,
      requiredTabIndex: 2,
      icon: Icons.assignment_outlined,
    ),
    GuidedTourStep(
      id: 'owner_reports',
      title: 'Laporan Penjualan',
      description:
          'Tab Laporan menyajikan ringkasan pendapatan, modal barang terjual, dan laba kotor usaha per periode.',
      targetId: TourTargetId.ownerReportSection,
      requiredTabIndex: 3,
      icon: Icons.insert_chart_outlined,
    ),
    GuidedTourStep(
      id: 'owner_cashier_settings',
      title: 'Pengaturan Kasir',
      description:
          'Ketuk ikon Pengaturan di sudut kanan atas untuk mengelola kasir, mengatur role semua akun terdaftar (Pemilik/Kasir/Pembeli), serta profil toko.',
      targetId: TourTargetId.ownerSettingsButton,
      requiredTabIndex: 0,
      icon: Icons.settings_outlined,
    ),
  ];
}
