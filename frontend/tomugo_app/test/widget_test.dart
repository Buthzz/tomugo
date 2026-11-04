import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/main.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';

void main() {
  testWidgets('Memuat aplikasi TOMUGO dan menampilkan OnboardingPage',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });
}
