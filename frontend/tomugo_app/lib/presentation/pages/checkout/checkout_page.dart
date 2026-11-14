import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/order_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../home/widgets/product_thumbnail.dart';

/// Halaman Checkout Pemesanan Online TOMUGO (TMG-54 / TMG-56 / PPL-13)
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  String _deliveryType =
      'store_delivery'; // 'pickup', 'store_delivery', 'courier'
  int _shippingCost = 0;
  bool _isSubmitting = false;
  OrderModel? _completedOrder;

  @override
  void initState() {
    super.initState();
    final user = AuthController().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _addressController = TextEditingController(
      text: 'Desa Muttoyah RT 02 / RW 01',
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onDeliveryTypeChanged(String? val) {
    if (val == null) return;
    setState(() {
      _deliveryType = val;
      if (val == 'courier') {
        _shippingCost = 10000;
      } else {
        _shippingCost = 0; // Pickup & Store Delivery gratis (Q20)
      }
    });
  }

  Future<void> _processCheckout() async {
    if (_isSubmitting) return; // Mencegah duplicate submission (Guard)
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final cartController = CartController();
      final order = await cartController.checkout(
        deliveryType: _deliveryType,
        shippingAddress: _deliveryType == 'pickup'
            ? 'Ambil Langsung di Toko Muttoyah'
            : _addressController.text.trim(),
        shippingCost: _shippingCost,
        paymentMethod: 'qris',
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _completedOrder = order;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        final errText = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_completedOrder != null) {
      return _buildSuccessOrderView(context, _completedOrder!);
    }

    final cartController = CartController();
    final items = cartController.items;
    final subtotal = cartController.totalAmount;
    final total = subtotal + _shippingCost;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('checkout_back_button'),
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Konfirmasi Pesanan',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Identitas Penerima
              _buildSectionCard(
                title: 'Informasi Penerima',
                icon: Icons.person_outline_rounded,
                child: Column(
                  children: [
                    TextFormField(
                      key: const ValueKey('checkout_name_field'),
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Penerima',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'Nama penerima wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('checkout_phone_field'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon / WhatsApp',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'Nomor telepon wajib diisi'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Opsi Pengiriman
              _buildSectionCard(
                title: 'Metode Pengambilan / Pengiriman',
                icon: Icons.local_shipping_outlined,
                child: Column(
                  children: [
                    RadioListTile<String>(
                      key: const ValueKey('delivery_option_store_delivery'),
                      value: 'store_delivery',
                      groupValue: _deliveryType,
                      onChanged: _onDeliveryTypeChanged,
                      title: const Text(
                        'Antar Kurir Toko (Gratis)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      subtitle: const Text(
                        'Khusus radius <= 3 km dalam 1 Desa Muttoyah (Q20)',
                        style: TextStyle(fontSize: 12),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<String>(
                      key: const ValueKey('delivery_option_pickup'),
                      value: 'pickup',
                      groupValue: _deliveryType,
                      onChanged: _onDeliveryTypeChanged,
                      title: const Text(
                        'Ambil Sendiri di Toko Muttoyah',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      subtitle: const Text(
                        'Siap diambil 15 menit setelah konfirmasi',
                        style: TextStyle(fontSize: 12),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<String>(
                      key: const ValueKey('delivery_option_courier'),
                      value: 'courier',
                      groupValue: _deliveryType,
                      onChanged: _onDeliveryTypeChanged,
                      title: const Text(
                        'Ekspedisi Reguler (Biteship Testing)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      subtitle: const Text(
                        'Untuk luar desa / luar kota (+ Rp10.000)',
                        style: TextStyle(fontSize: 12),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (_deliveryType != 'pickup') ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const ValueKey('checkout_address_field'),
                        controller: _addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Alamat Pengantaran Lengkap',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Alamat pengantaran wajib diisi'
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Ringkasan Item Pesanan
              _buildSectionCard(
                title: 'Ringkasan Belanja (${cartController.itemCount} Barang)',
                icon: Icons.shopping_bag_outlined,
                child: Column(
                  children: [
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: ProductThumbnail(
                                product: item.product,
                                fallbackIconSize: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${item.product.name} (x${item.quantity})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              item.formattedSubtotal,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('checkout_notes_field'),
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Catatan untuk Toko (opsional)',
                        hintText: 'Contoh: Titipkan di teras sebelah musholla',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Rincian Biaya
              _buildSectionCard(
                title: 'Rincian Pembayaran',
                icon: Icons.receipt_long_outlined,
                child: Column(
                  children: [
                    _buildCostRow('Subtotal Belanja',
                        cartController.formattedTotalAmount),
                    const SizedBox(height: 6),
                    _buildCostRow(
                      'Ongkos Kirim',
                      _shippingCost == 0 ? 'Gratis' : 'Rp10.000',
                    ),
                    const Divider(height: 16),
                    _buildCostRow(
                      'Total Pembayaran',
                      cartController.items.isEmpty
                          ? 'Rp0'
                          : 'Rp${_formatInt(total)}',
                      isTotal: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tombol Submit Checkout
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey('submit_order_button'),
                  onPressed: _isSubmitting ? null : _processCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Buat Pesanan Sekarang',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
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

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildCostRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 14.5 : 13,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          key: isTotal ? const ValueKey('checkout_total_text') : null,
          style: TextStyle(
            fontSize: isTotal ? 16 : 13,
            fontWeight: FontWeight.bold,
            color: isTotal ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessOrderView(BuildContext context, OrderModel order) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Pesanan Berhasil',
          style: TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 64,
                  color: Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pesanan Berhasil Dibuat!',
                key: ValueKey('order_success_title'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nomor Pesanan: ${order.orderNumber}',
                key: const ValueKey('order_number_text'),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),

              // Status Badge (Wajib: Menunggu Pembayaran)
              Container(
                key: const ValueKey('order_status_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 18,
                      color: Color(0xFFC2410C),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        order.status.label, // "Menunggu Pembayaran"
                        key: const ValueKey('order_status_text'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (order.isSimulated) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '[Mode Simulasi TMG-55]',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Rincian Tagihan
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Pembayaran:',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      order.formattedTotalAmount,
                      key: const ValueKey('order_success_total'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Tombol Kembali ke Katalog / Beranda
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey('back_to_catalog_button'),
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Kembali ke Beranda',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatInt(int val) {
    return val.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }
}
