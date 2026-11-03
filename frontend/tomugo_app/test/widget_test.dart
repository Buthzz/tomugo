import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/main.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';

void main() {
  testWidgets('Memuat halaman Barang & Stok dan menampilkan produk awal',
      (WidgetTester tester) async {
    await tester
        .pumpWidget(const MyApp(home: OwnerMainScreen(initialIndex: 2)));
    await tester.pumpAndSettle();

    // Verifikasi teks header & tombol tambah
    expect(find.text('Barang & Stok'), findsOneWidget);
    expect(find.text('Tambah'), findsOneWidget);
    expect(find.text('Minyak Goreng'), findsOneWidget);
  });
}
