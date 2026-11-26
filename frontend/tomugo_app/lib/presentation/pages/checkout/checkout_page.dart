import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/order_model.dart';
import '../../controllers/address_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../home/widgets/product_thumbnail.dart';
import '../orders/order_history_page.dart';
import 'payment_instruction_page.dart';
import 'widgets/delivery_address_sheet.dart';
import 'widgets/payment_method_selector.dart';

/// Halaman Checkout Pemesanan Online TOMUGO (TMG-54 / TMG-56)
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final AddressController _addressController = AddressController();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressTextController;
  late final TextEditingController _notesController;

  String _deliveryType =
      'store_delivery'; // 'pickup', 'store_delivery', 'courier'
  String _paymentMethod = 'qris'; // 'qris', 'va_bca', 'va_mandiri', etc.
  int _shippingCost = 0;
  bool _isSubmitting = false;
  OrderModel? _completedOrder;

  @override
  void initState() {
    super.initState();
    final user = AuthController().currentUser;
    final selectedAddr = _addressController.selectedAddress;

    final initialName = (selectedAddr?.recipientName.trim().isNotEmpty ?? false)
        ? selectedAddr!.recipientName.trim()
        : ((user?.name.trim().isNotEmpty ?? false) ? user!.name.trim() : '');

    final initialPhone = (selectedAddr?.phoneNumber.trim().isNotEmpty ?? false)
        ? selectedAddr!.phoneNumber.trim()
        : ((user?.phoneNumber != null && user!.phoneNumber!.trim().isNotEmpty)
            ? user.phoneNumber!.trim()
            : '');

    _nameController = TextEditingController(text: initialName);
    _phoneController = TextEditingController(text: initialPhone);
    _addressTextController = TextEditingController(
      text: selectedAddr?.formattedSummary ?? '',
    );
    _notesController = TextEditingController();

    // Sesuaikan metode pengantaran dari AddressController jika Ambil di Toko aktif
    if (_addressController.isPickup) {
      _deliveryType = 'pickup';
      _shippingCost = 0;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressTextController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onDeliveryTypeChanged(String? val) {
    if (val == null) return;
    setState(() {
      _deliveryType = val;
      if (val == 'courier') {
        _shippingCost = 10000;
        _addressController.setDeliveryMethod(DeliveryMethod.delivery);
      } else if (val == 'pickup') {
        _shippingCost = 0;
        _addressController.setDeliveryMethod(DeliveryMethod.pickup);
      } else {
        _shippingCost = 0; // Store Delivery gratis (Q20)
        _addressController.setDeliveryMethod(DeliveryMethod.delivery);
      }
    });
  }

  void _syncAddressFromController() {
    final selectedAddr = _addressController.selectedAddress;
    if (selectedAddr != null) {
      _nameController.text = selectedAddr.recipientName;
      _phoneController.text = selectedAddr.phoneNumber;
      _addressTextController.text = selectedAddr.formattedSummary;
    }
    if (_addressController.isPickup) {
      _deliveryType = 'pickup';
      _shippingCost = 0;
    } else if (_deliveryType == 'pickup') {
      _deliveryType = 'store_delivery';
      _shippingCost = 0;
    }
  }

  Future<void> _processCheckout() async {
    if (_isSubmitting) return; // Mencegah duplicate submission (Guard)
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final cartController = CartController();
      final shippingAddr = _deliveryType == 'pickup'
          ? 'Ambil Langsung di Toko Muttoyah (Jl. Raya Kamal No. 15)'
          : _addressTextController.text.trim();

      final order = await cartController.checkout(
        deliveryType: _deliveryType,
        shippingAddress: shippingAddr,
        shippingCost: _shippingCost,
        paymentMethod: _paymentMethod,
        buyerName: _nameController.text.trim(),
        buyerPhone: _phoneController.text.trim(),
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
      body: ListenableBuilder(
        listenable: _addressController,
        builder: (context, _) {
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1: Informasi Penerima & Alamat
                  _buildSectionCard(
                    title: 'Informasi Penerima',
                    icon: Icons.person_outline_rounded,
                    actionWidget: TextButton.icon(
                      key: const ValueKey('checkout_change_address_btn'),
                      onPressed: () async {
                        await DeliveryAddressSheet.show(context);
                        setState(() {
                          _syncAddressFromController();
                        });
                      },
                      icon: const Icon(Icons.edit_location_alt_outlined,
                          size: 16, color: AppColors.primary),
                      label: const Text(
                        'Pilih Alamat',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          key: const ValueKey('checkout_name_field'),
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Penerima',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Nama penerima wajib diisi';
                            }
                            if (val.trim().length < 2) {
                              return 'Nama penerima minimal 2 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('checkout_phone_field'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Telepon / WhatsApp',
                            hintText: 'Contoh: 081234567890',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Nomor telepon wajib diisi';
                            }
                            final clean =
                                val.replaceAll(RegExp(r'[^0-9+]'), '');
                            if (clean.length < 10 || clean.length > 15) {
                              return 'Nomor telepon tidak valid (10-15 digit)';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 2: Metode Pengambilan / Pengantaran
                  _buildSectionCard(
                    title: 'Metode Pengambilan / Pengiriman',
                    icon: Icons.local_shipping_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RadioListTile<String>(
                          key: const ValueKey('delivery_option_store_delivery'),
                          value: 'store_delivery',
                          groupValue: _deliveryType,
                          onChanged: _onDeliveryTypeChanged,
                          title: const Text(
                            'Antar Kurir Toko (Gratis)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: const Text(
                            'Khusus radius <= 3 km dalam 1 Desa Muttoyah / Kamal',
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
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: const Text(
                            'Siap diambil 15 menit setelah konfirmasi (Rp0)',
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
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: const Text(
                            'Untuk luar desa / luar kota (+ Rp10.000)',
                            style: TextStyle(fontSize: 12),
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (_deliveryType != 'pickup') ...[
                          const SizedBox(height: 8),
                          if (_addressController.addresses.isEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(10),
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F9FD),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFFBAE6FD)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_off_outlined,
                                      size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Belum ada alamat tersimpan. Tambahkan alamat atau isi di bawah.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    key: const ValueKey(
                                        'checkout_add_address_inline_btn'),
                                    onPressed: () async {
                                      await DeliveryAddressSheet.show(context);
                                      if (!mounted) return;
                                      setState(_syncAddressFromController);
                                    },
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text(
                                      'Tambah Alamat',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          TextFormField(
                            key: const ValueKey('checkout_address_field'),
                            controller: _addressTextController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Alamat Pengantaran Lengkap',
                              hintText: 'Masukkan jalan, RT/RW, desa/kecamatan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                    ? 'Alamat pengantaran wajib diisi'
                                    : null,
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F9FD),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: const Color(0xFFBAE6FD)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.storefront_rounded,
                                    color: AppColors.primary, size: 20),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Alamat Pengambilan: Toko Muttoyah, Jl. Raya Kamal No. 15, Bangkalan (07.00 - 21.00 WIB)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w500,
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
                  const SizedBox(height: 16),

                  // Section 3: Metode Pembayaran (Frame 01 TMG-118)
                  _buildSectionCard(
                    title: 'Metode Pembayaran',
                    icon: Icons.payment_rounded,
                    child: PaymentMethodSelector(
                      selectedMethod: _paymentMethod,
                      onMethodChanged: (method) {
                        setState(() => _paymentMethod = method);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 4: Ringkasan Item Pesanan
                  _buildSectionCard(
                    title:
                        'Ringkasan Belanja (${cartController.itemCount} Barang)',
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
                            hintText:
                                'Contoh: Titipkan di teras sebelah musholla',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 5: Rincian Biaya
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
          );
        },
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? actionWidget,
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
                if (actionWidget != null) actionWidget,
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
                    'Mode Simulasi',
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
              const SizedBox(height: 24),

              // Tombol Instruksi Pembayaran (Primary CTA)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const ValueKey('open_payment_instructions_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaymentInstructionPage(order: order),
                      ),
                    );
                  },
                  icon: const Icon(Icons.payment_rounded, size: 18),
                  label: const Text(
                    'Bayar Sekarang (Instruksi Pembayaran)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Tombol Lihat Riwayat Pesanan
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const ValueKey('view_my_orders_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OrderHistoryPage(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Lihat Pesanan Saya',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Tombol Kembali ke Beranda
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  key: const ValueKey('back_to_catalog_button'),
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text(
                    'Kembali ke Beranda Belanja',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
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

  String _formatInt(int val) {
    return val.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }
}
