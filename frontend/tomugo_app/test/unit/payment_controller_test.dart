import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/data/models/duitku_invoice_model.dart';
import 'package:tomugo_app/domain/repositories/payment_repository.dart';
import 'package:tomugo_app/presentation/controllers/payment_controller.dart';

class _FakePaymentRepository implements PaymentRepository {
  bool shouldSucceed = true;
  bool isPaid = false;

  @override
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  }) async {
    if (!shouldSucceed) return null;
    return DuitkuInvoiceModel(
      merchantCode: 'DS37759',
      reference: 'DS3775926MOCK123456',
      paymentUrl: 'https://sandbox.duitku.com/webapi/invoice/123456',
      qrString: '00020101021226610016ID.CO.SHOPEE.WWW0118936009110021608253',
      amount: amount,
      statusCode: '00',
      statusMessage: 'SUCCESS',
    );
  }

  @override
  Future<bool> checkTransactionStatus(String reference, {String? token}) async {
    return isPaid;
  }
}

void main() {
  group('PaymentController & DuitkuInvoiceModel Unit Tests', () {
    late _FakePaymentRepository fakeRepo;
    late PaymentController controller;

    setUp(() {
      fakeRepo = _FakePaymentRepository();
      controller = PaymentController(repository: fakeRepo);
      controller.reset();
    });

    test('generateQris returns invoice and updates state on success', () async {
      fakeRepo.shouldSucceed = true;

      final invoice = await controller.generateQris(
        orderId: 'TMG-TEST-123',
        amount: 50000,
        customerName: 'Muhammad Fajar',
        email: 'mfajarninforutm@gmail.com',
        productDetails: 'Produk A x2',
      );

      expect(invoice, isNotNull);
      expect(controller.currentInvoice?.reference, 'DS3775926MOCK123456');
      expect(
          controller.currentInvoice?.qrString, startsWith('0002010102122661'));
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('generateQris handles failure gracefully', () async {
      fakeRepo.shouldSucceed = false;

      final invoice = await controller.generateQris(
        orderId: 'TMG-FAIL-123',
        amount: 25000,
        customerName: 'Muhammad Fajar',
        email: 'mfajarninforutm@gmail.com',
        productDetails: 'Produk B x1',
      );

      expect(invoice, isNull);
      expect(controller.currentInvoice, isNull);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNotNull);
    });

    test('checkStatus returns correct payment status', () async {
      fakeRepo.shouldSucceed = true;
      await controller.generateQris(
        orderId: 'TMG-CHECK-123',
        amount: 30000,
        customerName: 'Muhammad Fajar',
        email: 'mfajarninforutm@gmail.com',
        productDetails: 'Produk C x1',
      );

      fakeRepo.isPaid = false;
      var status = await controller.checkStatus();
      expect(status, isFalse);
      expect(controller.isPaid, isFalse);

      fakeRepo.isPaid = true;
      status = await controller.checkStatus();
      expect(status, isTrue);
      expect(controller.isPaid, isTrue);
    });

    test('DuitkuInvoiceModel serialization round-trip', () {
      final json = {
        'merchantCode': 'DS37759',
        'reference': 'DS37759REF123',
        'paymentUrl': 'https://sandbox.duitku.com',
        'qrString': '0002010102122661',
        'amount': 75000,
        'statusCode': '00',
        'statusMessage': 'SUCCESS',
      };

      final model = DuitkuInvoiceModel.fromJson(json);
      expect(model.merchantCode, 'DS37759');
      expect(model.reference, 'DS37759REF123');
      expect(model.amount, 75000);

      final out = model.toJson();
      expect(out['merchantCode'], 'DS37759');
      expect(out['reference'], 'DS37759REF123');
      expect(out['amount'], 75000);
    });
  });
}
