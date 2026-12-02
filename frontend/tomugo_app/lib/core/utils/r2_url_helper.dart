/// Utility normalisasi URL publik Cloudflare R2 TOMUGO.
///
/// Menjamin gambar produk/toko yang masih menyimpan domain legacy `*.r2.dev`
/// (yang kerap diblokir/timeout oleh ISP Indonesia) otomatis diarahkan ke
/// custom domain produksi `https://r2-tomugo.zenx.my.id`.
class R2UrlHelper {
  R2UrlHelper._();

  static const String legacyR2DevHost =
      'pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev';
  static const String productionR2Host = 'r2-tomugo.zenx.my.id';

  /// Menormalisasi URL publik R2.
  /// Mengembalikan `null` jika [rawUrl] kosong/null; mempertahankan aset lokal
  /// maupun URL non-legacy tanpa perubahan.
  static String? normalizePublicUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return trimmed;
    }

    if (uri.host.toLowerCase() == legacyR2DevHost) {
      return uri
          .replace(
            scheme: 'https',
            host: productionR2Host,
          )
          .toString();
    }

    return trimmed;
  }
}
