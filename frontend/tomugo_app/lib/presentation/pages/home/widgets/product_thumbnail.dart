import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/r2_url_helper.dart';
import '../../../../data/models/product_model.dart';

/// Komponen gambar produk reusable untuk Katalog & Detail Produk Pembeli serta Form Owner (TMG-44, TMG-135).
///
/// Menyediakan:
/// - Render foto produk asli (`Image.network`, `Image.asset`, atau `Image.memory` untuk pratinjau galeri) dengan `BoxFit.contain`.
/// - Optimasi dekode memori (`cacheWidth`) untuk daftar katalog panjang.
/// - Validasi file gambar (ekstensi, ukuran maksimal 5 MB sesuai backend, dan signature header file).
/// - Penanganan error otomatis (`errorBuilder`) & fallback placeholder konsisten
///   tanpa pernah menampilkan broken-image mentah saat aset gagal dimuat atau kosong.
class ProductThumbnail extends StatelessWidget {
  static const int maxUploadSizeBytes = 5 * 1024 * 1024; // 5 MB sesuai backend
  static const Set<String> allowedExtensions = {
    '.webp',
    '.png',
    '.jpg',
    '.jpeg',
  };
  static const Set<String> allowedMimeTypes = {
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
  };

  final ProductModel product;
  final Uint8List? previewBytes;
  final double? width;
  final double? height;
  final double fallbackIconSize;
  final EdgeInsetsGeometry imagePadding;
  final BoxFit fit;
  final int cacheWidth;
  final BorderRadiusGeometry? borderRadius;

  const ProductThumbnail({
    super.key,
    required this.product,
    this.previewBytes,
    this.width,
    this.height,
    this.fallbackIconSize = 44,
    this.imagePadding = const EdgeInsets.all(8),
    this.fit = BoxFit.contain,
    this.cacheWidth = 360,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasPreviewBytes =
        previewBytes != null && previewBytes!.isNotEmpty;
    final String? rawPath = R2UrlHelper.normalizePublicUrl(product.imagePath);
    final bool hasValidPath = rawPath != null && rawPath.isNotEmpty;

    Widget content;
    if (hasPreviewBytes) {
      content = Padding(
        padding: imagePadding,
        child: Opacity(
          opacity: product.isOutOfStock ? 0.55 : 1.0,
          child: Image.memory(
            previewBytes!,
            key: ValueKey('product_preview_bytes_${product.id}'),
            width: width,
            height: height,
            fit: fit,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) {
              return _buildFallbackPlaceholder();
            },
          ),
        ),
      );
    } else if (hasValidPath) {
      final bool isNetwork =
          rawPath.startsWith('http://') || rawPath.startsWith('https://');
      if (isNetwork && !isValidNetworkImageUrl(rawPath)) {
        content = _buildFallbackPlaceholder();
      } else {
        content = Padding(
          padding: imagePadding,
          child: Opacity(
            opacity: product.isOutOfStock ? 0.55 : 1.0,
            child: isNetwork
                ? Image.network(
                    rawPath,
                    key: ValueKey('product_image_${product.id}'),
                    width: width,
                    height: height,
                    fit: fit,
                    cacheWidth: cacheWidth,
                    filterQuality: FilterQuality.medium,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        alignment: Alignment.center,
                        color: AppColors.backgroundLight,
                        child: Icon(
                          resolveFallbackIcon(product.name, product.category),
                          size: fallbackIconSize * 0.8,
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return _buildFallbackPlaceholder();
                    },
                  )
                : Image.asset(
                    rawPath,
                    key: ValueKey('product_image_${product.id}'),
                    width: width,
                    height: height,
                    fit: fit,
                    cacheWidth: cacheWidth,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildFallbackPlaceholder();
                    },
                  ),
          ),
        );
      }
    } else {
      content = _buildFallbackPlaceholder();
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }

