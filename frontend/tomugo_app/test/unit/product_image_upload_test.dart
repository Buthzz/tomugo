import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/product_thumbnail.dart';

/// 1x1 piksel PNG valid untuk pengujian dekode & validasi header biner.
final Uint8List kValidPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR chunk
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, // IDAT chunk
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, // IEND chunk
  0x42, 0x60, 0x82,
]);

final Uint8List kValidJpegBytes = Uint8List.fromList(<int>[
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  0x00,
  0x10,
  0x4A,
  0x46,
  0x49,
  0x46,
  0x00,
  0x01,
  0xFF,
  0xD9,
]);

final Uint8List kValidWebpBytes = Uint8List.fromList(<int>[
  0x52, 0x49, 0x46, 0x46, // RIFF
  0x10, 0x00, 0x00, 0x00,
  0x57, 0x45, 0x42, 0x50, // WEBP
  0x56, 0x50, 0x38, 0x20,
]);

void main() {
  group('TMG-135 Validasi Berkas Foto Produk', () {
    test('menerima format .png, .jpg, .jpeg, .webp dengan header biner valid',
        () {
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidPngBytes,
          filename: 'produk.png',
        ),
        isNull,
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidJpegBytes,
          filename: 'produk.JPG',
        ),
        isNull,
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidWebpBytes,
          filename: 'produk.webp',
        ),
        isNull,
      );
    });

    test('menolak ekstensi berbahaya, ukuran 0 byte, > 5 MB, dan konten palsu',
        () {
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidPngBytes,
          filename: 'script.exe',
        ),
        contains('Format file tidak didukung'),
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: Uint8List(0),
          filename: 'kosong.jpg',
        ),
        contains('0 byte'),
      );
      final oversized = Uint8List(5 * 1024 * 1024 + 10);
      oversized.setRange(0, kValidPngBytes.length, kValidPngBytes);
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: oversized,
          filename: 'terlalu_besar.png',
        ),
        contains('melebihi batas maksimal 5 MB'),
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: Uint8List.fromList(utf8.encode('bukan gambar asli')),
          filename: 'palsu.jpg',
        ),
        contains('Isi berkas bukan gambar valid'),
      );
    });
  });

  group('TMG-135 Upload Multipart Resmi ke POST /api/v1/products/upload-image',
      () {
    test(
        'mengirim multipart field "image" dengan Bearer token, melaporkan progress, dan mengembalikan image_url backend',
        () async {
      Uri? capturedUri;
      String? capturedAuthHeader;
      String? capturedBody;
      final progressSteps = <double>[];

      final mockClient = MockClient((http.Request request) async {
        capturedUri = request.url;
        capturedAuthHeader = request.headers['Authorization'];
        capturedBody = latin1.decode(request.bodyBytes);
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'foto produk berhasil diunggah ke Cloudflare R2',
            'data': {
              'image_url':
                  'https://r2-tomugo.zenx.my.id/products/beras-galeri-1234abcd.webp',
              'key': 'products/beras-galeri-1234abcd.webp',
            },
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ProductRepositoryImpl(
        httpClient: mockClient,
        baseUrl: 'https://api-tomugo.zenx.my.id',
      );

      final url = await repo.uploadProductImage(
        fileBytes: kValidPngBytes,
        filename: 'beras_galeri.png',
        token: 'owner-session-token',
        onProgress: progressSteps.add,
      );

      expect(
        capturedUri.toString(),
        equals(
            'https://api-tomugo.zenx.my.id${ApiConstants.productUploadImage}'),
      );
      expect(capturedAuthHeader, equals('Bearer owner-session-token'));
      expect(capturedBody, contains('name="image"'));
      expect(capturedBody, contains('filename="beras_galeri.png"'));
      expect(
        url,
        equals(
            'https://r2-tomugo.zenx.my.id/products/beras-galeri-1234abcd.webp'),
      );
      expect(progressSteps, isNotEmpty);
      expect(progressSteps.first, greaterThan(0.0));
      expect(progressSteps.last, equals(1.0));
    });

    test('menolak upload tanpa token Owner dan tidak membuat URL palsu',
        () async {
      final repo = ProductRepositoryImpl(
        httpClient: MockClient((_) async => http.Response('{}', 201)),
      );

      await expectLater(
        () => repo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'produk.png',
          token: null,
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test(
        'melempar error jujur saat server menolak 400 / 403 / 500 R2 tidak aktif atau jaringan putus',
        () async {
      final server500Repo = ProductRepositoryImpl(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'layanan penyimpanan Cloudflare R2 belum aktif',
            }),
            500,
          );
        }),
      );

      await expectLater(
        () => server500Repo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'produk.png',
          token: 'owner-token',
        ),
        throwsA(
          isA<ServerException>().having(
            (e) => e.message,
            'message',
            contains('Cloudflare R2 belum aktif'),
          ),
        ),
      );

      final forbiddenRepo = ProductRepositoryImpl(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({'success': false, 'message': 'akses ditolak'}),
            403,
          );
        }),
      );

      await expectLater(
        () => forbiddenRepo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'produk.png',
          token: 'cashier-token',
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      final invalidUrlRepo = ProductRepositoryImpl(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'image_url': ''},
            }),
            201,
          );
        }),
      );

      await expectLater(
        () => invalidUrlRepo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'produk.png',
          token: 'owner-token',
        ),
        throwsA(isA<ServerException>()),
      );

      final offlineRepo = ProductRepositoryImpl(
        httpClient: MockClient((_) async {
          throw const SocketException('No route to host');
        }),
      );

      await expectLater(
        () => offlineRepo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'produk.png',
          token: 'owner-token',
        ),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
