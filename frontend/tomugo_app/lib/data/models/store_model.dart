// Model data profil dan informasi toko TOMUGO
import 'package:flutter/foundation.dart';
import '../../core/utils/r2_url_helper.dart';

@immutable
class StoreModel {
  static const String defaultStoreName = 'Toko Muttoyah';
  static const String defaultStoreAddress =
      'Jl. Wijaya Kusuma, Desa Canditunggal, Kecamatan Kalitengah, Kabupaten Lamongan';
  static const String defaultStorePhone = '081234567890';
  static const String defaultOperatingHours = '07:00 - 21:00 WIB';
  static const String defaultStoreDescription =
      'Mitra Resmi TOMUGO (Toko Muttoyah Go)';

  final String id;
  final String name;
  final String address;
  final String phone;
  final String operatingHours;
  final String description;
  final String? logoUrl;

  const StoreModel({
    this.id = 'default',
    this.name = defaultStoreName,
    this.address = defaultStoreAddress,
    this.phone = defaultStorePhone,
    this.operatingHours = defaultOperatingHours,
    this.description = defaultStoreDescription,
    this.logoUrl,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: (json['id'] ?? 'default').toString(),
      name: (json['name'] ?? defaultStoreName).toString(),
      address: (json['address'] ?? defaultStoreAddress).toString(),
      phone: (json['phone'] ?? defaultStorePhone).toString(),
      operatingHours:
          (json['operating_hours'] ?? defaultOperatingHours).toString(),
      description: (json['description'] ?? defaultStoreDescription).toString(),
      logoUrl: R2UrlHelper.normalizePublicUrl(json['logo_url'] as String?),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'phone': phone,
      'operating_hours': operatingHours,
      'description': description,
      if (logoUrl != null) 'logo_url': logoUrl,
    };
  }

  StoreModel copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    String? operatingHours,
    String? description,
    String? logoUrl,
  }) {
    return StoreModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      operatingHours: operatingHours ?? this.operatingHours,
      description: description ?? this.description,
      logoUrl: logoUrl ?? this.logoUrl,
    );
  }
}
