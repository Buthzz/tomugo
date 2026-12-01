import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/checkout_form_validator.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shipping_option_model.dart';
import '../../../data/models/store_model.dart';
import '../../controllers/address_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/shipping_checkout_controller.dart';
import '../../controllers/store_controller.dart';
import '../../widgets/login_gate_bottom_sheet.dart';
import '../home/widgets/product_thumbnail.dart';
import '../orders/order_history_page.dart';
import 'payment_instruction_page.dart';
import 'widgets/delivery_address_sheet.dart';
import 'widgets/payment_method_selector.dart';

class _CheckoutValidationTarget {
  final GlobalKey targetKey;
  final FocusNode? focusNode;
  final String snackBarMessage;

  const _CheckoutValidationTarget({
    required this.targetKey,
    this.focusNode,
    required this.snackBarMessage,
  });
}

/// Halaman Checkout Pemesanan Online TOMUGO (TMG-54 / TMG-56 / TMG-75 / TMG-88)
class CheckoutPage extends StatefulWidget {
  final ShippingCheckoutController? shippingController;
  final StoreController? storeController;
  final String? initialPaymentMethod;

  const CheckoutPage({
    super.key,
    this.shippingController,
    this.storeController,
    this.initialPaymentMethod,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  // GlobalKey terurut secara visual dari atas ke bawah untuk auto-scroll validasi (TMG-88)
  final GlobalKey _nameFieldKey = GlobalKey();
  final GlobalKey _phoneFieldKey = GlobalKey();
  final GlobalKey _shippingSectionKey = GlobalKey();
  final GlobalKey _addressFieldKey = GlobalKey();
  final GlobalKey _paymentSectionKey = GlobalKey();
  final GlobalKey _cartSummarySectionKey = GlobalKey();

  // FocusNode khusus untuk text input agar keyboard hanya terbuka pada error text field
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _addressFocusNode = FocusNode();
  final FocusNode _notesFocusNode = FocusNode();

  final AddressController _addressController = AddressController();
  final AuthController _authController = AuthController();
  final CartController _cartController = CartController();
  late final StoreController _storeController;
  late final ShippingCheckoutController _shippingController;
  late final bool _ownsShippingController;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressTextController;
  late final TextEditingController _notesController;

  String _deliveryType =
      'store_delivery'; // 'pickup', 'store_delivery', 'courier'
  late String _paymentMethod; // 'qris', 'va_bca', 'va_mandiri', etc.
  bool _hasAttemptedSubmit = false;
  String? _shippingValidationError;
  String? _paymentValidationError;
  String? _cartValidationError;
  bool _isSubmitting = false;
  OrderModel? _completedOrder;

  @override
  void initState() {
    super.initState();
    _storeController = widget.storeController ?? StoreController();
    _ownsShippingController = widget.shippingController == null;
    final initialType = _addressController.isPickup
        ? 'pickup'
        : (widget.shippingController?.selectedDeliveryType ?? 'store_delivery');
    _deliveryType = initialType;
    _paymentMethod = widget.initialPaymentMethod ?? 'qris';
    _shippingController = widget.shippingController ??
        ShippingCheckoutController(initialDeliveryType: initialType);

    final user = _authController.currentUser;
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

    _cartController.addListener(_handleCartChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshShipping();
      }
    });
  }

  @override
  void dispose() {
    _cartController.removeListener(_handleCartChanged);
    _scrollController.dispose();
    _nameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _addressFocusNode.dispose();
    _notesFocusNode.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _addressTextController.dispose();
    _notesController.dispose();
    if (_ownsShippingController) {
      _shippingController.dispose();
    }
    super.dispose();
  }

  void _handleCartChanged() {
    if (!mounted || _cartValidationError == null) return;
    if (CheckoutFormValidator.validateCartItems(_cartController.items) ==
        null) {
      setState(() => _cartValidationError = null);
    }
  }

