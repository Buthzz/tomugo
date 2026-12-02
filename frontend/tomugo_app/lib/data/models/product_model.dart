import '../../core/utils/r2_url_helper.dart';

/// Model data produk / barang inventaris Tomugo (TMG-23, TMG-45)
class ProductModel {
  final String id;
  final String name;
  final String unit;
  final int sellingPrice; // Harga Jual
  final int costPrice; // Harga Beli (Khusus Pemilik)
  final int stock; // Stok Tersedia
  final String? iconName; // Identifikasi ikon untuk visualisasi
  final String category; // Kategori produk untuk pencarian pembeli (TMG-45)
  final String? imagePath; // Path aset atau URL foto produk (TMG-45 / TMG-44)

  const ProductModel({
    required this.id,
    required this.name,
    this.unit = '',
    required this.sellingPrice,
    required this.costPrice,
    required this.stock,
    this.iconName,
    this.category = 'Sembako',
    this.imagePath,
  });

  static final RegExp _backendUuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final RegExp _localMockIdPattern = RegExp(
    r'^(PRD-\d+|LOCAL-|MOCK-|TEMP-|DUMMY-)',
    caseSensitive: false,
  );

  /// Memvalidasi apakah [id] merupakan UUID resmi backend (RFC 4122).
  static bool isValidBackendUuid(String id) =>
      _backendUuidPattern.hasMatch(id.trim());

  /// Mendeteksi ID seed/mock lokal yang tidak boleh dikirim ke API order produksi.
  static bool isLocalMockId(String id) {
    final trimmed = id.trim();
    return trimmed.isEmpty || _localMockIdPattern.hasMatch(trimmed);
  }

  bool get hasValidBackendId => isValidBackendUuid(id);
  bool get isLocalMockProduct => isLocalMockId(id);

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= 5;
  bool get hasImage => imagePath != null && imagePath!.trim().isNotEmpty;
  int get grossProfit => sellingPrice - costPrice;

  String get formattedSellingPrice => formatRupiah(sellingPrice);
  String get formattedCostPrice => formatRupiah(costPrice);
  String get formattedGrossProfit =>
      formatRupiah(grossProfit < 0 ? 0 : grossProfit);

  static String formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return 'Rp${buffer.toString().split('').reversed.join('')}';
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? unit,
    int? sellingPrice,
    int? costPrice,
    int? stock,
    String? iconName,
    String? category,
    String? imagePath,
    bool clearImagePath = false,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPrice: costPrice ?? this.costPrice,
      stock: stock ?? this.stock,
      iconName: iconName ?? this.iconName,
      category: category ?? this.category,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'unit': unit,
      'selling_price': sellingPrice,
      'cost_price': costPrice,
      'stock': stock,
      'icon_name': iconName,
      'category': category,
      'image_path': imagePath,
    };
  }

  static int _parseInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = num.tryParse(value.trim());
      if (parsed != null) return parsed.toInt();
    }
    return defaultValue;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final sellPriceRaw = json['sell_price'] ?? json['selling_price'];
    final costPriceRaw = json['buy_price'] ?? json['cost_price'];
    final stockRaw = json['stock'];

    return ProductModel(
      id: (json['id'] ?? '').toString().trim(),
      name: (json['name'] ?? '').toString(),
      unit: (json['unit'] as String?) ?? '',
      sellingPrice: _parseInt(sellPriceRaw, 0),
      costPrice: _parseInt(costPriceRaw, 0),
      stock: _parseInt(stockRaw, 0),
      iconName: json['icon_name'] as String?,
      category: (json['category'] as String?) ?? 'Sembako',
      imagePath: R2UrlHelper.normalizePublicUrl(
        (json['image_path'] as String?) ?? (json['image_url'] as String?),
      ),
    );
  }
}
