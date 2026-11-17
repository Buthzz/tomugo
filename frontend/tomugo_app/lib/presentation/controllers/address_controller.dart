import 'package:flutter/foundation.dart';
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

  AddressController._internal() : _authController = AuthController();

  AuthController _authController;

  /// Penyimpanan alamat per user id
  final Map<String, List<AddressModel>> _userAddresses = {};

  /// Alamat yang sedang aktif dipilih per user id
  final Map<String, String> _selectedAddressIds = {};

  /// Metode pengantaran aktif: Diantar atau Ambil di Toko
  DeliveryMethod _deliveryMethod = DeliveryMethod.delivery;

  void setAuthController(AuthController controller) {
    _authController = controller;
    notifyListeners();
  }

  String get activeUserId => _authController.currentUser?.id ?? 'DEFAULT-USER';

  DeliveryMethod get deliveryMethod => _deliveryMethod;
  bool get isDelivery => _deliveryMethod == DeliveryMethod.delivery;
  bool get isPickup => _deliveryMethod == DeliveryMethod.pickup;

  void setDeliveryMethod(DeliveryMethod method) {
    if (_deliveryMethod != method) {
      _deliveryMethod = method;
      notifyListeners();
    }
  }

  /// Mengambil daftar alamat tersimpan untuk pembeli aktif
  List<AddressModel> get addresses {
    final uid = activeUserId;
    if (!_userAddresses.containsKey(uid) || _userAddresses[uid]!.isEmpty) {
      _seedDefaultAddresses(uid);
    }
    return List.unmodifiable(_userAddresses[uid] ?? []);
  }

  /// Mengambil alamat yang sedang dipilih saat ini
  AddressModel? get selectedAddress {
    final list = addresses;
    if (list.isEmpty) return null;

    final uid = activeUserId;
    final selectedId = _selectedAddressIds[uid];
    if (selectedId != null) {
      final match = list.where((a) => a.id == selectedId);
      if (match.isNotEmpty) return match.first;
    }

    // Fallback ke alamat utama (default)
    final defaultMatch = list.where((a) => a.isDefault);
    if (defaultMatch.isNotEmpty) {
      return defaultMatch.first;
    }

    return list.first;
  }

  /// Memilih alamat tertentu
  void selectAddress(String addressId) {
    final uid = activeUserId;
    _selectedAddressIds[uid] = addressId;
    notifyListeners();
  }

  /// Tambah alamat baru
  void addAddress(AddressModel newAddress) {
    final uid = activeUserId;
    _userAddresses.putIfAbsent(uid, () => []);
    var list = _userAddresses[uid]!;

    // Jika dijadikan default atau merupakan alamat pertama, reset default pada alamat lain
    if (newAddress.isDefault || list.isEmpty) {
      list = list.map((a) => a.copyWith(isDefault: false)).toList();
    }

    final finalAddress =
        list.isEmpty ? newAddress.copyWith(isDefault: true) : newAddress;

    list.insert(0, finalAddress);
    _userAddresses[uid] = list;
    _selectedAddressIds[uid] = finalAddress.id;
    notifyListeners();
  }

  /// Perbarui alamat yang sudah ada
  void updateAddress(AddressModel updatedAddress) {
    final uid = activeUserId;
    var list = _userAddresses[uid];
    if (list == null) return;

    final index = list.indexWhere((a) => a.id == updatedAddress.id);
    if (index == -1) return;

    if (updatedAddress.isDefault) {
      list = list.map((a) => a.copyWith(isDefault: false)).toList();
    }

    list[index] = updatedAddress;
    _userAddresses[uid] = list;
    notifyListeners();
  }

  /// Hapus alamat
  void deleteAddress(String addressId) {
    final uid = activeUserId;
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

    notifyListeners();
  }

  /// Tetapkan sebagai alamat utama (default)
  void setDefaultAddress(String addressId) {
    final uid = activeUserId;
    var list = _userAddresses[uid];
    if (list == null) return;

    list = list.map((a) {
      return a.copyWith(isDefault: a.id == addressId);
    }).toList();

    _userAddresses[uid] = list;
    _selectedAddressIds[uid] = addressId;
    notifyListeners();
  }

  /// Inisialisasi data awal demo untuk pengalaman pengguna instan
  void _seedDefaultAddresses(String uid) {
    final rawName = _authController.currentUser?.name;
    final userName = (rawName != null && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'Rina Pembeli';
    final rawPhone = _authController.currentUser?.phoneNumber;
    final userPhone = (rawPhone != null && rawPhone.trim().isNotEmpty)
        ? rawPhone.trim()
        : '0812 9876 5432';

    _userAddresses[uid] = [
      AddressModel(
        id: 'addr-seed-1-$uid',
        userId: uid,
        label: 'Rumah',
        recipientName: userName,
        phoneNumber: userPhone,
        fullAddress: 'Jl. Raya Telang No. 45 RT 02 / RW 01',
        district: 'Desa Kamal, Kec. Kamal, Bangkalan',
        benchmark: 'Pagar hitam depan Musholla Al-Ikhlas',
        isDefault: true,
      ),
      AddressModel(
        id: 'addr-seed-2-$uid',
        userId: uid,
        label: 'Kost',
        recipientName: userName,
        phoneNumber: userPhone,
        fullAddress: 'Gang Mawar No. 12 RT 01 / RW 03',
        district: 'Desa Kamal, Kec. Kamal, Bangkalan',
        benchmark: 'Rumah cat hijau dekat warung kopi pojok',
        isDefault: false,
      ),
    ];
    _selectedAddressIds[uid] = 'addr-seed-1-$uid';
  }

  /// Reset semua data untuk keperluan pengujian
  void clearAll() {
    _userAddresses.clear();
    _selectedAddressIds.clear();
    _deliveryMethod = DeliveryMethod.delivery;
    notifyListeners();
  }
}
