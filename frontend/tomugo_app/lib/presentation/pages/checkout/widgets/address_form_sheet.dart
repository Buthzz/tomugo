import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/address_model.dart';
import '../../../controllers/address_controller.dart';
import '../../../controllers/auth_controller.dart';

/// Modal Bottom Sheet Formulir Tambah dan Ubah Alamat Pengiriman (TMG-118 Frames 08C & 08D)
class AddressFormSheet extends StatefulWidget {
  final AddressModel? addressToEdit;

  const AddressFormSheet({
    super.key,
    this.addressToEdit,
  });

  static Future<void> show(
    BuildContext context, {
    AddressModel? addressToEdit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddressFormSheet(addressToEdit: addressToEdit),
    );
  }

  @override
  State<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<AddressFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late String _selectedLabel;
  late final TextEditingController _recipientNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _fullAddressController;
  late final TextEditingController _districtController;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _benchmarkController;
  late bool _isDefault;

  final List<String> _labelOptions = const [
    'Rumah',
    'Kost',
    'Toko',
    'Kantor',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.addressToEdit;
    final user = AuthController().currentUser;
    _selectedLabel = item?.label ?? 'Rumah';
    _recipientNameController = TextEditingController(
      text: item?.recipientName ?? (user?.name.trim() ?? ''),
    );
    _phoneController = TextEditingController(
      text: item?.phoneNumber ?? (user?.phoneNumber?.trim() ?? ''),
    );
    _fullAddressController =
        TextEditingController(text: item?.fullAddress ?? '');
    _districtController = TextEditingController(
      text: item?.district ?? '',
    );
    _postalCodeController = TextEditingController(
      text: item?.postalCode ?? '',
    );
    _benchmarkController = TextEditingController(text: item?.benchmark ?? '');
    _isDefault = item?.isDefault ?? false;
  }

  @override
  void dispose() {
    _recipientNameController.dispose();
    _phoneController.dispose();
    _fullAddressController.dispose();
    _districtController.dispose();
    _postalCodeController.dispose();
    _benchmarkController.dispose();
    super.dispose();
  }

  bool get _isEditMode => widget.addressToEdit != null;

  void _saveAddress() {
    if (!_formKey.currentState!.validate()) return;

    final controller = AddressController();
    final item = widget.addressToEdit;

    final address = AddressModel(
      id: item?.id ?? 'addr-${DateTime.now().millisecondsSinceEpoch}',
      userId: controller.activeUserId,
      label: _selectedLabel,
      recipientName: _recipientNameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      fullAddress: _fullAddressController.text.trim(),
      district: _districtController.text.trim(),
      postalCode: _postalCodeController.text.trim().isEmpty
          ? null
          : _postalCodeController.text.trim(),
      benchmark: _benchmarkController.text.trim().isEmpty
          ? null
          : _benchmarkController.text.trim(),
      isDefault: _isDefault,
    );

    if (_isEditMode) {
      controller.updateAddress(address);
    } else {
      controller.addAddress(address);
    }

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditMode
              ? 'Alamat berhasil diperbarui.'
              : 'Alamat baru berhasil ditambahkan.',
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _confirmDeleteAddress() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Alamat Ini?'),
        content: Text(
          'Alamat "${widget.addressToEdit?.label} - ${widget.addressToEdit?.recipientName}" akan dihapus dari daftar tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop(); // Tutup dialog
              AddressController().deleteAddress(widget.addressToEdit!.id);
              Navigator.of(context).pop(); // Tutup bottom sheet
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Alamat berhasil dihapus.'),
                  backgroundColor: Color(0xFFEF4444),
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Material(
        color: Colors.white,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header
              Row(
                children: [
                  Text(
                    _isEditMode
                        ? 'Ubah Alamat Pengiriman'
                        : 'Tambah Alamat Baru',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Form fields
              Flexible(
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Label Alamat Chips
                        const Text(
                          'Label Alamat',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: _labelOptions.map((label) {
                            final isSelected = _selectedLabel == label;
                            return ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              selectedColor: AppColors.primaryLight,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12,
                              ),
                              backgroundColor: AppColors.backgroundLight,
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              onSelected: (_) {
                                setState(() => _selectedLabel = label);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // Nama Penerima
                        TextFormField(
                          key: const ValueKey('address_recipient_name_field'),
                          controller: _recipientNameController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap Penerima *',
                            hintText: 'Contoh: Rina Pembeli',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Nama penerima wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Nomor Telepon
                        TextFormField(
                          key: const ValueKey('address_phone_field'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Telepon / WhatsApp *',
                            hintText: '0812 3456 7890',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Nomor telepon wajib diisi';
                            }
                            if (v.trim().length < 8) {
                              return 'Nomor telepon minimal 8 digit';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Alamat Lengkap
                        TextFormField(
                          key: const ValueKey('address_full_field'),
                          controller: _fullAddressController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText:
                                'Alamat Lengkap (Jalan, RT/RW, No. Rumah) *',
                            hintText: 'Contoh: Jl. Wijaya Kusuma RT 02 / RW 01',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Alamat lengkap wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Desa / Kecamatan
                        TextFormField(
                          key: const ValueKey('address_district_field'),
                          controller: _districtController,
                          decoration: const InputDecoration(
                            labelText: 'Desa / Kecamatan *',
                            hintText:
                                'Contoh: Desa Canditunggal, Kalitengah, Lamongan',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Desa / Kecamatan wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Kode Pos (Opsional - ditempatkan setelah district untuk jaga urutan field regresi)
                        TextFormField(
                          key: const ValueKey('address_postal_code_field'),
                          controller: _postalCodeController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Kode Pos (Opsional)',
                            hintText: 'Contoh: 69162',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            if (!RegExp(r'^\d{5}$').hasMatch(trimmed)) {
                              return 'Kode pos harus 5 digit angka';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Catatan Patokan
                        TextFormField(
                          key: const ValueKey('address_benchmark_field'),
                          controller: _benchmarkController,
                          decoration: const InputDecoration(
                            labelText: 'Catatan Patokan untuk Kurir (Opsional)',
                            hintText: 'Contoh: Depan musholla pagar hitam',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Switch Alamat Utama
                        SwitchListTile(
                          key: const ValueKey('address_is_default_switch'),
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Jadikan Sebagai Alamat Utama',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: const Text(
                            'Alamat utama akan otomatis terpilih saat checkout',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          activeColor: AppColors.primary,
                          value: _isDefault,
                          onChanged: (val) {
                            setState(() => _isDefault = val);
                          },
                        ),
                        const SizedBox(height: 16),

                        // Tombol Aksi
                        Row(
                          children: [
                            if (_isEditMode) ...[
                              IconButton(
                                key: const ValueKey('delete_address_btn'),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: Color(0xFFEF4444)),
                                tooltip: 'Hapus Alamat',
                                onPressed: _confirmDeleteAddress,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: ElevatedButton(
                                key: const ValueKey('save_address_button'),
                                onPressed: _saveAddress,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(
                                  _isEditMode
                                      ? 'Simpan Perubahan'
                                      : 'Simpan Alamat',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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
