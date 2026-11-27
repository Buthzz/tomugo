import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';

/// Komponen gambar produk reusable untuk Katalog & Detail Produk Pembeli (TMG-44).
///
/// Menyediakan:
/// - Render foto produk asli (`Image.asset`) dengan `BoxFit.contain` agar kemasan utuh.
/// - Optimasi dekode memori (`cacheWidth`) untuk daftar katalog panjang.
/// - Penanganan error otomatis (`errorBuilder`) & fallback placeholder konsisten
///   tanpa pernah menampilkan broken-image mentah saat aset gagal dimuat atau kosong.
class ProductThumbnail extends StatelessWidget {
  final ProductModel product;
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
    final String? rawPath = product.imagePath?.trim();
    final bool hasValidPath = rawPath != null && rawPath.isNotEmpty;

    Widget content;
    if (hasValidPath) {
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
    int maxSizeBytes = 2 * 1024 * 1024, // Maksimal 2 MB
  }) {
    final cleaned = fileNameOrPath.trim().toLowerCase();
    if (cleaned.isEmpty) {
      return 'Pilih file gambar terlebih dahulu.';
    }

    const allowedExtensions = ['.webp', '.png', '.jpg', '.jpeg'];
    final hasValidExtension =
        allowedExtensions.any((ext) => cleaned.endsWith(ext));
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
