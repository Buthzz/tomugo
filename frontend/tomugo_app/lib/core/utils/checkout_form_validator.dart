import '../../data/models/cart_item_model.dart';
import '../../data/models/product_model.dart';

/// Validator terpusat untuk form Checkout Konfirmasi Pesanan TOMUGO (TMG-88).
///
/// Selaras dengan kontrak backend `POST /api/v1/orders` dan memastikan:
/// - Pickup tidak pernah dipaksa mengisi alamat pengantaran.
/// - Nomor telepon divalidasi secara jujur terhadap karakter non-angka dan panjang digit.
/// - Metode pengiriman, metode pembayaran aktif, dan isi keranjang diperiksa sebelum submit.
class CheckoutFormValidator {
  CheckoutFormValidator._();

  static const Set<String> supportedDeliveryTypes = {
    'pickup',
    'store_delivery',
    'courier',
  };

  static const Set<String> supportedPaymentMethods = {
    'qris',
    'va_bca',
    'va_mandiri',
    'va_bri',
    'va_bni',
  };

  static final RegExp _allowedPhoneCharsPattern = RegExp(r'^[0-9+\-\s()]+$');

  /// Normalisasi input nomor telepon dengan menghapus spasi/tanda baca pemformatan.
  static String normalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final hasLeadingPlus = trimmed.startsWith('+');
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';
    return hasLeadingPlus ? '+$digitsOnly' : digitsOnly;
  }

  /// Validasi nama penerima.
  static String? validateRecipientName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama penerima wajib diisi';
    }
    if (trimmed.length < 2) {
      return 'Nama penerima minimal 2 karakter';
    }
    return null;
  }

  /// Validasi nomor telepon / WhatsApp penerima.
  static String? validateRecipientPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor telepon wajib diisi';
    }
    if (!_allowedPhoneCharsPattern.hasMatch(trimmed)) {
      return 'Nomor telepon hanya boleh berisi angka';
    }
    final plusMatches = '+'.allMatches(trimmed).length;
    if (plusMatches > 1 || (plusMatches == 1 && !trimmed.startsWith('+'))) {
      return 'Format nomor telepon tidak valid';
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 15) {
      return 'Nomor telepon tidak valid (10-15 digit)';
    }
    return null;
  }

  /// Validasi alamat pengantaran (hanya wajib untuk mode pengantaran, bukan Pickup).
  static String? validateDeliveryAddress(
    String? value, {
    required bool isPickup,
  }) {
    if (isPickup) return null;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Alamat pengantaran wajib diisi';
    }
    if (trimmed.length < 5) {
      return 'Alamat pengantaran minimal 5 karakter';
    }
    return null;
  }

  /// Validasi tipe pengiriman yang dipilih.
  static String? validateDeliveryType(String? deliveryType) {
    final normalized = deliveryType?.trim() ?? '';
    if (!supportedDeliveryTypes.contains(normalized)) {
      return 'Pilih metode pengiriman yang tersedia.';
    }
    return null;
  }

  /// Validasi metode pembayaran aktif yang didukung (menolak kosong / COD nonaktif).
  static String? validatePaymentMethod(String? paymentMethod) {
    final normalized = paymentMethod?.trim() ?? '';
    if (!supportedPaymentMethods.contains(normalized)) {
      return 'Pilih metode pembayaran yang tersedia.';
    }
    return null;
  }

  /// Validasi isi keranjang sebelum mengirim pesanan.
  static String? validateCartItems(
    List<CartItemModel> items, {
    bool requireValidBackendUuid = false,
  }) {
    if (items.isEmpty) {
      return 'Perbarui keranjang karena belum ada produk yang dipilih.';
    }
    for (final item in items) {
      final productId = item.product.id.trim();
      if (productId.isEmpty ||
          item.quantity <= 0 ||
          item.product.stock <= 0 ||
          item.quantity > item.product.stock) {
        return 'Perbarui keranjang karena terdapat produk yang tidak tersedia.';
      }
      if (requireValidBackendUuid &&
          (!ProductModel.isValidBackendUuid(productId) ||
              ProductModel.isLocalMockId(productId))) {
        return 'Perbarui keranjang karena terdapat produk yang tidak tersedia.';
      }
    }
    return null;
  }
}
