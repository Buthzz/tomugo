// Kontrak repository transaksi kasir POS (TMG-38, TMG-39, TMG-43)
import '../../data/models/cart_item_model.dart';
import '../../data/models/transaction_model.dart';

abstract class TransactionRepository {
  Future<TransactionModel> createTransaction({
    required List<CartItemModel> items,
    required int paidAmount,
    String paymentMethod = 'cash',
    String? token,
  });

  Future<TransactionModel?> getTransactionById(String id, {String? token});

  Future<List<TransactionModel>> getTransactions({
    int page = 1,
    int limit = 20,
    String? token,
  });
}
