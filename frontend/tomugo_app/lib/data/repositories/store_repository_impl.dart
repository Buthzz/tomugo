// Implementasi StoreRepository terhubung ke backend API
import '../../core/network/api_client.dart';
import '../../domain/repositories/store_repository.dart';
import '../models/store_model.dart';

class StoreRepositoryImpl implements StoreRepository {
  final ApiClient _apiClient;
  StoreModel _cachedStore = const StoreModel();

  StoreRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  StoreModel get cachedStore => _cachedStore;

  @override
  Future<StoreModel> getStoreInfo() async {
    try {
      final response = await _apiClient.get('/api/v1/store');
      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        _cachedStore = StoreModel.fromJson(data);
        return _cachedStore;
      }
    } catch (_) {}
    return _cachedStore;
  }

  @override
  Future<StoreModel> updateStoreInfo({
    required StoreModel store,
    String? token,
  }) async {
    _cachedStore = store;
    try {
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final response = await _apiClient.put(
        '/api/v1/store',
        body: store.toJson(),
        headers: headers,
      );
      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        _cachedStore = StoreModel.fromJson(data);
      }
    } catch (_) {}
    return _cachedStore;
  }
}
