import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cashier_form_validator.dart';
import '../../../../data/models/auth_user_model.dart';
import '../../../../data/models/guided_tour_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/guided_tour_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/product_controller.dart';
import '../../controllers/store_controller.dart';
import '../auth/access_denied_page.dart';
import 'widgets/owner_header.dart';

/// Halaman Pengaturan Manajemen Akun Kasir oleh Pemilik Toko (Phase 5 / TMG-15)
class OwnerCashierSettingsPage extends StatefulWidget {
  final bool showBackButton;
  final int initialTab;

  const OwnerCashierSettingsPage({
    super.key,
    this.showBackButton = true,
    this.initialTab = 0,
  });

  @override
  State<OwnerCashierSettingsPage> createState() =>
      _OwnerCashierSettingsPageState();
}

class _OwnerCashierSettingsPageState extends State<OwnerCashierSettingsPage> {
  final AuthController _authController = AuthController();
  final StoreController _storeController = StoreController();

  List<AuthUser> _cashiers = [];
  bool _isLoadingCashiers = false;
  String? _cashiersError;
  final Set<String> _pendingActionCashierIds = {};
  String? _lastLoadedOwnerId;
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _authController.addListener(_onAuthStateChanged);
    _syncCashiersForActiveOwner();
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (!mounted) return;
    _syncCashiersForActiveOwner();
  }

  void _syncCashiersForActiveOwner() {
    final canManage = _authController.isAuthenticated &&
        RouteGuard.hasPermission(
          _authController.userRole,
          '/owner/cashier_settings',
        );
    final activeId = canManage ? _authController.currentUser?.id : null;
    if (activeId == _lastLoadedOwnerId) return;

    _lastLoadedOwnerId = activeId;
    if (!canManage || activeId == null) {
      if (_cashiers.isNotEmpty || _cashiersError != null) {
        setState(() {
          _cashiers = [];
          _cashiersError = null;
          _isLoadingCashiers = false;
          _pendingActionCashierIds.clear();
        });
      }
      return;
    }

    setState(() {
      _cashiers =
          _authController.isDemoAuthMode ? _authController.getCashiers() : [];
      _cashiersError = null;
      _pendingActionCashierIds.clear();
    });
    unawaited(_loadCashiers());
  }

  String _formatCashierApiError(Object error) {
    if (error is TimeoutException) {
      return 'Waktu koneksi ke server habis. Silakan coba lagi.';
    }
    if (error is NetworkException) {
      return error.message;
    }
    if (error is ClientException) {
      return error.message;
    }
    if (error is ServerException) {
      return error.message;
    }
    final cleaned = error.toString().replaceFirst('Exception: ', '').trim();
    return cleaned.isEmpty
        ? 'Gagal memproses akun kasir. Silakan coba lagi.'
        : cleaned;
  }

  Future<void> _loadCashiers() async {
    if (!_authController.isAuthenticated ||
        !RouteGuard.hasPermission(
          _authController.userRole,
          '/owner/cashier_settings',
        )) {
      return;
    }

    final expectedOwnerId = _authController.currentUser?.id;
    if (mounted) {
      setState(() {
        _isLoadingCashiers = true;
        _cashiersError = null;
      });
    }

    try {
      final freshList = await _authController.loadCashiers();
      if (!mounted || _authController.currentUser?.id != expectedOwnerId) {
        return;
      }
      setState(() {
        _cashiers = freshList;
        _isLoadingCashiers = false;
        _cashiersError = null;
      });
    } catch (e) {
      debugPrint('Gagal memuat daftar kasir: $e');
      if (!mounted || _authController.currentUser?.id != expectedOwnerId) {
        return;
      }
      setState(() {
        _isLoadingCashiers = false;
        _cashiersError = _formatCashierApiError(e);
      });
    }
  }

  /// Menampilkan lembar dialog buat akun kasir baru berbasis Google-only (TMG-88)
  void _showAddCashierDialog() {
    if (!_authController.isAuthenticated ||
        !RouteGuard.canManageCashiers(_authController.userRole)) {
      return;
    }

    final isDemoMode = _authController.isDemoAuthMode;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CashierFormSheet(
        title: 'Buat akun kasir',
        submitLabel: 'Buat akun kasir',
        showRoleAccessInfo: true,
        isDemoMode: isDemoMode,
        ownerEmail: _authController.currentUser?.email,
        existingEmails: _cashiers.map((c) => c.email).toList(growable: false),
        formatError: _formatCashierApiError,
        onSubmit: ({
          required String name,
          required String email,
          required String normalizedPhone,
        }) async {
          await _authController.createCashier(
            name: name,
            email: email,
            phone: normalizedPhone,
          );
          if (!mounted) return;
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
          }
          await _loadCashiers();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isDemoMode
                    ? 'Simulasi akun kasir "$name" ditambahkan (Mode Uji — Belum tersimpan ke server).'
                    : 'Akun kasir "$name" berhasil didaftarkan untuk login Google.',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        },
      ),
    );
  }

  /// Menampilkan dialog konfirmasi sebelum menonaktifkan akun kasir (Phase 5 / TMG-88)
  void _showDeactivateConfirmationDialog(AuthUser cashier) {
    if (!_authController.isAuthenticated ||
        !RouteGuard.canManageCashiers(_authController.userRole) ||
        _pendingActionCashierIds.contains(cashier.id)) {
      return;
    }

    final isDemoMode = _authController.isDemoAuthMode;
    var isSubmitting = false;
    String? actionError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: AppColors.danger, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nonaktifkan Akun?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Anda akan menonaktifkan akun kasir:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cashier.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      cashier.email,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    if (cashier.phoneNumber != null &&
                        cashier.phoneNumber!.trim().isNotEmpty)
                      Text(
                        cashier.phoneNumber!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Akses kasir akan dihentikan segera. Kasir tidak dapat masuk atau bertransaksi hingga diaktifkan kembali oleh Pemilik Toko.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
              if (actionError != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey('cashier_action_error_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    actionError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_deactivate_cashier_button'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() {
                        isSubmitting = true;
                        actionError = null;
                      });
                      if (mounted) {
                        setState(
                            () => _pendingActionCashierIds.add(cashier.id));
                      }

                      try {
                        final ok = await _authController.setCashierStatus(
                          id: cashier.id,
                          email: cashier.email,
                          isActive: false,
                        );
                        if (!ok) {
                          throw const ServerException(
                            message:
                                'Server belum mengonfirmasi penonaktifan akun kasir.',
                          );
                        }
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        await _loadCashiers();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isDemoMode
                                  ? 'Simulasi: akun kasir "${cashier.name}" dinonaktifkan (Mode Uji).'
                                  : 'Akun kasir "${cashier.name}" telah dinonaktifkan.',
                            ),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSubmitting = false;
                            actionError = _formatCashierApiError(e);
                          });
                        }
                      } finally {
                        if (mounted) {
                          setState(() =>
                              _pendingActionCashierIds.remove(cashier.id));
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      key: ValueKey('cashier_dialog_loading'),
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Nonaktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan dialog konfirmasi untuk mengaktifkan kembali akun kasir (TMG-88)
  void _showActivateConfirmationDialog(AuthUser cashier) {
    if (!_authController.isAuthenticated ||
        !RouteGuard.canManageCashiers(_authController.userRole) ||
        _pendingActionCashierIds.contains(cashier.id)) {
      return;
    }

    final isDemoMode = _authController.isDemoAuthMode;
    var isSubmitting = false;
    String? actionError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Aktifkan Akun Kasir?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akun kasir "${cashier.name}" (${cashier.email}) akan diaktifkan kembali sehingga dapat masuk menggunakan Google dan melayani transaksi POS.',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              if (actionError != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey('cashier_action_error_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    actionError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_activate_cashier_button'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() {
                        isSubmitting = true;
                        actionError = null;
                      });
                      if (mounted) {
                        setState(
                            () => _pendingActionCashierIds.add(cashier.id));
                      }

                      try {
                        final ok = await _authController.setCashierStatus(
                          id: cashier.id,
                          email: cashier.email,
                          isActive: true,
                        );
                        if (!ok) {
                          throw const ServerException(
                            message:
                                'Server belum mengonfirmasi pengaktifan akun kasir.',
                          );
                        }
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        await _loadCashiers();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isDemoMode
                                  ? 'Simulasi: akun kasir "${cashier.name}" diaktifkan kembali (Mode Uji).'
                                  : 'Akun kasir "${cashier.name}" telah diaktifkan kembali.',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSubmitting = false;
                            actionError = _formatCashierApiError(e);
                          });
                        }
                      } finally {
                        if (mounted) {
                          setState(() =>
                              _pendingActionCashierIds.remove(cashier.id));
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      key: ValueKey('cashier_dialog_loading'),
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Aktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan lembar dialog untuk mengedit data kasir (nama, email, no hp)
  void _showEditCashierDialog(AuthUser cashier) {
    if (!_authController.isAuthenticated ||
        !RouteGuard.canManageCashiers(_authController.userRole)) {
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CashierFormSheet(
        title: 'Ubah Data Kasir',
        submitLabel: 'Simpan Perubahan',
        showRoleAccessInfo: false,
        isDemoMode: _authController.isDemoAuthMode,
        initialName: cashier.name,
        initialEmail: cashier.email,
        initialPhone: cashier.phoneNumber ?? '',
        ownerEmail: _authController.currentUser?.email,
        existingEmails: _cashiers.map((c) => c.email).toList(growable: false),
        ignoreEmail: cashier.email,
        formatError: _formatCashierApiError,
        onSubmit: ({
          required String name,
          required String email,
          required String normalizedPhone,
        }) async {
          await _authController.updateCashier(
            id: cashier.id,
            name: name,
            email: email,
            phone: normalizedPhone,
          );
          if (!mounted) return;
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
          }
          await _loadCashiers();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Data kasir "$name" berhasil diperbarui.'),
              backgroundColor: AppColors.success,
            ),
          );
        },
      ),
    );
  }

  /// Menampilkan dialog konfirmasi penghapusan / pencabutan akses kasir (TMG-88)
  void _showDeleteConfirmationDialog(AuthUser cashier) {
    if (!_authController.isAuthenticated ||
        !RouteGuard.canManageCashiers(_authController.userRole) ||
        _pendingActionCashierIds.contains(cashier.id)) {
      return;
    }

    final isDemoMode = _authController.isDemoAuthMode;
    var isSubmitting = false;
    String? actionError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.delete_forever_rounded,
                  color: AppColors.danger, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hapus Akun Kasir?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Apakah Anda yakin ingin mencabut dan menghapus akses kasir berikut dari toko?',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cashier.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      cashier.email,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    if (cashier.phoneNumber != null &&
                        cashier.phoneNumber!.trim().isNotEmpty)
                      Text(
                        cashier.phoneNumber!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Penghapusan ini hanya mencabut akses kasir di toko. Akun Google milik pengguna dan riwayat transaksi POS yang sudah tercatat tetap tersimpan aman.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
              if (actionError != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey('cashier_action_error_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    actionError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_delete_cashier_button'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() {
                        isSubmitting = true;
                        actionError = null;
                      });
                      if (mounted) {
                        setState(
                            () => _pendingActionCashierIds.add(cashier.id));
                      }

                      try {
                        final ok = await _authController.deleteCashier(
                          id: cashier.id,
                          email: cashier.email,
                        );
                        if (!ok) {
                          throw const ServerException(
                            message:
                                'Server belum mengonfirmasi penghapusan akun kasir.',
                          );
                        }
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        await _loadCashiers();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isDemoMode
                                  ? 'Simulasi: akun kasir "${cashier.name}" dihapus (Mode Uji).'
                                  : 'Akun kasir "${cashier.name}" telah dihapus.',
                            ),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSubmitting = false;
                            actionError = _formatCashierApiError(e);
                          });
                        }
                      } finally {
                        if (mounted) {
                          setState(() =>
                              _pendingActionCashierIds.remove(cashier.id));
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      key: ValueKey('cashier_dialog_loading'),
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Hapus Akun',
                      style: TextStyle(color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan lembar dialog ubah informasi toko
  void _showEditStoreDialog() {
    final currentStore = _storeController.store;
    final nameController = TextEditingController(text: currentStore.name);
    final addressController = TextEditingController(text: currentStore.address);
    final phoneController = TextEditingController(text: currentStore.phone);
    final hoursController =
        TextEditingController(text: currentStore.operatingHours);
    final descController =
        TextEditingController(text: currentStore.description);
    String? validationError;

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
                    const Text(
                      'Ubah Informasi Toko',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const Divider(),
                if (validationError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      validationError!,
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 12),
                    ),
                  ),
                ],
                const Text('Nama Toko',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Toko Muttoyah',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Alamat Toko',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Alamat lengkap toko',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Nomor Telepon / WhatsApp',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: '081234567890',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Jam Operasional',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: hoursController,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 07:00 - 21:00 WIB',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Deskripsi Toko',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Deskripsi singkat profil toko',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final address = addressController.text.trim();
                      final phone = phoneController.text.trim();
                      final hours = hoursController.text.trim();
                      final desc = descController.text.trim();

                      if (name.length < 3) {
                        setSheetState(() {
                          validationError = 'Nama toko minimal 3 karakter.';
                        });
                        return;
                      }
                      if (address.length < 5) {
                        setSheetState(() {
                          validationError = 'Alamat toko minimal 5 karakter.';
                        });
                        return;
                      }

                      final saved = await _storeController.updateStoreInfo(
                        name: name,
                        address: address,
                        phone: phone,
                        operatingHours: hours,
                        description: desc,
                      );

                      if (!mounted) return;
                      if (!saved) {
                        setSheetState(() {
                          validationError = _storeController.errorMessage ??
                              'Gagal menyimpan perubahan informasi toko.';
                        });
                        return;
                      }
                      Navigator.of(ctx).pop();
                      setState(() {});

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Informasi "$name" berhasil disimpan.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Simpan Informasi Toko',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white),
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

  Widget _buildStoreInfoSection() {
    return ListenableBuilder(
      listenable: _storeController,
      builder: (context, _) {
        final store = _storeController.store;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Mitra Resmi TOMUGO',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.successText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 12),
                  _buildStoreDetailRow(
                    icon: Icons.location_on_outlined,
                    title: 'Alamat Toko',
                    value: store.address,
                  ),
                  const SizedBox(height: 14),
                  _buildStoreDetailRow(
                    icon: Icons.phone_outlined,
                    title: 'Nomor Telepon / WhatsApp',
                    value: store.phone,
                  ),
                  const SizedBox(height: 14),
                  _buildStoreDetailRow(
                    icon: Icons.access_time_rounded,
                    title: 'Jam Operasional',
                    value: store.operatingHours,
                  ),
                  const SizedBox(height: 14),
                  _buildStoreDetailRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Deskripsi Toko',
                    value: store.description,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _showEditStoreDialog,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah Informasi Toko'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStoreDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _resetDemoState() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Data Demo?'),
        content: const Text(
          'Seluruh data barang, stok, dan riwayat transaksi kasir akan dikembalikan ke kondisi awal pengujian.',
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
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authController,
      builder: (context, _) {
        if (!_authController.isAuthenticated ||
            !RouteGuard.hasPermission(
                _authController.userRole, '/owner/cashier_settings')) {
          return const AccessDeniedPage(
            featureName: 'Pengaturan Akun Kasir & Toko',
            requiredRole: 'Pemilik Toko',
          );
        }
        return _buildSettingsScaffold(context);
      },
    );
  }

  Widget _buildSettingsScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          // Header Pengaturan
          OwnerHeader(
            title: 'Pengaturan',
            subtitle: 'Kelola akun kasir toko Anda',
            showBackButton: widget.showBackButton,
            showSettingsButton: false,
          ),

          // Konten Pengaturan
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tab Pilihan: Akun Kasir | Informasi Toko
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          setState(() => _selectedTab = 0);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedTab == 0
                              ? AppColors.primary
                              : Colors.white,
                          foregroundColor: _selectedTab == 0
                              ? Colors.white
                              : AppColors.textSecondary,
                          side: BorderSide(
                            color: _selectedTab == 0
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Akun kasir',
                            style: TextStyle(fontSize: 13)),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          setState(() => _selectedTab = 1);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedTab == 1
                              ? AppColors.primary
                              : Colors.white,
                          foregroundColor: _selectedTab == 1
                              ? Colors.white
                              : AppColors.textSecondary,
                          side: BorderSide(
                            color: _selectedTab == 1
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Informasi toko',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (_selectedTab == 1) ...[
                    _buildStoreInfoSection(),
                  ] else ...[
                    // Tombol Buat Akun
                    const Text(
                      'Hanya pemilik yang dapat membuat akun',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const ValueKey('owner_create_cashier_button'),
                        onPressed: _showAddCashierDialog,
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text(
                          'Buat akun',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (_authController.isDemoAuthMode) ...[
                      Container(
                        key: const ValueKey('cashier_list_demo_banner'),
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFFF59E0B).withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.science_outlined,
                              color: Color(0xFFB45309),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mode Uji — Belum tersimpan ke server',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Daftar akun kasir ini bersifat simulasi lokal dan tidak tercampur dengan data produksi.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF92400E),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Container Daftar Akun Kasir
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Akun kasir',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_cashiers.length} Kasir',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                key: const ValueKey('refresh_cashiers_button'),
                                onPressed:
                                    _isLoadingCashiers ? null : _loadCashiers,
                                icon: const Icon(Icons.refresh_rounded,
                                    size: 18, color: AppColors.primary),
                                tooltip: 'Muat Ulang Daftar Kasir',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_cashiersError != null &&
                              _cashiers.isNotEmpty) ...[
                            Container(
                              key: const ValueKey(
                                  'cashiers_inline_error_banner'),
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      color: AppColors.danger, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _cashiersError!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loadCashiers,
                                    child: const Text('Coba Lagi'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_isLoadingCashiers && _cashiers.isEmpty)
                            const Padding(
                              key: ValueKey('cashiers_loading_state'),
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Memuat daftar akun kasir...',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_cashiersError != null && _cashiers.isEmpty)
                            Container(
                              key: const ValueKey('cashiers_error_state'),
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      AppColors.danger.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.cloud_off_rounded,
                                    color: AppColors.danger,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _cashiersError!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    key: const ValueKey(
                                        'retry_load_cashiers_button'),
                                    onPressed: _loadCashiers,
                                    icon: const Icon(Icons.refresh_rounded,
                                        size: 16),
                                    label: const Text('Coba Lagi'),
                                  ),
                                ],
                              ),
                            )
                          else if (_cashiers.isEmpty)
                            Container(
                              key: const ValueKey('cashiers_empty_state'),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 24,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.scaffoldBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.people_outline_rounded,
                                    size: 32,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Belum ada akun kasir terdaftar',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Tekan tombol "+ Buat akun" untuk mendaftarkan email akun Google kasir.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            // Daftar Kasir
                            ..._cashiers.map((cashier) {
                              final isActive = cashier.isActive;
                              final isBusy =
                                  _pendingActionCashierIds.contains(cashier.id);
                              return Container(
                                key: ValueKey('cashier_card_${cashier.id}'),
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.scaffoldBackground,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                cashier.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                cashier.email,
                                                style: const TextStyle(
                                                    color: AppColors.primary,
                                                    fontSize: 12,
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                              if (cashier.phoneNumber != null &&
                                                  cashier.phoneNumber!
                                                      .trim()
                                                      .isNotEmpty)
                                                Text(
                                                  cashier.phoneNumber!,
                                                  style: const TextStyle(
                                                      color: AppColors
                                                          .textSecondary,
                                                      fontSize: 12),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isActive
                                                ? AppColors.successLight
                                                : Colors.grey.shade200,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            isActive ? 'Aktif' : 'Nonaktif',
                                            style: TextStyle(
                                              color: isActive
                                                  ? AppColors.successText
                                                  : AppColors.textSecondary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // Ringkasan Hak Akses (Phase 5)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                            color: AppColors.border,
                                            width: 0.8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle_outline,
                                              size: 14,
                                              color: AppColors.success),
                                          SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Akses POS & Katalog (Tanpa Harga Beli)',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),

                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        ElevatedButton(
                                          key: ValueKey(
                                              'cashier_toggle_${cashier.id}'),
                                          onPressed: isBusy
                                              ? null
                                              : () {
                                                  if (isActive) {
                                                    _showDeactivateConfirmationDialog(
                                                        cashier);
                                                  } else {
                                                    _showActivateConfirmationDialog(
                                                        cashier);
                                                  }
                                                },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isActive
                                                ? AppColors.danger
                                                : AppColors.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 10),
                                          ),
                                          child: isBusy
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  isActive
                                                      ? 'Nonaktifkan akun'
                                                      : 'Aktifkan akun',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold),
                                                ),
                                        ),
                                        OutlinedButton.icon(
                                          key: ValueKey(
                                              'cashier_edit_${cashier.id}'),
                                          onPressed: isBusy
                                              ? null
                                              : () => _showEditCashierDialog(
                                                  cashier),
                                          icon: const Icon(Icons.edit_outlined,
                                              size: 15),
                                          label: const Text('Edit',
                                              style: TextStyle(fontSize: 12)),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.primary,
                                            side: const BorderSide(
                                                color: AppColors.primary),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 10),
                                          ),
                                        ),
                                        IconButton(
                                          key: ValueKey(
                                              'cashier_delete_${cashier.id}'),
                                          onPressed: isBusy
                                              ? null
                                              : () =>
                                                  _showDeleteConfirmationDialog(
                                                      cashier),
                                          icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: AppColors.danger,
                                              size: 20),
                                          tooltip: 'Hapus Kasir',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Info Riwayat Transaksi Tetap Terbaca (TMG-15 Audit Rule)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.info_outline,
                            color: AppColors.primary, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Riwayat transaksi tetap terbaca',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Penonaktifan menghentikan akses akun, bukan menghapus nama kasir pada transaksi lama.',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Kartu Putar Ulang Panduan Penggunaan dari Pengaturan (TMG-88)
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        key: const ValueKey('settings_guided_tour_tile'),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.explore_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'Panduan Penggunaan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Buka kembali tur fitur toko untuk Pemilik Toko',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                        onTap: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                          GuidedTourController().startManualReplay(
                            allowedShellRoles: const {TourRole.owner},
                          );
                        },
                      ),
                    ),
                  ],
                  // Kartu Reset Data Pengujian (Demo Tool - hanya debug/non-release)
                  if (!kReleaseMode && kDebugMode) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Alat Pengujian Demo Frontend',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Kembalikan seluruh produk, jumlah stok, dan riwayat transaksi simulasi ke data awal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _resetDemoState,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                                side: const BorderSide(color: AppColors.danger),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.restart_alt_rounded,
                                      size: 18, color: AppColors.danger),
                                  SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Reset Data Demo ke Kondisi Awal',
                                      softWrap: true,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sheet formulir akun kasir Google-only yang mengelola siklus hidup
/// `TextEditingController` sendiri agar bebas dari error use-after-dispose
/// saat animasi penutupan bottom sheet berlangsung (TMG-88).
class _CashierFormSheet extends StatefulWidget {
  final String title;
  final String submitLabel;
  final bool showRoleAccessInfo;
  final bool isDemoMode;
  final String initialName;
  final String initialEmail;
  final String initialPhone;
  final String? ownerEmail;
  final List<String> existingEmails;
  final String? ignoreEmail;
  final String Function(Object error) formatError;
  final Future<void> Function({
    required String name,
    required String email,
    required String normalizedPhone,
  }) onSubmit;

  const _CashierFormSheet({
    required this.title,
    required this.submitLabel,
    required this.showRoleAccessInfo,
    required this.isDemoMode,
    this.initialName = '',
    this.initialEmail = '',
    this.initialPhone = '',
    required this.ownerEmail,
    required this.existingEmails,
    this.ignoreEmail,
    required this.formatError,
    required this.onSubmit,
  });

  @override
  State<_CashierFormSheet> createState() => _CashierFormSheetState();
}

class _CashierFormSheetState extends State<_CashierFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  String? _submitError;
  bool _isSubmitting = false;
  bool _hasAttemptedSubmit = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
    _phoneController = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _clearSubmitError() {
    if (_submitError != null) {
      setState(() => _submitError = null);
    }
  }

  Future<void> _handleSubmit() async {
    setState(() {
      _hasAttemptedSubmit = true;
      _submitError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final normalizedPhone = CashierFormValidator.normalizePhone(
      _phoneController.text,
    );

    setState(() => _isSubmitting = true);

    try {
      await widget.onSubmit(
        name: name,
        email: email,
        normalizedPhone: normalizedPhone,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submitError = widget.formatError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Form(
          key: _formKey,
          autovalidateMode: _hasAttemptedSubmit
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (widget.isDemoMode) ...[
                Container(
                  key: const ValueKey('cashier_demo_mode_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.science_outlined,
                        color: Color(0xFFB45309),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mode Uji — Belum tersimpan ke server',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Akun simulasi tidak mendapatkan peran Kasir resmi di server.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF92400E),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (widget.showRoleAccessInfo) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Akun kasir hanya memiliki akses ke Point of Sale (POS) & katalog tanpa informasi harga beli/modal.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                const Text(
                  'Kasir akan masuk menggunakan akun Google yang didaftarkan oleh pemilik toko.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_submitError != null) ...[
                Container(
                  key: const ValueKey('cashier_form_error_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const Text(
                'Nama lengkap kasir',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const ValueKey('cashier_name_field'),
                controller: _nameController,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                scrollPadding: const EdgeInsets.only(bottom: 120),
                onChanged: (_) => _clearSubmitError(),
                validator: CashierFormValidator.validateName,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Rina Melati',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Email akun Google',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const ValueKey('cashier_email_field'),
                controller: _emailController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                scrollPadding: const EdgeInsets.only(bottom: 120),
                onChanged: (_) => _clearSubmitError(),
                validator: (value) => CashierFormValidator.validateGoogleEmail(
                  value,
                  ownerEmail: widget.ownerEmail,
                  existingEmails: widget.existingEmails,
                  ignoreEmail: widget.ignoreEmail,
                ),
                decoration: const InputDecoration(
                  hintText: 'Contoh: nama.kasir@gmail.com',
                  border: OutlineInputBorder(),
                ),
              ),
              if (widget.showRoleAccessInfo) ...[
                const SizedBox(height: 6),
                const Text(
                  'Kasir akan masuk menggunakan akun Google yang didaftarkan oleh pemilik toko.',
                  key: ValueKey('cashier_google_email_helper'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Nomor HP',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const ValueKey('cashier_phone_field'),
                controller: _phoneController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                inputFormatters: CashierFormValidator.phoneInputFormatters,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                onChanged: (_) => _clearSubmitError(),
                validator: CashierFormValidator.validatePhone,
                decoration: const InputDecoration(
                  hintText: 'Contoh: 0813 5555 6666',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  key: const ValueKey('submit_create_cashier_button'),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          key: ValueKey('create_cashier_loading'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.submitLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
