import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/datasources/local/auth_local_datasource.dart';
import '../../data/models/address_model.dart';
import 'auth_controller.dart';

/// Opsi metode penerimaan pesanan belanja (TMG-118)
enum DeliveryMethod {
  delivery, // Diantar ke alamat tujuan
  pickup, // Ambil sendiri di Toko Muttoyah
}

/// Controller reaktif tunggal untuk manajemen alamat pengantaran dan metode penerimaan belanja
/// Mendukung isolasi data antar pengguna dan pemilihan alamat dinamis (TMG-118 / TMG-56).
class AddressController extends ChangeNotifier {
  static final AddressController _instance = AddressController._internal();

  factory AddressController({AuthController? authController}) {
    if (authController != null) {
      _instance._authController = authController;
    }
    return _instance;
  }

  AddressController._internal() : _authController = AuthController() {
    _lastActiveUserId = activeUserId;
    _authController.addListener(_onAuthChanged);
  }

  AuthController _authController;
  final AuthLocalDataSource _localDataSource = AuthLocalDataSource();
  String _lastActiveUserId = '';

  void _onAuthChanged() {
    final currentId = activeUserId;
    if (currentId == _lastActiveUserId) return;
    _lastActiveUserId = currentId;
    _deliveryMethod = DeliveryMethod.delivery;
    if (currentId.isNotEmpty &&
        _localDataSource.isEnabled &&
        !_userAddresses.containsKey(currentId)) {
      unawaited(restoreFromStorage());
    }
    notifyListeners();
  }

  /// Penyimpanan alamat per user id
  final Map<String, List<AddressModel>> _userAddresses = {};

  /// Alamat yang sedang aktif dipilih per user id
  final Map<String, String> _selectedAddressIds = {};

  /// Metode pengantaran aktif: Diantar atau Ambil di Toko
  DeliveryMethod _deliveryMethod = DeliveryMethod.delivery;

  void _persistAddresses(String uid) {
    if (uid.trim().isEmpty) return;
    unawaited(_localDataSource.saveAddresses(
      userId: uid,
      addresses: List<AddressModel>.from(_userAddresses[uid] ?? const []),
      selectedAddressId: _selectedAddressIds[uid],
      deliveryMethod: _deliveryMethod.name,
    ));
  }

  /// Memulihkan alamat dan preferensi pengiriman milik pengguna aktif.
  Future<void> restoreFromStorage() async {
    final uid = activeUserId;
    if (uid.trim().isEmpty) return;
    final state = await _localDataSource.loadAddresses(uid);
    if (state.addresses.isNotEmpty) {
      _userAddresses[uid] = List<AddressModel>.from(state.addresses);
    }
    if (state.selectedAddressId != null &&
        state.selectedAddressId!.trim().isNotEmpty) {
      _selectedAddressIds[uid] = state.selectedAddressId!.trim();
    }
    if (state.deliveryMethod == DeliveryMethod.pickup.name) {
      _deliveryMethod = DeliveryMethod.pickup;
    } else if (state.deliveryMethod == DeliveryMethod.delivery.name) {
      _deliveryMethod = DeliveryMethod.delivery;
    }
    notifyListeners();
  }

  void setAuthController(AuthController controller) {
    if (!identical(_authController, controller)) {
      _authController.removeListener(_onAuthChanged);
      _authController = controller;
      _authController.addListener(_onAuthChanged);
    }
    _lastActiveUserId = activeUserId;
    notifyListeners();
  }

  String get activeUserId =>
      (_authController.isAuthenticated && _authController.currentUser != null)
          ? _authController.currentUser!.id
          : '';

  DeliveryMethod get deliveryMethod => _deliveryMethod;
  bool get isDelivery => _deliveryMethod == DeliveryMethod.delivery;
  bool get isPickup => _deliveryMethod == DeliveryMethod.pickup;

  void setDeliveryMethod(DeliveryMethod method) {
    if (_deliveryMethod != method) {
      _deliveryMethod = method;
      _persistAddresses(activeUserId);
      notifyListeners();
    }
  }

