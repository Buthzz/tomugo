import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/constants/api_constants.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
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
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidPngBytes,
          filename: 'produk.png',
          mimeType: 'application/pdf',
        ),
        contains('Tipe MIME berkas tidak didukung'),
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidJpegBytes,
          filename: 'animasi.jpg',
          mimeType: 'image/gif',
        ),
        contains('Tipe MIME berkas tidak didukung'),
      );
      expect(
        ProductThumbnail.validateImageBytes(
          bytes: kValidWebpBytes,
          filename: 'foto.webp',
          mimeType: 'image/webp; charset=utf-8',
        ),
        isNull,
      );
    });

    test(
        'menormalisasi nama file Android tanpa ekstensi berdasarkan MIME/signature tanpa menyamarkan ekstensi terlarang',
        () {
      expect(
        ProductThumbnail.normalizeImageFilename(
          filename: 'image_picker_1024',
          mimeType: 'image/png',
          bytes: kValidPngBytes,
        ),
        equals('image_picker_1024.png'),
      );
      expect(
        ProductThumbnail.normalizeImageFilename(
          filename: 'dokumen.pdf',
          mimeType: 'image/png',
          bytes: kValidPngBytes,
        ),
        equals('dokumen.pdf'),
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

  group('TMG-135 Presigned URL, Expired URL Rejection & RBAC / Restart Flow',
      () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      AuthController().setRepository(MockAuthRepository());
      AuthController().reset();
      ProductController().resetDefaultProducts();
    });

    test(
        'mendukung alur presigned_url PUT ke Cloudflare R2 bila backend mengembalikan presigned_url',
        () async {
      String? putAuthHeader;
      String? putContentType;
      Uri? putTargetUri;

      final client = MockClient((http.Request request) async {
        if (request.method == 'POST' &&
            request.url.path == ApiConstants.productUploadImage) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'presigned_url':
                    'https://r2-upload.example.com/bucket/prd.webp?X-Amz-Expires=600',
                'image_url':
                    'https://r2-tomugo.zenx.my.id/products/prd-presigned.webp',
                'expires_at': DateTime.now()
                    .toUtc()
                    .add(const Duration(minutes: 10))
                    .toIso8601String(),
              },
            }),
            201,
          );
        }
        if (request.method == 'PUT') {
          putTargetUri = request.url;
          putAuthHeader = request.headers['Authorization'];
          putContentType = request.headers['Content-Type'];
          return http.Response('', 200);
        }
        return http.Response('unexpected', 500);
      });

      final repo = ProductRepositoryImpl(httpClient: client);
      final url = await repo.uploadProductImage(
        fileBytes: kValidWebpBytes,
        filename: 'prd.webp',
        token: 'owner-token',
      );

      expect(url,
          equals('https://r2-tomugo.zenx.my.id/products/prd-presigned.webp'));
      expect(putTargetUri?.host, equals('r2-upload.example.com'));
      expect(putAuthHeader, isNull);
      expect(putContentType, equals('image/webp'));
    });

    test(
        'menolak presigned URL yang sudah kedaluwarsa (client-side expiry, SigV4 X-Amz-Expires, HTTP 410, dan R2 403 XML expired) tanpa URL palsu',
        () async {
      int networkCalls = 0;
      final repo = ProductRepositoryImpl(
        httpClient: MockClient((request) async {
          networkCalls++;
          if (request.method == 'PUT') {
            return http.Response(
              '<Error><Code>AccessDenied</Code><Message>Request has expired</Message></Error>',
              403,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'presigned upload url expired',
            }),
            410,
          );
        }),
      );

      // 1. Client-side expiredAt check sebelum request
      await expectLater(
        () => repo.uploadToPresignedUrl(
          presignedUrl:
              Uri.parse('https://r2-upload.example.com/bucket/a.webp'),
          fileBytes: kValidWebpBytes,
          filename: 'a.webp',
          publicImageUrl: 'https://r2-tomugo.zenx.my.id/products/a.webp',
          expiresAt:
              DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        ),
        throwsA(
          isA<ClientException>()
              .having((e) => e.statusCode, 'statusCode', 410)
              .having((e) => e.message, 'message', contains('kedaluwarsa')),
        ),
      );
      expect(networkCalls, equals(0));

      // 2. SigV4 X-Amz-Date + X-Amz-Expires check sebelum request
      await expectLater(
        () => repo.uploadToPresignedUrl(
          presignedUrl: Uri.parse(
            'https://r2-upload.example.com/bucket/a.webp?X-Amz-Date=20250101T000000Z&X-Amz-Expires=600',
          ),
          fileBytes: kValidWebpBytes,
          filename: 'a.webp',
          publicImageUrl: 'https://r2-tomugo.zenx.my.id/products/a.webp',
          now: DateTime.utc(2025, 1, 1, 0, 15),
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 410),
        ),
      );
      expect(networkCalls, equals(0));

      // 3. Server R2 menolak 403 XML Request has expired
      await expectLater(
        () => repo.uploadToPresignedUrl(
          presignedUrl:
              Uri.parse('https://r2-upload.example.com/bucket/a.webp'),
          fileBytes: kValidWebpBytes,
          filename: 'a.webp',
          publicImageUrl: 'https://r2-tomugo.zenx.my.id/products/a.webp',
          expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
        ),
        throwsA(
          isA<ClientException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('kedaluwarsa')),
        ),
      );
      expect(networkCalls, equals(1));

      // 4. Backend endpoint mengembalikan 410 Gone
      await expectLater(
        () => repo.uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'a.png',
          token: 'owner-token',
        ),
        throwsA(
          isA<ClientException>()
              .having((e) => e.statusCode, 'statusCode', 410)
              .having((e) => e.message, 'message', contains('kedaluwarsa')),
        ),
      );
    });

    test(
        'ProductController.uploadProductImage memblokir Guest, Pembeli, dan Kasir secara fail-closed namun mengizinkan Pemilik Toko',
        () async {
      final serverStore = <ProductModel>[];
      final mockHttp = MockClient((request) async {
        if (request.url.path == ApiConstants.productUploadImage) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'image_url':
                    'https://r2-tomugo.zenx.my.id/products/owner-saved.webp',
              },
            }),
            201,
          );
        }
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': serverStore
                  .map((p) => {
                        'id': p.id,
                        'name': p.name,
                        'unit': p.unit,
                        'sell_price': p.sellingPrice,
                        'stock': p.stock,
                        'category': p.category,
                        'image_url': p.imagePath,
                      })
                  .toList(),
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });
      final repo = ProductRepositoryImpl(
        apiClient: HttpApiClient(client: mockHttp),
        httpClient: mockHttp,
      );
      ProductController().setRepository(repo);

      // Guest ditolak
      AuthController().reset();
      await expectLater(
        () => ProductController().uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'x.png',
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      // Pembeli (meski punya token) ditolak
      AuthController().setCurrentUser(
        const AuthUser(
          id: 'buyer-1',
          email: 'buyer@tomugo.com',
          name: 'Pembeli',
          role: UserRole.buyer,
          isProfileComplete: true,
          token: 'buyer-jwt',
        ),
      );
      await expectLater(
        () => ProductController().uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'x.png',
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      // Kasir (meski punya token) ditolak
      AuthController().setCurrentUser(
        const AuthUser(
          id: 'cashier-1',
          email: 'kasir@tomugo.com',
          name: 'Kasir',
          role: UserRole.cashier,
          isProfileComplete: true,
          token: 'cashier-jwt',
        ),
      );
      await expectLater(
        () => ProductController().uploadProductImage(
          fileBytes: kValidPngBytes,
          filename: 'x.png',
        ),
        throwsA(
          isA<ClientException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      // Owner diizinkan & simulasi restart aplikasi memuat foto R2 tersimpan
      AuthController().setCurrentUser(
        const AuthUser(
          id: 'owner-1',
          email: 'owner@tomugo.com',
          name: 'Owner',
          role: UserRole.owner,
          isProfileComplete: true,
          token: 'owner-jwt',
        ),
      );
      final uploadedUrl = await ProductController().uploadProductImage(
        fileBytes: kValidPngBytes,
        filename: 'x.png',
      );
      expect(uploadedUrl,
          equals('https://r2-tomugo.zenx.my.id/products/owner-saved.webp'));

      serverStore.add(
        ProductModel(
          id: 'PRD-RESTART-1',
          name: 'Gula Aren Organik',
          unit: '500 g',
          sellingPrice: 22000,
          costPrice: 17000,
          stock: 10,
          category: 'Sembako',
          imagePath: uploadedUrl,
        ),
      );

      // Simulasi aplikasi dibuka ulang sebagai Pembeli / Guest -> katalog memuat image_url R2 dari server
      AuthController().reset();
      ProductController().resetDefaultProducts();
      await ProductController().fetchCatalogProducts(forceRefresh: true);
      final fetched = ProductController().getProductById('PRD-RESTART-1');
      expect(fetched, isNotNull);
      expect(fetched!.imagePath, equals(uploadedUrl));
    });
  });
}
