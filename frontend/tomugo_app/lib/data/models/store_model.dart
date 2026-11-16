// Model data profil dan informasi toko TOMUGO
import 'package:flutter/foundation.dart';

@immutable
class StoreModel {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String operatingHours;
  final String description;
  final String? logoUrl;

  const StoreModel({
    this.id = 'default',
    this.name = 'Toko Muttoyah',
    this.address = 'Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura',
    this.phone = '081234567890',
    this.operatingHours = '07:00 - 21:00 WIB',
    this.description = 'Mitra Resmi TOMUGO (Toko Muttoyah Go)',
    this.logoUrl,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: (json['id'] ?? 'default').toString(),
      name: (json['name'] ?? 'Toko Muttoyah').toString(),
      address: (json['address'] ??
              'Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura')
          .toString(),
      phone: (json['phone'] ?? '081234567890').toString(),
      operatingHours:
          (json['operating_hours'] ?? '07:00 - 21:00 WIB').toString(),
      description:
          (json['description'] ?? 'Mitra Resmi TOMUGO (Toko Muttoyah Go)')
              .toString(),
      logoUrl: json['logo_url'] as String?,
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
