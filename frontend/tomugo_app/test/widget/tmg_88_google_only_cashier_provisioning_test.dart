import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomugo_app/core/errors/app_exception.dart';
import 'package:tomugo_app/core/network/api_client.dart';
import 'package:tomugo_app/core/utils/cashier_form_validator.dart';
import 'package:tomugo_app/data/datasources/local/auth_local_datasource.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/auth_repository_impl.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';

class _CapturedCashierRequest {
  final String method;
  final String path;
  final Map<String, dynamic>? body;

  const _CapturedCashierRequest({
    required this.method,
    required this.path,
    this.body,
  });
}

void main() {
  const testCandidateCashierEmail = 'hayukkpapalehayukk@gmail.com';
  const ownerUser = AuthUser(
    id: '00000000-0000-0000-0000-000000000001',
    name: 'Muttayah Pemilik',
    email: 'owner@tomugo.id',
    phoneNumber: '081234567890',
    role: UserRole.owner,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-owner-tmg88',
  );
  const existingCashierUser = AuthUser(
    id: '00000000-0000-0000-0000-000000000002',
    name: 'Dewi Kasir',
    email: 'dewi.kasir@gmail.com',
    phoneNumber: '081355556666',
    role: UserRole.cashier,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-cashier-tmg88',
  );
  const buyerUser = AuthUser(
    id: '00000000-0000-0000-0000-000000000003',
    name: 'Budi Pembeli',
    email: 'budi.pembeli@gmail.com',
    phoneNumber: '081234567890',
    role: UserRole.buyer,
    authProvider: AuthProvider.google,
    isProfileComplete: true,
    token: 'jwt-buyer-tmg88',
  );

  group('TMG-88: CashierFormValidator Unit Tests', () {
    test('normalizes phone whitespace and separators accurately', () {
      expect(CashierFormValidator.normalizePhone(' 0810 8177-2005 '),
          equals('081081772005'));
      expect(CashierFormValidator.normalizePhone('+62 813-5555-6666'),
          equals('+6281355556666'));
      expect(CashierFormValidator.normalizePhone('   '), isEmpty);
    });

    test('validates phone empty, short, invalid characters, and valid inputs',
        () {
      expect(CashierFormValidator.validatePhone(''), contains('wajib diisi'));
      expect(
          CashierFormValidator.validatePhone('08123'), contains('minimal 8'));
      expect(CashierFormValidator.validatePhone('abcdefghij'),
          contains('hanya boleh berisi angka'));
      expect(CashierFormValidator.validatePhone('081234567890123456'),
          contains('maksimal 15'));
      expect(CashierFormValidator.validatePhone('081081772005'), isNull);
      expect(CashierFormValidator.validatePhone('0813 5555-6666'), isNull);
      expect(CashierFormValidator.validatePhone('+62 812 3456 7890'), isNull);
    });

    test('validates Google email format, owner guard, and duplicate detection',
        () {
      expect(CashierFormValidator.validateGoogleEmail(''),
          contains('wajib diisi'));
      expect(CashierFormValidator.validateGoogleEmail('invalid-email'),
          contains('tidak valid'));
      expect(
        CashierFormValidator.validateGoogleEmail(
          'owner@tomugo.id',
          ownerEmail: 'owner@tomugo.id',
        ),
        contains('Pemilik Toko'),
      );
      expect(
        CashierFormValidator.validateGoogleEmail(
          'DEWI.KASIR@GMAIL.COM',
          existingEmails: const ['dewi.kasir@gmail.com'],
        ),
        contains('sudah terdaftar'),
      );
      expect(
        CashierFormValidator.validateGoogleEmail(
          testCandidateCashierEmail,
          ownerEmail: 'owner@tomugo.id',
          existingEmails: const ['dewi.kasir@gmail.com'],
        ),
        isNull,
      );
    });
  });

  group('TMG-88: Google-Only Cashier Provisioning UI & API Tests', () {
    late List<_CapturedCashierRequest> capturedRequests;
    late List<Map<String, dynamic>> serverCashiers;
    late String createMode;
    late Completer<void>? createDelay;
    late AuthRepositoryImpl authRepo;
    late AuthController authController;

    void setupLiveOwnerStack({bool emptyInitialCashiers = false}) {
      capturedRequests = [];
      createMode = 'ok';
      createDelay = null;
      serverCashiers = emptyInitialCashiers
          ? []
          : [
              {
                'id': existingCashierUser.id,
                'name': existingCashierUser.name,
                'email': existingCashierUser.email,
                'phone': existingCashierUser.phoneNumber,
                'role': 'kasir',
                'is_active': true,
              },
            ];

      final apiClient = HttpApiClient(
        client: MockClient((request) async {
          Map<String, dynamic>? parsedBody;
          if (request.body.trim().isNotEmpty) {
            final decoded = jsonDecode(request.body);
            if (decoded is Map<String, dynamic>) {
              parsedBody = decoded;
            }
          }
          capturedRequests.add(
            _CapturedCashierRequest(
              method: request.method,
              path: request.url.path,
              body: parsedBody,
            ),
          );

          if (request.url.path == '/api/v1/cashiers' &&
              request.method == 'GET') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': serverCashiers.isEmpty ? null : serverCashiers,
              }),
              200,
            );
          }

          if (request.url.path == '/api/v1/cashiers' &&
              request.method == 'POST') {
            if (createDelay != null) {
              await createDelay!.future;
            }
            if (createMode == 'timeout') {
              throw TimeoutException('Request timed out');
            }
            if (createMode == 'network_error') {
              throw const SocketException('Network unreachable');
            }
            if (createMode == 'server_500') {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'Gagal menyimpan akun kasir di server',
                }),
                500,
              );
            }
            if (createMode == 'duplicate_409') {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message':
                      'Email akun Google tersebut sudah terdaftar sebagai kasir.',
                }),
                409,
              );
            }

            final created = {
              'id': '00000000-0000-0000-0000-000000000099',
              'name': parsedBody?['name'] ?? '',
              'email': parsedBody?['email'] ?? '',
              'phone': parsedBody?['phone'] ?? '',
              'role': 'kasir',
              'is_active': true,
            };
            serverCashiers.add(created);
            return http.Response(
              jsonEncode({'success': true, 'data': created}),
              201,
            );
          }

          return http.Response(
            jsonEncode({'success': false, 'message': 'Not Found'}),
            404,
          );
        }),
      );

      authRepo = AuthRepositoryImpl(apiClient: apiClient);
      authRepo.restoreSession(ownerUser, refreshToken: 'ref-owner-tmg88');
      authController = AuthController(repository: authRepo);
      authController.reset();
      authController.setCurrentUser(ownerUser);
    }

    setUp(() {
      AuthLocalDataSource().disableAndResetForTesting();
      GuidedTourController().resetForTesting(autoStartEnabled: false);
      setupLiveOwnerStack();
    });

    tearDown(() {
      AuthController().reset();
      AuthController(repository: MockAuthRepository());
    });

    Future<void> openCreateCashierSheet(WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();

      final addBtn = find.byKey(const ValueKey('owner_create_cashier_button'));
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();
    }

    testWidgets(
        '1. Google-only form removes password, sends hayukkpapalehayukk@gmail.com without password, and normalizes phone',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await openCreateCashierSheet(tester);

      // Verifikasi label Google-only & tanpa kata sandi maupun badge demo
      expect(find.text('Email akun Google'), findsOneWidget);
      expect(
        find.text(
          'Kasir akan masuk menggunakan akun Google yang didaftarkan oleh pemilik toko.',
        ),
        findsOneWidget,
      );
      expect(find.text('Kata sandi sementara'), findsNothing);
      expect(find.text('Mode Uji — Belum tersimpan ke server'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'Zakamp Kasir',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        '  $testCandidateCashierEmail  ',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '0810 8177-2005',
      );
      await tester.pumpAndSettle();

      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final postCall = capturedRequests
          .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers')
          .single;
      expect(postCall.body?['name'], equals('Zakamp Kasir'));
      expect(postCall.body?['email'], equals(testCandidateCashierEmail));
      expect(postCall.body?['phone'], equals('081081772005'));
      expect(postCall.body?.containsKey('password'), isFalse);

      // Sesi tetap Owner (tidak menganggap kepemilikan Google terverifikasi sepihak)
      expect(authController.currentUser?.email, equals(ownerUser.email));
      expect(authController.userRole, equals(UserRole.owner));
    });

    testWidgets(
        '2. Empty/invalid phone error clears immediately once user types valid phone (081081772005)',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await openCreateCashierSheet(tester);

      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'zakamp',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        testCandidateCashierEmail,
      );

      // Submit saat nomor HP kosong
      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(find.text('Nomor HP wajib diisi.'), findsOneWidget);

      // Ketik nomor HP terlalu pendek -> error minimal 8 digit
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '08123',
      );
      await tester.pumpAndSettle();
      expect(find.text('Nomor HP minimal 8 digit angka.'), findsOneWidget);

      // Perbaiki dengan nomor HP valid seperti pada laporan bug -> error langsung hilang
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '081081772005',
      );
      await tester.pumpAndSettle();
      expect(find.text('Nomor HP wajib diisi.'), findsNothing);
      expect(find.text('Nomor HP minimal 8 digit angka.'), findsNothing);
      expect(find.text('Nomor HP kasir minimal 8 karakter.'), findsNothing);

      // Submit kini berhasil
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(
        capturedRequests
            .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers'),
        hasLength(1),
      );
    });

    testWidgets(
        '3. Invalid email, Owner email, and duplicate cashier email are rejected cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await openCreateCashierSheet(tester);

      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'Kasir Uji',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '081081772005',
      );

      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));

      // Invalid email
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        'email-tidak-valid',
      );
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(
          find.text('Format email akun Google tidak valid.'), findsOneWidget);

      // Duplicate existing cashier email
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        existingCashierUser.email,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Email akun Google tersebut sudah terdaftar sebagai kasir.'),
        findsOneWidget,
      );

      // Owner's own email
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        ownerUser.email,
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Email milik Pemilik Toko tidak dapat didaftarkan sebagai akun kasir.',
        ),
        findsOneWidget,
      );

      expect(
        capturedRequests
            .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers'),
        isEmpty,
      );
    });

    testWidgets(
        '4. Form remains scrollable and usable without overflow when keyboard is open',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      await openCreateCashierSheet(tester);

      final nameField = find.byKey(const ValueKey('cashier_name_field'));
      final emailField = find.byKey(const ValueKey('cashier_email_field'));
      final phoneField = find.byKey(const ValueKey('cashier_phone_field'));
      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Kasir Keyboard');
      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, testCandidateCashierEmail);
      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '081081772005');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        capturedRequests
            .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers'),
        hasLength(1),
      );
    });

    testWidgets(
        '5. Shows loading indicator while submitting and prevents double submit',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      createDelay = Completer<void>();
      await openCreateCashierSheet(tester);

      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'Kasir Loading',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        testCandidateCashierEmail,
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '081081772005',
      );

      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pump();

      expect(
          find.byKey(const ValueKey('create_cashier_loading')), findsOneWidget);

      // Tap kedua saat loading tidak memicu request ganda
      await tester.tap(submitBtn, warnIfMissed: false);
      await tester.pump();

      createDelay!.complete();
      await tester.pumpAndSettle();

      expect(
        capturedRequests
            .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers'),
        hasLength(1),
      );
    });

    testWidgets(
        '6. Handles timeout, API 500, and 409 failure honestly without faking success or closing sheet',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await openCreateCashierSheet(tester);

      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'Kasir Error',
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_email_field')),
        testCandidateCashierEmail,
      );
      await tester.enterText(
        find.byKey(const ValueKey('cashier_phone_field')),
        '081081772005',
      );

      final submitBtn =
          find.byKey(const ValueKey('submit_create_cashier_button'));

      // Timeout
      createMode = 'timeout';
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cashier_form_error_banner')),
          findsOneWidget);
      expect(find.textContaining('habis'), findsOneWidget);

      // Error hilang saat user mengubah input
      await tester.enterText(
        find.byKey(const ValueKey('cashier_name_field')),
        'Kasir Retry',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cashier_form_error_banner')),
          findsNothing);

      // Server 500
      createMode = 'server_500';
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cashier_form_error_banner')),
          findsOneWidget);
      expect(find.textContaining('kendala'), findsOneWidget);

      // Duplicate 409 dari backend
      createMode = 'duplicate_409';
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Email akun Google tersebut sudah terdaftar sebagai kasir.'),
        findsOneWidget,
      );
      expect(find.text('Buat akun kasir'), findsWidgets);
    });

    testWidgets(
        '7. Demo/MockAuthRepository displays "Mode Uji — Belum tersimpan ke server" label',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockAuth = AuthController(repository: MockAuthRepository());
      mockAuth.setCurrentUser(ownerUser);

      await openCreateCashierSheet(tester);

      expect(
        find.byKey(const ValueKey('cashier_demo_mode_banner')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cashier_demo_mode_banner')),
          matching: find.text('Mode Uji — Belum tersimpan ke server'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        '8. Only Owner can authorize cashiers: Buyer, Cashier, and Guest are blocked in UI and controller',
        (tester) async {
      // Buyer ditolak di UI & Controller
      authController.setCurrentUser(buyerUser);
      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccessDeniedPage), findsOneWidget);
      await expectLater(
        () => authController.createCashier(
          name: 'Unauthorized',
          email: testCandidateCashierEmail,
          phone: '081081772005',
        ),
        throwsA(isA<ClientException>()),
      );

      // Kasir ditolak di UI & Controller
      authController.setCurrentUser(existingCashierUser);
      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccessDeniedPage), findsOneWidget);
      await expectLater(
        () => authController.createCashier(
          name: 'Unauthorized Cashier',
          email: testCandidateCashierEmail,
          phone: '081081772005',
        ),
        throwsA(isA<ClientException>()),
      );

      // Guest (belum login) ditolak di UI & Controller live API
      authController.reset();
      await tester.pumpWidget(
        const MaterialApp(home: OwnerCashierSettingsPage()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccessDeniedPage), findsOneWidget);
      await expectLater(
        () => authController.createCashier(
          name: 'Unauthorized Guest',
          email: testCandidateCashierEmail,
          phone: '081081772005',
        ),
        throwsA(isA<ClientException>()),
      );

      // Tidak ada satu pun POST /api/v1/cashiers yang terkirim
      expect(
        capturedRequests
            .where((r) => r.method == 'POST' && r.path == '/api/v1/cashiers'),
        isEmpty,
      );
    });

    test(
        '9. getCashiers handles backend `"data": null` gracefully as empty list',
        () async {
      setupLiveOwnerStack(emptyInitialCashiers: true);
      final list = await authController.loadCashiers();
      expect(list, isEmpty);
    });
  });
}
