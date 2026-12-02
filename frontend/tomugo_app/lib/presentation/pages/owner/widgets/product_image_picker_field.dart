import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/product_controller.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Data foto produk hasil pemilihan dari galeri perangkat sebelum diunggah ke backend R2 (TMG-135).
class PickedProductImage {
  final Uint8List bytes;
  final String filename;
  final int sizeBytes;
  final String? mimeType;

  const PickedProductImage({
    required this.bytes,
    required this.filename,
    required this.sizeBytes,
    this.mimeType,
  });
}

/// Callback yang dapat diinjeksi untuk memilih foto dari galeri Android / pengujian widget.
typedef GalleryImagePickerCallback = Future<PickedProductImage?> Function();

/// Callback untuk memulihkan hasil galeri Android apabila activity ter-kill (`retrieveLostData`).
typedef LostGalleryImageRetriever = Future<PickedProductImage?> Function();

/// Komponen pemilih & pratinjau foto produk untuk form Tambah dan Ubah Barang Owner (TMG-23, TMG-135).
///
/// Menyediakan:
/// - Opsi utama **"Pilih dari Galeri"** menggunakan Android Photo Picker (`image_picker`)
///   dengan kompresi cerdas (`maxWidth: 1280, maxHeight: 1280, imageQuality: 85`)
///   serta pemulihan activity Android (`retrieveLostData`).
/// - Opsi **"Pilih foto"** / **"Ganti foto"** dari katalog foto produk existing.
/// - Validasi MIME type (`image/jpeg`, `image/png`, `image/webp`), ekstensi file,
///   ukuran (`maks. 5 MB`), dan header biner gambar.
/// - Pratinjau foto lokal (`Image.memory`) sebelum disimpan maupun foto URL/aset aktif.
/// - Indikator progres unggah (`LinearProgressIndicator`), status unggah, dan penanganan error eksplisit.
/// - Opsi ganti foto, batalkan/hapus foto, dan kembalikan foto semula.
class ProductImagePickerField extends StatefulWidget {
  final String? selectedImagePath;
  final String? initialImagePath;
  final PickedProductImage? pendingGalleryImage;
  final String productId;
  final String productName;
  final String category;
  final ValueChanged<String?> onImageChanged;
  final ValueChanged<PickedProductImage?>? onGalleryImageSelected;
  final GalleryImagePickerCallback? galleryPicker;
  final LostGalleryImageRetriever? lostImageRetriever;
  final bool isUploading;
  final double? uploadProgress;
  final String? uploadError;
  final VoidCallback? onRetryUpload;

  const ProductImagePickerField({
    super.key,
    required this.selectedImagePath,
    this.initialImagePath,
    this.pendingGalleryImage,
    this.productId = 'PREVIEW',
    required this.productName,
    this.category = 'Sembako',
    required this.onImageChanged,
    this.onGalleryImageSelected,
    this.galleryPicker,
    this.lostImageRetriever,
    this.isUploading = false,
    this.uploadProgress,
    this.uploadError,
    this.onRetryUpload,
  });

  @override
  State<ProductImagePickerField> createState() =>
      _ProductImagePickerFieldState();
}

