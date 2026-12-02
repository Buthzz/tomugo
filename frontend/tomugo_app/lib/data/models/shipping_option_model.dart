import 'package:flutter/foundation.dart';
import 'product_model.dart';
import 'store_model.dart';

/// Status siklus kalkulasi opsi pengiriman dan ongkos kirim pada Checkout (TMG-75).
enum ShippingCalculationStatus {
  initial,
  loading,
  ready,
  needsAddress,
  unreachable,
  error,
}

/// Model satu pilihan layanan pengiriman/pengambilan yang tersedia untuk checkout.
@immutable
class ShippingOptionModel {
  final String id;
  final String deliveryType; // 'store_delivery', 'courier', 'pickup'
  final String title;
  final String? courierName;
  final String? serviceName;
  final String? courierCode;
  final String? serviceCode;
  final String? rateQuoteId;
  final String? estimatedDuration;
  final String? coverageNote;
  final int cost;
  final bool isReachable;
  final String? unreachableReason;
  final bool fromRemoteApi;

  const ShippingOptionModel({
    required this.id,
    required this.deliveryType,
    required this.title,
    this.courierName,
    this.serviceName,
    this.courierCode,
    this.serviceCode,
    this.rateQuoteId,
    this.estimatedDuration,
    this.coverageNote,
    required this.cost,
    this.isReachable = true,
    this.unreachableReason,
    this.fromRemoteApi = false,
  });

  String get formattedCost =>
      cost == 0 ? 'Gratis (Rp0)' : ProductModel.formatRupiah(cost);

  String get formattedShortCost =>
      cost == 0 ? 'Gratis' : ProductModel.formatRupiah(cost);

  factory ShippingOptionModel.fromJson(Map<String, dynamic> json) {
    final courierName = json['courier_name']?.toString().trim();
    final serviceName = json['courier_service_name']?.toString().trim() ??
        json['service_name']?.toString().trim();
    final rawType = json['delivery_type']?.toString().trim();
    final resolvedType =
        (rawType != null && rawType.isNotEmpty) ? rawType : 'courier';

    final resolvedTitle = json['title']?.toString().trim().isNotEmpty == true
        ? json['title'].toString().trim()
        : [
            if (courierName != null && courierName.isNotEmpty) courierName,
            if (serviceName != null && serviceName.isNotEmpty) serviceName,
          ].join(' ').trim();

    final rawCost = (json['cost'] as num?) ?? (json['price'] as num?);
    if (rawCost == null || !rawCost.isFinite || rawCost < 0) {
      throw const FormatException('Tarif pengiriman server tidak valid.');
    }

    return ShippingOptionModel(
      id: json['id']?.toString().trim().isNotEmpty == true
          ? json['id'].toString().trim()
          : (json['courier_service_code']?.toString().trim().isNotEmpty == true
              ? json['courier_service_code'].toString().trim()
              : resolvedType),
      deliveryType: resolvedType,
      title: resolvedTitle.isEmpty ? 'Ekspedisi Reguler' : resolvedTitle,
      courierName: courierName,
      serviceName: serviceName,
      courierCode:
          json['courier_code']?.toString() ?? json['company']?.toString(),
      serviceCode: json['service_code']?.toString() ??
          json['courier_service_code']?.toString(),
      rateQuoteId: json['rate_quote_id']?.toString(),
      estimatedDuration: json['duration']?.toString() ??
          json['estimated_duration']?.toString(),
      coverageNote:
          json['description']?.toString() ?? json['coverage_note']?.toString(),
      cost: rawCost.toInt(),
      isReachable:
          json['is_reachable'] is bool ? json['is_reachable'] as bool : true,
      unreachableReason: json['unreachable_reason']?.toString(),
      fromRemoteApi: true,
    );
  }
}

/// Hasil kalkulasi tarif pengiriman dan rincian komponen biaya dari server/aturan toko (TMG-75).
@immutable
class ShippingCalculationResult {
  final ShippingCalculationStatus status;
  final List<ShippingOptionModel> options;
  final ShippingOptionModel? selectedOption;
  final int? shippingCost;
  final int discount;
  final int otherFee;
  final bool isReachable;
  final String? errorMessage;
  final String? unavailableReason;
  final bool usesFallbackBackendOrderRule;
  final StoreModel? storeInfo;

  const ShippingCalculationResult({
    required this.status,
    this.options = const [],
    this.selectedOption,
    required this.shippingCost,
    this.discount = 0,
    this.otherFee = 0,
    this.isReachable = true,
    this.errorMessage,
    this.unavailableReason,
    this.usesFallbackBackendOrderRule = false,
    this.storeInfo,
  });

