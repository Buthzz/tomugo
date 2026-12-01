// Implementasi StoreRepository terhubung ke backend API
import '../../core/network/api_client.dart';
import '../../domain/repositories/store_repository.dart';
import '../models/store_model.dart';

class StoreRepositoryImpl implements StoreRepository {
  final ApiClient _apiClient;
  StoreModel _cachedStore = const StoreModel();
  bool _hasSyncedFromServer = false;
  String? _lastErrorMessage;

  StoreRepositoryImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? HttpApiClient();

  StoreModel get cachedStore => _cachedStore;
  bool get hasSyncedFromServer => _hasSyncedFromServer;
  String? get lastErrorMessage => _lastErrorMessage;

  @override
  Future<StoreModel> getStoreInfo() async {
    try {
      final response = await _apiClient.get('/api/v1/store');
      final dynamic data = response['data'];
      if (data is Map<String, dynamic>) {
        _cachedStore = StoreModel.fromJson(data);
        _hasSyncedFromServer = true;
        _lastErrorMessage = null;
        return _cachedStore;
      }
      _lastErrorMessage = 'Format informasi toko dari server tidak valid.';
    } catch (e) {
      _lastErrorMessage = e.toString().replaceFirst('Exception: ', '');
    }
    return _cachedStore;
  }

  /// Mengambil informasi toko langsung dari server tanpa mengembalikan cache saat server down.
  Future<StoreModel> getStoreInfoStrict() async {
    final response = await _apiClient.get('/api/v1/store');
    final dynamic data = response['data'];
    if (data is Map<String, dynamic>) {
      _cachedStore = StoreModel.fromJson(data);
      _hasSyncedFromServer = true;
      _lastErrorMessage = null;
      return _cachedStore;
    }
    throw const FormatException(
        'Format informasi toko dari server tidak valid.');
  }

  @override
  Future<StoreModel> updateStoreInfo({
    required StoreModel store,
    String? token,
  }) async {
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
        _hasSyncedFromServer = true;
        _lastErrorMessage = null;
        return _cachedStore;
      }
      throw const FormatException(
        'Format respon pembaruan informasi toko tidak valid.',
      );
    } catch (e) {
      _lastErrorMessage = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    }
  }
}
