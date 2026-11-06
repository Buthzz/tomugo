import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../controllers/product_controller.dart';
import 'widgets/owner_header.dart';
import 'widgets/product_image_picker_field.dart';

class EditProductPage extends StatefulWidget {
  final ProductModel product;

  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _stockController;

  bool _isSaved = false;
  late ProductModel _currentProduct;
  String? _selectedImagePath;

  @override
  void initState() {
    super.initState();
    _currentProduct = widget.product;
    _selectedImagePath = widget.product.imagePath;
    _nameController = TextEditingController(text: widget.product.name);
    _unitController = TextEditingController(text: widget.product.unit);
    _sellingPriceController =
        TextEditingController(text: widget.product.sellingPrice.toString());
    _costPriceController =
        TextEditingController(text: widget.product.costPrice.toString());
    _stockController =
        TextEditingController(text: widget.product.stock.toString());
    _nameController.addListener(_onNameChanged);
  }

  void _onNameChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _unitController.dispose();
    _sellingPriceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final unit = _unitController.text.trim();
    final sellingPrice = int.tryParse(
            _sellingPriceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    final costPrice = int.tryParse(
            _costPriceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    final stock =
        int.tryParse(_stockController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
            0;

    final updated = _currentProduct.copyWith(
      name: name,
      unit: unit,
      sellingPrice: sellingPrice,
      costPrice: costPrice,
      stock: stock,
      imagePath: _selectedImagePath,
      clearImagePath: _selectedImagePath == null,
    );

    ProductController().updateProduct(updated);

    setState(() {
      _currentProduct = updated;
      _isSaved = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.success,
        content: Text('Perubahan data barang berhasil disimpan!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          // Header Ubah Barang
          OwnerHeader(
            title: 'Ubah barang',
            subtitle: 'Barang & Stok / Data barang',
            showBackButton: true,
            onBack: () => Navigator.of(context).pop(),
          ),

          // Konten Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner Perubahan Tersimpan (Sesuai Figma 04 - Ubah barang)
                  if (_isSaved) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              color: AppColors.success, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Perubahan tersimpan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.successText,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_currentProduct.name} ${_currentProduct.unit}: harga jual ${_currentProduct.formattedSellingPrice}, harga beli ${_currentProduct.formattedCostPrice}, stok ${_currentProduct.stock}. Nilai terbaru tampil di Kasir dan katalog.',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  Form(
                    key: _formKey,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Informasi barang',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Foto Barang Lama & Preview Penggantian Foto
                          ProductImagePickerField(
                            selectedImagePath: _selectedImagePath,
                            initialImagePath: widget.product.imagePath,
                            productId: _currentProduct.id,
                            productName: _nameController.text.trim(),
                            category: _currentProduct.category,
                            onImageChanged: (newPath) {
                              setState(() {
                                _selectedImagePath = newPath;
                              });
                            },
                          ),
                          const SizedBox(height: 18),

                          // Nama Barang
                          const Text(
                            'Nama barang',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Minyak Goreng',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Nama barang wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Sertakan ukuran agar mudah dibedakan.',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 18),

                          // Satuan / Ukuran
                          const Text(
                            'Ukuran / Satuan',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _unitController,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: 1 liter, 1 kg',
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Harga Jual
                          const Text(
                            'Harga jual',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _sellingPriceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              prefixText: 'Rp ',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Harga jual wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Harga yang dilihat pembeli.',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 18),

                          // Harga Beli + Badge Khusus Pemilik
                          Row(
                            children: [
                              const Text(
                                'Harga beli',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.onlyOwnerBadgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Khusus Pemilik',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onlyOwnerBadgeText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _costPriceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              prefixText: 'Rp ',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Harga beli wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Hanya dapat dilihat pemilik.',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 18),

                          // Stok Tersedia
                          const Text(
                            'Stok awal / tersedia',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: '0',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Stok wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),

                          // Tombol Aksi
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textSecondary,
                                    side: const BorderSide(
                                        color: AppColors.border),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                  ),
                                  child: const Text('Kembali'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _saveChanges,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                  ),
                                  child: const Text('Simpan perubahan'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
