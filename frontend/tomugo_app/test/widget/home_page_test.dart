import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/home/home_page.dart';

void main() {
  setUp(() {
    ProductController().resetDefaultProducts();
  });

  Widget buildTestableWidget() {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: const HomePage(),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
      '1. Memuat HomePage dan menampilkan header toko serta katalog produk pembeli (TMG-44)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Verifikasi Header Toko & Badge
    expect(find.text('Toko Muttoyah'), findsOneWidget);
    expect(find.text('Pemilik: Muttoyah'), findsOneWidget);
    expect(find.text('Buka • Info Inventaris'), findsOneWidget);

    // Verifikasi Kolom Pencarian & Kategori
    expect(find.text('Cari minyak, beras, gula, sabun...'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Sembako'), findsOneWidget);
    expect(find.text('Kebersihan'), findsOneWidget);

    // Verifikasi Katalog Produk Tampil dalam Grid
    expect(find.text('Katalog Barang'), findsOneWidget);
    expect(find.text('Minyak Goreng'), findsOneWidget);
    expect(find.text('Gula Pasir'), findsOneWidget);
    expect(find.text('Beras Pulen'), findsOneWidget);
  });

  testWidgets(
      '2. Katalog pembeli menampilkan harga jual resmi dan TIDAK PERNAH membocorkan harga beli HPP (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Verifikasi Harga Jual Resmi Tampil
    expect(find.text('Rp18.000'), findsOneWidget); // Jual Minyak
    expect(find.text('Rp17.000'), findsOneWidget); // Jual Gula
    expect(find.text('Rp72.000'), findsOneWidget); // Jual Beras

    // PRIVASI BISNIS: Harga Beli/Modal (Cost Price / HPP) DILARANG TAMPIL
    expect(find.text('Rp15.000'), findsNothing); // Modal Minyak
    expect(find.text('Rp14.000'), findsNothing); // Modal Gula
    expect(find.text('Rp65.000'), findsNothing); // Modal Beras
    expect(find.text('Rp3.500'), findsNothing); // Modal Sabun
    expect(find.text('Rp24.000'), findsNothing); // Modal Telur
  });

  testWidgets(
      '3. Indikator stok menampilkan status Tersedia, Menipis, dan Habis secara akurat (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Minyak (stok 24): Tersedia
    expect(find.text('Stok: 24'), findsOneWidget);

    // Beras (stok 4): Menipis
    expect(find.text('Sisa 4'), findsOneWidget);

    // Sabun (stok 0): Habis
    expect(find.text('Habis'), findsOneWidget);
  });

  testWidgets(
      '4. Pencarian teks memfilter katalog produk secara real-time dan tombol clear berfungsi (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Ketik "minyak" di kolom pencarian
    final searchField =
        find.widgetWithText(TextField, 'Cari minyak, beras, gula, sabun...');
    await tester.enterText(searchField, 'minyak');
    await tester.pumpAndSettle();

    // Hanya Minyak Goreng yang tampil
    expect(find.text('Minyak Goreng'), findsOneWidget);
    expect(find.text('Gula Pasir'), findsNothing);
    expect(find.text('Beras Pulen'), findsNothing);

    // Tekan tombol Clear Search (Icons.clear_rounded)
    final clearBtn = find.byTooltip('Hapus Pencarian');
    expect(clearBtn, findsOneWidget);
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();

    // Semua produk kembali tampil
    expect(find.text('Minyak Goreng'), findsOneWidget);
    expect(find.text('Gula Pasir'), findsOneWidget);
  });

  testWidgets(
      '5. Filter kategori chip memfilter produk berdasarkan kategori yang dipilih (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Pilih filter "Kebersihan"
    final kebersihanChip = find.widgetWithText(FilterChip, 'Kebersihan');
    await tester.tap(kebersihanChip);
    await tester.pumpAndSettle();

    // Hanya produk Sabun Mandi yang tampil
    expect(find.text('Sabun Mandi'), findsOneWidget);
    expect(find.text('Minyak Goreng'), findsNothing);
    expect(find.text('Beras Pulen'), findsNothing);

    // Kembalikan ke filter "Semua"
    final semuaChip = find.widgetWithText(FilterChip, 'Semua');
    await tester.tap(semuaChip);
    await tester.pumpAndSettle();

    expect(find.text('Minyak Goreng'), findsOneWidget);
    expect(find.text('Sabun Mandi'), findsOneWidget);
  });

  testWidgets(
      '6. Tampilan kosong (empty state) muncul jika pencarian tidak menemukan hasil (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Ketik kata kunci yang tidak ada
    final searchField =
        find.widgetWithText(TextField, 'Cari minyak, beras, gula, sabun...');
    await tester.enterText(searchField, 'laptop gaming');
    await tester.pumpAndSettle();

    // Empty state tampil
    expect(find.text('Barang Tidak Ditemukan'), findsOneWidget);
    expect(
        find.textContaining(
            'Tidak ada barang dengan kata kunci "laptop gaming"'),
        findsOneWidget);

    // Tekan tombol Reset
    final resetBtn =
        find.widgetWithText(OutlinedButton, 'Reset Pencarian & Filter');
    expect(resetBtn, findsOneWidget);
    await tester.ensureVisible(resetBtn);
    await tester.tap(resetBtn);
    await tester.pumpAndSettle();

    // Katalog pulih
    expect(find.text('Minyak Goreng'), findsOneWidget);
  });

  testWidgets(
      '7. Mengetuk kartu produk membuka ProductDetailBottomSheet dengan informasi stok lengkap tanpa alur checkout (PPL-12)',
      (WidgetTester tester) async {
    configureViewport(tester);
    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Ketuk kartu Minyak Goreng
    final minyakCard = find.text('Minyak Goreng');
    await tester.tap(minyakCard);
    await tester.pumpAndSettle();

    // Lembar Detail Terbuka
    expect(find.text('Harga Resmi Toko'), findsOneWidget);
    expect(find.text('Stok Tersedia (24 1 liter)'), findsOneWidget);
    expect(find.text('Barang siap dibeli langsung di Toko Muttoyah.'),
        findsOneWidget);

    // BATASAN SCOPE TMG-44: Tidak boleh ada alur checkout/pembayaran
    expect(find.text('Checkout'), findsNothing);
    expect(find.text('Bayar Sekarang'), findsNothing);

    // Tombol Kembali menutup bottom sheet
    final closeBtn = find.widgetWithText(ElevatedButton, 'Kembali ke Katalog');
    expect(closeBtn, findsOneWidget);
    await tester.tap(closeBtn);
    await tester.pumpAndSettle();

    // Bottom sheet tertutup
    expect(find.text('Harga Resmi Toko'), findsNothing);
  });

  testWidgets(
      '8. Layout responsif dan bebas overflow pada viewport mobile 360dp (PPL-12)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Scroll ke bawah
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();

    // Pastikan tidak ada exception RenderFlex overflow
    final exception = tester.takeException();
    expect(exception, isNull);
  });
}
