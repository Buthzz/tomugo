import '../../data/models/address_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/shipping_option_model.dart';

/// Kontrak repositori kalkulasi opsi pengiriman dan biaya ongkos kirim (TMG-75 / TMG-74).
abstract class ShippingRepository {
  /// Mengambil opsi Ambil di Toko (Pickup) dan detail informasi toko resmi.
  Future<ShippingCalculationResult> getPickupOption({
    String? token,
  });

  /// Menghitung opsi pengiriman dan tarif ongkir untuk mode Diantar berdasarkan
  /// tujuan pengantaran dan item keranjang.
  Future<ShippingCalculationResult> calculateDeliveryOptions({
    required String preferredDeliveryType,
    required List<CartItemModel> items,
    AddressModel? address,
    required String destinationAddressText,
    String? token,
  });
}
