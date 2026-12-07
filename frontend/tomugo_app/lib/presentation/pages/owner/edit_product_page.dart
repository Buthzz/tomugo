import 'package:flutter/material.dart';
import '../../../../core/router/route_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/product_controller.dart';
import '../auth/access_denied_page.dart';
import '../home/widgets/product_thumbnail.dart';
import 'widgets/owner_header.dart';
import 'widgets/product_image_picker_field.dart';

class EditProductPage extends StatefulWidget {
  final ProductModel product;
  final GalleryImagePickerCallback? galleryPicker;
  final LostGalleryImageRetriever? lostImageRetriever;

  const EditProductPage({
    super.key,
    required this.product,
    this.galleryPicker,
    this.lostImageRetriever,
  });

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
  bool _hasUserEditedImage = false;
  late ProductModel _currentProduct;
  String? _selectedImagePath;
  PickedProductImage? _pendingGalleryImage;
  String? _uploadedGalleryUrl;
  bool _isUploadingImage = false;
  double? _uploadProgress;
  String? _uploadError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final latestLocal =
        ProductController().getProductById(widget.product.id) ?? widget.product;
    _currentProduct = latestLocal;
    _selectedImagePath = latestLocal.imagePath;
    _nameController = TextEditingController(text: latestLocal.name);
    _unitController = TextEditingController(text: latestLocal.unit);
    _sellingPriceController =
        TextEditingController(text: latestLocal.sellingPrice.toString());
    _costPriceController =
        TextEditingController(text: latestLocal.costPrice.toString());
    _stockController =
        TextEditingController(text: latestLocal.stock.toString());
    _nameController.addListener(_onNameChanged);

