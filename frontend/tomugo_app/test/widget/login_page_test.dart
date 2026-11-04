import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/presentation/pages/auth/login_page.dart';
import 'package:tomugo_app/presentation/pages/onboarding/onboarding_page.dart';

void main() {
  testWidgets('Memuat OnboardingPage dan menampilkan elemen slide awal',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    expect(find.text('Belanja harian, dekat dari rumah'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets(
      'OnboardingPage swipe mengubah konten atas dan tombol tetap konsisten',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();

    // Halaman 1: Tombol bertuliskan "Mulai"
    expect(find.text('Mulai'), findsOneWidget);

    // Tap tombol "Mulai" untuk berpindah ke Halaman 2
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();

    // Halaman 2: Konten berubah & tombol menjadi "Lanjut"
    expect(
        find.text('Cek Stok, Keranjangin Belanja bisa Kirim!'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);

    // Tap tombol "Lanjut" untuk berpindah ke Halaman 3
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Halaman 3: Konten berubah & tombol menjadi "Daftar"
    expect(find.text('Dari toko sekitar, sesuai caramu'), findsOneWidget);
    expect(find.text('Ambil di toko • Diantar'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('Memuat LoginPage dan memvalidasi input kosong',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);

    // Tap tombol Masuk saat form kosong
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Verifikasi pesan validasi muncul
    expect(find.text('Masuk gagal'), findsOneWidget);
  });
}
