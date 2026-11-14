import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/address_model.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/address_controller.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';

void main() {
  group('TMG-118 / TMG-56: AddressController Unit Test Suite', () {
    late AddressController addressController;
    late AuthController authController;

    const dummyUserA = AuthUser(
      id: 'USR-TEST-001',
      name: 'Pembeli A',
      email: 'a@tomugo.com',
      phoneNumber: '0811111111',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    const dummyUserB = AuthUser(
      id: 'USR-TEST-002',
      name: 'Pembeli B',
      email: 'b@tomugo.com',
      phoneNumber: '0822222222',
      role: UserRole.buyer,
      isProfileComplete: true,
    );

    setUp(() {
      authController = AuthController(repository: MockAuthRepository());
      addressController = AddressController(authController: authController);
      addressController.clearAll();
      authController.setCurrentUser(dummyUserA);
    });

    tearDown(() {
      addressController.clearAll();
    });

    test('1. Memuat alamat awal default untuk user baru', () {
      final list = addressController.addresses;
      expect(list.isNotEmpty, isTrue);
      expect(addressController.selectedAddress, isNotNull);
      expect(addressController.selectedAddress!.isDefault, isTrue);
    });

    test('2. Menambahkan alamat baru dan menjadikannya default', () {
      const newAddress = AddressModel(
        id: 'addr-new-001',
        userId: 'USR-TEST-001',
        label: 'Kantor',
        recipientName: 'Kantor Cabang',
        phoneNumber: '0812345678',
        fullAddress: 'Jl. Pemuda No. 10',
        district: 'Desa Kamal, Bangkalan',
        isDefault: true,
      );

      addressController.addAddress(newAddress);

      expect(addressController.addresses.first.id, equals('addr-new-001'));
      expect(addressController.selectedAddress?.id, equals('addr-new-001'));
      expect(addressController.selectedAddress?.isDefault, isTrue);

      // Pastikan alamat lama tidak lagi default
      final oldAddresses = addressController.addresses
          .where((a) => a.id != 'addr-new-001')
          .toList();
      for (final a in oldAddresses) {
        expect(a.isDefault, isFalse);
      }
    });

    test('3. Memperbarui alamat yang sudah ada', () {
      final initial = addressController.addresses.first;
      final updated = initial.copyWith(
        fullAddress: 'Jl. Raya Kamal No. 99 (Revisi)',
        benchmark: 'Dekat lapangan bola',
      );

      addressController.updateAddress(updated);

      final current =
          addressController.addresses.firstWhere((a) => a.id == initial.id);
      expect(current.fullAddress, equals('Jl. Raya Kamal No. 99 (Revisi)'));
      expect(current.benchmark, equals('Dekat lapangan bola'));
    });

    test('4. Menghapus alamat dan memastikan fallback pilihan alamat aman', () {
      final initialList = addressController.addresses;
      final toDeleteId = initialList.first.id;

      addressController.selectAddress(toDeleteId);
      expect(addressController.selectedAddress?.id, equals(toDeleteId));

      addressController.deleteAddress(toDeleteId);

      expect(
          addressController.addresses.any((a) => a.id == toDeleteId), isFalse);
      expect(addressController.selectedAddress, isNotNull);
      expect(addressController.selectedAddress?.id, isNot(equals(toDeleteId)));
    });

    test('5. Mengubah metode penerimaan (Diantar vs Ambil di Toko)', () {
      expect(addressController.isDelivery, isTrue);
      expect(addressController.isPickup, isFalse);

      addressController.setDeliveryMethod(DeliveryMethod.pickup);
      expect(addressController.isPickup, isTrue);
      expect(addressController.isDelivery, isFalse);

      addressController.setDeliveryMethod(DeliveryMethod.delivery);
      expect(addressController.isDelivery, isTrue);
    });

    test('6. Isolasi data alamat antar pengguna yang berbeda', () {
      authController.setCurrentUser(dummyUserA);
      final countA = addressController.addresses.length;
      expect(countA, isPositive);

      // Ganti ke User B
      authController.setCurrentUser(dummyUserB);
      final listB = addressController.addresses;
      expect(listB.every((a) => a.userId == 'USR-TEST-002'), isTrue);

      // Tambah alamat di User B
      addressController.addAddress(const AddressModel(
        id: 'addr-b-custom',
        userId: 'USR-TEST-002',
        label: 'Toko B',
        recipientName: 'Pemilik B',
        phoneNumber: '0822222222',
        fullAddress: 'Jl. Pelabuhan Barat No. 5',
      ));
      expect(addressController.addresses.any((a) => a.id == 'addr-b-custom'),
          isTrue);

      // Kembali ke User A, alamat User B tidak boleh bocor
      authController.setCurrentUser(dummyUserA);
      expect(addressController.addresses.any((a) => a.id == 'addr-b-custom'),
          isFalse);
    });
  });
}
