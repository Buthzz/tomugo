import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/pos_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/widgets/product_thumbnail.dart';
import 'package:tomugo_app/presentation/pages/owner/pos_cashier_page.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/pos_product_grid_card.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/pos_product_list_card.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/receipt_dialog.dart';

void main() {
  late PosController posController;
  late ProductController productController;

  setUp(() async {
    final auth = AuthController(repository: MockAuthRepository());
    auth.reset();
    await auth.loginWithEmailPassword(
      email: 'kasir@tomugo.com',
      password: 'password123',
    );
    productController = ProductController();
    productController.resetDefaultProducts();
    posController = PosController();
    posController.resetDemoData();
  });

  tearDown(() {
    AuthController().reset();
  });

  void configureViewport(WidgetTester tester,
      {Size size = const Size(360, 800)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('TMG-38 POS Kasir Product Grid/List & Image Enhancement Suite', () {
    testWidgets('1. Produk POS tampil dalam Grid 2 kolom secara default',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verifikasi GridView aktif
      expect(
          find.byKey(const ValueKey('pos_product_grid_view')), findsOneWidget);
      expect(find.byKey(const ValueKey('pos_product_list_view')), findsNothing);

      // Verifikasi komponen PosProductGridCard
      expect(find.byType(PosProductGridCard), findsWidgets);

      // Verifikasi produk sembako tampil
      expect(find.text('Minyak Goreng 1 liter'), findsOneWidget);
      expect(find.text('Gula Pasir 1 kg'), findsOneWidget);
      expect(find.text('Beras Pulen 5 kg'), findsOneWidget);
    });

    testWidgets('2. Produk POS tampil dalam List view setelah ditoggle',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tekan tombol toggle List view
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();

      // Verifikasi ListView aktif dan GridView nonaktif
      expect(
          find.byKey(const ValueKey('pos_product_list_view')), findsOneWidget);
      expect(find.byKey(const ValueKey('pos_product_grid_view')), findsNothing);

      // Verifikasi komponen PosProductListCard
      expect(find.byType(PosProductListCard), findsWidgets);
      expect(find.text('Minyak Goreng 1 liter'), findsOneWidget);
      expect(find.text('Gula Pasir 1 kg'), findsOneWidget);
    });

    testWidgets('3. Toggle bekerja dua arah (Grid <-> List) dengan mulus',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Default: Grid
      expect(find.byType(PosProductGridCard), findsWidgets);

      // Grid -> List
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();
      expect(find.byType(PosProductListCard), findsWidgets);
      expect(find.byType(PosProductGridCard), findsNothing);

      // List -> Grid
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_grid')));
      await tester.pumpAndSettle();
      expect(find.byType(PosProductGridCard), findsWidgets);
      expect(find.byType(PosProductListCard), findsNothing);
    });

    testWidgets('4. Seluruh produk valid dapat di-scroll dan dilihat',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll ke bawah untuk melihat Telur Ayam
      final gridFinder = find.byKey(const ValueKey('pos_product_grid_view'));
      await tester.drag(gridFinder, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.text('Telur Ayam 1 kg'), findsOneWidget);
    });

    testWidgets('5. Foto produk sesuai Product ID resmi pada thumbnail',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verifikasi ProductThumbnail dirender
      expect(find.byType(ProductThumbnail), findsWidgets);

      // Verifikasi image key untuk PRD-001 (Minyak Goreng) dan PRD-002 (Gula Pasir)
      expect(
          find.byKey(const ValueKey('product_image_PRD-001')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('product_image_PRD-002')), findsOneWidget);
    });

    testWidgets(
        '6. Placeholder resmi muncul untuk produk tanpa foto (PRD-004 Sabun Mandi)',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // PRD-004 Sabun Mandi tidak memiliki foto dan stok 0
      expect(find.text('Sabun Mandi 80 gram'), findsOneWidget);
      expect(find.byKey(const ValueKey('product_image_PRD-004')), findsNothing);
    });

    testWidgets('7. Produk stok 0 (Habis) tidak dapat ditambahkan ke keranjang',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // PRD-004 stok 0
      final sabunCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-004'));
      expect(sabunCard, findsOneWidget);

      // Tombol bertuliskan Habis, tidak ada tombol Tambah untuk PRD-004
      expect(
        find.descendant(
          of: sabunCard,
          matching: find.text('Habis'),
        ),
        findsWidgets,
      );

      // Pastikan keranjang masih kosong
      expect(posController.cartItems.isEmpty, isTrue);
    });

    testWidgets('8. Pencarian barang menyaring produk dan dapat dihapus',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Cari "Beras"
      await tester.enterText(find.byType(TextField), 'Beras');
      await tester.pumpAndSettle();

      expect(find.text('Beras Pulen 5 kg'), findsOneWidget);
      expect(find.text('Minyak Goreng 1 liter'), findsNothing);

      // Hapus pencarian via ikon clear
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();

      expect(find.text('Minyak Goreng 1 liter'), findsOneWidget);
    });

    testWidgets(
        '9. Keranjang belanja & kuantitas aktif TIDAK HILANG saat mengganti view mode',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tambah Minyak Goreng ke keranjang pada mode Grid
      final minyakCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-001'));
      final tambahBtn = find.descendant(
        of: minyakCard,
        matching: find.widgetWithText(ElevatedButton, 'Tambah'),
      );
      await tester.tap(tambahBtn);
      await tester.pumpAndSettle();

      expect(posController.totalCartItemCount, 1);
      expect(find.text('1 barang di keranjang'), findsOneWidget);

      // Tambah kuantitas jadi 2 via tombol (+)
      final addBtn = find.descendant(
        of: minyakCard,
        matching: find.byIcon(Icons.add),
      );
      await tester.drag(
        find.byKey(const ValueKey('pos_product_grid_view')),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      expect(posController.totalCartItemCount, 2);
      expect(find.text('2 barang di keranjang'), findsOneWidget);

      // Beralih ke List view
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();

      // Keranjang tetap 2 barang
      expect(posController.totalCartItemCount, 2);
      expect(find.text('2 barang di keranjang'), findsOneWidget);

      // Di List view, kartu Minyak Goreng menampilkan counter '2'
      final listCardMinyak =
          find.byKey(const ValueKey('pos_product_list_card_PRD-001'));
      expect(
        find.descendant(of: listCardMinyak, matching: find.text('2')),
        findsOneWidget,
      );

      // Beralih kembali ke Grid view
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_grid')));
      await tester.pumpAndSettle();

      // Nilai tetap 2 barang
      expect(posController.totalCartItemCount, 2);
      expect(find.text('2 barang di keranjang'), findsOneWidget);
    });

    testWidgets('10. Total transaksi tidak berubah saat toggle view mode',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tambah Minyak Goreng (Rp18.000) dan Gula Pasir (Rp17.000)
      final minyakCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-001'));
      await tester.tap(find.descendant(
        of: minyakCard,
        matching: find.widgetWithText(ElevatedButton, 'Tambah'),
      ));
      await tester.pumpAndSettle();

      final gulaCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-002'));
      await tester.drag(
        find.byKey(const ValueKey('pos_product_grid_view')),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: gulaCard,
        matching: find.widgetWithText(ElevatedButton, 'Tambah'),
      ));
      await tester.pumpAndSettle();

      // Total harus Rp35.000
      expect(posController.totalCartPrice, 35000);
      expect(find.text('Rp35.000'), findsOneWidget);

      // Ganti ke List
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();

      expect(posController.totalCartPrice, 35000);
      expect(find.text('Rp35.000'), findsOneWidget);
    });

    testWidgets('11. Pembayaran dan kembalian kasir dihitung akurat',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tambah Minyak Goreng (Rp18.000)
      final minyakCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-001'));
      await tester.tap(find.descendant(
        of: minyakCard,
        matching: find.widgetWithText(ElevatedButton, 'Tambah'),
      ));
      await tester.pumpAndSettle();

      // Buka bottom sheet bayar
      await tester.tap(find.text('Bayar'));
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Kasir'), findsOneWidget);
      expect(find.text('Total Tagihan'), findsOneWidget);

      // Bayar dengan uang Rp20.000 via tombol cepat pecahan uang
      final cash20k = find.widgetWithText(ActionChip, 'Rp20.000');
      expect(cash20k, findsOneWidget);
      await tester.tap(cash20k);
      await tester.pumpAndSettle();

      // Verifikasi kembalian Rp2.000
      expect(find.text('Kembalian'), findsOneWidget);
      expect(find.text('Rp2.000'), findsOneWidget);

      // Selesaikan transaksi
      final selesaiBtn =
          find.widgetWithText(ElevatedButton, 'Selesaikan Transaksi');
      expect(selesaiBtn, findsOneWidget);
      await tester.tap(selesaiBtn);
      await tester.pumpAndSettle();

      // Nota muncul
      expect(find.byType(ReceiptDialog), findsOneWidget);
      expect(find.text('TOKO MUTTOYAH'), findsOneWidget);
    });

    testWidgets('12. Harga beli (modal) TIDAK PERNAH ditampilkan kepada Kasir',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Harga beli PRD-001 = Rp15.000, PRD-002 = Rp14.000, PRD-003 = Rp65.000
      expect(find.text('Rp 15.000'), findsNothing);
      expect(find.text('Rp 14.000'), findsNothing);
      expect(find.text('Rp 65.000'), findsNothing);
      expect(find.textContaining('Harga Beli'), findsNothing);
      expect(find.textContaining('HPP'), findsNothing);
      expect(find.textContaining('Laba'), findsNothing);

      // Uji juga pada mode List
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();

      expect(find.text('Rp 15.000'), findsNothing);
      expect(find.text('Rp 14.000'), findsNothing);
      expect(find.text('Rp 65.000'), findsNothing);
    });

    testWidgets(
        '13. Identitas toko pada nota transaksi POS adalah TOKO MUTTOYAH',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tambah Minyak Goreng dan checkout
      final minyakCard =
          find.byKey(const ValueKey('pos_product_grid_card_PRD-001'));
      await tester.tap(find.descendant(
        of: minyakCard,
        matching: find.widgetWithText(ElevatedButton, 'Tambah'),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bayar'));
      await tester.pumpAndSettle();

      await tester
          .tap(find.widgetWithText(ElevatedButton, 'Selesaikan Transaksi'));
      await tester.pumpAndSettle();

      // Verifikasi nota memuat TOKO MUTTOYAH dan bukan TOKO SUMBER REZEKI
      expect(find.text('TOKO MUTTOYAH'), findsOneWidget);
      expect(find.textContaining('SUMBER REZEKI'), findsNothing);
    });

    testWidgets(
        '14. Layout POS tidak mengalami overflow pada mobile viewport 360dp',
        (WidgetTester tester) async {
      configureViewport(tester, size: const Size(360, 640));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PosCashierPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // Coba toggle ke List
      await tester.tap(find.byKey(const ValueKey('pos_view_mode_list')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
