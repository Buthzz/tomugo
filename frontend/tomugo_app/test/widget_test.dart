import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/auth_user_model.dart';
import 'package:tomugo_app/data/repositories/mock_auth_repository.dart';
import 'package:tomugo_app/main.dart';
import 'package:tomugo_app/presentation/controllers/auth_controller.dart';
import 'package:tomugo_app/presentation/controllers/guided_tour_controller.dart';
import 'package:tomugo_app/presentation/controllers/product_controller.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';
import 'package:tomugo_app/presentation/pages/owner/owner_main_screen.dart';

void main() {
  setUp(() {
    AuthController(repository: MockAuthRepository()).reset();
    GuidedTourController().resetForTesting(autoStartEnabled: false);
    ProductController().resetDefaultProducts();
  });

  tearDown(() {
    AuthController().reset();
  });
  testWidgets('Memuat aplikasi TOMUGO dan menampilkan OnboardingPage',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('Memuat halaman Barang & Stok dan menampilkan produk awal',
      (WidgetTester tester) async {
    AuthController().setCurrentUser(const AuthUser(
      id: 'usr-owner-smoke',
      email: 'owner@tomugo.com',
      name: 'Ibu Muttoyah',
      role: UserRole.owner,
      isProfileComplete: true,
    ));

    await tester
        .pumpWidget(const MyApp(home: OwnerMainScreen(initialIndex: 1)));
    await tester.pumpAndSettle();

    // Verifikasi teks header & tombol tambah
    expect(find.text('Barang & Stok'), findsOneWidget);
    expect(find.text('Tambah'), findsOneWidget);
    expect(find.text('Minyak Goreng'), findsOneWidget);
  });
}
