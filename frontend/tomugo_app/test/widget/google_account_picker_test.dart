import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/presentation/pages/auth/widgets/google_account_picker_sheet.dart';

void main() {
  testWidgets('GoogleAccountPickerSheet menampilkan pilihan akun Google resmi',
      (WidgetTester tester) async {
    String? selectedResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                selectedResult = await GoogleAccountPickerSheet.show(context);
              },
              child: const Text('Buka Picker'),
            ),
          ),
        ),
      ),
    );

    // Tap untuk membuka bottom sheet
    await tester.tap(find.text('Buka Picker'));
    await tester.pumpAndSettle();

    // Verifikasi elemen popup Google
    expect(find.text('Pilih akun Google'), findsOneWidget);
    expect(find.text('untuk melanjutkan ke TOMUGO'), findsOneWidget);
    expect(find.text('Muhammad Fajar Nugroho'), findsOneWidget);
    expect(find.text('mfajarninforutm@gmail.com'), findsOneWidget);
    expect(find.text('Zakaria Mujur Prasetyo'), findsOneWidget);
    expect(find.text('zakariamujur6@gmail.com'), findsOneWidget);
    expect(find.text('Pelanggan Pembeli'), findsOneWidget);
    expect(find.text('pembeli.tomugo@gmail.com'), findsOneWidget);
    expect(find.text('Gunakan akun lain'), findsOneWidget);

    // Tap akun Fajar (Pemilik)
    await tester.tap(find.text('Muhammad Fajar Nugroho'));
    await tester.pumpAndSettle();

    expect(selectedResult, 'mfajarninforutm@gmail.com');
  });
}
