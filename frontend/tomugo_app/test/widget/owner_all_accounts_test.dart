import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';

void main() {
  late AuthController authController;

  setUp(() async {
    authController = AuthController(repository: MockAuthRepository());
    authController.reset();
    await authController.loginWithEmailPassword(
      email: 'owner@tomugo.com',
      password: 'password123',
    );
  });

  tearDown(() {
    AuthController().reset();
  });

  testWidgets(
      'Tab Semua akun menampilkan seluruh akun terdaftar, mendukung filter/pencarian, dan mengubah role pembeli menjadi kasir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(initialTab: 2),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Semua Akun Terdaftar'), findsOneWidget);
    expect(find.byKey(const ValueKey('account_card_usr-owner-001')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('account_card_usr-buyer-001')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('account_card_usr-cashier-001')),
        findsOneWidget);

    // Filter khusus Pembeli
    await tester.tap(find.byKey(const ValueKey('role_filter_buyer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account_card_usr-buyer-001')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey('account_card_usr-owner-001')), findsNothing);

    // Kembali ke Semua lalu cari rina
    await tester.tap(find.byKey(const ValueKey('role_filter_all')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('all_accounts_search_field')),
      'rina',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account_card_usr-buyer-001')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey('account_card_usr-link-001')), findsNothing);

    // Ubah role Rina Pembeli -> Kasir
    await tester
        .tap(find.byKey(const ValueKey('edit_account_role_usr-buyer-001')));
    await tester.pumpAndSettle();
    expect(find.text('Atur Role & Status Akun'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('role_option_cashier')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save_account_role_button')));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('berhasil diubah menjadi Kasir'), findsOneWidget);
    final updatedAll = authController.cachedAllUsers;
    final rina = updatedAll.firstWhere((u) => u.id == 'usr-buyer-001');
    expect(rina.role, UserRole.cashier);
  });

  testWidgets(
      'Owner dicegah menurunkan peran atau menonaktifkan akunnya sendiri di UI',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(initialTab: 2),
      ),
    );
    await tester.pumpAndSettle();

    await tester
        .tap(find.byKey(const ValueKey('edit_account_role_usr-owner-001')));
    await tester.pumpAndSettle();

    expect(
      find.text(
          'Akun Pemilik yang sedang login tidak dapat diturunkan perannya atau dinonaktifkan.'),
      findsOneWidget,
    );

    // Tap opsi Kasir & Switch tidak mengubah role self
    await tester.tap(find.byKey(const ValueKey('role_option_cashier')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save_account_role_button')));
    await tester.pumpAndSettle();

    final selfAfter = authController.cachedAllUsers
        .firstWhere((u) => u.id == 'usr-owner-001');
    expect(selfAfter.role, UserRole.owner);
    expect(selfAfter.isActive, isTrue);
  });
}
