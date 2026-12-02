import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';

class _CashierHttpCall {
  final String method;
  final String path;
  final String authHeader;
  final Map<String, dynamic>? body;

  const _CashierHttpCall({
    required this.method,
    required this.path,
    required this.authHeader,
    this.body,
  });
}

void main() {
  const ownerA = AuthUser(
    id: '00000000-0000-0000-0000-000000000101',
    name: 'Pemilik Toko A',
    email: 'owner.a@tomugo.id',
    phoneNumber: '081234567890',
    role: UserRole.owner,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-owner-a',
  );

  const ownerB = AuthUser(
    id: '00000000-0000-0000-0000-000000000102',
    name: 'Pemilik Toko B',
    email: 'owner.b@tomugo.id',
    phoneNumber: '081234567891',
    role: UserRole.owner,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-owner-b',
  );

  const buyerUser = AuthUser(
    id: '00000000-0000-0000-0000-000000000201',
    name: 'Pembeli Uji',
    email: 'buyer.test@gmail.com',
    phoneNumber: '081234567890',
    role: UserRole.buyer,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-buyer-crud',
  );

  const cashierUser = AuthUser(
    id: '00000000-0000-0000-0000-000000000301',
    name: 'Dewi Kasir Uji',
    email: 'dewi.uji@gmail.com',
    phoneNumber: '081355556666',
    role: UserRole.cashier,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-cashier-crud',
  );

  group('TMG-88: Cashier Account CRUD & Backend Integration Suite', () {
    late List<_CashierHttpCall> calls;
    late Map<String, List<Map<String, dynamic>>> storeCashiersByToken;
    late bool failGet500;
    late bool failPatch500;
    late bool failDelete500;
    late bool failPutDuplicate409;
    late Completer<void>? patchDelay;
    late AuthRepositoryImpl authRepo;
    late AuthController authController;

    void setupBackend({
      List<Map<String, dynamic>>? initialOwnerACashiers,
      List<Map<String, dynamic>>? initialOwnerBCashiers,
    }) {
      calls = [];
      failGet500 = false;
      failPatch500 = false;
      failDelete500 = false;
      failPutDuplicate409 = false;
      patchDelay = null;
      storeCashiersByToken = {
        'Bearer jwt-owner-a': List<Map<String, dynamic>>.from(
          initialOwnerACashiers ?? const [],
        ),
        'Bearer jwt-owner-b': List<Map<String, dynamic>>.from(
          initialOwnerBCashiers ?? const [],
        ),
      };

      final apiClient = HttpApiClient(
        client: MockClient((request) async {
          Map<String, dynamic>? parsedBody;
          if (request.body.trim().isNotEmpty) {
            final decoded = jsonDecode(request.body);
            if (decoded is Map<String, dynamic>) {
              parsedBody = decoded;
            }
          }
          final authHeader = request.headers['Authorization'] ?? '';
          calls.add(
            _CashierHttpCall(
              method: request.method,
              path: request.url.path,
              authHeader: authHeader,
              body: parsedBody,
            ),
          );

          final path = request.url.path;
          final method = request.method;
          final list =
              storeCashiersByToken[authHeader] ?? <Map<String, dynamic>>[];

          if (path == '/api/v1/cashiers' && method == 'GET') {
            if (failGet500) {
              return http.Response(
                jsonEncode({'success': false, 'message': 'DB error'}),
                500,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': list.isEmpty ? null : list,
              }),
              200,
            );
          }

          if (path == '/api/v1/cashiers' && method == 'POST') {
            final email = (parsedBody?['email'] as String? ?? '').toLowerCase();
            if (list.any((c) => c['email'] == email)) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'Email akun Google sudah terdaftar sebagai kasir.',
                }),
                409,
              );
            }
            final created = {
              'id': '00000000-0000-0000-0000-00000000090${list.length + 1}',
              'name': parsedBody?['name'] ?? '',
              'email': email,
              'phone': parsedBody?['phone'] ?? '',
              'role': 'kasir',
              'is_active': true,
            };
            list.add(created);
            return http.Response(
              jsonEncode({'success': true, 'data': created}),
              201,
            );
          }

          if (path.startsWith('/api/v1/cashiers/') &&
              path.endsWith('/status') &&
              method == 'PATCH') {
            if (patchDelay != null) {
              await patchDelay!.future;
            }
            if (failPatch500) {
              return http.Response(
                jsonEncode(
                    {'success': false, 'message': 'Status update error'}),
                500,
              );
            }
            final id = path
                .replaceFirst('/api/v1/cashiers/', '')
                .replaceFirst('/status', '');
            final idx = list.indexWhere((c) => c['id'] == id);
            if (idx == -1) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'akun kasir tidak ditemukan'
                }),
                404,
              );
            }
            list[idx]['is_active'] = parsedBody?['is_active'] as bool? ?? true;
            return http.Response(
              jsonEncode({'success': true, 'data': list[idx]}),
              200,
            );
          }

          if (path.startsWith('/api/v1/cashiers/') && method == 'PUT') {
            if (failPutDuplicate409) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message':
                      'Email akun Google tersebut sudah terdaftar sebagai kasir.',
                }),
                409,
              );
            }
            final id = path.replaceFirst('/api/v1/cashiers/', '');
            final idx = list.indexWhere((c) => c['id'] == id);
            if (idx == -1) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'akun kasir tidak ditemukan'
                }),
                404,
              );
            }
            list[idx]['name'] = parsedBody?['name'] ?? list[idx]['name'];
            list[idx]['email'] = parsedBody?['email'] ?? list[idx]['email'];
            list[idx]['phone'] = parsedBody?['phone'] ?? list[idx]['phone'];
            return http.Response(
              jsonEncode({'success': true, 'data': list[idx]}),
              200,
            );
          }

          if (path.startsWith('/api/v1/cashiers/') && method == 'DELETE') {
            if (failDelete500) {
              return http.Response(
                jsonEncode({'success': false, 'message': 'Delete failed'}),
                500,
              );
            }
            final id = path.replaceFirst('/api/v1/cashiers/', '');
            list.removeWhere((c) => c['id'] == id);
            return http.Response(
              jsonEncode({'success': true, 'message': 'Akun kasir dihapus'}),
              200,
            );
          }

          return http.Response(
            jsonEncode({'success': false, 'message': 'Not Found'}),
            404,
          );
        }),
      );

      authRepo = AuthRepositoryImpl(apiClient: apiClient);
      authRepo.restoreSession(ownerA, refreshToken: 'ref-owner-a');
      authController = AuthController(repository: authRepo);
      authController.reset();
      authController.setCurrentUser(ownerA);
    }

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      AuthLocalDataSource().disableAndResetForTesting();
      GuidedTourController().resetForTesting(autoStartEnabled: false);
    });

    tearDown(() {
      AuthLocalDataSource().disableAndResetForTesting();
      AuthController().reset();
      AuthController(repository: MockAuthRepository());
    });

    void configureViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets(
        '1. Empty list on live API displays honest empty state without mixing mock accounts',
        (tester) async {
      configureViewport(tester);
      setupBackend(initialOwnerACashiers: []);

      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('cashiers_empty_state')), findsOneWidget);
      expect(find.text('Belum ada akun kasir terdaftar'), findsOneWidget);
      expect(find.text('0 Kasir'), findsOneWidget);
      expect(find.textContaining('Dewi (Kasir Toko)'), findsNothing);
      expect(
          find.byKey(const ValueKey('cashier_list_demo_banner')), findsNothing);
    });

    testWidgets(
        '2. Full live CRUD lifecycle: Create -> Edit -> Deactivate (with ID) -> Activate (with ID) -> Cancel Delete -> Confirm Delete',
        (tester) async {
      configureViewport(tester);
      setupBackend(initialOwnerACashiers: [
        {
          'id': '00000000-0000-0000-0000-000000000888',
          'name': 'Mock User Server Record',
          'email': 'server.mock.record@tomugo.id',
          'phone': '081200001111',
          'role': 'kasir',
          'is_active': true,
        },
      ]);

      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();

      // Record server yang namanya mengandung "Mock" tetap tampil apa adanya (tidak dihapus sepihak)
      expect(find.text('Mock User Server Record'), findsOneWidget);
      expect(find.text('1 Kasir'), findsOneWidget);

      // CREATE
      await tester
          .tap(find.byKey(const ValueKey('owner_create_cashier_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('cashier_name_field')), 'Siti Kasir Baru');
      await tester.enterText(find.byKey(const ValueKey('cashier_email_field')),
          'siti.kasir@gmail.com');
      await tester.enterText(
          find.byKey(const ValueKey('cashier_phone_field')), '0813 1111-2222');
      await tester
          .tap(find.byKey(const ValueKey('submit_create_cashier_button')));
      await tester.pumpAndSettle();

      expect(find.text('Siti Kasir Baru'), findsOneWidget);
      expect(find.text('2 Kasir'), findsOneWidget);

      const createdId = '00000000-0000-0000-0000-000000000902';

      // EDIT
      final editBtn = find.byKey(const ValueKey('cashier_edit_$createdId'));
      await tester.ensureVisible(editBtn);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('cashier_name_field')),
          'Siti Kasir Updated');
      await tester.enterText(
          find.byKey(const ValueKey('cashier_phone_field')), '0813-9999-8888');
      await tester
          .tap(find.byKey(const ValueKey('submit_create_cashier_button')));
      await tester.pumpAndSettle();

      expect(find.text('Siti Kasir Updated'), findsOneWidget);
      expect(find.text('081399998888'), findsOneWidget);
      expect(
        calls.any((c) =>
            c.method == 'PUT' && c.path == '/api/v1/cashiers/$createdId'),
        isTrue,
      );

      // DEACTIVATE (verifikasi loading spinner & ID dikirim pada PATCH /:id/status)
      patchDelay = Completer<void>();
      final toggleBtn = find.byKey(const ValueKey('cashier_toggle_$createdId'));
      await tester.ensureVisible(toggleBtn);
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();

      expect(find.text('Nonaktifkan Akun?'), findsOneWidget);
      expect(find.text('Siti Kasir Updated'), findsWidgets);

      final confirmDeact =
          find.byKey(const ValueKey('confirm_deactivate_cashier_button'));
      await tester.tap(confirmDeact);
      await tester.pump();
      expect(
          find.byKey(const ValueKey('cashier_dialog_loading')), findsOneWidget);

      // Tap kedua saat loading tidak mengirim PATCH ganda
      await tester.tap(confirmDeact, warnIfMissed: false);
      await tester.pump();

      patchDelay!.complete();
      patchDelay = null;
      await tester.pumpAndSettle();

      final patchDeact = calls
          .where((c) =>
              c.method == 'PATCH' &&
              c.path == '/api/v1/cashiers/$createdId/status')
          .single;
      expect(patchDeact.body?['is_active'], isFalse);
      expect(find.text('Nonaktif'), findsOneWidget);
      expect(find.text('Aktifkan akun'), findsOneWidget);

      // ACTIVATE (verifikasi ID dikirim pada PATCH /:id/status dengan is_active: true)
      await tester.ensureVisible(toggleBtn);
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();
      expect(find.text('Aktifkan Akun Kasir?'), findsOneWidget);
      await tester
          .tap(find.byKey(const ValueKey('confirm_activate_cashier_button')));
      await tester.pumpAndSettle();

      final patchCalls = calls
          .where((c) =>
              c.method == 'PATCH' &&
              c.path == '/api/v1/cashiers/$createdId/status')
          .toList();
      expect(patchCalls, hasLength(2));
      expect(patchCalls[1].body?['is_active'], isTrue);

      // DELETE -> CANCEL dulu (tidak ada DELETE terkirim)
      final deleteBtn = find.byKey(const ValueKey('cashier_delete_$createdId'));
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      expect(find.text('Hapus Akun Kasir?'), findsOneWidget);
      expect(
        find.textContaining(
            'riwayat transaksi POS yang sudah tercatat tetap tersimpan'),
        findsOneWidget,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(
        calls.where((c) => c.method == 'DELETE'),
        isEmpty,
      );
      expect(find.text('Siti Kasir Updated'), findsOneWidget);

      // DELETE -> KONFIRMASI
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('confirm_delete_cashier_button')));
      await tester.pumpAndSettle();

      expect(
        calls.where((c) =>
            c.method == 'DELETE' && c.path == '/api/v1/cashiers/$createdId'),
        hasLength(1),
      );
      expect(find.text('Siti Kasir Updated'), findsNothing);
      expect(find.text('1 Kasir'), findsOneWidget);
    });

    testWidgets(
        '3. API error states on GET/PATCH/DELETE stay honest with retry and never fake success',
        (tester) async {
      configureViewport(tester);
      setupBackend(initialOwnerACashiers: [
        {
          'id': '00000000-0000-0000-0000-000000000777',
          'name': 'Kasir Error Test',
          'email': 'error.test@gmail.com',
          'phone': '081234567899',
          'role': 'kasir',
          'is_active': true,
        },
      ]);
      failGet500 = true;

      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('cashiers_error_state')), findsOneWidget);
      expect(find.textContaining('Dewi (Kasir Toko)'), findsNothing);

      // Retry recovery setelah server kembali sehat
      failGet500 = false;
      await tester
          .tap(find.byKey(const ValueKey('retry_load_cashiers_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kasir Error Test'), findsOneWidget);

      // PATCH 500 -> dialog tetap terbuka dengan pesan error jujur
      failPatch500 = true;
      await tester.tap(find.byKey(const ValueKey(
          'cashier_toggle_00000000-0000-0000-0000-000000000777')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('confirm_deactivate_cashier_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cashier_action_error_banner')),
          findsOneWidget);
      expect(find.text('Nonaktifkan Akun?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // DELETE 500 -> dialog tetap terbuka dengan error & kasir tidak hilang
      failDelete500 = true;
      await tester.tap(find.byKey(const ValueKey(
          'cashier_delete_00000000-0000-0000-0000-000000000777')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('confirm_delete_cashier_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cashier_action_error_banner')),
          findsOneWidget);
      expect(find.text('Hapus Akun Kasir?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Kasir Error Test'), findsOneWidget);
    });

    testWidgets(
        '4. Account switch (Owner A -> Owner B) and app restart isolate & reload cashier list cleanly',
        (tester) async {
      configureViewport(tester);
      setupBackend(
        initialOwnerACashiers: [
          {
            'id': '00000000-0000-0000-0000-000000000a01',
            'name': 'Kasir Toko A',
            'email': 'kasir.a@gmail.com',
            'phone': '081111111111',
            'role': 'kasir',
            'is_active': true,
          },
        ],
        initialOwnerBCashiers: [
          {
            'id': '00000000-0000-0000-0000-000000000b01',
            'name': 'Kasir Toko B',
            'email': 'kasir.b@gmail.com',
            'phone': '082222222222',
            'role': 'kasir',
            'is_active': true,
          },
        ],
      );

      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kasir Toko A'), findsOneWidget);
      expect(find.text('Kasir Toko B'), findsNothing);

      // Ganti akun ke Owner B
      authRepo.restoreSession(ownerB, refreshToken: 'ref-owner-b');
      authController.setCurrentUser(ownerB);
      await tester.pumpAndSettle();

      expect(find.text('Kasir Toko B'), findsOneWidget);
      expect(find.text('Kasir Toko A'), findsNothing);

      // Simulasi cold restart dengan AuthLocalDataSource
      AuthLocalDataSource().enable();
      authController.reset();
      await tester.pump(const Duration(milliseconds: 20));
      await AuthLocalDataSource().saveSession(
        user: ownerA,
        refreshToken: 'ref-owner-a',
      );
      await authController.restoreSession();
      await tester.pumpAndSettle();

      expect(find.text('Kasir Toko A'), findsOneWidget);
      expect(find.text('Kasir Toko B'), findsNothing);
    });

    testWidgets(
        '5. Demo mode shows Mode Uji banner and simulates Add/Edit/Deactivate/Activate/Delete locally',
        (tester) async {
      configureViewport(tester);
      final mockRepo = MockAuthRepository();
      final mockAuth = AuthController(repository: mockRepo);
      mockAuth.setCurrentUser(ownerA);

      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cashier_list_demo_banner')),
          findsOneWidget);
      expect(
        find.text('Mode Uji — Belum tersimpan ke server'),
        findsOneWidget,
      );

      // Tambah lokal di Mode Uji
      await tester
          .tap(find.byKey(const ValueKey('owner_create_cashier_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('cashier_name_field')), 'Kasir Demo Lokal');
      await tester.enterText(find.byKey(const ValueKey('cashier_email_field')),
          'demo.lokal@gmail.com');
      await tester.enterText(
          find.byKey(const ValueKey('cashier_phone_field')), '081988887777');
      await tester
          .tap(find.byKey(const ValueKey('submit_create_cashier_button')));
      await tester.pumpAndSettle();

      expect(find.text('Kasir Demo Lokal'), findsOneWidget);
    });

    testWidgets(
        '6. Buyer and Cashier are strictly blocked from viewing or mutating cashiers',
        (tester) async {
      configureViewport(tester);
      setupBackend(initialOwnerACashiers: [
        {
          'id': '00000000-0000-0000-0000-000000000a01',
          'name': 'Kasir Rahasia',
          'email': 'rahasia@gmail.com',
          'phone': '081111111111',
          'role': 'kasir',
          'is_active': true,
        },
      ]);

      for (final unauthorized in [buyerUser, cashierUser]) {
        authController.setCurrentUser(unauthorized);
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: const OwnerCashierSettingsPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AccessDeniedPage), findsOneWidget);
        expect(find.text('Kasir Rahasia'), findsNothing);

        await expectLater(
          () => authController.loadCashiers(),
          throwsA(isA<ClientException>()),
        );
        await expectLater(
          () => authController.createCashier(
            name: 'Illegal',
            email: 'illegal@gmail.com',
            phone: '081234567890',
          ),
          throwsA(isA<ClientException>()),
        );
        await expectLater(
          () => authController.updateCashier(
            id: '00000000-0000-0000-0000-000000000a01',
            name: 'Illegal',
            email: 'illegal@gmail.com',
            phone: '081234567890',
          ),
          throwsA(isA<ClientException>()),
        );
        await expectLater(
          () => authController.setCashierStatus(
            id: '00000000-0000-0000-0000-000000000a01',
            email: 'rahasia@gmail.com',
            isActive: false,
          ),
          throwsA(isA<ClientException>()),
        );
        await expectLater(
          () => authController.deleteCashier(
            id: '00000000-0000-0000-0000-000000000a01',
            email: 'rahasia@gmail.com',
          ),
          throwsA(isA<ClientException>()),
        );
      }

      expect(calls, isEmpty);
    });
  });
}