  factory ShippingCalculationResult.needsAddress({
    List<ShippingOptionModel> options = const [],
    bool usesFallbackBackendOrderRule = false,
  }) {
    return ShippingCalculationResult(
      status: ShippingCalculationStatus.needsAddress,
      options: options,
      selectedOption: null,
      shippingCost: null,
      isReachable: false,
      unavailableReason:
          'Pilih atau lengkapi alamat pengantaran terlebih dahulu untuk menghitung ongkos kirim.',
      usesFallbackBackendOrderRule: usesFallbackBackendOrderRule,
    );
  }

  factory ShippingCalculationResult.unreachable({
    required String reason,
    List<ShippingOptionModel> options = const [],
    bool usesFallbackBackendOrderRule = false,
  }) {
    return ShippingCalculationResult(
      status: ShippingCalculationStatus.unreachable,
      options: options,
      selectedOption: null,
      shippingCost: null,
      isReachable: false,
      unavailableReason: reason,
      usesFallbackBackendOrderRule: usesFallbackBackendOrderRule,
    );
  }

  factory ShippingCalculationResult.fromJson(
    Map<String, dynamic> json, {
    String? preferredOptionId,
    String? preferredDeliveryType,
  }) {
    if (json['success'] == false) {
      final serverMsg = json['message']?.toString().trim();
      throw FormatException(
        (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Gagal memuat tarif pengiriman dari server.',
      );
    }

    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final rawReachable = data['is_reachable'];
    if (rawReachable == false) {
      return ShippingCalculationResult.unreachable(
        reason: data['message']?.toString().trim().isNotEmpty == true
            ? data['message'].toString().trim()
            : 'Area pengantaran tidak terjangkau oleh layanan pengiriman.',
      );
    }

    final rawList = (data['options'] ?? data['pricing'] ?? data['rates']);
    if (rawList is! List) {
      throw const FormatException('Respon tarif pengiriman tidak valid.');
    }

    final allParsedOptions = rawList
        .whereType<Map<String, dynamic>>()
        .map(ShippingOptionModel.fromJson)
        .toList(growable: false);

    // Saat pengguna memilih mode Diantar (store_delivery / courier), saring keluar
    // opsi pickup agar kalkulasi tarif tidak pernah memantulkan pilihan kembali ke
    // "Ambil di Toko" ketika kurir desa tidak terjangkau (TMG-88).
    final bool isDeliveryRequest =
        preferredDeliveryType != null && preferredDeliveryType != 'pickup';
    final parsedOptions = isDeliveryRequest
        ? allParsedOptions
            .where((o) => o.deliveryType != 'pickup')
            .toList(growable: false)
        : allParsedOptions;

    if (parsedOptions.isEmpty) {
      return ShippingCalculationResult.unreachable(
        reason: 'Tidak ada layanan pengiriman yang tersedia untuk alamat ini.',
      );
    }

    final reachableOptions =
        parsedOptions.where((o) => o.isReachable).toList(growable: false);
    if (reachableOptions.isEmpty) {
      final firstReason = parsedOptions
          .map((o) => o.unreachableReason)
          .whereType<String>()
          .firstOrNull;
      return ShippingCalculationResult.unreachable(
        options: parsedOptions,
        reason: firstReason ??
            'Area tujuan belum terjangkau layanan pengantaran. Periksa alamat/kode pos atau pilih Ambil di Toko.',
      );
    }

    ShippingOptionModel chosen = reachableOptions.first;
    if (preferredOptionId != null && preferredOptionId.isNotEmpty) {
      chosen = reachableOptions.firstWhere(
        (o) => o.id == preferredOptionId,
        orElse: () => chosen,
      );
    } else if (preferredDeliveryType != null &&
        preferredDeliveryType.isNotEmpty) {
      chosen = reachableOptions.firstWhere(
        (o) => o.deliveryType == preferredDeliveryType,
        orElse: () => chosen,
      );
    }

    final rawServerCost = data['shipping_cost'] as num?;
    if (rawServerCost != null &&
        (!rawServerCost.isFinite || rawServerCost < 0)) {
      throw const FormatException('Ongkos kirim server tidak valid.');
    }
    final serverCost = rawServerCost?.toInt() ?? chosen.cost;
    final rawDiscount = data['discount'] as num?;
    final rawOtherFee = data['other_fee'] as num?;
    final serverDiscount =
        (rawDiscount != null && rawDiscount.isFinite) ? rawDiscount.toInt() : 0;
    final serverOtherFee =
        (rawOtherFee != null && rawOtherFee.isFinite) ? rawOtherFee.toInt() : 0;

    return ShippingCalculationResult(
      status: ShippingCalculationStatus.ready,
      options: parsedOptions,
      selectedOption: chosen,
      shippingCost: serverCost,
      discount: serverDiscount < 0 ? 0 : serverDiscount,
      otherFee: serverOtherFee < 0 ? 0 : serverOtherFee,
      isReachable: true,
      usesFallbackBackendOrderRule: false,
    );
  }
}
