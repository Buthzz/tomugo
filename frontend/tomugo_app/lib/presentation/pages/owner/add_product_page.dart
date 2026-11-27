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

class AddProductPage extends StatefulWidget {
  final GalleryImagePickerCallback? galleryPicker;
  final LostGalleryImageRetriever? lostImageRetriever;

  const AddProductPage({
    super.key,
    this.galleryPicker,
    this.lostImageRetriever,
  });

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');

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
      });
      return null;
    }

    setState(() {
      _isUploadingImage = true;
      _uploadProgress = 0.05;
      _uploadError = null;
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

  Future<void> _saveProduct() async {
    if (_isSaving || _isUploadingImage) return;
    if (!_formKey.currentState!.validate()) return;

    final hadGalleryUpload = _pendingGalleryImage != null;
    String? finalImagePath = _selectedImagePath;

    if (hadGalleryUpload) {
      final uploadedUrl = await _ensureGalleryImageUploaded();
      if (uploadedUrl == null) {
        // Jangan pernah melaporkan simpan berhasil bila upload foto ditolak server
        return;
      }
      finalImagePath = uploadedUrl;
    }

    if (!mounted) return;
    setState(() {
      _isSaving = true;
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

    final newProduct = ProductModel(
      id: 'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      name: name,
      unit: unit,
      sellingPrice: sellingPrice,
      costPrice: costPrice,
      stock: stock,
      imagePath: finalImagePath,
    );

    try {
      await ProductController().addProduct(
        newProduct,
        requireRemoteSuccess: hadGalleryUpload,
      );

      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _pendingGalleryImage = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text('Barang "$name" berhasil ditambahkan')),
            ],
          ),
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final errMessage = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal menyimpan barang ke server: $errMessage'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthController();
    if (!auth.isAuthenticated ||
        !RouteGuard.hasPermission(auth.userRole, '/owner/products/add')) {
      return const AccessDeniedPage(
        featureName: 'Tambah Barang Toko',
        requiredRole: 'Pemilik Toko',
      );
    }

    final isBusy = _isUploadingImage || _isSaving;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          // Header Tambah Barang
          OwnerHeader(
            title: 'Tambah barang',
            subtitle: 'Barang & Stok / Data barang',
            showBackButton: true,
            onBack: isBusy ? null : () => Navigator.of(context).pop(),
          ),

          // Form Konten
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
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

                      // Komponen Foto Produk & Preview Galeri (TMG-23, TMG-135)
                      ProductImagePickerField(
                        selectedImagePath: _selectedImagePath,
                        pendingGalleryImage: _pendingGalleryImage,
                        productName: _nameController.text.trim(),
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
                            _selectedImagePath = newPath;
                            _pendingGalleryImage = null;
                            _uploadedGalleryUrl = null;
                            _uploadError = null;
                            _uploadProgress = null;
                          });
                        },
                        onGalleryImageSelected: (picked) {
                          setState(() {
                            _pendingGalleryImage = picked;
                            _uploadedGalleryUrl = null;
                            _uploadError = null;
                            _uploadProgress = null;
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
                        'Nama umum barang yang akan dijual.',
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
                          hintText: 'Contoh: 1 liter, 1 kg, 80 gram',
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Sertakan ukuran agar mudah dibedakan.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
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
                          hintText: '0',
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

                      // Harga Beli + Badge [Hanya pemilik]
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
                              'Hanya pemilik',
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
                          hintText: '0',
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
                        'Hanya dapat dilihat pemilik untuk menghitung laba.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 18),

                      // Stok Awal / Tersedia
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
                            return 'Stok awal wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Masukkan jumlah barang utuh, minimal 0.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 28),

                      // Tombol Batal & Simpan
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isBusy
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                                side: const BorderSide(color: AppColors.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isBusy ? null : _saveProduct,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: Text(
                                _isUploadingImage
                                    ? 'Mengunggah foto...'
                                    : (_isSaving
                                        ? 'Menyimpan...'
                                        : 'Simpan barang'),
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
            ),
          ),
        ],
      ),
    );
  }
}