  Future<void> _refreshShipping({
    String? preferredDeliveryType,
    String? preferredOptionId,
  }) async {
    final targetType = preferredDeliveryType ?? _deliveryType;
    await _shippingController.refreshShipping(
      items: _cartController.items,
      address: _addressController.selectedAddress,
      destinationAddressText: _addressTextController.text.trim(),
      preferredDeliveryType: targetType,
      preferredOptionId: preferredOptionId,
      token: _authController.accessToken,
    );
    if (!mounted) return;
    final resolvedType = _shippingController.selectedDeliveryType;
    final shouldSyncDeliveryType = resolvedType != _deliveryType &&
        !(targetType != 'pickup' && resolvedType == 'pickup');
    final shouldClearShippingErr = _shippingValidationError != null &&
        _shippingController.canProceedCheckout &&
        _shippingController.shippingCost != null;
    if (shouldSyncDeliveryType || shouldClearShippingErr) {
      setState(() {
        if (shouldSyncDeliveryType) {
          _deliveryType = resolvedType;
        }
        if (shouldClearShippingErr) {
          _shippingValidationError = null;
        }
      });
    }
  }

  void _hideCurrentSnackBar() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  void _onDeliveryTypeChanged(String? val) {
    if (val == null) return;
    _hideCurrentSnackBar();
    setState(() {
      _deliveryType = val;
      _shippingValidationError = null;
      if (val == 'pickup') {
        _addressController.setDeliveryMethod(DeliveryMethod.pickup);
      } else {
        _addressController.setDeliveryMethod(DeliveryMethod.delivery);
      }
    });
    _refreshShipping(
      preferredDeliveryType: val,
      preferredOptionId: val,
    );
  }

  void _onSelectShippingOption(ShippingOptionModel option) {
    _hideCurrentSnackBar();
    setState(() {
      _deliveryType = option.deliveryType;
      _shippingValidationError = null;
      if (option.deliveryType == 'pickup') {
        _addressController.setDeliveryMethod(DeliveryMethod.pickup);
      } else {
        _addressController.setDeliveryMethod(DeliveryMethod.delivery);
      }
    });
    _shippingController.selectDeliveryOption(option);
  }

  void _syncAddressFromController() {
    final selectedAddr = _addressController.selectedAddress;
    if (selectedAddr != null) {
      _nameController.text = selectedAddr.recipientName;
      _phoneController.text = selectedAddr.phoneNumber;
      _addressTextController.text = selectedAddr.formattedSummary;
    } else if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      final user = _authController.currentUser;
      if (_nameController.text.trim().isEmpty &&
          (user?.name.trim().isNotEmpty ?? false)) {
        _nameController.text = user!.name.trim();
      }
      if (_phoneController.text.trim().isEmpty &&
          (user?.phoneNumber?.trim().isNotEmpty ?? false)) {
        _phoneController.text = user!.phoneNumber!.trim();
      }
    }

