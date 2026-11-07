import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';
import '../../../controllers/product_controller.dart';
import '../../home/widgets/product_thumbnail.dart';

/// Komponen pemilih & pratinjau foto produk untuk form Tambah dan Ubah Barang Owner (TMG-23).
///
/// Menyediakan:
/// - Pratinjau foto produk aktif atau fallback ikon jika belum ada foto.
/// - Pemilih foto dari katalog aset `.webp` lokal yang terdaftar.
/// - Validasi tipe file (`.webp`, `.png`, `.jpg`, `.jpeg`) dan batas ukuran (`maks. 2 MB`).
/// - Opsi ganti foto, hapus foto, dan kembalikan foto semula.
/// - Keterangan jujur bahwa penyimpanan foto masih bersifat in-memory selama sesi berjalan.
class ProductImagePickerField extends StatefulWidget {
  final String? selectedImagePath;
  final String? initialImagePath;
  final String productId;
  final String productName;
  final String category;
  final ValueChanged<String?> onImageChanged;

  const ProductImagePickerField({
    super.key,
    required this.selectedImagePath,
    this.initialImagePath,
    this.productId = 'PREVIEW',
    required this.productName,
    this.category = 'Sembako',
    required this.onImageChanged,
  });

  @override
  State<ProductImagePickerField> createState() =>
      _ProductImagePickerFieldState();
}

class _ProductImagePickerFieldState extends State<ProductImagePickerField> {
  String? _validationError;

  bool get _hasSelectedImage =>
      widget.selectedImagePath != null &&
      widget.selectedImagePath!.trim().isNotEmpty;

  bool get _canRestoreOriginal =>
      widget.initialImagePath != null &&
      widget.initialImagePath!.trim().isNotEmpty &&
      widget.selectedImagePath != widget.initialImagePath;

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

    setState(() {
      _validationError = null;
    });
    widget.onImageChanged(path.trim());
  }

  void _handleRemoveImage() {
    setState(() {
      _validationError = null;
    });
    widget.onImageChanged(null);
  }

  void _handleRestoreOriginal() {
    setState(() {
      _validationError = null;
    });
    widget.onImageChanged(widget.initialImagePath);
  }

  Future<void> _openImageSelectorSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProductImageSelectorSheet(
        currentPath: widget.selectedImagePath,
        onSelectImage: (path, sizeBytes) {
          Navigator.of(ctx).pop();
          _handleSelectPath(path, simulatedSizeBytes: sizeBytes);
        },
      ),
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
      imagePath: widget.selectedImagePath,
    );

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
              color: _validationError != null
                  ? AppColors.danger
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Kotak Pratinjau Gambar / Fallback
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: _hasSelectedImage
                          ? Colors.white
                          : AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: ProductThumbnail(
                      product: previewProduct,
                      width: 84,
                      height: 84,
                      fallbackIconSize: 36,
                      imagePadding: const EdgeInsets.all(8),
                      fit: BoxFit.contain,
                      cacheWidth: 280,
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Status & Tombol Aksi Gambar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasSelectedImage
                              ? 'Foto produk aktif'
                              : 'Belum ada foto produk',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _hasSelectedImage
                              ? widget.selectedImagePath!.split('/').last
                              : 'Menampilkan ikon bawaan sesuai kategori barang.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: const ValueKey('btn_pick_product_image'),
                              onPressed: _openImageSelectorSheet,
                              icon: Icon(
                                _hasSelectedImage
                                    ? Icons.swap_horiz_rounded
                                    : Icons.add_photo_alternate_outlined,
                                size: 16,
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
                                side:
                                    const BorderSide(color: AppColors.primary),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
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
                                onPressed: _handleRemoveImage,
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 16),
                                label: const Text(
                                  'Hapus foto',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            if (_canRestoreOriginal)
                              TextButton.icon(
                                key: const ValueKey(
                                    'btn_restore_original_image'),
                                onPressed: _handleRestoreOriginal,
                                icon:
                                    const Icon(Icons.restore_rounded, size: 16),
                                label: const Text(
                                  'Foto awal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.textSecondary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
              const SizedBox(height: 10),
              const Text(
                'Format didukung: .webp, .png, .jpg, .jpeg (maks. 2 MB). Perubahan foto disimpan pada memori sesi aplikasi saat ini; unggah permanen ke server menunggu dukungan media storage backend.',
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
  final void Function(String path, int? simulatedSizeBytes) onSelectImage;

  const _ProductImageSelectorSheet({
    required this.currentPath,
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
      height: MediaQuery.of(context).size.height * 0.78,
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
          const SizedBox(height: 8),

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
            'Katalog Aset Terdaftar (${filtered.length} foto .webp)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.78,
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
                        color:
                            isSelected ? AppColors.primary : AppColors.border,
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
            ),
          ),
        ],
      ),
    );
  }
}
