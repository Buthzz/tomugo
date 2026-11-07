/// Model data produk / barang inventaris Tomugo (PPL-05, PPL-12)
class ProductModel {
  final String id;
  final String name;
  final String unit;
  final int sellingPrice; // Harga Jual
  final int costPrice; // Harga Beli (Khusus Pemilik)
  final int stock; // Stok Tersedia
  final String? iconName; // Identifikasi ikon untuk visualisasi
  final String category; // Kategori produk untuk pencarian pembeli (PPL-12)
  final String? imagePath; // Path aset atau URL foto produk (PPL-12 / TMG-44)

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

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String,
      name: json['name'] as String,
      unit: (json['unit'] as String?) ?? '',
      sellingPrice: (json['selling_price'] as num).toInt(),
      costPrice: (json['cost_price'] as num).toInt(),
      stock: (json['stock'] as num).toInt(),
      iconName: json['icon_name'] as String?,
      category: (json['category'] as String?) ?? 'Sembako',
      imagePath:
          (json['image_path'] as String?) ?? (json['image_url'] as String?),
    );
  }
}