    // Sinkronisasi ulang dari backend saat halaman dibuka kembali agar foto tersimpan muncul dari server
    final auth = AuthController();
    if (auth.isAuthenticated &&
        RouteGuard.hasPermission(auth.userRole, '/owner/products/edit')) {
      _refreshFromBackendIfAuthenticated();
    }
  }

  Future<void> _refreshFromBackendIfAuthenticated() async {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/owner/products/edit')) {
      return;
    }
    final token = auth.accessToken;
    if (token == null || token.trim().isEmpty) return;

    final remote =
        await ProductController().refreshProductById(widget.product.id);
    if (!mounted || remote == null) return;
    // Jangan menimpa pilihan foto yang sudah diubah atau sedang dipilih pengguna
    if (_hasUserEditedImage ||
        _pendingGalleryImage != null ||
        _isUploadingImage ||
        _isSaving) {
      return;
    }

    setState(() {
      _currentProduct = remote;
      _selectedImagePath = remote.imagePath;
    });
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

  Future<String?> _ensureGalleryImageUploaded() async {
    if (_pendingGalleryImage == null) {
      return _selectedImagePath;
    }
    if (_uploadedGalleryUrl != null && _uploadedGalleryUrl!.isNotEmpty) {
      return _uploadedGalleryUrl;
    }

    final validationError = ProductThumbnail.validateImageBytes(
      bytes: _pendingGalleryImage!.bytes,
      filename: _pendingGalleryImage!.filename,
      mimeType: _pendingGalleryImage!.mimeType,
    );
    if (validationError != null) {
      setState(() {
        _uploadError = validationError;
        _isSaved = false;
      });
      return null;
    }

    setState(() {
      _isUploadingImage = true;
      _uploadProgress = 0.05;
      _uploadError = null;
      _isSaved = false;
    });

    try {
      final imageUrl = await ProductController().uploadProductImage(
        fileBytes: _pendingGalleryImage!.bytes,
        filename: _pendingGalleryImage!.filename,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() {
            _uploadProgress = progress;
          });
        },
      );

      if (!mounted) return null;
      setState(() {
        _uploadedGalleryUrl = imageUrl;
        _selectedImagePath = imageUrl;
        _isUploadingImage = false;
        _uploadProgress = 1.0;
        _uploadError = null;
      });
      return imageUrl;
    } catch (e) {
      if (!mounted) return null;
      final errMessage = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isUploadingImage = false;
        _uploadProgress = null;
        _uploadError = 'Gagal mengunggah foto: $errMessage';
        _isSaved = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Upload foto gagal: $errMessage'),
        ),
      );
      return null;
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving || _isUploadingImage) return;
    if (!_formKey.currentState!.validate()) return;

    final hadGalleryUpload = _pendingGalleryImage != null;
    String? finalImagePath = _selectedImagePath;

    if (hadGalleryUpload) {
      final uploadedUrl = await _ensureGalleryImageUploaded();
      if (uploadedUrl == null) {
        // Jangan pernah menampilkan banner sukses bila upload ditolak server
        return;
      }
      finalImagePath = uploadedUrl;
    }

    if (!mounted) return;
    setState(() {
      _isSaving = true;
      _isSaved = false;
    });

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
      imagePath: finalImagePath,
      clearImagePath: finalImagePath == null,
    );

    try {
      final saved = await ProductController().updateProduct(
        updated,
        requireRemoteSuccess: hadGalleryUpload,
      );

      if (!mounted) return;
      setState(() {
        _currentProduct = saved;
        _selectedImagePath = saved.imagePath;
        _pendingGalleryImage = null;
        _uploadedGalleryUrl = null;
        _uploadError = null;
        _uploadProgress = null;
        _hasUserEditedImage = false;
        _isSaving = false;
        _isSaved = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Perubahan data barang berhasil disimpan!'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final errMessage = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isSaving = false;
        _isSaved = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal menyimpan perubahan ke server: $errMessage'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/owner/products/edit')) {
      return const AccessDeniedPage(
        featureName: 'Ubah Data Barang',
        requiredRole: 'Pemilik Toko',
      );
    }

    final isBusy = _isUploadingImage || _isSaving;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          // Header Ubah Barang
          OwnerHeader(
            title: 'Ubah barang',
            subtitle: 'Barang & Stok / Data barang',
            showBackButton: true,
            onBack: isBusy ? null : () => Navigator.of(context).pop(),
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

                          // Foto Barang Lama & Preview Penggantian Foto / Galeri (TMG-23, TMG-135)
                          ProductImagePickerField(
                            selectedImagePath: _selectedImagePath,
                            initialImagePath: _currentProduct.imagePath ??
                                widget.product.imagePath,
                            pendingGalleryImage: _pendingGalleryImage,
                            productId: _currentProduct.id,
                            productName: _nameController.text.trim(),
                            category: _currentProduct.category,
                            galleryPicker: widget.galleryPicker,
                            lostImageRetriever: widget.lostImageRetriever,
                            isUploading: _isUploadingImage,
                            uploadProgress: _uploadProgress,
                            uploadError: _uploadError,
                            onRetryUpload: _pendingGalleryImage == null
                                ? null
                                : _ensureGalleryImageUploaded,
                            onImageChanged: (newPath) {
                              setState(() {
                                _hasUserEditedImage = true;
                                _selectedImagePath = newPath;
                                _pendingGalleryImage = null;
                                _uploadedGalleryUrl = null;
                                _uploadError = null;
                                _uploadProgress = null;
                              });
                            },
                            onGalleryImageSelected: (picked) {
                              setState(() {
                                _hasUserEditedImage = true;
                                _pendingGalleryImage = picked;
                                _uploadedGalleryUrl = null;
                                _uploadError = null;
                                _uploadProgress = null;
                                _isSaved = false;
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
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Harga beli',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14),
                              ),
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
                                  onPressed: isBusy
                                      ? null
                                      : () => Navigator.of(context).pop(),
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
                                  onPressed: isBusy ? null : _saveChanges,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                  ),
                                  child: Text(
                                    _isUploadingImage
                                        ? 'Mengunggah foto...'
                                        : (_isSaving
                                            ? 'Menyimpan...'
                                            : 'Simpan perubahan'),
                                    textAlign: TextAlign.center,
                                  ),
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
