import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/main.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';

void main() {
  testWidgets('Memuat aplikasi TOMUGO dan menampilkan OnboardingPage',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });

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
