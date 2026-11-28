// Penyimpanan lokal persisten berbasis SharedPreferences untuk sesi, keranjang, dan alamat (TMG-18)
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/address_model.dart';
import '../../models/auth_user_model.dart';
import '../../models/cart_item_model.dart';
import '../../models/product_model.dart';

/// Data snapshot sesi yang dipulihkan dari penyimpanan lokal perangkat.
class PersistedAuthSession {
  final AuthUser user;
  final String? refreshToken;

  const PersistedAuthSession({
    required this.user,
    this.refreshToken,
  });
}

/// Data snapshot alamat dan preferensi pengantaran per akun pengguna.
class PersistedAddressState {
  final List<AddressModel> addresses;
  final String? selectedAddressId;
  final String? deliveryMethod;

  const PersistedAddressState({
    required this.addresses,
    this.selectedAddressId,
    this.deliveryMethod,
  });
}

/// Layanan persistensi lokal ringan berbasis SharedPreferences untuk menjaga sesi,
/// keranjang belanja, dan daftar alamat tetap utuh setelah aplikasi dimulai ulang.
class AuthLocalDataSource {
  static final AuthLocalDataSource _instance = AuthLocalDataSource._internal();

  factory AuthLocalDataSource() => _instance;

  AuthLocalDataSource._internal();

  static const String _sessionUserKey = 'tomugo_auth_user_v1';
  static const String _sessionAccessTokenKey = 'tomugo_auth_access_token_v1';
  static const String _sessionRefreshTokenKey = 'tomugo_auth_refresh_token_v1';
  static const String _cartPrefix = 'tomugo_cart_v1_';
  static const String _addressesPrefix = 'tomugo_addresses_v1_';
  static const String _selectedAddressPrefix = 'tomugo_selected_addr_v1_';
  static const String _deliveryMethodPrefix = 'tomugo_delivery_method_v1_';

  bool _isEnabled = false;
  SharedPreferences? _cachedPrefs;

  bool get isEnabled => _isEnabled;

  /// Mengaktifkan persistensi disk (dipanggil di `main()` aplikasi dan saat memulihkan sesi).
  /// Pada test unit/widget terisolasi yang tidak memanggil `enable()`, operasi disk dilewati
  /// agar tidak memicu `MissingPluginException` di luar zona pengujian.
  void enable() {
    _isEnabled = true;
  }

  /// Menonaktifkan serta mereset cache prefs untuk isolasi unit/widget test.
  @visibleForTesting
  void disableAndResetForTesting() {
    _isEnabled = false;
    _cachedPrefs = null;
  }