  /// Mengambil daftar alamat tersimpan untuk pembeli aktif.
  /// Selalu kosong bagi pengguna baru hingga pengguna menambahkan alamat sendiri
  /// (tidak ada alamat dummy Rumah/Kost bawaan).
  List<AddressModel> get addresses {
    final uid = activeUserId;
    if (uid.isEmpty) return const [];
    return List.unmodifiable(_userAddresses[uid] ?? const []);
  }

  /// Mengambil alamat yang sedang dipilih saat ini (null bila pengguna belum memiliki alamat)
  AddressModel? get selectedAddress {
    final list = addresses;
    if (list.isEmpty) return null;

    final uid = activeUserId;
    final selectedId = _selectedAddressIds[uid];
    if (selectedId != null) {
      final match = list.where((a) => a.id == selectedId);
      if (match.isNotEmpty) return match.first;
    }

    // Fallback ke alamat utama (default) milik pengguna
    final defaultMatch = list.where((a) => a.isDefault);
    if (defaultMatch.isNotEmpty) {
      return defaultMatch.first;
    }

    return list.first;
  }

  /// Memilih alamat tertentu
  void selectAddress(String addressId) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    _selectedAddressIds[uid] = addressId;
    _persistAddresses(uid);
    notifyListeners();
  }

  /// Tambah alamat baru yang terikat pada akun pengguna aktif
  void addAddress(AddressModel newAddress) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    _userAddresses.putIfAbsent(uid, () => []);
    var list = _userAddresses[uid]!;

    // Jika dijadikan default atau merupakan alamat pertama, reset default pada alamat lain
    if (newAddress.isDefault || list.isEmpty) {
      list = list.map((a) => a.copyWith(isDefault: false)).toList();
    }

    final finalAddress = newAddress.copyWith(
      userId: uid,
      isDefault: list.isEmpty ? true : newAddress.isDefault,
    );

    list.insert(0, finalAddress);
    _userAddresses[uid] = list;
    _selectedAddressIds[uid] = finalAddress.id;
    _persistAddresses(uid);
    notifyListeners();
  }

  /// Perbarui alamat yang sudah ada
  void updateAddress(AddressModel updatedAddress) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    var list = _userAddresses[uid];
    if (list == null) return;

    final index = list.indexWhere((a) => a.id == updatedAddress.id);
    if (index == -1) return;

    if (updatedAddress.isDefault) {
      list = list.map((a) => a.copyWith(isDefault: false)).toList();
    }

    list[index] = updatedAddress.copyWith(userId: uid);
    _userAddresses[uid] = list;
    _persistAddresses(uid);
    notifyListeners();
  }

  /// Hapus alamat
  void deleteAddress(String addressId) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    final list = _userAddresses[uid];
    if (list == null) return;

    list.removeWhere((a) => a.id == addressId);

    // Jika yang dihapus adalah alamat terpilih, alihkan pilihan ke alamat default atau pertama
    if (_selectedAddressIds[uid] == addressId) {
      _selectedAddressIds.remove(uid);
      if (list.isNotEmpty) {
        final def = list.where((a) => a.isDefault);
        _selectedAddressIds[uid] =
            def.isNotEmpty ? def.first.id : list.first.id;
      }
    }

    _persistAddresses(uid);
    notifyListeners();
  }

  /// Tetapkan sebagai alamat utama (default)
  void setDefaultAddress(String addressId) {
    final uid = activeUserId;
    if (uid.isEmpty) return;
    var list = _userAddresses[uid];
    if (list == null) return;

    list = list.map((a) {
      return a.copyWith(isDefault: a.id == addressId);
    }).toList();

    _userAddresses[uid] = list;
    _selectedAddressIds[uid] = addressId;
    _persistAddresses(uid);
    notifyListeners();
  }

  /// Reset semua data untuk keperluan pengujian
  void clearAll() {
    _userAddresses.clear();
    _selectedAddressIds.clear();
    _deliveryMethod = DeliveryMethod.delivery;
    notifyListeners();
  }
}
