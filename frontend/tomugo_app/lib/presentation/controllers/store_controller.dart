// Controller reaktif untuk profil & informasi toko TOMUGO
import 'package:flutter/foundation.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/store_model.dart';
import '../../data/repositories/store_repository_impl.dart';
import '../../domain/repositories/store_repository.dart';
import 'auth_controller.dart';

class StoreController extends ChangeNotifier {
  static final StoreController _instance = StoreController._internal();
  factory StoreController({StoreRepository? repository}) {
    if (repository != null) {
      _instance._repository = repository;
    }
    return _instance;
  }
  StoreController._internal() : _repository = StoreRepositoryImpl() {
    loadStoreInfo();
  }

  StoreRepository _repository;
  StoreModel _store = const StoreModel();
  bool _isLoading = false;
  String? _errorMessage;

  StoreModel get store => _store;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasSyncedFromServer => _repository is StoreRepositoryImpl
      ? (_repository as StoreRepositoryImpl).hasSyncedFromServer
      : _errorMessage == null && _store.id.isNotEmpty;

  void setRepository(StoreRepository repository) {
    _repository = repository;
  }

  @visibleForTesting
  void resetForTesting({StoreRepository? repository}) {
    _repository = repository ?? StoreRepositoryImpl();
    _store = const StoreModel();
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<StoreModel> loadStoreInfo() async {
    _isLoading = true;
    try {
      final info = await _repository.getStoreInfo();
      _store = info;
      if (_repository is StoreRepositoryImpl) {
        _errorMessage = (_repository as StoreRepositoryImpl).lastErrorMessage;
      } else {
        _errorMessage = null;
      }
    } catch (e) {
      _errorMessage = 'Gagal memuat informasi toko: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _store;
  }

  Future<bool> updateStoreInfo({
    required String name,
    required String address,
    required String phone,
    required String operatingHours,
    required String description,
    String? logoUrl,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final updatedModel = _store.copyWith(
        name: name.trim(),
        address: address.trim(),
        phone: phone.trim(),
        operatingHours: operatingHours.trim(),
        description: description.trim(),
        logoUrl: logoUrl ?? _store.logoUrl,
      );

      final auth = AuthController();
      StoreModel result;
      try {
        result = await _repository.updateStoreInfo(
          store: updatedModel,
          token: auth.accessToken,
        );
      } on ClientException catch (e) {
        if (e.statusCode == 401) {
          final refreshed = await auth.refreshSession();
          final newToken = auth.accessToken?.trim();
          if (refreshed.isSuccess && newToken != null && newToken.isNotEmpty) {
            result = await _repository.updateStoreInfo(
              store: updatedModel,
              token: newToken,
            );
          } else {
            rethrow;
          }
        } else {
          rethrow;
        }
      }

      _store = result;
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '').trim();
      if (_errorMessage!.isEmpty) {
        _errorMessage = 'Gagal menyimpan perubahan informasi toko.';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