  Future<SharedPreferences?> _safePrefs({bool allowAutoEnable = false}) async {
    if (allowAutoEnable) {
      _isEnabled = true;
    }
    if (!_isEnabled) return null;
    if (_cachedPrefs != null) return _cachedPrefs;
    try {
      _cachedPrefs = await SharedPreferences.getInstance();
      return _cachedPrefs;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession({
    required AuthUser user,
    String? refreshToken,
  }) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;

    final sanitizedUser = user.copyWith(token: '');
    final userMap = sanitizedUser.toJson()..remove('token');
    await prefs.setString(_sessionUserKey, jsonEncode(userMap));

    final token = user.token?.trim() ?? '';
    if (token.isNotEmpty) {
      await prefs.setString(_sessionAccessTokenKey, token);
    } else {
      await prefs.remove(_sessionAccessTokenKey);
    }

    final refresh = refreshToken?.trim() ?? '';
    if (refresh.isNotEmpty) {
      await prefs.setString(_sessionRefreshTokenKey, refresh);
    } else {
      await prefs.remove(_sessionRefreshTokenKey);
    }
  }

  Future<PersistedAuthSession?> loadSession() async {
    final prefs = await _safePrefs(allowAutoEnable: true);
    if (prefs == null) return null;

    final rawUser = prefs.getString(_sessionUserKey);
    if (rawUser == null || rawUser.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(rawUser);
      if (decoded is! Map<String, dynamic>) return null;

      final token = prefs.getString(_sessionAccessTokenKey);
      final refreshToken = prefs.getString(_sessionRefreshTokenKey);
      final user = AuthUser.fromJson({
        ...decoded,
        if (token != null && token.trim().isNotEmpty) 'token': token.trim(),
      });

      if (user.id.trim().isEmpty ||
          user.email.trim().isEmpty ||
          user.role == UserRole.unknown ||
          !user.isActive) {
        return null;
      }

      return PersistedAuthSession(
        user: user,
        refreshToken: (refreshToken != null && refreshToken.trim().isNotEmpty)
            ? refreshToken.trim()
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.remove(_sessionUserKey);
    await prefs.remove(_sessionAccessTokenKey);
    await prefs.remove(_sessionRefreshTokenKey);
  }

  Future<void> saveCartItems({
    required String userId,
    required List<CartItemModel> items,
  }) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return;

    final prefs = await _safePrefs();
    if (prefs == null) return;

    final key = '$_cartPrefix$cleanId';
    if (items.isEmpty) {
      await prefs.remove(key);
      return;
    }

    final encoded = items
        .map((item) => {
              'quantity': item.quantity,
              'product': item.product.toJson(),
            })
        .toList(growable: false);
    await prefs.setString(key, jsonEncode(encoded));
  }

  Future<List<CartItemModel>> loadCartItems(String userId) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return const [];

    final prefs = await _safePrefs(allowAutoEnable: true);
    if (prefs == null) return const [];

    final raw = prefs.getString('$_cartPrefix$cleanId');
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];

      final restored = <CartItemModel>[];
      for (final entry in decoded) {
        if (entry is! Map<String, dynamic>) continue;
        final productMap = entry['product'];
        if (productMap is! Map<String, dynamic>) continue;
        final product = ProductModel.fromJson(productMap);
        final qty = (entry['quantity'] as num?)?.toInt() ?? 0;
        if (product.id.trim().isNotEmpty && qty > 0) {
          restored.add(CartItemModel(product: product, quantity: qty));
        }
      }
      return restored;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveAddresses({
    required String userId,
    required List<AddressModel> addresses,
    String? selectedAddressId,
    String? deliveryMethod,
  }) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return;

    final prefs = await _safePrefs();
    if (prefs == null) return;

    final addrKey = '$_addressesPrefix$cleanId';
    if (addresses.isEmpty) {
      await prefs.remove(addrKey);
    } else {
      await prefs.setString(
        addrKey,
        jsonEncode(addresses.map((a) => a.toJson()).toList(growable: false)),
      );
    }

    final selKey = '$_selectedAddressPrefix$cleanId';
    if (selectedAddressId != null && selectedAddressId.trim().isNotEmpty) {
      await prefs.setString(selKey, selectedAddressId.trim());
    } else {
      await prefs.remove(selKey);
    }

    final methodKey = '$_deliveryMethodPrefix$cleanId';
    if (deliveryMethod != null && deliveryMethod.trim().isNotEmpty) {
      await prefs.setString(methodKey, deliveryMethod.trim());
    } else {
      await prefs.remove(methodKey);
    }
  }

  Future<PersistedAddressState> loadAddresses(String userId) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) {
      return const PersistedAddressState(addresses: []);
    }

    final prefs = await _safePrefs(allowAutoEnable: true);
    if (prefs == null) {
      return const PersistedAddressState(addresses: []);
    }

    final raw = prefs.getString('$_addressesPrefix$cleanId');
    final selectedId = prefs.getString('$_selectedAddressPrefix$cleanId');
    final deliveryMethod = prefs.getString('$_deliveryMethodPrefix$cleanId');

    if (raw == null || raw.trim().isEmpty) {
      return PersistedAddressState(
        addresses: const [],
        selectedAddressId: selectedId,
        deliveryMethod: deliveryMethod,
      );
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return PersistedAddressState(
          addresses: const [],
          selectedAddressId: selectedId,
          deliveryMethod: deliveryMethod,
        );
      }

      final addresses = decoded
          .whereType<Map<String, dynamic>>()
          .map(AddressModel.fromJson)
          .where((a) => a.id.trim().isNotEmpty)
          .toList();

      return PersistedAddressState(
        addresses: addresses,
        selectedAddressId: selectedId,
        deliveryMethod: deliveryMethod,
      );
    } catch (_) {
      return PersistedAddressState(
        addresses: const [],
        selectedAddressId: selectedId,
        deliveryMethod: deliveryMethod,
      );
    }
  }
}