    _shippingValidationError = null;
    if (_addressController.isPickup) {
      _deliveryType = 'pickup';
    } else if (_deliveryType == 'pickup') {
      _deliveryType = 'store_delivery';
    }
    _refreshShipping(preferredDeliveryType: _deliveryType);
  }

  Future<void> _openLoginGate() async {
    final loggedIn = await LoginGateBottomSheet.ensureAuthenticated(context);
    if (!mounted || !loggedIn) return;
    setState(_syncAddressFromController);
  }

  void _showValidationSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFC62828),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _scrollToInvalidTarget(
    GlobalKey targetKey, {
    FocusNode? focusNode,
  }) async {
    if (focusNode == null) {
      FocusScope.of(context).unfocus();
    }

    // Tunggu satu frame agar pesan error inline sudah ter-render di layout
    // sebelum menghitung posisi Scrollable.ensureVisible.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final targetContext = targetKey.currentContext;
    if (targetContext != null) {
      await Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.15,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      );
    }

    if (!mounted) return;
    if (focusNode != null && focusNode.canRequestFocus) {
      focusNode.requestFocus();
    }
  }

  /// Validasi menyeluruh seluruh field & section sesuai urutan visual dari atas ke bawah.
  /// Mengembalikan target invalid pertama untuk auto-scroll + focus (null jika semua valid).
  _CheckoutValidationTarget? _validateCheckoutInputs({
    bool validateCartAndShipping = true,
  }) {
    final isPickup = _deliveryType == 'pickup';

    final nameError =
        CheckoutFormValidator.validateRecipientName(_nameController.text);
    final phoneError =
        CheckoutFormValidator.validateRecipientPhone(_phoneController.text);
    final deliveryTypeError =
        CheckoutFormValidator.validateDeliveryType(_deliveryType);
    final addressError = CheckoutFormValidator.validateDeliveryAddress(
      _addressTextController.text,
      isPickup: isPickup,
    );

    String? shippingError = deliveryTypeError;
    if (validateCartAndShipping &&
        shippingError == null &&
        addressError == null &&
        (!_shippingController.canProceedCheckout ||
            _shippingController.shippingCost == null)) {
      shippingError = _shippingController.errorMessage ??
          _shippingController.unavailableReason ??
          'Ongkos kirim belum valid. Silakan periksa metode pengiriman atau muat ulang tarif.';
    }

    final paymentError =
        CheckoutFormValidator.validatePaymentMethod(_paymentMethod);
    final cartError = validateCartAndShipping
        ? CheckoutFormValidator.validateCartItems(_cartController.items)
        : null;

    setState(() {
      _hasAttemptedSubmit = true;
      _shippingValidationError = shippingError;
      _paymentValidationError = paymentError;
      _cartValidationError = cartError;
    });

    // Memicu inline error merah pada seluruh TextFormField yang invalid sekaligus.
    _formKey.currentState?.validate();

    // Tentukan target invalid pertama berdasarkan urutan visual halaman:
    // 1. Nama Penerima -> 2. Nomor Telepon -> 3. Metode Pengiriman / Alamat / Ongkir ->
    // 4. Metode Pembayaran -> 5. Ringkasan Belanja (Keranjang).
    if (nameError != null) {
      return _CheckoutValidationTarget(
        targetKey: _nameFieldKey,
        focusNode: _nameFocusNode,
        snackBarMessage: 'Lengkapi nama penerima sebelum melanjutkan.',
      );
    }

    if (phoneError != null) {
      return _CheckoutValidationTarget(
        targetKey: _phoneFieldKey,
        focusNode: _phoneFocusNode,
        snackBarMessage: 'Lengkapi nomor telepon penerima sebelum melanjutkan.',
      );
    }

    if (deliveryTypeError != null) {
      return _CheckoutValidationTarget(
        targetKey: _shippingSectionKey,
        snackBarMessage: deliveryTypeError,
      );
    }

    if (addressError != null) {
      return _CheckoutValidationTarget(
        targetKey: _addressFieldKey,
        focusNode: _addressFocusNode,
        snackBarMessage: 'Pilih alamat pengiriman terlebih dahulu.',
      );
    }

    if (shippingError != null) {
      return _CheckoutValidationTarget(
        targetKey: _shippingSectionKey,
        snackBarMessage: shippingError,
      );
    }

    if (paymentError != null) {
      return _CheckoutValidationTarget(
        targetKey: _paymentSectionKey,
        snackBarMessage: paymentError,
      );
    }

    if (cartError != null) {
      return _CheckoutValidationTarget(
        targetKey: _cartSummarySectionKey,
        snackBarMessage: cartError,
      );
    }

    return null;
  }

  Future<void> _processCheckout() async {
    if (_isSubmitting) return; // Mencegah duplicate submission (Guard)

    final isAuthenticated = _authController.isAuthenticated;
    final firstInvalid = _validateCheckoutInputs(
      validateCartAndShipping: isAuthenticated,
    );
    if (firstInvalid != null) {
      _showValidationSnackBar(firstInvalid.snackBarMessage);
      await _scrollToInvalidTarget(
        firstInvalid.targetKey,
        focusNode: firstInvalid.focusNode,
      );
      return;
    }

    if (!isAuthenticated) {
      final loggedIn = await LoginGateBottomSheet.ensureAuthenticated(context);
      if (!mounted || !loggedIn) return;
      setState(_syncAddressFromController);
      await _refreshShipping(preferredDeliveryType: _deliveryType);
      if (!mounted) return;
      // Pastikan tarif pengiriman dan isi keranjang tetap valid pasca login.
      final postLoginInvalid = _validateCheckoutInputs(
        validateCartAndShipping: true,
      );
      if (postLoginInvalid != null) {
        _showValidationSnackBar(postLoginInvalid.snackBarMessage);
        await _scrollToInvalidTarget(
          postLoginInvalid.targetKey,
          focusNode: postLoginInvalid.focusNode,
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final shippingAddr =
          _deliveryType == 'pickup' ? '' : _addressTextController.text.trim();
      final selectedOption = _shippingController.selectedOption;
      final selectedAddr = _addressController.selectedAddress;

      final order = await _cartController.checkout(
        deliveryType: _deliveryType,
        shippingAddress: shippingAddr,
        shippingCost: _shippingController.shippingCost!,
        discount: _shippingController.discount,
        otherFee: _shippingController.otherFee,
        courierCode: selectedOption?.courierCode,
        courierServiceCode: selectedOption?.serviceCode,
        destinationPostalCode: selectedAddr?.postalCode,
        destinationDistrict: selectedAddr?.district,
        rateQuoteId: selectedOption?.rateQuoteId,
        paymentMethod: _paymentMethod,
        buyerName: _nameController.text.trim(),
        buyerPhone: CheckoutFormValidator.normalizePhone(_phoneController.text),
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
      final errText =
          CartController.formatCheckoutError(e, _cartController.items);
      if (mounted) {
        final lower = errText.toLowerCase();
        final isCartIssue = lower.contains('keranjang') ||
            lower.contains('tidak tersedia') ||
            lower.contains('stok');
        setState(() {
          _isSubmitting = false;
          if (isCartIssue) {
            _cartValidationError =
                'Periksa kembali daftar produk di keranjang Anda sebelum melanjutkan.';
          }
        });
        _showValidationSnackBar(errText);
        if (isCartIssue) {
          await _scrollToInvalidTarget(_cartSummarySectionKey);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_completedOrder != null) {
      return _buildSuccessOrderView(context, _completedOrder!);
    }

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
        listenable: Listenable.merge([
          _addressController,
          _shippingController,
          _storeController,
          _authController,
          _cartController,
        ]),
        builder: (context, _) {
          final items = _cartController.items;
          final subtotal = _cartController.totalAmount;
          final calculatedTotal = _shippingController.calculateTotal(subtotal);
          final shippingStatus = _shippingController.status;
          final isGuest = !_authController.isAuthenticated;

          final resolvedStore = (_shippingController.result.storeInfo != null &&
                  _shippingController.result.storeInfo!.name.trim().isNotEmpty)
              ? _shippingController.result.storeInfo!
              : _storeController.store;
          final hasLiveStore = (_shippingController.result.storeInfo != null &&
                  _shippingController.result.storeInfo!.name
                      .trim()
                      .isNotEmpty) ||
              _storeController.hasSyncedFromServer;
          final pickupStoreName =
              hasLiveStore && resolvedStore.name.trim().isNotEmpty
                  ? resolvedStore.name.trim()
                  : StoreModel.defaultStoreName;
          final pickupStoreAddress =
              hasLiveStore && resolvedStore.address.trim().isNotEmpty
                  ? resolvedStore.address.trim()
                  : StoreModel.defaultStoreAddress;
          final pickupStoreHours =
              hasLiveStore && resolvedStore.operatingHours.trim().isNotEmpty
                  ? resolvedStore.operatingHours.trim()
                  : StoreModel.defaultOperatingHours;
          final pickupStorePhone =
              hasLiveStore && resolvedStore.phone.trim().isNotEmpty
                  ? resolvedStore.phone.trim()
                  : StoreModel.defaultStorePhone;

          final canPressSubmit = !_isSubmitting &&
              !_cartController.isCheckingOut &&
              (isGuest || items.isNotEmpty) &&
              shippingStatus != ShippingCalculationStatus.loading &&
              shippingStatus != ShippingCalculationStatus.error &&
              shippingStatus != ShippingCalculationStatus.unreachable;

          return Form(
            key: _formKey,
            autovalidateMode: _hasAttemptedSubmit
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: SingleChildScrollView(
              key: const ValueKey('checkout_scroll_view'),
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isGuest) ...[
                    Container(
                      key: const ValueKey('checkout_guest_gate_banner'),
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDBA74)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline_rounded,
                              color: Color(0xFFC2410C), size: 20),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Masuk dengan akun Google Anda untuk menyelesaikan pemesanan.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF9A3412),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            key: const ValueKey('checkout_login_gate_btn'),
                            onPressed: _openLoginGate,
                            child: const Text(
                              'Masuk',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Section 1: Informasi Penerima & Alamat
                  _buildSectionCard(
                    title: 'Informasi Penerima',
                    icon: Icons.person_outline_rounded,
                    actionWidget: TextButton.icon(
                      key: const ValueKey('checkout_change_address_btn'),
                      onPressed: () async {
                        await DeliveryAddressSheet.show(context);
                        if (!mounted) return;
                        setState(_syncAddressFromController);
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
                        KeyedSubtree(
                          key: _nameFieldKey,
                          child: TextFormField(
                            key: const ValueKey('checkout_name_field'),
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            textInputAction: TextInputAction.next,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
                            onChanged: (_) {
                              if (_hasAttemptedSubmit) _hideCurrentSnackBar();
                            },
                            decoration: const InputDecoration(
                              labelText: 'Nama Penerima',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            validator:
                                CheckoutFormValidator.validateRecipientName,
                          ),
                        ),
                        const SizedBox(height: 12),
                        KeyedSubtree(
                          key: _phoneFieldKey,
                          child: TextFormField(
                            key: const ValueKey('checkout_phone_field'),
                            controller: _phoneController,
                            focusNode: _phoneFocusNode,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
                            onChanged: (_) {
                              if (_hasAttemptedSubmit) _hideCurrentSnackBar();
                            },
                            decoration: const InputDecoration(
                              labelText: 'Nomor Telepon / WhatsApp',
                              hintText: 'Contoh: 081234567890',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            validator:
                                CheckoutFormValidator.validateRecipientPhone,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 2: Metode Pengambilan / Pengiriman
                  KeyedSubtree(
                    key: _shippingSectionKey,
                    child: _buildSectionCard(
                      title: 'Metode Pengambilan / Pengiriman',
                      icon: Icons.local_shipping_outlined,
                      hasError: _shippingValidationError != null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_shippingValidationError != null) ...[
                            _buildInlineValidationError(
                              _shippingValidationError!,
                              key: const ValueKey(
                                  'checkout_shipping_validation_error'),
                            ),
                            const SizedBox(height: 10),
                          ],
                          // Selector Mode Utama: Diantar vs Ambil di Toko
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    key: const ValueKey(
                                        'checkout_mode_delivery'),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      if (_deliveryType == 'pickup') {
                                        _onDeliveryTypeChanged(
                                            'store_delivery');
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8, horizontal: 6),
                                      decoration: BoxDecoration(
                                        color: _deliveryType != 'pickup'
                                            ? Colors.white
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.delivery_dining_rounded,
                                            size: 16,
                                            color: _deliveryType != 'pickup'
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Diantar',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: _deliveryType != 'pickup'
                                                    ? AppColors.primary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    key: const ValueKey('checkout_mode_pickup'),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () =>
                                        _onDeliveryTypeChanged('pickup'),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8, horizontal: 6),
                                      decoration: BoxDecoration(
                                        color: _deliveryType == 'pickup'
                                            ? Colors.white
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.storefront_rounded,
                                            size: 16,
                                            color: _deliveryType == 'pickup'
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Ambil di Toko',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: _deliveryType == 'pickup'
                                                    ? AppColors.primary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Opsi Pickup tetap tersedia agar perpindahan cepat & regresi key terjaga
                          RadioListTile<String>(
                            key: const ValueKey('delivery_option_pickup'),
                            value: 'pickup',
                            groupValue: _deliveryType,
                            onChanged: _onDeliveryTypeChanged,
                            title: Text(
                              'Ambil Sendiri di $pickupStoreName',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: const Text(
                              'Siap diambil ± 15 menit setelah konfirmasi (Rp0)',
                              style: TextStyle(fontSize: 12),
                            ),
                            contentPadding: EdgeInsets.zero,
                          ),

                          if (_deliveryType != 'pickup') ...[
                            const Divider(height: 16),
                            if (_addressController.addresses.isEmpty) ...[
                              Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FD),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFBAE6FD)),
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
                                        await DeliveryAddressSheet.show(
                                            context);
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
                            KeyedSubtree(
                              key: _addressFieldKey,
                              child: TextFormField(
                                key: const ValueKey('checkout_address_field'),
                                controller: _addressTextController,
                                focusNode: _addressFocusNode,
                                maxLines: 2,
                                scrollPadding:
                                    const EdgeInsets.only(bottom: 140),
                                onChanged: (_) {
                                  if (_hasAttemptedSubmit)
                                    _hideCurrentSnackBar();
                                  _refreshShipping();
                                },
                                decoration: const InputDecoration(
                                  labelText: 'Alamat Pengantaran Lengkap',
                                  hintText:
                                      'Masukkan jalan, RT/RW, desa/kecamatan',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                validator: (val) => CheckoutFormValidator
                                    .validateDeliveryAddress(
                                  val,
                                  isPickup: _deliveryType == 'pickup',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Status Kalkulasi Tarif / Opsi Pengiriman
                            if (shippingStatus ==
                                ShippingCalculationStatus.loading) ...[
                              Container(
                                key: const ValueKey(
                                    'shipping_loading_indicator'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    LinearProgressIndicator(minHeight: 3),
                                    SizedBox(height: 8),
                                    Text(
                                      'Menghitung opsi & ongkos kirim untuk alamat tujuan...',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (shippingStatus ==
                                ShippingCalculationStatus.error) ...[
                              Container(
                                key: const ValueKey('shipping_error_card'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFFCA5A5)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.error_outline_rounded,
                                            size: 18, color: Color(0xFFDC2626)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _shippingController.errorMessage ??
                                                'Gagal memuat tarif pengiriman. Ongkos kirim tidak dapat dihitung otomatis.',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF991B1B),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        ElevatedButton.icon(
                                          key: const ValueKey(
                                              'shipping_retry_button'),
                                          onPressed: () => _refreshShipping(),
                                          icon: const Icon(
                                              Icons.refresh_rounded,
                                              size: 16),
                                          label: const Text('Coba Lagi'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFFDC2626),
                                            foregroundColor: Colors.white,
                                            visualDensity:
                                                VisualDensity.compact,
                                            elevation: 0,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _onDeliveryTypeChanged('pickup'),
                                          child: const Text('Ambil di Toko'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (shippingStatus ==
                                ShippingCalculationStatus.unreachable) ...[
                              Container(
                                key:
                                    const ValueKey('shipping_unreachable_card'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFFCD34D)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                            Icons.location_disabled_rounded,
                                            size: 18,
                                            color: Color(0xFFB45309)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _shippingController
                                                    .unavailableReason ??
                                                'Area pengantaran berada di luar jangkauan layanan pengiriman.',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF92400E),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          key: const ValueKey(
                                              'switch_to_pickup_from_unreachable_btn'),
                                          onPressed: () =>
                                              _onDeliveryTypeChanged('pickup'),
                                          icon: const Icon(
                                              Icons.storefront_rounded,
                                              size: 16),
                                          label: const Text('Ambil di Toko'),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            await DeliveryAddressSheet.show(
                                                context);
                                            if (!mounted) return;
                                            setState(
                                                _syncAddressFromController);
                                          },
                                          child: const Text('Ganti Alamat'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              if (shippingStatus ==
                                      ShippingCalculationStatus.needsAddress ||
                                  shippingStatus ==
                                      ShippingCalculationStatus.initial) ...[
                                Container(
                                  key: const ValueKey(
                                      'shipping_needs_address_card'),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: const Text(
                                    'Pilih atau isi alamat pengantaran terlebih dahulu untuk menghitung ongkos kirim.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                              if (_shippingController
                                  .availableOptions.isNotEmpty)
                                for (final opt
                                    in _shippingController.availableOptions)
                                  RadioListTile<String>(
                                    key: ValueKey('delivery_option_${opt.id}'),
                                    value: opt.id,
                                    groupValue: _shippingController
                                            .selectedOption?.id ??
                                        _deliveryType,
                                    onChanged: (_) =>
                                        _onSelectShippingOption(opt),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            opt.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          opt.formattedShortCost,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: opt.cost == 0
                                                ? const Color(0xFF16A34A)
                                                : AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Text(
                                      [
                                        if (opt.estimatedDuration != null &&
                                            opt.estimatedDuration!
                                                .trim()
                                                .isNotEmpty)
                                          opt.estimatedDuration!.trim(),
                                        if (opt.coverageNote != null &&
                                            opt.coverageNote!.trim().isNotEmpty)
                                          opt.coverageNote!.trim(),
                                      ].join(' • '),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                  )
                              else ...[
                                RadioListTile<String>(
                                  key: const ValueKey(
                                      'delivery_option_store_delivery'),
                                  value: 'store_delivery',
                                  groupValue: _deliveryType,
                                  onChanged: _onDeliveryTypeChanged,
                                  title: const Text(
                                    'Antar Kurir Toko',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Khusus radius <= 3 km dalam 1 Desa (hitung setelah alamat diisi)',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  contentPadding: EdgeInsets.zero,
                                ),
                                RadioListTile<String>(
                                  key:
                                      const ValueKey('delivery_option_courier'),
                                  value: 'courier',
                                  groupValue: _deliveryType,
                                  onChanged: _onDeliveryTypeChanged,
                                  title: const Text(
                                    'Ekspedisi Reguler',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Untuk luar desa / luar kota (hitung setelah alamat diisi)',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ],
                              if (_shippingController
                                      .usesFallbackBackendOrderRule &&
                                  shippingStatus ==
                                      ShippingCalculationStatus.ready) ...[
                                const SizedBox(height: 6),
                                Container(
                                  key: const ValueKey(
                                      'shipping_backend_rule_info'),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0F9FD),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Tarif mengikuti aturan toko saat ini (Kurir Toko gratis dalam 1 desa / radius <= 3 km, Ekspedisi Reguler Rp10.000 luar desa).',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ] else ...[
                            const Divider(height: 16),
                            if (shippingStatus ==
                                ShippingCalculationStatus.error)
                              Container(
                                key: const ValueKey('shipping_error_card'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFFCA5A5)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _shippingController.errorMessage ??
                                          'Gagal memuat informasi pengambilan toko.',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF991B1B),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ElevatedButton.icon(
                                      key: const ValueKey(
                                          'shipping_retry_button'),
                                      onPressed: () => _refreshShipping(
                                          preferredDeliveryType: 'pickup'),
                                      icon: const Icon(Icons.refresh_rounded,
                                          size: 16),
                                      label: const Text('Coba Lagi'),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                key: const ValueKey(
                                    'checkout_pickup_store_card'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FD),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFBAE6FD)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.storefront_rounded,
                                            color: AppColors.primary, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            pickupStoreName,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          'Gratis (Rp0)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF16A34A),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Lokasi: $pickupStoreAddress',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Jam Operasional: $pickupStoreHours • Telp: $pickupStorePhone',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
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
                  const SizedBox(height: 16),

                  // Section 3: Metode Pembayaran (Frame 01 TMG-118)
                  KeyedSubtree(
                    key: _paymentSectionKey,
                    child: _buildSectionCard(
                      title: 'Metode Pembayaran',
                      icon: Icons.payment_rounded,
                      hasError: _paymentValidationError != null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_paymentValidationError != null) ...[
                            _buildInlineValidationError(
                              _paymentValidationError!,
                              key: const ValueKey(
                                  'checkout_payment_validation_error'),
                            ),
                            const SizedBox(height: 10),
                          ],
                          PaymentMethodSelector(
                            selectedMethod: _paymentMethod,
                            onMethodChanged: (method) {
                              if (_hasAttemptedSubmit) _hideCurrentSnackBar();
                              setState(() {
                                _paymentMethod = method;
                                if (CheckoutFormValidator.validatePaymentMethod(
                                        method) ==
                                    null) {
                                  _paymentValidationError = null;
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 4: Ringkasan Item Pesanan
                  KeyedSubtree(
                    key: _cartSummarySectionKey,
                    child: _buildSectionCard(
                      title:
                          'Ringkasan Belanja (${_cartController.itemCount} Barang)',
                      icon: Icons.shopping_bag_outlined,
                      hasError: _cartValidationError != null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_cartValidationError != null) ...[
                            _buildInlineValidationError(
                              _cartValidationError!,
                              key: const ValueKey(
                                  'checkout_cart_validation_error'),
                            ),
                            const SizedBox(height: 10),
                          ],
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
                                      border:
                                          Border.all(color: AppColors.border),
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
                                  const SizedBox(width: 8),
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
                            focusNode: _notesFocusNode,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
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
                  ),
                  const SizedBox(height: 16),

                  // Section 5: Rincian Pembayaran
                  _buildSectionCard(
                    title: 'Rincian Pembayaran',
                    icon: Icons.receipt_long_outlined,
                    child: Column(
                      children: [
                        _buildCostRow('Subtotal Belanja',
                            _cartController.formattedTotalAmount),
                        const SizedBox(height: 6),
                        _buildCostRow(
                          'Ongkos Kirim',
                          _shippingController.formattedShippingCostSummary,
                          valueKey:
                              const ValueKey('checkout_shipping_cost_text'),
                        ),
                        if (_shippingController.discount > 0) ...[
                          const SizedBox(height: 6),
                          _buildCostRow(
                            'Diskon',
                            '-${ProductModel.formatRupiah(_shippingController.discount)}',
                            valueKey: const ValueKey('checkout_discount_text'),
                          ),
                        ],
                        if (_shippingController.otherFee > 0) ...[
                          const SizedBox(height: 6),
                          _buildCostRow(
                            'Biaya Lainnya',
                            ProductModel.formatRupiah(
                                _shippingController.otherFee),
                            valueKey: const ValueKey('checkout_other_fee_text'),
                          ),
                        ],
                        const Divider(height: 16),
                        _buildCostRow(
                          'Total Pembayaran',
                          items.isEmpty
                              ? 'Rp0'
                              : (calculatedTotal == null
                                  ? 'Belum tersedia'
                                  : 'Rp${_formatInt(calculatedTotal)}'),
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
                      onPressed: canPressSubmit ? _processCheckout : null,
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

  Widget _buildInlineValidationError(
    String message, {
    required Key key,
  }) {
    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 16,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB91C1C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? actionWidget,
    bool hasError = false,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasError ? const Color(0xFFDC2626) : AppColors.border,
            width: hasError ? 1.5 : 1,
          ),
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

  Widget _buildCostRow(
    String label,
    String value, {
    bool isTotal = false,
    Key? valueKey,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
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
        Expanded(
          flex: 3,
          child: Text(
            value,
            key: valueKey ??
                (isTotal ? const ValueKey('checkout_total_text') : null),
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isTotal ? 16 : 13,
              fontWeight: FontWeight.bold,
              color: isTotal ? AppColors.primary : AppColors.textPrimary,
            ),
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

              // Rincian Tagihan (konsisten dengan respon server)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Subtotal',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary)),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(order.formattedSubtotal,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Ongkos Kirim',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary)),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(order.formattedShippingCost,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    if (order.discount > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text('Diskon',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary)),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                                '-${ProductModel.formatRupiah(order.discount)}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ],
                    if (order.otherFee > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text('Biaya Lainnya',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary)),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                                ProductModel.formatRupiah(order.otherFee),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ],
                    const Divider(height: 16),
                    Row(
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
