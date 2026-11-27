import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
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
      'OwnerCashierSettingsPage menampilkan daftar kasir dan dialog konfirmasi nonaktifkan',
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

    // 1. Memeriksa elemen utama
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Kelola akun kasir toko Anda'), findsOneWidget);
    expect(find.text('+ Buat akun'), findsOneWidget);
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
      'OwnerCashierSettingsPage membuka lembar buat akun kasir saat tombol + Buat akun ditekan',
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

    // Klik tombol + Buat akun
    final addBtn = find.text('+ Buat akun');
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    // Memeriksa formulir pembuatan akun kasir
    expect(find.text('Nama lengkap kasir'), findsOneWidget);
    expect(find.text('Alamat Email Login'), findsOneWidget);
    expect(find.text('Kata sandi sementara'), findsOneWidget);
    expect(
        find.text(
            'Akun kasir hanya memiliki akses ke Point of Sale (POS) & katalog tanpa informasi harga beli/modal.'),
        findsOneWidget);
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
}
