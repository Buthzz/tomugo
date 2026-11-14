// Kontrak interface repository pembayaran Duitku
import '../../data/models/duitku_invoice_model.dart';

abstract class PaymentRepository {
  /// Membuat invoice / QRIS dinamis pembayaran Duitku Sandbox
  Future<DuitkuInvoiceModel?> createQrisInvoice({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  });

  /// Memeriksa status transaksi pembayaran ke server Duitku
  Future<bool> checkTransactionStatus(String orderId, {String? token});
}