class _ProductImagePickerFieldState extends State<ProductImagePickerField> {
  final ImagePicker _defaultPicker = ImagePicker();
  String? _validationError;
  bool _isPickingFromGallery = false;
  bool _hasCheckedLostData = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recoverLostGalleryImage();
    });
  }

  bool get _hasPendingGalleryImage => widget.pendingGalleryImage != null;

  bool get _hasSelectedImage =>
      _hasPendingGalleryImage ||
      (widget.selectedImagePath != null &&
          widget.selectedImagePath!.trim().isNotEmpty);

  bool get _canRestoreOriginal {
    final initial = widget.initialImagePath?.trim();
    if (initial == null || initial.isEmpty) return false;
    return _hasPendingGalleryImage || widget.selectedImagePath != initial;
  }

  Future<PickedProductImage> _xFileToPickedProductImage(XFile picked) async {
    final bytes = await picked.readAsBytes();
    final mimeType = picked.mimeType?.trim();
    final rawName = picked.name.trim().isNotEmpty
        ? picked.name.trim()
        : picked.path.replaceAll('\\', '/').split('/').last;
    final normalizedName = ProductThumbnail.normalizeImageFilename(
      filename: rawName,
      mimeType: mimeType,
      bytes: bytes,
    );

    return PickedProductImage(
      bytes: bytes,
      filename: normalizedName,
      sizeBytes: bytes.length,
      mimeType: mimeType,
    );
  }

  PickedProductImage _normalizePickedImage(PickedProductImage picked) {
    final normalizedName = ProductThumbnail.normalizeImageFilename(
      filename: picked.filename,
      mimeType: picked.mimeType,
      bytes: picked.bytes,
    );
    if (normalizedName == picked.filename) return picked;
    return PickedProductImage(
      bytes: picked.bytes,
      filename: normalizedName,
      sizeBytes: picked.sizeBytes,
      mimeType: picked.mimeType,
    );
  }

  void _applyPickedGalleryImage(PickedProductImage picked) {
    final normalized = _normalizePickedImage(picked);
    final error = ProductThumbnail.validateImageBytes(
      bytes: normalized.bytes,
      filename: normalized.filename,
      mimeType: normalized.mimeType,
    );
    if (error != null) {
      setState(() {
        _validationError = error;
      });
      return;
    }

    setState(() {
      _validationError = null;
    });
    widget.onGalleryImageSelected?.call(normalized);
  }

  Future<PickedProductImage?> _pickFromAndroidGallery() async {
    final XFile? picked = await _defaultPicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 85,
    );
    if (picked == null) return null;
    return _xFileToPickedProductImage(picked);
  }

  Future<PickedProductImage?> _retrieveAndroidLostGalleryImage() async {
    final response = await _defaultPicker.retrieveLostData();
    if (response.isEmpty) return null;
    if (response.exception != null) {
      throw response.exception!;
    }
    final file = response.file;
    if (file == null) return null;
    return _xFileToPickedProductImage(file);
  }

  Future<void> _recoverLostGalleryImage() async {
    if (!mounted ||
        _hasCheckedLostData ||
        widget.pendingGalleryImage != null ||
        widget.isUploading) {
      return;
    }
    _hasCheckedLostData = true;

    final shouldUsePlatformRecovery = widget.lostImageRetriever != null ||
        (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android &&
            widget.galleryPicker == null);
    if (!shouldUsePlatformRecovery) return;

    try {
      final recovered = await (widget.lostImageRetriever ??
          _retrieveAndroidLostGalleryImage)();
      if (!mounted || recovered == null || widget.pendingGalleryImage != null) {
        return;
      }
      _applyPickedGalleryImage(recovered);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _validationError =
            'Pemulihan foto galeri setelah memuat ulang gagal: $e';
      });
    }
  }

  Future<void> _handlePickFromGallery() async {
    if (widget.isUploading || _isPickingFromGallery) return;

    setState(() {
      _isPickingFromGallery = true;
      _validationError = null;
    });

    try {
      final picker = widget.galleryPicker ?? _pickFromAndroidGallery;
      final picked = await picker();
      if (!mounted || picked == null) return;
      _applyPickedGalleryImage(picked);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _validationError =
            'Gagal membuka galeri perangkat. Pastikan izin media tersedia dan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPickingFromGallery = false;
        });
      }
    }
  }

  void _handleSelectPath(String path, {int? simulatedSizeBytes}) {
    final error = ProductThumbnail.validateImageFile(
      fileNameOrPath: path,
      fileSizeBytes: simulatedSizeBytes,
    );
    if (error != null) {
      setState(() {
        _validationError = error;
      });
      return;
    }

    final trimmed = path.trim();
    if (!trimmed.startsWith('assets/') &&
        !ProductThumbnail.isValidNetworkImageUrl(trimmed)) {
      setState(() {
        _validationError =
            'Masukkan URL gambar http(s) yang valid atau gunakan "Pilih dari Galeri".';
      });
      return;
    }

    setState(() {
      _validationError = null;
    });
    widget.onGalleryImageSelected?.call(null);
    widget.onImageChanged(trimmed);
  }

  void _handleRemoveImage() {
    if (widget.isUploading) return;
    setState(() {
      _validationError = null;
    });
    widget.onGalleryImageSelected?.call(null);
    widget.onImageChanged(null);
  }

  void _handleRestoreOriginal() {
    if (widget.isUploading) return;
    setState(() {
      _validationError = null;
    });
    widget.onGalleryImageSelected?.call(null);
    widget.onImageChanged(widget.initialImagePath);
  }

  Future<void> _openImageSelectorSheet() async {
    if (widget.isUploading) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProductImageSelectorSheet(
        currentPath: widget.selectedImagePath,
        onPickFromGallery: () {
          Navigator.of(ctx).pop();
          _handlePickFromGallery();
        },
        onSelectImage: (path, sizeBytes) {
          Navigator.of(ctx).pop();
          _handleSelectPath(path, simulatedSizeBytes: sizeBytes);
        },
      ),
    );
  }

  String _resolveStatusTitle() {
    if (widget.isUploading) {
      return 'Mengunggah foto ke server...';
    }
    if (_hasPendingGalleryImage) {
      return 'Foto galeri siap diunggah';
    }
    if (_hasSelectedImage) {
      return 'Foto produk aktif';
    }
    return 'Belum ada foto produk';
  }

  String _resolveStatusSubtitle() {
    if (widget.isUploading) {
      final pct = widget.uploadProgress != null
          ? '${(widget.uploadProgress!.clamp(0.0, 1.0) * 100).round()}%'
          : '';
      return pct.isNotEmpty
          ? 'Mengirim berkas ke penyimpanan Cloudflare R2 ($pct)'
          : 'Mengirim berkas ke penyimpanan Cloudflare R2...';
    }
    if (_hasPendingGalleryImage) {
      final img = widget.pendingGalleryImage!;
      return '${img.filename} · ${ProductThumbnail.formatFileSize(img.sizeBytes)}';
    }
    if (widget.selectedImagePath != null &&
        widget.selectedImagePath!.trim().isNotEmpty) {
      return widget.selectedImagePath!.split('/').last;
    }
    return 'Pilih dari galeri HP atau katalog foto produk toko.';
  }

  Widget _buildPreviewBox(ProductModel previewProduct) {
    return Stack(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: _hasSelectedImage ? Colors.white : AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hasPendingGalleryImage
                  ? AppColors.primary
                  : AppColors.border,
              width: _hasPendingGalleryImage ? 1.5 : 1,
            ),
          ),
          child: ProductThumbnail(
            product: previewProduct,
            previewBytes: widget.pendingGalleryImage?.bytes,
            width: 84,
            height: 84,
            fallbackIconSize: 36,
            imagePadding: const EdgeInsets.all(6),
            fit: BoxFit.contain,
            cacheWidth: 280,
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        if (widget.isUploading)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _resolveStatusTitle(),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (_hasPendingGalleryImage && !widget.isUploading)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Galeri',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          _resolveStatusSubtitle(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ElevatedButton.icon(
          key: const ValueKey('btn_pick_gallery_image'),
          onPressed: (widget.isUploading || _isPickingFromGallery)
              ? null
              : _handlePickFromGallery,
          icon: const Icon(
            Icons.photo_library_outlined,
            size: 15,
          ),
          label: Text(
            _hasPendingGalleryImage ? 'Ganti dari Galeri' : 'Pilih dari Galeri',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        OutlinedButton.icon(
          key: const ValueKey('btn_pick_product_image'),
          onPressed: widget.isUploading ? null : _openImageSelectorSheet,
          icon: Icon(
            _hasSelectedImage
                ? Icons.swap_horiz_rounded
                : Icons.add_photo_alternate_outlined,
            size: 15,
          ),
          label: Text(
            _hasSelectedImage ? 'Ganti foto' : 'Pilih foto',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        if (_hasSelectedImage)
          TextButton.icon(
            key: const ValueKey('btn_remove_product_image'),
            onPressed: widget.isUploading ? null : _handleRemoveImage,
            icon: const Icon(Icons.delete_outline_rounded, size: 15),
            label: Text(
              _hasPendingGalleryImage ? 'Batalkan foto' : 'Hapus foto',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        if (_canRestoreOriginal)
          TextButton.icon(
            key: const ValueKey('btn_restore_original_image'),
            onPressed: widget.isUploading ? null : _handleRestoreOriginal,
            icon: const Icon(Icons.restore_rounded, size: 15),
            label: const Text(
              'Foto awal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewProduct = ProductModel(
      id: widget.productId,
      name: widget.productName.trim().isEmpty
          ? 'Barang Baru'
          : widget.productName.trim(),
      sellingPrice: 0,
      costPrice: 0,
      stock: 10,
      category: widget.category,
      imagePath: _hasPendingGalleryImage ? null : widget.selectedImagePath,
    );

    final hasError = _validationError != null ||
        (widget.uploadError != null && widget.uploadError!.trim().isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto barang',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError ? AppColors.danger : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale =
                      MediaQuery.textScalerOf(context).scale(14) / 14;
                  final useCompactStackedLayout = constraints.maxWidth < 260 ||
                      (constraints.maxWidth < 310 && textScale >= 1.35);

                  if (useCompactStackedLayout) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildPreviewBox(previewProduct),
                            const SizedBox(width: 12),
                            Expanded(child: _buildStatusHeader()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildActionButtons(),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildPreviewBox(previewProduct),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStatusHeader(),
                            const SizedBox(height: 10),
                            _buildActionButtons(),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (widget.isUploading) ...[
                const SizedBox(height: 12),
                Column(
                  key: const ValueKey('image_upload_progress'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: widget.uploadProgress,
                        minHeight: 6,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.uploadProgress != null
                          ? 'Mengunggah foto produk... ${(widget.uploadProgress!.clamp(0.0, 1.0) * 100).round()}%'
                          : 'Mengunggah foto produk ke server...',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ],
              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('image_validation_error'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.danger, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.uploadError != null &&
                  widget.uploadError!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('image_upload_error'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.cloud_off_rounded,
                            color: AppColors.danger, size: 16),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.uploadError!,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.dangerText,
                              ),
                            ),
                            if (widget.onRetryUpload != null &&
                                !widget.isUploading) ...[
                              const SizedBox(height: 6),
                              TextButton.icon(
                                key: const ValueKey('btn_retry_image_upload'),
                                onPressed: widget.onRetryUpload,
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 14),
                                label: const Text(
                                  'Coba unggah lagi',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.dangerText,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                'Format didukung: .webp, .png, .jpg, .jpeg (maks. 5 MB). Foto galeri dikompresi otomatis dan diunggah ke penyimpanan Cloudflare R2 saat disimpan.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductImageSelectorSheet extends StatefulWidget {
  final String? currentPath;
  final VoidCallback onPickFromGallery;
  final void Function(String path, int? simulatedSizeBytes) onSelectImage;

  const _ProductImageSelectorSheet({
    required this.currentPath,
    required this.onPickFromGallery,
    required this.onSelectImage,
  });

  @override
  State<_ProductImageSelectorSheet> createState() =>
      _ProductImageSelectorSheetState();
}

class _ProductImageSelectorSheetState
    extends State<_ProductImageSelectorSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customPathController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _customPathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allWithPhotos = ProductController()
        .allProducts
        .where((p) => p.hasImage)
        .toList(growable: false);

    final filtered = _query.trim().isEmpty
        ? allWithPhotos
        : allWithPhotos.where((p) {
            final q = _query.toLowerCase().trim();
            return p.name.toLowerCase().contains(q) ||
                p.category.toLowerCase().contains(q) ||
                p.imagePath!.toLowerCase().contains(q);
          }).toList(growable: false);

    return Container(
      height: MediaQuery.of(context).size.height * 0.80,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Pilih Foto Produk',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textSecondary),
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Tutup',
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Shortcut Pilih Foto dari Galeri Perangkat
          InkWell(
            key: const ValueKey('sheet_pick_gallery_option'),
            onTap: widget.onPickFromGallery,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.photo_library_rounded,
                      color: AppColors.primary, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih dari Galeri Perangkat',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ambil foto produk langsung dari galeri HP Anda',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Pencarian Katalog Foto Aset
          TextField(
            key: const ValueKey('field_search_photo_catalog'),
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Cari foto Indomie, Aqua, Frisian Flag...',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
          const SizedBox(height: 10),

          // Input Manual Path / Nama File untuk Pengujian Validasi Tipe File
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('field_custom_image_path'),
                  controller: _customPathController,
                  decoration: const InputDecoration(
                    hintText: 'Atau masukkan path/nama file gambar...',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: const ValueKey('btn_apply_custom_image_path'),
                onPressed: () {
                  widget.onSelectImage(_customPathController.text, null);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                child: const Text(
                  'Gunakan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            'Katalog Foto Existing (${filtered.length} foto .webp)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
                final crossAxisCount = constraints.maxWidth < 310 ? 2 : 3;
                final tileWidth =
                    (constraints.maxWidth - (10 * (crossAxisCount - 1))) /
                        crossAxisCount;
                final tileExtent = (tileWidth * 1.28) +
                    ((textScale - 1.0).clamp(0.0, 2.0) * 34.0);

                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: tileExtent,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final isSelected = item.imagePath == widget.currentPath;
                    return InkWell(
                      key: ValueKey('photo_option_${item.id}'),
                      onTap: () => widget.onSelectImage(item.imagePath!, null),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: ProductThumbnail(
                                product: item.copyWith(stock: 10),
                                fallbackIconSize: 28,
                                imagePadding: const EdgeInsets.all(4),
                                cacheWidth: 200,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
