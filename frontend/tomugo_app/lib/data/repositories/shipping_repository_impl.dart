import '../../core/config/app_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../../domain/repositories/store_repository.dart';
import '../models/address_model.dart';
import '../models/cart_item_model.dart';
import '../models/shipping_option_model.dart';
import '../models/store_model.dart';
import 'store_repository_impl.dart';

/// Implementasi ShippingRepository yang patuh pada kontrak backend aktual (`order_service.go` & `GET /api/v1/store`)
/// serta mendukung endpoint tarif dinamis TMG-74 (`POST /api/v1/shipping/rates`) ketika telah diaktifkan server.
class ShippingRepositoryImpl implements ShippingRepository {
  final ApiClient _apiClient;
  final StoreRepository _storeRepository;
  final bool _useRemoteShippingApi;

  ShippingRepositoryImpl({
    ApiClient? apiClient,
    StoreRepository? storeRepository,
    bool? useRemoteShippingApi,
  })  : _apiClient = apiClient ?? HttpApiClient(),
        _storeRepository =
            storeRepository ?? StoreRepositoryImpl(apiClient: apiClient),
        _useRemoteShippingApi =
            useRemoteShippingApi ?? AppConfig.enableDynamicShippingRates;

  @override
  Future<ShippingCalculationResult> getPickupOption({String? token}) async {
    final StoreModel store;
    if (_useRemoteShippingApi && _storeRepository is StoreRepositoryImpl) {
      store =
          await (_storeRepository as StoreRepositoryImpl).getStoreInfoStrict();
    } else {
      store = await _storeRepository.getStoreInfo();
    }

    // Aturan backend `order_service.go` L110-111: pickup -> shipping_cost = 0
    final pickupOption = ShippingOptionModel(
      id: 'pickup',
      deliveryType: 'pickup',
      title: 'Ambil Sendiri di Toko',
      courierName: store.name,
      serviceName: 'Pengambilan Mandiri',
      estimatedDuration: 'Siap diambil ± 15 menit setelah pembayaran diterima',
      coverageNote: store.operatingHours,
      cost: 0,
      isReachable: true,
      fromRemoteApi: false,
    );

    return ShippingCalculationResult(
      status: ShippingCalculationStatus.ready,
      options: [pickupOption],
      selectedOption: pickupOption,
      shippingCost: 0,
      discount: 0,
      otherFee: 0,
      isReachable: true,
      usesFallbackBackendOrderRule: false,
      storeInfo: store,
    );
  }

  @override
  Future<ShippingCalculationResult> calculateDeliveryOptions({
    required String preferredDeliveryType,
    required List<CartItemModel> items,
    AddressModel? address,
    required String destinationAddressText,
    String? token,
  }) async {
    final trimmedDest = destinationAddressText.trim();
    final hasAddressText = trimmedDest.isNotEmpty ||
        (address != null && address.fullAddress.trim().isNotEmpty);

    if (!hasAddressText) {
      return ShippingCalculationResult.needsAddress(
        usesFallbackBackendOrderRule: !_useRemoteShippingApi,
      );
    }

    if (_useRemoteShippingApi) {
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final payload = <String, dynamic>{
        'delivery_type': preferredDeliveryType,
        'destination_address':
            trimmedDest.isNotEmpty ? trimmedDest : address!.formattedSummary,
        if (address?.district.trim().isNotEmpty == true)
          'destination_district': address!.district.trim(),
        if (address?.postalCode != null &&
            address!.postalCode!.trim().isNotEmpty)
          'destination_postal_code': address.postalCode!.trim(),
        'items': items
            .map((item) => {
                  'product_id': item.product.id,
                  'name': item.product.name,
                  'quantity': item.quantity,
                  'value': item.product.sellingPrice,
                })
            .toList(growable: false),
      };

      final response = await _apiClient.post(
        ApiConstants.shippingRates,
        body: payload,
        headers: headers,
      );

      return ShippingCalculationResult.fromJson(
        response,
        preferredDeliveryType: preferredDeliveryType,
      );
    }

    // TMG-74 `/api/v1/shipping/rates` belum tersedia pada backend aktual (404).
    // Gunakan hanya aturan perhitungan pesanan aktual di backend (`order_service.go` L112-116):
    // - store_delivery: Rp0 (gratis dalam 1 desa / radius <= 3 km, TMG-113 / Q20)
    // - courier: Rp10.000 tarif standar luar desa (`order_service.go` L115)
    final store = _storeRepository is StoreRepositoryImpl
        ? (_storeRepository as StoreRepositoryImpl).cachedStore
        : await _storeRepository.getStoreInfo();

    const storeDeliveryOption = ShippingOptionModel(
      id: 'store_delivery',
      deliveryType: 'store_delivery',
      title: 'Antar Kurir Toko',
      courierName: 'Kurir Toko',
      serviceName: 'Pengantaran Dalam Desa',
      estimatedDuration: 'Estimasi diantar di hari yang sama (jam buka toko)',
      coverageNote: 'Khusus radius <= 3 km / 1 desa dari lokasi toko',
      cost: 0,
      isReachable: true,
      fromRemoteApi: false,
    );

    const courierOption = ShippingOptionModel(
      id: 'courier',
      deliveryType: 'courier',
      title: 'Ekspedisi Reguler',
      courierName: 'Kurir Ekspedisi',
      serviceName: 'Tarif Standar Server',
      estimatedDuration: 'Mengikuti layanan kurir luar desa',
      coverageNote: 'Luar desa / kecamatan (tarif standar backend TMG-112)',
      cost: 10000,
      isReachable: true,
      fromRemoteApi: false,
    );

    final options = [storeDeliveryOption, courierOption];
    final selected = preferredDeliveryType == 'courier'
        ? courierOption
        : storeDeliveryOption;

    return ShippingCalculationResult(
      status: ShippingCalculationStatus.ready,
      options: options,
      selectedOption: selected,
      shippingCost: selected.cost,
      discount: 0,
      otherFee: 0,
      isReachable: true,
      usesFallbackBackendOrderRule: true,
      storeInfo: store,
    );
  }
}
