import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../controllers/auth_controller.dart';

/// Tab manajemen seluruh akun terdaftar & assignment role oleh Pemilik Toko.
class OwnerAllAccountsTab extends StatefulWidget {
  final VoidCallback? onAccountUpdated;

  const OwnerAllAccountsTab({
    super.key,
    this.onAccountUpdated,
  });

  @override
  State<OwnerAllAccountsTab> createState() => _OwnerAllAccountsTabState();
}

class _OwnerAllAccountsTabState extends State<OwnerAllAccountsTab> {
  final AuthController _authController = AuthController();
  final TextEditingController _searchController = TextEditingController();

  List<AuthUser> _users = [];
  bool _isLoading = false;
  String? _error;
  UserRole? _roleFilter; // null = Semua

  @override
  void initState() {
    super.initState();
    unawaited(_loadUsers());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatError(Object error) {
    if (error is TimeoutException) {
      return 'Waktu koneksi ke server habis. Silakan coba lagi.';
    }
    if (error is NetworkException) return error.message;
    if (error is ClientException) return error.message;
    if (error is ServerException) return error.message;
    final cleaned = error.toString().replaceFirst('Exception: ', '').trim();
    return cleaned.isEmpty
        ? 'Gagal memuat daftar akun pengguna. Silakan coba lagi.'
        : cleaned;
  }

  Future<void> _loadUsers() async {
    if (!_authController.isAuthenticated ||
        !RouteGuard.hasPermission(
          _authController.userRole,
          '/owner/cashier_settings',
        )) {
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final list = await _authController.loadAllUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = _formatError(e);
      });
    }
  }

  List<AuthUser> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();
    return _users.where((u) {
      if (_roleFilter != null && u.role != _roleFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return u.name.toLowerCase().contains(query) ||
          u.email.toLowerCase().contains(query) ||
          (u.phoneNumber ?? '').toLowerCase().contains(query);
    }).toList(growable: false);
  }

  int _countRole(UserRole? role) {
    if (role == null) return _users.length;
    return _users.where((u) => u.role == role).length;
  }

  (Color bg, Color fg, String label) _roleBadgeStyle(UserRole role) {
    switch (role) {
      case UserRole.owner:
      case UserRole.admin:
        return (AppColors.primaryLight, AppColors.primaryDark, 'Pemilik Toko');
      case UserRole.cashier:
        return (AppColors.warningLight, AppColors.warningText, 'Kasir');
      case UserRole.buyer:
      case UserRole.unknown:
        return (AppColors.successLight, AppColors.successText, 'Pembeli');
    }
  }

  Future<void> _showAssignRoleSheet(AuthUser account) async {
    final isSelf = _authController.currentUser?.id == account.id;
    UserRole selectedRole =
        account.role == UserRole.unknown ? UserRole.buyer : account.role;
    bool selectedActive = account.isActive;
    bool isSaving = false;
    String? submitError;

    final updated = await showModalBottomSheet<AuthUser>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> handleSave() async {
              setSheetState(() {
                isSaving = true;
                submitError = null;
              });
              try {
                final res = await _authController.updateUserRole(
                  userId: account.id,
                  role: selectedRole,
                  isActive: selectedActive,
                );
                if (!sheetCtx.mounted) return;
                Navigator.of(sheetCtx).pop(res);
              } catch (e) {
                if (!sheetCtx.mounted) return;
                setSheetState(() {
                  isSaving = false;
                  submitError = _formatError(e);
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Atur Role & Status Akun',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            account.email,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (account.phoneNumber != null &&
                              account.phoneNumber!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              account.phoneNumber!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isSelf) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Akun Pemilik yang sedang login tidak dapat diturunkan perannya atau dinonaktifkan.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Pilih Role Akun',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final option in const [
                      (
                        UserRole.owner,
                        'Pemilik Toko',
                        'Akses penuh laporan, produk, stok, kasir, & semua akun'
                      ),
                      (
                        UserRole.cashier,
                        'Kasir',
                        'Akses POS kasir, pesanan masuk toko, resi, & stok'
                      ),
                      (
                        UserRole.buyer,
                        'Pembeli',
                        'Akses katalog belanja online, keranjang, & pesanan'
                      ),
                    ]) ...[
                      Builder(
                        builder: (_) {
                          final roleOption = option.$1;
                          final isSelected = selectedRole == roleOption;
                          final isDisabledOption =
                              isSelf && roleOption != UserRole.owner;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              key: ValueKey('role_option_${roleOption.value}'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: isSaving || isDisabledOption
                                  ? null
                                  : () {
                                      setSheetState(
                                        () => selectedRole = roleOption,
                                      );
                                    },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryLight
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.border,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_unchecked,
                                      size: 20,
                                      color: isDisabledOption
                                          ? AppColors.textMuted
                                          : (isSelected
                                              ? AppColors.primary
                                              : AppColors.textSecondary),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            option.$2,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: isDisabledOption
                                                  ? AppColors.textMuted
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            option.$3,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: isDisabledOption
                                                  ? AppColors.textMuted
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 6),
                    SwitchListTile.adaptive(
                      key: const ValueKey('account_active_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Status Akun Aktif',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        selectedActive
                            ? 'Akun diizinkan login ke aplikasi'
                            : 'Akun diblokir sementara dari login',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      value: selectedActive,
                      activeTrackColor: AppColors.primary,
                      onChanged: isSaving || isSelf
                          ? null
                          : (val) => setSheetState(() => selectedActive = val),
                    ),
                    if (submitError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          submitError!,
                          style: const TextStyle(
                            color: AppColors.dangerText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        key: const ValueKey('save_account_role_button'),
                        onPressed: isSaving ? null : handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Simpan Perubahan Role',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (updated != null && mounted) {
      setState(() {
        _users = _users
            .map((item) => item.id == updated.id ? updated : item)
            .toList(growable: false);
      });
      widget.onAccountUpdated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Role ${updated.name} berhasil diubah menjadi ${updated.role.label}.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Widget _buildFilterChip(UserRole? role, String label) {
    final isSelected = _roleFilter == role;
    return ChoiceChip(
      key: ValueKey('role_filter_${role?.value ?? "all"}'),
      label: Text('$label (${_countRole(role)})'),
      selected: isSelected,
      onSelected: (_) => setState(() => _roleFilter = role),
      selectedColor: AppColors.primaryLight,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
    );
  }

  Widget _buildUserCard(AuthUser user) {
    final isSelf = _authController.currentUser?.id == user.id;
    final (badgeBg, badgeFg, roleLabel) = _roleBadgeStyle(user.role);
    final initials = user.name.trim().isNotEmpty
        ? user.name.trim().substring(0, 1).toUpperCase()
        : '?';

    return Container(
      key: ValueKey('account_card_${user.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryLight,
                backgroundImage:
                    user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                    ? Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isSelf) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ownerBadgeBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Anda',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (user.phoneNumber != null &&
                        user.phoneNumber!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        user.phoneNumber!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        roleLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: badgeFg,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: user.isActive
                            ? AppColors.successLight
                            : AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        user.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: user.isActive
                              ? AppColors.successText
                              : AppColors.dangerText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: ValueKey('edit_account_role_${user.id}'),
                onPressed: () => _showAssignRoleSheet(user),
                icon: const Icon(Icons.manage_accounts_outlined, size: 16),
                label: const Text(
                  'Ubah Role',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primary),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredUsers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Semua Akun Terdaftar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Email Google baru otomatis masuk sebagai Pembeli. Tetapkan sebagai Kasir atau Pemilik langsung di sini.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('refresh_all_accounts_button'),
              tooltip: 'Muat ulang daftar akun',
              onPressed: _isLoading ? null : _loadUsers,
              icon: const Icon(Icons.refresh, color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('all_accounts_search_field'),
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari nama, email, atau nomor HP...',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _buildFilterChip(null, 'Semua'),
            _buildFilterChip(UserRole.owner, 'Pemilik'),
            _buildFilterChip(UserRole.cashier, 'Kasir'),
            _buildFilterChip(UserRole.buyer, 'Pembeli'),
          ],
        ),
        const SizedBox(height: 14),
        if (_isLoading && _users.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_error != null && _users.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.dangerLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.dangerText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loadUsers,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          )
        else if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: [
                Icon(Icons.manage_accounts_outlined,
                    size: 32, color: AppColors.textSecondary),
                SizedBox(height: 8),
                Text(
                  'Tidak ada akun yang cocok',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Ubah kata kunci pencarian atau pilih filter peran lainnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ...filtered.map(_buildUserCard),
      ],
    );
  }
}
