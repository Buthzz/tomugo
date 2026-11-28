import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';

void main() {
  setUp(() async {
    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    await auth.loginWithEmailPassword(
      email: 'kasir@tomugo.com',
      password: 'password123',
    );
    ProductController().resetDefaultProducts();
    PosController().resetDemoData();
  });

  tearDown(() {
    AuthController().reset();
  });

  testWidgets('Memuat PosCashierPage dan menambahkan produk ke keranjang',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const PosCashierPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verifikasi Header Kasir & Banner Simulasi
    expect(find.text('Kasir Toko (POS)'), findsOneWidget);
    expect(
        find.text(
            'Kasir POS: Transaksi langsung memotong persediaan stok barang toko.'),
        findsOneWidget);

    // Verifikasi Produk Tampil (Minyak Goreng 1 liter)
    expect(find.text('Minyak Goreng 1 liter'), findsOneWidget);

    // Tekan tombol Tambah pada item pertama
    final tambahButton = find.widgetWithText(ElevatedButton, 'Tambah').first;
    await tester.tap(tambahButton);
    await tester.pumpAndSettle();

    // Verifikasi Bar Bawah Keranjang Muncul
    expect(find.text('1 barang di keranjang'), findsOneWidget);
    expect(find.text('Bayar'), findsOneWidget);
  });
}