  /// Validasi URL gambar dari API (hanya menerima skema HTTP/HTTPS dengan host valid)
  static bool isValidNetworkImageUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return false;
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    if (uri.host.trim().isEmpty) return false;
    return true;
  }

  /// Validasi ekstensi dan ukuran file gambar untuk form Tambah/Ubah Barang Owner
  /// Mengembalikan pesan error jika tidak valid, atau `null` jika valid.
  static String? validateImageFile({
    required String fileNameOrPath,
    int? fileSizeBytes,
    int maxSizeBytes =
        2 * 1024 * 1024, // Default 2 MB untuk kompatibilitas TMG-23
  }) {
    final raw = fileNameOrPath.trim();
    if (raw.isEmpty) {
      return 'Pilih file gambar terlebih dahulu.';
    }

    final withoutQuery = raw.split('?').first.toLowerCase();
    final hasValidExtension =
        allowedExtensions.any((ext) => withoutQuery.endsWith(ext));
    if (!hasValidExtension) {
      return 'Format file tidak didukung. Gunakan .webp, .png, .jpg, atau .jpeg.';
    }

    if (fileSizeBytes != null) {
      if (fileSizeBytes <= 0) {
        return 'Ukuran file gambar tidak valid (0 byte).';
      }
      if (fileSizeBytes > maxSizeBytes) {
        final maxMb = (maxSizeBytes / (1024 * 1024)).toStringAsFixed(0);
        return 'Ukuran gambar melebihi batas maksimal $maxMb MB.';
      }
    }

    return null;
  }

  /// Validasi MIME type berkas gambar yang dilaporkan sistem/pemilih galeri Android.
  static String? validateMimeType(String? mimeType) {
    if (mimeType == null || mimeType.trim().isEmpty) return null;
    final normalized = mimeType.split(';').first.trim().toLowerCase();
    if (!allowedMimeTypes.contains(normalized)) {
      return 'Tipe MIME berkas tidak didukung ($normalized). Gunakan image/jpeg, image/png, atau image/webp.';
    }
    return null;
  }

  /// Menormalisasi nama file dari Android Photo Picker apabila tidak menyertakan ekstensi
  /// sambil tetap mempertahankan ekstensi eksplisit yang tidak valid agar ditolak validator.
  static String normalizeImageFilename({
    required String filename,
    String? mimeType,
    Uint8List? bytes,
  }) {
    final cleaned = filename.replaceAll('\\', '/').split('/').last.trim();
    final baseName = cleaned.isEmpty ? 'produk_galeri' : cleaned;
    final withoutQuery = baseName.split('?').first.toLowerCase();
    if (allowedExtensions.any((ext) => withoutQuery.endsWith(ext))) {
      return baseName;
    }

    // Pertahankan ekstensi eksplisit yang ditolak (mis. .pdf, .exe, .gif) agar tidak disamarkan
    if (withoutQuery.contains('.')) {
      return baseName;
    }

    final normalizedMime = mimeType?.split(';').first.trim().toLowerCase();
    if (normalizedMime == 'image/png') return '$baseName.png';
    if (normalizedMime == 'image/webp') return '$baseName.webp';
    if (normalizedMime == 'image/jpeg' || normalizedMime == 'image/jpg') {
      return '$baseName.jpg';
    }

    if (bytes != null) {
      if (_isPngSignature(bytes)) return '$baseName.png';
      if (_isWebpSignature(bytes)) return '$baseName.webp';
      if (_isJpegSignature(bytes)) return '$baseName.jpg';
    }
    return '$baseName.jpg';
  }

  /// Validasi lengkap berkas foto dari galeri (MIME type, nama/ekstensi, ukuran, dan magic bytes header gambar).
  static String? validateImageBytes({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
    int maxSizeBytes = maxUploadSizeBytes,
  }) {
    final mimeError = validateMimeType(mimeType);
    if (mimeError != null) return mimeError;

    final fileError = validateImageFile(
      fileNameOrPath: filename,
      fileSizeBytes: bytes.length,
      maxSizeBytes: maxSizeBytes,
    );
    if (fileError != null) return fileError;

    if (!_hasSupportedImageSignature(bytes)) {
      return 'Isi berkas bukan gambar valid (.webp, .png, .jpg, atau .jpeg).';
    }
    return null;
  }

  static bool _isJpegSignature(Uint8List bytes) {
    return bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
  }

  static bool _isPngSignature(Uint8List bytes) {
    return bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
  }

  static bool _isWebpSignature(Uint8List bytes) {
    return bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
  }

  /// Memeriksa signature header biner JPEG, PNG, atau WebP agar file palsu tertolak sebelum upload.
  static bool _hasSupportedImageSignature(Uint8List bytes) {
    return _isJpegSignature(bytes) ||
        _isPngSignature(bytes) ||
        _isWebpSignature(bytes);
  }

  /// Format ukuran berkas agar ramah dibaca pengguna (mis. 420 KB, 1.8 MB).
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  Widget _buildFallbackPlaceholder() {
    return Center(
      key: ValueKey('product_fallback_${product.id}'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            resolveFallbackIcon(product.name, product.category),
            size: fallbackIconSize,
            color:
                product.isOutOfStock ? AppColors.textMuted : AppColors.primary,
          ),
        ],
      ),
    );
  }

  /// Resolusi ikon fallback konsisten berdasarkan nama & kategori produk
  static IconData resolveFallbackIcon(String name, String category) {
    final lower = name.toLowerCase();
    if (lower.contains('minyak')) return Icons.opacity_rounded;
    if (lower.contains('gula')) return Icons.grain_rounded;
    if (lower.contains('beras')) return Icons.rice_bowl_rounded;
    if (lower.contains('sabun') ||
        lower.contains('sampo') ||
        lower.contains('bedak')) {
      return Icons.clean_hands_rounded;
    }
    if (lower.contains('telur')) return Icons.egg_outlined;
    if (lower.contains('kopi') ||
        lower.contains('teh') ||
        lower.contains('susu')) {
      return Icons.local_cafe_rounded;
    }
    if (category.toLowerCase().contains('kebersihan')) {
      return Icons.clean_hands_rounded;
    }
    return Icons.inventory_2_rounded;
  }
}
