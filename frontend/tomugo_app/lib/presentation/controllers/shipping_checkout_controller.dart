import 'package:flutter/foundation.dart';
import '../../data/models/address_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/shipping_option_model.dart';
import '../../data/repositories/shipping_repository_impl.dart';
import '../../domain/repositories/shipping_repository.dart';

/// Controller reaktif kalkulasi metode pengiriman dan biaya ongkir di Checkout (TMG-75).
/// Menjaga anti-stale response (sequence guard) serta menolak menganggap error sebagai ongkir gratis.
class ShippingCheckoutController extends ChangeNotifier {
  @visibleForTesting
  static ShippingRepository? testDefaultRepository;

  final ShippingRepository _repository;

  ShippingCheckoutController({
    ShippingRepository? repository,
    String initialDeliveryType = 'store_delivery',
  })  : _repository =
            repository ?? testDefaultRepository ?? ShippingRepositoryImpl(),
        _selectedDeliveryType = initialDeliveryType;

  String _selectedDeliveryType;
  String? _selectedOptionId;
  ShippingCalculationResult _result = const ShippingCalculationResult(
    status: ShippingCalculationStatus.initial,
    shippingCost: null,
  );
  int _latestRequestId = 0;
  bool _disposed = false;

  String get selectedDeliveryType => _selectedDeliveryType;
  String? get selectedOptionId => _selectedOptionId;
  ShippingCalculationStatus get status => _result.status;
  ShippingCalculationResult get result => _result;
  List<ShippingOptionModel> get availableOptions => _result.options;
  ShippingOptionModel? get selectedOption => _result.selectedOption;
  int? get shippingCost => _result.shippingCost;
  int get discount => _result.discount;
  int get otherFee => _result.otherFee;
  bool get isReachable => _result.isReachable;
  String? get errorMessage => _result.errorMessage;
  String? get unavailableReason => _result.unavailableReason;
  bool get usesFallbackBackendOrderRule => _result.usesFallbackBackendOrderRule;
  bool get isLoading => _result.status == ShippingCalculationStatus.loading;
  bool get hasValidShippingCost =>
      _result.status == ShippingCalculationStatus.ready &&
      _result.shippingCost != null;
  bool get canProceedCheckout => hasValidShippingCost;

  String get formattedShippingCostSummary {
    switch (_result.status) {
      case ShippingCalculationStatus.initial:
      case ShippingCalculationStatus.needsAddress:
        return 'Isi alamat terlebih dahulu';
      case ShippingCalculationStatus.loading:
        return 'Menghitung...';
      case ShippingCalculationStatus.error:
        return 'Belum tersedia';
      case ShippingCalculationStatus.unreachable:
        return 'Tidak terjangkau';
      case ShippingCalculationStatus.ready:
        final cost = _result.shippingCost;
        if (cost == null) return 'Belum tersedia';
        if (cost == 0) return 'Gratis';
        return ProductModel.formatRupiah(cost);
    }
  }

  /// Menghitung total pembayaran yang konsisten dengan komponen biaya.
  /// Mengembalikan `null` bila ongkos kirim belum valid / gagal dihitung.
  int? calculateTotal(int subtotal) {
    final cost = _result.shippingCost;
    if (_result.status != ShippingCalculationStatus.ready || cost == null) {
      return null;
    }
    final raw = subtotal - _result.discount + _result.otherFee + cost;
    return raw < 0 ? 0 : raw;
  }

