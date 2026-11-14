// Controller reaktif integrasi pembayaran Duitku Sandbox
import 'package:flutter/foundation.dart';
import '../../data/models/duitku_invoice_model.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../domain/repositories/payment_repository.dart';

class PaymentController extends ChangeNotifier {
  static final PaymentController _instance = PaymentController._internal();
  factory PaymentController({PaymentRepository? repository}) {
    if (repository != null) {
      _instance._repository = repository;
    }
    return _instance;
  }
  PaymentController._internal() : _repository = PaymentRepositoryImpl();

  PaymentRepository _repository;
  DuitkuInvoiceModel? _currentInvoice;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isPaid = false;

  DuitkuInvoiceModel? get currentInvoice => _currentInvoice;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isPaid => _isPaid;

  void reset() {
    _currentInvoice = null;
    _isLoading = false;
    _errorMessage = null;
    _isPaid = false;
    notifyListeners();
  }

  Future<DuitkuInvoiceModel?> generateQris({
    required String orderId,
    required int amount,
    required String customerName,
    required String email,
    required String productDetails,
    String? token,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _isPaid = false;
    notifyListeners();

    try {
      final invoice = await _repository.createQrisInvoice(
        orderId: orderId,
        amount: amount,
        customerName: customerName,
        email: email,
        productDetails: productDetails,
        token: token,
      );

      _currentInvoice = invoice;
      if (invoice == null) {
        _errorMessage = 'Gagal menghasilkan QRIS Duitku Sandbox.';
      }
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan sistem pembayaran: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _currentInvoice;
  }

  Future<bool> checkStatus({String? token}) async {
    if (_currentInvoice == null) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final paid = await _repository.checkTransactionStatus(
        _currentInvoice!.reference,
        token: token,
      );
      _isPaid = paid;
      return paid;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
