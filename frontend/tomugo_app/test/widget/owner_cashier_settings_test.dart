import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/pages/auth/access_denied_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_cashier_settings_page.dart';

void main() {
  setUp(() async {
    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    await auth.loginWithEmailPassword(
      email: 'owner@tomugo.com',
      password: 'password123',
    );
  });

  tearDown(() {
    AuthController().reset();
  });

  testWidgets(
      'OwnerCashierSettingsPage menampilkan tombol Buat akun dengan satu ikon plus sejajar vertikal & daftar kasir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Memeriksa elemen utama & anti duplikasi ikon plus
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Kelola akun kasir toko Anda'), findsOneWidget);

    final createButton =
        find.byKey(const ValueKey('owner_create_cashier_button'));
    expect(createButton, findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
    expect(find.text('+ Buat akun'), findsNothing);
    expect(find.textContaining('+ +'), findsNothing);

    final addIconInButton = find.descendant(
      of: createButton,
      matching: find.byIcon(Icons.add),
    );
    final labelInButton = find.descendant(
      of: createButton,
      matching: find.text('Buat akun'),
    );
    expect(addIconInButton, findsOneWidget);
    expect(labelInButton, findsOneWidget);

    // Ikon plus dan teks "Buat akun" harus sejajar secara vertikal
    final iconCenterY = tester.getCenter(addIconInButton).dy;
    final labelCenterY = tester.getCenter(labelInButton).dy;
    expect((iconCenterY - labelCenterY).abs(), lessThanOrEqualTo(2.0));

    expect(find.text('Dewi (Kasir Toko)'), findsOneWidget);
    expect(find.text('Budi (Kasir Nonaktif)'), findsOneWidget);

    // 2. Klik tombol "Nonaktifkan akun" pada kasir aktif (Dewi)
    final deactivateBtn =
        find.widgetWithText(ElevatedButton, 'Nonaktifkan akun');
    expect(deactivateBtn, findsOneWidget);

    await tester.ensureVisible(deactivateBtn);
    await tester.tap(deactivateBtn);
    await tester.pumpAndSettle();

    // 3. Dialog konfirmasi muncul (Phase 5)
    expect(find.text('Nonaktifkan Akun?'), findsOneWidget);
    expect(find.text('Anda akan menonaktifkan akun kasir:'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);

    // 4. Klik Batal
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Dialog tertutup dan status Dewi tetap aktif
    expect(find.text('Nonaktifkan Akun?'), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Nonaktifkan akun'),
        findsOneWidget);
  });

  testWidgets(
      'OwnerCashierSettingsPage membuka lembar buat akun kasir saat tombol Buat akun ditekan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Klik tombol Buat akun
    final addBtn = find.byKey(const ValueKey('owner_create_cashier_button'));
    expect(addBtn, findsOneWidget);
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    // Memeriksa formulir pembuatan akun kasir Google-only terbuka tanpa kolom kata sandi
    expect(find.text('Nama lengkap kasir'), findsOneWidget);
    expect(find.text('Email akun Google'), findsOneWidget);
    expect(
      find.text(
        'Kasir akan masuk menggunakan akun Google yang didaftarkan oleh pemilik toko.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Kata sandi sementara'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cashier_demo_mode_banner')),
        matching: find.text('Mode Uji — Belum tersimpan ke server'),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Akun kasir hanya memiliki akses ke Point of Sale (POS) & katalog tanpa informasi harga beli/modal.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'OwnerCashierSettingsPage membuka dialog edit kasir saat tombol Edit ditekan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    final editButtons = find.widgetWithText(OutlinedButton, 'Edit');
    expect(editButtons, findsWidgets);

    await tester.ensureVisible(editButtons.first);
    await tester.tap(editButtons.first);
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kasir'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Data Kasir'), findsNothing);
  });

  testWidgets('OwnerCashierSettingsPage membuka dialog hapus akun kasir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCashierSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    final deleteButtons = find.byIcon(Icons.delete_outline_rounded);
    expect(deleteButtons, findsWidgets);

    await tester.ensureVisible(deleteButtons.first);
    await tester.tap(deleteButtons.first);
    await tester.pumpAndSettle();

    expect(find.text('Hapus Akun Kasir?'), findsOneWidget);
    expect(find.text('Hapus Akun'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Akun Kasir?'), findsNothing);
  });

  testWidgets(
      'Tombol Buat akun bebas RenderFlex overflow pada viewport sempit 320px dengan skala teks 1.5x',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.5),
          ),
          child: OwnerCashierSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('owner_create_cashier_button')),
        findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
    expect(find.text('+ Buat akun'), findsNothing);
  });

  testWidgets(
      'RBAC: hanya Pemilik Toko yang berwenang melihat dan menekan tombol Buat akun kasir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final auth = AuthController();
    const unauthorizedUsers = <AuthUser?>[
      null,
      AuthUser(
        id: 'usr-buyer-001',
        email: 'buyer@tomugo.com',
        name: 'Rina Pembeli',
        role: UserRole.buyer,
        isProfileComplete: true,
      ),
      AuthUser(
        id: 'usr-cashier-001',
        email: 'kasir@tomugo.com',
        name: 'Dewi (Kasir Toko)',
        role: UserRole.cashier,
        isProfileComplete: true,
      ),
    ];

    for (final user in unauthorizedUsers) {
      auth.setCurrentUser(user);
      await tester.pumpWidget(
        MaterialApp(
          home: OwnerCashierSettingsPage(
            key: ValueKey('settings_${user?.role.name ?? 'guest'}'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AccessDeniedPage), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_create_cashier_button')),
          findsNothing);
      expect(find.text('Buat akun'), findsNothing);
    }
  });
}
