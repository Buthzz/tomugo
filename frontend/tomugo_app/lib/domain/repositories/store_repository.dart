// Kontrak repositori informasi toko
import '../../data/models/store_model.dart';

abstract class StoreRepository {
  Future<StoreModel> getStoreInfo();
  Future<StoreModel> updateStoreInfo({
    required StoreModel store,
    String? token,
  });
}
