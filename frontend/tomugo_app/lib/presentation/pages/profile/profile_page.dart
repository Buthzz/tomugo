import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/auth/google_sign_in_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/auth_user_model.dart';
import '../../../data/models/guided_tour_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../../controllers/store_controller.dart';
import '../auth/login_page.dart';
import '../checkout/widgets/delivery_address_sheet.dart';
import '../orders/order_history_page.dart';
import '../owner/owner_cashier_settings_page.dart';
import '../owner/owner_main_screen.dart';
import '../owner/widgets/owner_header.dart';
import '../../widgets/debug_role_switcher_sheet.dart';
import '../../widgets/guided_tour_scope.dart';
import '../../widgets/login_gate_bottom_sheet.dart';

/// Halaman Profil Pengguna TOMUGO Berdasarkan Peran (Phase 6 / Refinement V2)
/// Mengikuti hierarki visual sederhana (seperti referensi Alfagift dengan identitas TOMUGO).
class ProfilePage extends StatefulWidget {
  final bool showBackButton;
  final bool? debugModeOverride;
  final bool embedInShell;
  final VoidCallback? onReplayGuidedTour;

  const ProfilePage({
    super.key,
    this.showBackButton = false,
    this.debugModeOverride,
    this.embedInShell = false,
    this.onReplayGuidedTour,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthController _authController = AuthController();
  final StoreController _storeController = StoreController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_authController.isAuthenticated) {
        _authController.refreshProfile();
      }
      if (!_storeController.hasSyncedFromServer &&
          !_storeController.isLoading) {
        _storeController.loadStoreInfo();
      }
    });
  }

  String get _storeTileSubtitle {
    final store = _storeController.store;
    final storeName =
        store.name.trim().isNotEmpty ? store.name.trim() : 'Toko Muttoyah';
    final storeAddress = store.address.trim();
    return storeAddress.isNotEmpty ? '$storeName · $storeAddress' : storeName;
  }

  bool get _isDebugToolsEnabled =>
      !kReleaseMode && (widget.debugModeOverride ?? kDebugMode);

  @override
  Widget build(BuildContext context) {
    final authController = _authController;

    return ListenableBuilder(
      listenable: Listenable.merge([authController, _storeController]),
      builder: (context, _) {
        final user = authController.currentUser;
        final isAuthenticated = authController.isAuthenticated && user != null;

        if (!isAuthenticated) {
          return _buildGuestProfileView(context);
        }

        final isOwner = authController.userRole == UserRole.owner ||
            authController.userRole == UserRole.admin;
        final isCashier = authController.userRole == UserRole.cashier;

        final roleLabel = user.role.label;
        final userName =
            user.name.trim().isNotEmpty ? user.name.trim() : user.email;
        final userEmail = user.email.trim();
        final rawPhone = user.phoneNumber?.trim() ?? '';
        final hasPhone = rawPhone.isNotEmpty;
        final authProviderLabel = user.authProvider.label;
        final accountStatusLabel = user.isActive ? 'Aktif' : 'Nonaktif';

        final content = Column(
          children: [
            // Header TOMUGO
            OwnerHeader(
              title: 'Profil Pengguna',
              subtitle: isOwner
                  ? 'Pengaturan akun dan toko'
                  : (isCashier
                      ? 'Informasi akun kasir operasional'
                      : 'Informasi akun dan aktivitas belanja'),
              showBackButton: widget.showBackButton,
              showSettingsButton: isOwner,
              debugModeOverride: widget.debugModeOverride,
            ),

            // Konten Profil
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Card: Profil & Identitas Toko (Referensi Alfagift x TOMUGO)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () =>
                                _showEditAvatarDialog(context, authController),
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 34,
                                  backgroundColor: AppColors.primaryLight,
                                  backgroundImage: (user.avatarUrl != null &&
                                          user.avatarUrl!.isNotEmpty)
                                      ? NetworkImage(user.avatarUrl!)
                                      : null,
                                  child: (user.avatarUrl == null ||
                                          user.avatarUrl!.isEmpty)
                                      ? Text(
                                          userName.isNotEmpty
                                              ? userName[0].toUpperCase()
                                              : 'T',
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.primary,
                                          ),
                                        )
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        userName,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      tooltip: 'Ubah Nama',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      onPressed: () => _showEditNameDialog(
                                          context, authController),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isOwner
                                        ? AppColors.primaryLight
                                        : (isCashier
                                            ? AppColors.successLight
                                            : const Color(0xFFE0F2FE)),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    roleLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isOwner
                                          ? AppColors.primary
                                          : (isCashier
                                              ? AppColors.successText
                                              : const Color(0xFF0284C7)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: const [
                                    Icon(Icons.storefront_rounded,
                                        size: 14,
                                        color: AppColors.textSecondary),
                                    SizedBox(width: 4),
                                    Text(
                                      'Toko Muttoyah',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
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
                    const SizedBox(height: 20),

                    // Section 1: Informasi Akun
                    const Text(
                      'Informasi Akun',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.email_outlined,
                                color: AppColors.primary),
                            title: const Text('Alamat Email',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            subtitle: Text(
                              userEmail,
                              key: const ValueKey('profile_email_text'),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary),
                            ),
                          ),
                          const Divider(height: 1, indent: 56, endIndent: 20),
                          ListTile(
                            leading: const Icon(Icons.phone_android_rounded,
                                color: AppColors.primary),
                            title: const Text('Nomor HP',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasPhone
                                      ? rawPhone
                                      : 'Nomor HP belum ditambahkan',
                                  key: const ValueKey('profile_phone_text'),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: hasPhone
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: hasPhone
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                if (!hasPhone) ...[
                                  const SizedBox(height: 6),
                                  OutlinedButton.icon(
                                    key: const ValueKey(
                                        'profile_add_phone_button'),
                                    onPressed: () => _showEditPhoneDialog(
                                      context,
                                      authController,
                                      '',
                                    ),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Tambahkan Nomor HP',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            trailing: hasPhone
                                ? IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20, color: AppColors.primary),
                                    tooltip: 'Ubah Nomor HP',
                                    onPressed: () => _showEditPhoneDialog(
                                        context, authController, rawPhone),
                                  )
                                : null,
                          ),
                          const Divider(height: 1, indent: 56, endIndent: 20),
                          ListTile(
                            leading: Icon(
                              user.isActive
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.block_rounded,
                              color: user.isActive
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            title: const Text('Status Akun',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            subtitle: Text(
                              accountStatusLabel,
                              key: const ValueKey('profile_status_text'),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: user.isActive
                                    ? AppColors.successLight
                                    : AppColors.dangerLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                accountStatusLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: user.isActive
                                      ? AppColors.successText
                                      : AppColors.danger,
                                ),
                              ),
                            ),
                          ),
                          const Divider(height: 1, indent: 56, endIndent: 20),
                          ListTile(
                            leading: const Icon(Icons.lock_outline_rounded,
                                color: AppColors.primary),
                            title: const Text('Metode Masuk',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            subtitle: Text(
                              authProviderLabel,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 2: Pengaturan & Preferensi
                    Text(
                      isOwner
                          ? 'Pengaturan Toko & Kasir'
                          : (isCashier
                              ? 'Operasional Kasir'
                              : 'Bantuan & Informasi Toko'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          if (isOwner) ...[
                            ListTile(
                              leading: const Icon(Icons.people_outline_rounded,
                                  color: AppColors.primary),
                              title: const Text('Manajemen Akun Kasir',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Buat, aktifkan, dan nonaktifkan akun kasir',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const OwnerCashierSettingsPage(
                                      showBackButton: true,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            ListTile(
                              leading: const Icon(Icons.store_outlined,
                                  color: AppColors.primary),
                              title: const Text('Informasi Toko',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(_storeTileSubtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const OwnerCashierSettingsPage(
                                      showBackButton: true,
                                      initialTab: 1,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            ListTile(
                              leading: const Icon(Icons.restart_alt_rounded,
                                  color: AppColors.warning),
                              title: const Text('Reset Data Demo',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Kembalikan persediaan stok & kasir ke kondisi awal',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () => _showResetDemoDialog(context),
                            ),
                          ] else if (isCashier) ...[
                            ListTile(
                              leading: const Icon(Icons.point_of_sale_rounded,
                                  color: AppColors.primary),
                              title: const Text('Hak Akses Kasir',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Transaksi POS, nota bukti, dan cek stok barang',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.check_circle_rounded,
                                  color: AppColors.success, size: 20),
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            ListTile(
                              leading: const Icon(Icons.help_outline_rounded,
                                  color: AppColors.primary),
                              title: const Text('Panduan Operasional POS',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'SOP penerimaan kas & cetak nota transaksi',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () => _showCashierGuideDialog(context),
                            ),
                          ] else ...[
                            ListTile(
                              leading: const Icon(Icons.storefront_rounded,
                                  color: AppColors.primary),
                              title: const Text('Informasi Toko Muttoyah',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(_storeTileSubtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () => _showStoreInfoDialog(context),
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            ListTile(
                              leading: const Icon(Icons.support_agent_rounded,
                                  color: AppColors.primary),
                              title: const Text('Bantuan & Layanan Pelanggan',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Pusat bantuan belanja & kontak toko',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () => _showCustomerHelpDialog(context),
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            ListTile(
                              leading: const Icon(Icons.shield_outlined,
                                  color: AppColors.success),
                              title: const Text('Ketentuan Layanan & Privasi',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Isolasi data pembeli & privasi akun',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                              onTap: () => _showPrivacyPolicyDialog(context),
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            KeyedSubtree(
                              key: GuidedTourScope.keyOf(
                                context,
                                TourTargetId.buyerMyOrdersTile,
                              ),
                              child: ListTile(
                                key: const ValueKey('profile_my_orders_tile'),
                                leading: const Icon(Icons.receipt_long_rounded,
                                    color: AppColors.primary),
                                title: const Text('Pesanan Saya',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                subtitle: const Text(
                                    'Lihat status pesanan & riwayat belanja',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                                trailing: const Icon(Icons.chevron_right,
                                    color: AppColors.textSecondary),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const OrderHistoryPage(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const Divider(height: 1, indent: 56, endIndent: 20),
                            KeyedSubtree(
                              key: GuidedTourScope.keyOf(
                                context,
                                TourTargetId.buyerDeliveryAddressTile,
                              ),
                              child: ListTile(
                                key: const ValueKey(
                                    'profile_delivery_address_tile'),
                                leading: const Icon(Icons.location_on_outlined,
                                    color: AppColors.primary),
                                title: const Text('Alamat Pengantaran',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                subtitle: const Text(
                                    'Kelola alamat tersimpan & tujuan kirim',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                                trailing: const Icon(Icons.chevron_right,
                                    color: AppColors.textSecondary),
                                onTap: () => DeliveryAddressSheet.show(context),
                              ),
                            ),
                          ],
                          const Divider(height: 1, indent: 56, endIndent: 20),
                          ListTile(
                            key: const ValueKey('profile_guided_tour_tile'),
                            leading: const Icon(Icons.explore_outlined,
                                color: AppColors.primary),
                            title: const Text('Panduan Penggunaan',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text(
                                'Lihat kembali panduan fitur sesuai peran Anda',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            trailing: const Icon(Icons.chevron_right,
                                color: AppColors.textSecondary),
                            onTap: () {
                              if (widget.onReplayGuidedTour != null) {
                                widget.onReplayGuidedTour!();
                              } else {
                                GuidedTourController().startManualReplay();
                                if (widget.showBackButton &&
                                    Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              }
                            },
                          ),
                          const Divider(height: 1, indent: 56, endIndent: 20),
                          ListTile(
                            leading: const Icon(Icons.info_outline_rounded,
                                color: AppColors.primary),
                            title: const Text(
                                'Tentang Aplikasi & Tim Pengembang',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text(
                                'Profil tim pengembang & versi TOMUGO',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            trailing: const Icon(Icons.chevron_right,
                                color: AppColors.textSecondary),
                            onTap: () => _showAboutAppDialog(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section: Ganti Peran / Role Akun Cepat (Hanya Mode Debug / Pengujian Terotorisasi)
                    if (_isDebugToolsEnabled) ...[
                      Material(
                        key: const ValueKey('profile_debug_role_switcher'),
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.swap_horiz_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          title: const Text(
                            'Ganti Peran Akun (Mode Uji)',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: const Text(
                            'Beralih peran pengujian (Khusus Mode Debug)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppColors.primary,
                          ),
                          onTap: () => showDebugRoleSwitcherSheet(
                            context,
                            overrideDebugMode: widget.debugModeOverride,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Section 3: Tombol Keluar dari Akun
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: AppColors.danger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.logout_rounded,
                            color: AppColors.danger),
                        title: const Text(
                          'Keluar dari Akun',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: const Text(
                          'Akhiri sesi aktif pada perangkat ini',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.danger),
                        onTap: () =>
                            _showLogoutConfirmationDialog(context, userName),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        if (widget.embedInShell) {
          return ColoredBox(
            color: AppColors.scaffoldBackground,
            child: content,
          );
        }

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: content,
        );
      },
    );
  }

  /// Tampilan Profil khusus Mode Tamu (Guest) sebelum pengguna masuk menggunakan Google
  Widget _buildGuestProfileView(BuildContext context) {
    final content = Column(
      children: [
        OwnerHeader(
          title: 'Profil Pengguna',
          subtitle: 'Mode Tamu · Jelajahi katalog produk tanpa login',
          showBackButton: widget.showBackButton,
          showSettingsButton: false,
          debugModeOverride: widget.debugModeOverride,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kartu Ajakan Masuk (Guest Mode)
                Container(
                  key: const ValueKey('guest_profile_card'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.primaryLight,
                            child: const Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.primary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mode Tamu',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Masuk dengan Google untuk menyimpan pesanan, alamat pengantaran, dan riwayat belanja.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          key: const ValueKey('profile_guest_login_button'),
                          onPressed: () async {
                            final loggedIn =
                                await LoginGateBottomSheet.show(context);
                            if (!loggedIn || !context.mounted) return;
                            final role = AuthController().userRole;
                            if (role == UserRole.owner ||
                                role == UserRole.admin) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const OwnerMainScreen(initialIndex: 0),
                                ),
                                (route) => false,
                              );
                            } else if (role == UserRole.cashier) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const OwnerMainScreen(initialIndex: 1),
                                ),
                                (route) => false,
                              );
                            }
                          },
                          icon: const Icon(Icons.login_rounded, size: 18),
                          label: const Text(
                            'Masuk dengan Google',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Bantuan & Informasi Toko',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.storefront_rounded,
                            color: AppColors.primary),
                        title: const Text('Informasi Toko Muttoyah',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: Text(_storeTileSubtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () => _showStoreInfoDialog(context),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 20),
                      ListTile(
                        leading: const Icon(Icons.support_agent_rounded,
                            color: AppColors.primary),
                        title: const Text('Bantuan & Layanan Pelanggan',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text(
                            'Pusat bantuan belanja & kontak toko',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () => _showCustomerHelpDialog(context),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 20),
                      ListTile(
                        leading: const Icon(Icons.shield_outlined,
                            color: AppColors.success),
                        title: const Text('Ketentuan Layanan & Privasi',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text('Perlindungan data & privasi akun',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () => _showPrivacyPolicyDialog(context),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 20),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_rounded,
                            color: AppColors.primary),
                        title: const Text('Pesanan Saya',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text(
                            'Masuk untuk melihat riwayat pesanan',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () async {
                          final loggedIn =
                              await LoginGateBottomSheet.ensureAuthenticated(
                                  context);
                          if (!loggedIn || !context.mounted) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const OrderHistoryPage(),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 20),
                      ListTile(
                        key: const ValueKey('profile_guided_tour_tile'),
                        leading: const Icon(Icons.explore_outlined,
                            color: AppColors.primary),
                        title: const Text('Panduan Penggunaan',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text(
                            'Lihat kembali panduan fitur sesuai peran Anda',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () {
                          if (widget.onReplayGuidedTour != null) {
                            widget.onReplayGuidedTour!();
                          } else {
                            GuidedTourController().startManualReplay();
                            if (widget.showBackButton &&
                                Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            }
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 20),
                      ListTile(
                        leading: const Icon(Icons.info_outline_rounded,
                            color: AppColors.primary),
                        title: const Text('Tentang Aplikasi & Tim Pengembang',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text(
                            'Profil tim pengembang & versi TOMUGO',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
                        onTap: () => _showAboutAppDialog(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.embedInShell) {
      return ColoredBox(
        color: AppColors.scaffoldBackground,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: content,
    );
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
              : 'Toko Muttoyah';
          final storeAddress = store.address.trim().isNotEmpty
              ? store.address.trim()
              : 'Alamat toko belum tersedia.';
          final storePhone =
              store.phone.trim().isNotEmpty ? store.phone.trim() : '-';
          final storeHours = store.operatingHours.trim().isNotEmpty
              ? store.operatingHours.trim()
              : '-';
          final storeDescription = store.description.trim().isNotEmpty
              ? store.description.trim()
              : 'Mitra Resmi Kelontong TOMUGO';

          return AlertDialog(
            key: const ValueKey('profile_store_info_dialog'),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.storefront_rounded,
                    color: AppColors.primary, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Informasi Toko',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
                  const Text('Nama Toko:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(storeName,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  const Text('Alamat Toko:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(storeAddress,
                      style: const TextStyle(fontSize: 13, height: 1.3)),
                  const SizedBox(height: 10),
                  const Text('Nomor Telepon:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(storePhone, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                  const Text('Jam Operasional:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(storeHours, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                  const Text('Kemitraan:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(storeDescription,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.primary)),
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

  void _showCashierGuideDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.help_outline_rounded,
                color: AppColors.primary, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text('Panduan Kasir POS',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('1. Masuk ke tab "Kasir (POS)" untuk transaksi.',
                style: TextStyle(fontSize: 13, height: 1.4)),
            SizedBox(height: 6),
            Text('2. Cari nama barang atau pilih langsung dari daftar.',
                style: TextStyle(fontSize: 13, height: 1.4)),
            SizedBox(height: 6),
            Text(
                '3. Masukkan nominal uang pembeli, periksa kembalian otomatis.',
                style: TextStyle(fontSize: 13, height: 1.4)),
            SizedBox(height: 6),
            Text('4. Cetak nota bukti transaksi pembeli setelah lunas.',
                style: TextStyle(fontSize: 13, height: 1.4)),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _showCustomerHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.support_agent_rounded,
                color: AppColors.primary, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text('Bantuan & Layanan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        content: ListenableBuilder(
          listenable: _storeController,
          builder: (context, _) {
            final store = _storeController.store;
            final storeName = store.name.trim().isNotEmpty
                ? store.name.trim()
                : 'Toko Muttoyah';
            final storePhone =
                store.phone.trim().isNotEmpty ? store.phone.trim() : '-';
            final storeHours = store.operatingHours.trim().isNotEmpty
                ? store.operatingHours.trim()
                : '-';
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Butuh bantuan terkait ketersediaan stok atau belanja di $storeName?',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 12),
                const Text('Layanan Pelanggan:',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                const Text('bantuan@tomugo.com',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                const Text('Kontak Toko / WhatsApp:',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(storePhone,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                const Text('Jam Operasional:',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(storeHours, style: const TextStyle(fontSize: 13)),
              ],
            );
          },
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
      ),
    );
  }

  void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppColors.success, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text('Ketentuan Layanan & Privasi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan Penggunaan Data di TOMUGO:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '1. Data akun, email, dan nomor HP Anda tersimpan aman dan hanya digunakan untuk pemrosesan pesanan di Toko Muttoyah.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
              SizedBox(height: 6),
              Text(
                '2. Pengguna atau pembeli lain tidak dapat melihat riwayat belanja maupun data pribadi Anda.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
              SizedBox(height: 6),
              Text(
                '3. Akses pengelolaan toko, kasir, dan laporan usaha dibatasi sesuai peran akun masing-masing.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
              SizedBox(height: 12),
              Text(
                'Catatan: Dokumen lengkap Ketentuan Layanan & Kebijakan Privasi resmi sedang dalam penyusunan final oleh pengelola Toko Muttoyah.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                  height: 1.35,
                ),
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
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _showResetDemoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset Data Demo?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'Seluruh data barang, stok, dan riwayat transaksi kasir akan dikembalikan ke kondisi awal pengujian.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              ProductController().resetDefaultProducts();
              PosController().resetDemoData();
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: AppColors.primary,
                  content: Text('Data demo berhasil di-reset ke kondisi awal.'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirmationDialog(BuildContext context, String userName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.logout_rounded, color: AppColors.danger, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text('Keluar dari Akun?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari sesi akun "$userName"?',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await AuthController().logout();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _showAboutAppDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.storefront_rounded, color: AppColors.primary, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tentang TOMUGO',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_grocery_store_rounded,
                          color: AppColors.primary,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'TOMUGO Mobile & POS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Versi 1.2.0 · Production Ready',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tim Pengembang:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDeveloperCard(
                  name: 'Muhammad Fajar Nugroho',
                  role: 'Backend Lead & QA Engineer',
                  email: 'fajar@tomugo.com',
                  avatarLetter: 'F',
                  accentColor: AppColors.primary,
                ),
                const SizedBox(height: 8),
                _buildDeveloperCard(
                  name: 'Zakaria Mujur Prasetyo',
                  role: 'UI/UX & Frontend Lead',
                  email: 'zakaria@tomugo.com',
                  avatarLetter: 'Z',
                  accentColor: Colors.teal,
                ),
                const SizedBox(height: 8),
                _buildDeveloperCard(
                  name: 'Rafli Khiyanuran B',
                  role: 'Scrum Master',
                  email: 'rafli@tomugo.com',
                  avatarLetter: 'R',
                  accentColor: Colors.deepPurple,
                ),
                const SizedBox(height: 8),
                _buildDeveloperCard(
                  name: 'Aslih Maulana Syadat',
                  role: 'Product Owner & System Analyst',
                  email: 'aslih@tomugo.com',
                  avatarLetter: 'A',
                  accentColor: Colors.indigo,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Teknologi & Layanan Terintegrasi:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '• Frontend: Flutter 3.38+ (Cross-Platform Mobile)\n'
                        '• Backend: Golang 1.26+ (RESTful API Gin)\n'
                        '• Database: PostgreSQL 18 Alpine (Relational DB)\n'
                        '• Media: Cloudflare R2 S3-Compatible WebP Storage\n'
                        '• Payment: Duitku Sandbox Payment Gateway',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  static Widget _buildDeveloperCard({
    required String name,
    required String role,
    required String email,
    required String avatarLetter,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: accentColor.withValues(alpha: 0.15),
            child: Text(
              avatarLetter,
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  role,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                ),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditPhoneDialog(
    BuildContext context,
    AuthController authController,
    String currentPhone,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    final phoneController = TextEditingController(text: currentPhone);
    final isAdding = currentPhone.trim().isEmpty;
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      isAdding ? 'Tambahkan Nomor HP' : 'Ubah Nomor HP',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Masukkan nomor handphone aktif untuk koordinasi toko atau pengiriman pesanan.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              if (errorText != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    errorText!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const ValueKey('edit_phone_text_field'),
                controller: phoneController,
                keyboardType: TextInputType.phone,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Nomor HP',
                  hintText: 'Contoh: 081234567890',
                  prefixIcon: const Icon(Icons.phone_android_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  key: const ValueKey('save_phone_button'),
                  onPressed: () async {
                    final cleanPhone = phoneController.text.trim();
                    final digits =
                        cleanPhone.replaceAll(RegExp(r'[^0-9+]'), '');
                    if (digits.length < 10 || digits.length > 15) {
                      setSheetState(() {
                        errorText =
                            'Nomor HP tidak valid (harus 10–15 digit angka).';
                      });
                      return;
                    }

                    Navigator.of(ctx).pop();
                    final success =
                        await authController.updatePhoneNumber(cleanPhone);
                    if (success) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                              'Nomor HP berhasil diperbarui menjadi $cleanPhone'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    } else {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            authController.errorMessage ??
                                'Gagal menyimpan nomor HP. Silakan coba lagi.',
                          ),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Simpan Nomor HP',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditNameDialog(
      BuildContext context, AuthController authController) {
    final messenger = ScaffoldMessenger.of(context);
    final currentName = authController.currentUser?.name ?? '';
    final nameController = TextEditingController(text: currentName);
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Ubah Nama Lengkap',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Ubah nama tampilan resmi akun Anda.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              if (errorText != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    errorText!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  hintText: 'Nama Anda',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final cleanName = nameController.text.trim();
                    if (cleanName.length < 2) {
                      setSheetState(() {
                        errorText = 'Nama lengkap minimal harus 2 karakter.';
                      });
                      return;
                    }

                    Navigator.of(ctx).pop();
                    final success = await authController.updateName(cleanName);
                    if (success) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                              'Nama berhasil diperbarui menjadi "$cleanName"'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    } else {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            authController.errorMessage ??
                                'Gagal menyimpan nama. Silakan coba lagi.',
                          ),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Simpan Nama Lengkap',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditAvatarDialog(
      BuildContext context, AuthController authController) {
    String currentAvatar = authController.currentUser?.avatarUrl ?? '';
    final googlePhoto = GoogleSignInHelper.lastSignedInPhotoUrl;
    bool isUploading = false;

    final notionistSeeds = [
      'Fajar',
      'Muttayah',
      'Zakaria',
      'Budi',
      'Siti',
      'Dewi',
      'Alex',
      'Sam',
      'Charlie',
      'Jordan',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Ubah Foto Profil',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Unggah foto ke Cloudflare R2 (.webp), pilih karakter Notionists, atau gunakan foto akun Google.',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.3),
                ),
                const SizedBox(height: 16),

                // Preview Foto Aktif
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: AppColors.primaryLight,
                        backgroundImage: (currentAvatar.isNotEmpty &&
                                (currentAvatar.startsWith('http://') ||
                                    currentAvatar.startsWith('https://')))
                            ? NetworkImage(currentAvatar)
                            : null,
                        child: (currentAvatar.isEmpty ||
                                (!currentAvatar.startsWith('http://') &&
                                    !currentAvatar.startsWith('https://')))
                            ? Text(
                                (authController.currentUser?.name.isNotEmpty ==
                                        true)
                                    ? authController.currentUser!.name[0]
                                        .toUpperCase()
                                    : 'T',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              )
                            : null,
                      ),
                      if (isUploading)
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.black45,
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Opsi 1: Unggah Gambar (Galeri / Kamera)
                const Text(
                  '1. Unggah Gambar ke R2 Storage (.webp):',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isUploading
                            ? null
                            : () async {
                                final picker = ImagePicker();
                                final file = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  maxWidth: 800,
                                  maxHeight: 800,
                                  imageQuality: 85,
                                );
                                if (file != null) {
                                  setSheetState(() => isUploading = true);
                                  final bytes = await file.readAsBytes();
                                  final success =
                                      await authController.uploadAvatar(
                                    fileBytes: bytes,
                                    filename: file.name,
                                  );
                                  setSheetState(() => isUploading = false);
                                  if (ctx.mounted && success) {
                                    Navigator.of(ctx).pop();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Foto profil berhasil diunggah ke R2 (WebP)!'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  } else if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          authController.errorMessage ??
                                              'Gagal mengunggah foto profil.',
                                        ),
                                        backgroundColor: AppColors.danger,
                                      ),
                                    );
                                  }
                                }
                              },
                        icon:
                            const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Buka Galeri'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isUploading
                            ? null
                            : () async {
                                final picker = ImagePicker();
                                final file = await picker.pickImage(
                                  source: ImageSource.camera,
                                  maxWidth: 800,
                                  maxHeight: 800,
                                  imageQuality: 85,
                                );
                                if (file != null) {
                                  setSheetState(() => isUploading = true);
                                  final bytes = await file.readAsBytes();
                                  final success =
                                      await authController.uploadAvatar(
                                    fileBytes: bytes,
                                    filename: file.name,
                                  );
                                  setSheetState(() => isUploading = false);
                                  if (ctx.mounted && success) {
                                    Navigator.of(ctx).pop();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Foto kamera berhasil diunggah ke R2 (WebP)!'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  } else if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          authController.errorMessage ??
                                              'Gagal mengunggah foto kamera.',
                                        ),
                                        backgroundColor: AppColors.danger,
                                      ),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Opsi 2: Karakter DiceBear Notionists
                const Text(
                  '2. Karakter Notionists (DiceBear):',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: notionistSeeds.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final seed = notionistSeeds[index];
                      final url =
                          'https://api.dicebear.com/9.x/notionists/png?seed=$seed&backgroundColor=b6e3f4,c0aede,d1d4f9,ffdfbf,ffd5dc';
                      final isSelected = currentAvatar == url;

                      return GestureDetector(
                        onTap: isUploading
                            ? null
                            : () {
                                setSheetState(() {
                                  currentAvatar = url;
                                });
                              },
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: isSelected ? 3 : 1,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.white,
                            backgroundImage: NetworkImage(url),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (googlePhoto != null && googlePhoto.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isUploading || currentAvatar == googlePhoto
                          ? null
                          : () {
                              setSheetState(() {
                                currentAvatar = googlePhoto;
                              });
                            },
                      icon: const Icon(Icons.account_circle_outlined, size: 18),
                      label: const Text('Gunakan Foto Akun Google'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Tombol Simpan Pilihan (Persist ke Backend PostgreSQL)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isUploading || currentAvatar.trim().isEmpty
                        ? null
                        : () async {
                            final cleanUrl = currentAvatar.trim();
                            setSheetState(() => isUploading = true);
                            final success =
                                await authController.updateAvatar(cleanUrl);
                            if (!ctx.mounted) return;
                            setSheetState(() => isUploading = false);
                            if (success) {
                              Navigator.of(ctx).pop();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Foto profil berhasil disimpan ke server!'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    authController.errorMessage ??
                                        'Gagal memperbarui foto profil.',
                                  ),
                                  backgroundColor: AppColors.danger,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isUploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Terapkan Foto Profil',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