  /// Menghitung ulang opsi & ongkos kirim berdasarkan metode penerimaan & alamat terkini.
  /// Request yang lebih lama daripada [_latestRequestId] diabaikan (anti-stale guard).
  Future<void> refreshShipping({
    required List<CartItemModel> items,
    AddressModel? address,
    required String destinationAddressText,
    String? preferredDeliveryType,
    String? preferredOptionId,
    String? token,
  }) async {
    final reqId = ++_latestRequestId;

    if (preferredDeliveryType != null && preferredDeliveryType.isNotEmpty) {
      _selectedDeliveryType = preferredDeliveryType;
    }
    if (preferredOptionId != null && preferredOptionId.isNotEmpty) {
      _selectedOptionId = preferredOptionId;
    }

    if (_selectedDeliveryType == 'pickup') {
      _result = ShippingCalculationResult(
        status: ShippingCalculationStatus.loading,
        options: _result.options,
        selectedOption: null,
        shippingCost: null,
        usesFallbackBackendOrderRule: _result.usesFallbackBackendOrderRule,
      );
      notifyListeners();

      try {
        final pickupRes = await _repository.getPickupOption(token: token);
        if (_disposed || reqId != _latestRequestId) return;
        _selectedOptionId = pickupRes.selectedOption?.id ?? 'pickup';
        _result = pickupRes;
        notifyListeners();
      } catch (e) {
        if (_disposed || reqId != _latestRequestId) return;
        _result = ShippingCalculationResult(
          status: ShippingCalculationStatus.error,
          options: const [],
          selectedOption: null,
          shippingCost: null,
          errorMessage: _cleanErrorMessage(e),
        );
        notifyListeners();
      }
      return;
    }

    final hasDestText = destinationAddressText.trim().isNotEmpty ||
        (address != null && address.fullAddress.trim().isNotEmpty);
    if (!hasDestText) {
      _result = ShippingCalculationResult.needsAddress(
        usesFallbackBackendOrderRule: _result.usesFallbackBackendOrderRule,
      );
      notifyListeners();
      return;
    }

    _result = ShippingCalculationResult(
      status: ShippingCalculationStatus.loading,
      options: _result.options,
      selectedOption: null,
      shippingCost: null,
      usesFallbackBackendOrderRule: _result.usesFallbackBackendOrderRule,
    );
    notifyListeners();

    try {
      // BACKEND TODO (Fajar / @Buthzz) [BE-07]:
      // `backend/internal/domain/entity/shipping.go:10,54-66` masih hardcoded
      // DefaultOriginPostalCode = "69112" & IsInStoreVillage ("telang").
      // Perlu diperbarui ke alamat resmi toko (Desa Canditunggal, Kec. Kalitengah,
      // Kab. Lamongan) agar store_delivery dalam desa bernilai is_reachable: true.
      final deliveryRes = await _repository.calculateDeliveryOptions(
        preferredDeliveryType: _selectedDeliveryType,
        items: items,
        address: address,
        destinationAddressText: destinationAddressText,
        token: token,
      );
      if (_disposed || reqId != _latestRequestId) return;

      if (deliveryRes.status == ShippingCalculationStatus.ready &&
          _selectedOptionId != null) {
        final matching = deliveryRes.options.where(
          (o) =>
              o.id == _selectedOptionId &&
              o.isReachable &&
              o.deliveryType != 'pickup',
        );
        if (matching.isNotEmpty) {
          final chosen = matching.first;
          _selectedDeliveryType = chosen.deliveryType;
          _result = ShippingCalculationResult(
            status: ShippingCalculationStatus.ready,
            options: deliveryRes.options,
            selectedOption: chosen,
            shippingCost: chosen.cost,
            discount: deliveryRes.discount,
            otherFee: deliveryRes.otherFee,
            isReachable: true,
            usesFallbackBackendOrderRule:
                deliveryRes.usesFallbackBackendOrderRule,
            storeInfo: deliveryRes.storeInfo,
          );
          notifyListeners();
          return;
        }
      }

      if (deliveryRes.selectedOption != null &&
          deliveryRes.selectedOption!.deliveryType != 'pickup') {
        _selectedDeliveryType = deliveryRes.selectedOption!.deliveryType;
        _selectedOptionId = deliveryRes.selectedOption!.id;
      }
      _result = deliveryRes;
      notifyListeners();
    } catch (e) {
      if (_disposed || reqId != _latestRequestId) return;
      // PENTING: API error TIDAK BOLEH dianggap sebagai ongkir gratis (Rp0).
      _result = ShippingCalculationResult(
        status: ShippingCalculationStatus.error,
        options: const [],
        selectedOption: null,
        shippingCost: null,
        errorMessage: _cleanErrorMessage(e),
      );
      notifyListeners();
    }
  }

  /// Mengganti pilihan layanan pengiriman dari daftar opsi yang tersedia.
  void selectDeliveryOption(ShippingOptionModel option) {
    ++_latestRequestId;
    _selectedDeliveryType = option.deliveryType;
    _selectedOptionId = option.id;

    if (!option.isReachable) {
      _result = ShippingCalculationResult.unreachable(
        reason: option.unreachableReason ??
            'Layanan ${option.title} tidak menjangkau alamat tujuan.',
        options: _result.options,
        usesFallbackBackendOrderRule: _result.usesFallbackBackendOrderRule,
      );
    } else {
      _result = ShippingCalculationResult(
        status: ShippingCalculationStatus.ready,
        options: _result.options,
        selectedOption: option,
        shippingCost: option.cost,
        discount: _result.discount,
        otherFee: _result.otherFee,
        isReachable: true,
        usesFallbackBackendOrderRule: _result.usesFallbackBackendOrderRule,
        storeInfo: _result.storeInfo,
      );
    }
    notifyListeners();
  }

  String _cleanErrorMessage(Object e) {
    final msg = e.toString().replaceFirst('Exception: ', '').trim();
    return msg.isEmpty
        ? 'Gagal menghitung ongkos kirim. Silakan coba lagi.'
        : msg;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
