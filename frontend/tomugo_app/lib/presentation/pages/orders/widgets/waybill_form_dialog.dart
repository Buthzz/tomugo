import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/order_model.dart';
import '../../../controllers/cart_controller.dart';

/// Dialog form input / ubah nomor resi pengiriman kurir untuk Kasir & Owner (TMG-77, TMG-78 / PPL-24).
class WaybillFormDialog extends StatefulWidget {
  final OrderModel order;
  final CartController cartController;

  const WaybillFormDialog({
    super.key,
    required this.order,
    required this.cartController,
  });

  /// Menampilkan modal dialog pencatatan resi dan mengembalikan [OrderModel] terbaru jika berhasil.
  static Future<OrderModel?> show(
    BuildContext context, {
    required OrderModel order,
    CartController? cartController,
  }) {
    return showDialog<OrderModel>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => WaybillFormDialog(
        order: order,
        cartController: cartController ?? CartController(),
      ),
    );
  }

  @override
  State<WaybillFormDialog> createState() => _WaybillFormDialogState();
}

class _WaybillFormDialogState extends State<WaybillFormDialog> {
  static const List<Map<String, String>> _courierPresets = [
    {'code': 'jne', 'name': 'JNE'},
    {'code': 'jnt', 'name': 'J&T Express'},
    {'code': 'sicepat', 'name': 'SiCepat'},
    {'code': 'pos', 'name': 'POS Indonesia'},
    {'code': 'anteraja', 'name': 'AnterAja'},
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _waybillController;
  late final TextEditingController _courierNameController;
  late final TextEditingController _notesController;
  late String _selectedCourierCode;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _waybillController =
        TextEditingController(text: widget.order.waybillNumber ?? '');
    _courierNameController =
        TextEditingController(text: widget.order.courierName ?? '');
    _notesController = TextEditingController();
    _selectedCourierCode = (widget.order.courierCode ?? '').toLowerCase();
  }

  @override
  void dispose() {
    _waybillController.dispose();
    _courierNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final updated = await widget.cartController.updateOrderWaybill(
        orderId: widget.order.id,
        waybillNumber: _waybillController.text.trim(),
        courierName: _courierNameController.text.trim(),
        courierCode: _selectedCourierCode.trim().isEmpty
            ? null
            : _selectedCourierCode.trim(),
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.order.hasWaybill;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_shipping_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Ubah Nomor Resi' : 'Catat Nomor Resi',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Pesanan #${widget.order.orderNumber}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Kurir Cepat (Opsional)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _courierPresets.map((preset) {
                  final code = preset['code']!;
                  final name = preset['name']!;
                  final isSelected = _selectedCourierCode == code;
                  return ChoiceChip(
                    key: ValueKey('waybill_courier_chip_$code'),
                    label: Text(
                      name,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color:
                            isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                    onSelected: _isSubmitting
                        ? null
                        : (selected) {
                            if (selected) {
                              setState(() {
                                _selectedCourierCode = code;
                                _courierNameController.text = name;
                              });
                            }
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('waybill_courier_name_field'),
                controller: _courierNameController,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: 'Nama Kurir *',
                  hintText: 'Contoh: JNE Reguler / J&T Express',
                  prefixIcon: const Icon(Icons.business_outlined, size: 18),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (val) {
                  final trimmed = (val ?? '').trim();
                  if (trimmed.isEmpty) {
                    return 'Nama kurir wajib diisi';
                  }
                  if (trimmed.length < 2) {
                    return 'Nama kurir minimal 2 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('waybill_number_field'),
                controller: _waybillController,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Nomor Resi Pengiriman *',
                  hintText: 'Masukkan 4–100 karakter nomor resi',
                  prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (val) {
                  final trimmed = (val ?? '').trim();
                  if (trimmed.isEmpty) {
                    return 'Nomor resi wajib diisi';
                  }
                  if (trimmed.length < 4) {
                    return 'Nomor resi minimal 4 karakter';
                  }
                  if (trimmed.length > 100) {
                    return 'Nomor resi maksimal 100 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('waybill_notes_field'),
                controller: _notesController,
                enabled: !_isSubmitting,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Catatan Pengiriman (Opsional)',
                  hintText: 'Mis. Diserahkan ke agen kurir sore hari',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 16, color: Color(0xFF0284C7)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Setelah resi disimpan, status pesanan otomatis berubah menjadi "Dikirim".',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _submitError!,
                  key: const ValueKey('waybill_error_text'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('waybill_cancel_button'),
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Batal',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton.icon(
          key: const ValueKey('waybill_submit_button'),
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined, size: 16),
          label: Text(_isSubmitting
              ? 'Menyimpan...'
              : (isEdit ? 'Perbarui Resi' : 'Simpan Resi')),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }
}
