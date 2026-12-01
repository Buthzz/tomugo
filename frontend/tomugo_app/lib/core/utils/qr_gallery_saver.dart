import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Utilitas untuk merender kode QRIS menjadi gambar PNG beresolusi tinggi
/// lalu menyimpannya ke Galeri Android (`Pictures/TOMUGO/`) melalui MediaStore
/// tanpa dependensi pihak ketiga tambahan (TMG-88).
class QrGallerySaver {
  QrGallerySaver._();

  static const MethodChannel _channel = MethodChannel('id.tomugo.app/gallery');

  /// Hook pengujian untuk menyuntikkan handler simpan gambar pada widget/unit test.
  @visibleForTesting
  static Future<bool> Function(Uint8List bytes, String fileName)?
      testSaveHandler;

  /// Merender [qrData] menjadi PNG 800x800 berlatar putih lalu menyimpannya ke galeri.
  /// Melempar [Exception] dengan pesan Bahasa Indonesia jika gagal.
  static Future<bool> saveQrToGallery({
    required String qrData,
    required String fileName,
  }) async {
    final trimmed = qrData.trim();
    if (trimmed.isEmpty) {
      throw Exception('Kode QR belum tersedia untuk disimpan.');
    }

    final painter = QrPainter(
      data: trimmed,
      version: QrVersions.auto,
      gapless: true,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Color(0xFF0F172A),
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Color(0xFF0F172A),
      ),
      emptyColor: Colors.white,
    );

    final byteData = await painter.toImageData(
      800,
      format: ui.ImageByteFormat.png,
    );
    if (byteData == null) {
      throw Exception('Gagal merender gambar kode QR.');
    }

    final bytes = byteData.buffer.asUint8List();
    if (testSaveHandler != null) {
      return testSaveHandler!(bytes, fileName);
    }

    try {
      final saved = await _channel.invokeMethod<bool>(
        'saveImageToGallery',
        <String, dynamic>{
          'bytes': bytes,
          'fileName': fileName,
        },
      );
      if (saved != true) {
        throw Exception('Gagal menyimpan kode QR ke galeri perangkat.');
      }
      return true;
    } on MissingPluginException {
      throw Exception(
        'Simpan QR ke galeri hanya didukung pada perangkat Android.',
      );
    } on PlatformException catch (e) {
      throw Exception(
        e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Gagal menyimpan kode QR ke galeri perangkat.',
      );
    }
  }
}
