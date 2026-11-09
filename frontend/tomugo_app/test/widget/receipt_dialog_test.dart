import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/theme/app_theme.dart';
import 'package:tomugo_app/data/models/cart_item_model.dart';
import 'package:tomugo_app/data/models/product_model.dart';
import 'package:tomugo_app/data/models/transaction_model.dart';
import 'package:tomugo_app/presentation/pages/owner/widgets/receipt_dialog.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('TMG-42 Nota Transaksi Kasir - Store Identity Test Suite', () {
    final sampleProduct = const ProductModel(
      id: 'PRD-001',
      name: 'Minyak Goreng',
      unit: '1 liter',
      sellingPrice: 18000,
      costPrice: 15000,
      stock: 24,
      category: 'Sembako',
    );

    final sampleTransaction = TransactionModel(
      id: 'TRX-20261110-001',
      items: [
        CartItemModel(product: sampleProduct, quantity: 2),
      ],
      totalAmount: 36000,
      paidAmount: 50000,
      changeAmount: 14000,
      timestamp: DateTime(2026, 11, 10, 10, 30),
      cashierName: 'Dewi Kasir',
    );

    testWidgets(
        'ReceiptDialog menampilkan identitas TOKO MUTTOYAH dan bukan TOKO SUMBER REZEKI',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestableWidget(
        ReceiptDialog(transaction: sampleTransaction),
      ));
      await tester.pumpAndSettle();

      // Verifikasi identitas toko resmi TOMUGO
      expect(find.text('TOKO MUTTOYAH'), findsOneWidget);
      expect(find.text('Mitra Resmi TOMUGO'), findsOneWidget);

      // Verifikasi bug lama "TOKO SUMBER REZEKI" tidak muncul
      expect(find.text('TOKO SUMBER REZEKI'), findsNothing);
      expect(find.textContaining('Sumber Rezeki'), findsNothing);

      // Verifikasi data transaksi lengkap
      expect(find.text('TRX-20261110-001'), findsOneWidget);
      expect(find.text('Dewi Kasir'), findsOneWidget);
      expect(find.text('Minyak Goreng'), findsOneWidget);
      expect(find.text('2 × Rp18.000'), findsOneWidget);
      expect(find.text('Rp36.000'), findsWidgets);
      expect(find.text('Rp50.000'), findsOneWidget);
      expect(find.text('Rp14.000'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
    });
  });
}
