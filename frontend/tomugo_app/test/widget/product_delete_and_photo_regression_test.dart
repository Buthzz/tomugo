import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/data/repositories/product_repository_impl.dart';
import 'package:tomugo_app/domain/repositories/product_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/owner/edit_product_page.dart';

class _DelayedProductRepo implements ProductRepository {
  final Completer<ProductModel?> getByIdCompleter = Completer<ProductModel?>();
  ProductModel? lastUpdatedProduct;
  Exception? deleteError;

  @override
  Future<ProductModel> createProduct(ProductModel product,
      {String? token}) async {
    return product;
  }

  @override
  Future<bool> deleteProduct(String id, {String? token}) async {
    if (deleteError != null) throw deleteError!;
    return true;
  }

  @override
  Future<List<ProductModel>> getCatalogProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 100,
  }) async {
    return [];
  }

  @override
  Future<ProductModel?> getProductById(String id, {String? token}) {
    return getByIdCompleter.future;
  }

  @override
  Future<List<ProductModel>> getProducts({
    String? search,
    String? category,
    int page = 1,
    int limit = 150,
    String? token,
  }) async {
    return [];
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product,
      {String? token}) async {
    lastUpdatedProduct = product;
    return product;
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List fileBytes,
    required String filename,
    String? token,
    void Function(double progress)? onProgress,
  }) async {
    return 'https://r2-tomugo.zenx.my.id/products/$filename';
  }

  @override
  Future<List<ProductModel>> getLowStockAlerts({String? token}) async => [];

  @override
  Future<bool> addStock({
    required String productId,
    required int quantity,
    String? notes,
    String? token,
  }) async =>
      true;

  @override
  Future<bool> adjustStock({
    required String productId,
    required int newStock,
    String? reason,
    String? token,
  }) async =>
      true;
}

void main() {
  setUp(() {
    AuthController().reset();
    AuthController().setRepository(MockAuthRepository());
    ProductController().setRepository(_DelayedProductRepo());
    ProductController().resetDefaultProducts();
  });

  tearDown(() {
    AuthController().reset();
    AuthController().setRepository(MockAuthRepository());
    ProductController().setRepository(ProductRepositoryImpl());
    ProductController().resetDefaultProducts();
  });

  test(
    'ProductRepositoryImpl.deleteProduct melempar ClientException 401 agar ProductController auto-refresh token dan retry DELETE',
    () async {
      int deleteAttempts = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/google') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'access_token': 'expired-jwt',
                'refresh_token': 'valid-refresh',
                'user': {
                  'id': 'owner-1',
                  'email': 'owner@tomugo.com',
                  'name': 'Pemilik',
                  'role': 'pemilik',
                  'is_active': true,
                },
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/refresh') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'access_token': 'fresh-jwt',
                'refresh_token': 'valid-refresh',
              },
            }),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path.startsWith('/api/v1/products/')) {
          deleteAttempts++;
          if (request.headers['Authorization'] == 'Bearer expired-jwt') {
            return http.Response(
              jsonEncode({'success': false, 'message': 'token kedaluwarsa'}),
              401,
            );
          }
          if (request.headers['Authorization'] == 'Bearer fresh-jwt') {
            return http.Response(
              jsonEncode(
                  {'success': true, 'message': 'produk berhasil dihapus'}),
              200,
            );
          }
        }
        return http.Response('not found', 404);
      });

      final apiClient = HttpApiClient(
        client: mockClient,
        baseUrl: 'https://api-test.tomugo.local',
      );
      final authRepo = AuthRepositoryImpl(
        apiClient: apiClient,
        httpClient: mockClient,
        baseUrl: 'https://api-test.tomugo.local',
      );
      AuthController().setRepository(authRepo);
      await AuthController().signInWithGoogle(emailOrToken: 'owner-token');

      final prodRepo = ProductRepositoryImpl(
        apiClient: apiClient,
        httpClient: mockClient,
        baseUrl: 'https://api-test.tomugo.local',
      );
      ProductController().setRepository(prodRepo);
      final target = ProductController().allProducts.first;

      final deleted = await ProductController().deleteProduct(target.id);
      expect(deleted, isTrue);
      expect(deleteAttempts, equals(2));
      expect(ProductController().getProductById(target.id), isNull);
    },
  );

  test(
    'ProductController.deleteProduct menyimpan errorMessage dan memulihkan item saat server gagal',
    () async {
      AuthController().setCurrentUser(
        const AuthUser(
          id: 'usr-owner-1',
          email: 'owner@tomugo.com',
          name: 'Pemilik',
          role: UserRole.owner,
          isProfileComplete: true,
          token: 'owner-jwt',
        ),
      );

      final repo = _DelayedProductRepo()
        ..deleteError = const ServerException(
          message: 'gagal menghapus produk di server',
          statusCode: 500,
        );
      ProductController().setRepository(repo);
      final target = ProductController().allProducts.first;

      final ok = await ProductController().deleteProduct(target.id);
      expect(ok, isFalse);
      expect(
        ProductController().errorMessage,
        contains('gagal menghapus produk di server'),
      );
      expect(ProductController().getProductById(target.id), isNotNull);
    },
  );

  testWidgets(
    'EditProductPage tidak menimpa perubahan foto pengguna saat refreshProductById selesai belakangan',
    (WidgetTester tester) async {
      AuthController().setCurrentUser(
        const AuthUser(
          id: 'usr-owner-1',
          email: 'owner@tomugo.com',
          name: 'Pemilik',
          role: UserRole.owner,
          isProfileComplete: true,
          token: 'owner-jwt',
        ),
      );

      final delayedRepo = _DelayedProductRepo();
      ProductController().setRepository(delayedRepo);
      final existing = ProductController().getProductById('PRD-006')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: EditProductPage(product: existing),
        ),
      );
      await tester.pump();

      // Pengguna langsung menghapus foto sebelum refreshProductById dari server selesai
      final removeBtn = find.byKey(const ValueKey('btn_remove_product_image'));
      expect(removeBtn, findsOneWidget);
      await tester.ensureVisible(removeBtn);
      await tester.tap(removeBtn);
      await tester.pump();

      expect(find.text('Belum ada foto produk'), findsOneWidget);

      // Sekarang response lambat dari server datang membawa foto lama
      delayedRepo.getByIdCompleter.complete(existing);
      await tester.pumpAndSettle();

      // Pilihan hapus foto pengguna tetap dipertahankan dan tidak tertimpa foto lama
      expect(find.text('Belum ada foto produk'), findsOneWidget);

      final saveBtn = find.text('Simpan perubahan');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(delayedRepo.lastUpdatedProduct, isNotNull);
      expect(delayedRepo.lastUpdatedProduct!.imagePath, isNull);
    },
  );
}
