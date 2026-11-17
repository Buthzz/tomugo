/// Model representasi data alamat pengiriman pembeli TOMUGO (TMG-118 / TMG-56)
class AddressModel {
  final String id;
  final String userId;
  final String label; // 'Rumah', 'Kost', 'Toko', 'Kantor', 'Lainnya'
  final String recipientName;
  final String phoneNumber;
  final String fullAddress;
  final String district; // Misal: 'Desa Kamal, Bangkalan'
  final String? benchmark; // Patokan kurir: 'Pagar hitam depan musholla'
  final bool isDefault;

  const AddressModel({
    required this.id,
    required this.userId,
    required this.label,
    required this.recipientName,
    required this.phoneNumber,
    required this.fullAddress,
    this.district = 'Desa Kamal, Bangkalan',
    this.benchmark,
    this.isDefault = false,
  });

  /// Alamat lengkap yang terformat rapi untuk kurir toko
  String get formattedSummary {
    final parts = <String>[];
    if (fullAddress.isNotEmpty) parts.add(fullAddress);
    if (district.isNotEmpty && !fullAddress.contains(district)) {
      parts.add(district);
    }
    if (benchmark != null && benchmark!.trim().isNotEmpty) {
      parts.add('(Patokan: ${benchmark!.trim()})');
    }
    return parts.join(', ');
  }

  AddressModel copyWith({
    String? id,
    String? userId,
    String? label,
    String? recipientName,
    String? phoneNumber,
    String? fullAddress,
    String? district,
    String? benchmark,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      label: label ?? this.label,
      recipientName: recipientName ?? this.recipientName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      fullAddress: fullAddress ?? this.fullAddress,
      district: district ?? this.district,
      benchmark: benchmark ?? this.benchmark,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'label': label,
      'recipient_name': recipientName,
      'phone_number': phoneNumber,
      'full_address': fullAddress,
      'district': district,
      'benchmark': benchmark,
      'is_default': isDefault,
    };
  }

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Rumah',
      recipientName: json['recipient_name']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      fullAddress: json['full_address']?.toString() ?? '',
      district: json['district']?.toString() ?? 'Desa Kamal, Bangkalan',
      benchmark: json['benchmark']?.toString(),
      isDefault: json['is_default'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddressModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
