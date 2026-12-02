import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/models/guided_tour_model.dart';
import 'auth_controller.dart';
import 'cart_controller.dart';
import 'pos_controller.dart';

/// Abstraksi penyimpanan status penyelesaian Guided Tour agar dapat diuji deterministik.
abstract class GuidedTourStorage {
  Future<Set<String>> loadCompletedKeys();
  Future<void> markCompleted(String storageKey);
  Future<void> clearKey(String storageKey);
  Future<void> clearAll();
}

/// Implementasi penyimpanan persisten berbasis SharedPreferences (resmi Flutter).
/// Memiliki fallback aman ke memori bila dipanggil pada lingkungan test tanpa channel mock.
class SharedPreferencesTourStorage implements GuidedTourStorage {
  static const String _prefListKey = 'tomugo_guided_tour_completed_keys';
  final Set<String> _memoryMirror = <String>{};

  @override
  Future<Set<String>> loadCompletedKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefListKey) ?? const <String>[];
      _memoryMirror.addAll(saved);
    } catch (_) {
      // Fallback aman di environment pengujian yang belum memanggil setMockInitialValues
    }
    return Set<String>.from(_memoryMirror);
  }

  @override
  Future<void> markCompleted(String storageKey) async {
    _memoryMirror.add(storageKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefListKey, _memoryMirror.toList());
    } catch (_) {}
  }

  @override
  Future<void> clearKey(String storageKey) async {
    _memoryMirror.remove(storageKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefListKey, _memoryMirror.toList());
    } catch (_) {}
  }

  @override
  Future<void> clearAll() async {
    _memoryMirror.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefListKey);
    } catch (_) {}
  }
}

/// Penyimpanan murni in-memory khusus untuk pengujian unit/widget terisolasi.
class InMemoryGuidedTourStorage implements GuidedTourStorage {
  final Set<String> _keys = <String>{};

  @override
  Future<Set<String>> loadCompletedKeys() async => Set<String>.from(_keys);

  @override
  Future<void> markCompleted(String storageKey) async => _keys.add(storageKey);

  @override
  Future<void> clearKey(String storageKey) async => _keys.remove(storageKey);

  @override
  Future<void> clearAll() async => _keys.clear();
}

/// Controller terpusat untuk Role-Based Guided Tour TOMUGO.
///
/// Menjamin:
/// - State penyelesaian tersimpan per pengguna (`userId`), per `role`, dan per `tourVersion`.
/// - Tidak pernah mengubah role pengguna (bukan role switcher).
/// - Tidak memblokir transaksi aktif (POS atau proses checkout).
/// - Dapat dibuka ulang kapan saja melalui kartu Panduan Penggunaan di dashboard utama
///   maupun akses ulang sekunder di Profil / Pengaturan dengan state tunggal yang sama.
class GuidedTourController extends ChangeNotifier {
  static final GuidedTourController _instance =
      GuidedTourController._internal();

  factory GuidedTourController({GuidedTourStorage? storage}) {
    if (storage != null) {
      _instance._storage = storage;
      _instance._isHydrated = false;
    }
    return _instance;
  }

  GuidedTourController._internal() : _storage = SharedPreferencesTourStorage();

  GuidedTourStorage _storage;
  final Set<String> _completedKeys = <String>{};
  bool _isHydrated = false;
  bool _autoStartEnabled = true;

  bool _isActive = false;
  TourRole? _activeRole;
  String? _activeUserKey;
  String _activeVersion = GuidedTourCatalog.currentVersion;
  List<GuidedTourStep> _steps = const <GuidedTourStep>[];
  int _currentStepIndex = 0;

  // Getters
  bool get isActive => _isActive;
  bool get isHydrated => _isHydrated;
  bool get autoStartEnabled => _autoStartEnabled;
  TourRole? get activeRole => _activeRole;
  String? get activeUserKey => _activeUserKey;
  String get activeVersion => _activeVersion;
  List<GuidedTourStep> get steps => List.unmodifiable(_steps);
  int get currentStepIndex => _currentStepIndex;
  int get totalSteps => _steps.length;
  GuidedTourStep? get currentStep =>
      (_isActive && _currentStepIndex >= 0 && _currentStepIndex < _steps.length)
          ? _steps[_currentStepIndex]
          : null;
  bool get canGoBack => _isActive && _currentStepIndex > 0;
  bool get isLastStep =>
      _isActive && _steps.isNotEmpty && _currentStepIndex == _steps.length - 1;

  /// Membentuk kunci penyimpanan unik per versi, pengguna, dan peran.
  static String buildStorageKey({
    required String userKey,
    required TourRole role,
    String version = GuidedTourCatalog.currentVersion,
  }) {
    final normalizedUser =
        userKey.trim().isEmpty ? 'guest' : userKey.trim().toLowerCase();
    return 'tomugo_tour_${version}_${normalizedUser}_${role.name}';
  }

  /// Menentukan peran panduan secara ketat dari sesi autentikasi aktif.
  TourRole resolveRoleForSession([AuthController? authController]) {
    final auth = authController ?? AuthController();
    if (!auth.isAuthenticated || auth.currentUser == null) {
      return TourRole.guest;
    }
    switch (auth.userRole) {
      case UserRole.owner:
      case UserRole.admin:
        return TourRole.owner;
      case UserRole.cashier:
        return TourRole.cashier;
      case UserRole.buyer:
        return TourRole.buyer;
      case UserRole.unknown:
      case null:
        return TourRole.guest;
    }
  }

  /// Menentukan identifier pengguna aktif untuk isolasi state per pengguna.
  String resolveUserKey([AuthController? authController]) {
    final auth = authController ?? AuthController();
    if (!auth.isAuthenticated || auth.currentUser == null) {
      return 'guest';
    }
    final id = auth.currentUser!.id.trim();
    if (id.isNotEmpty) return id;
    final email = auth.currentUser!.email.trim();
    return email.isNotEmpty ? email : 'authenticated_user';
  }

  /// Memeriksa apakah pengguna sedang melakukan transaksi aktif agar tour tidak mengganggu.
  bool isTransactionInProgress() {
    final pos = PosController();
    final cart = CartController();
    return pos.totalCartItemCount > 0 || cart.isCheckingOut;
  }

  /// Memuat state penyelesaian dari penyimpanan persisten (idempoten).
  Future<void> ensureHydrated() async {
    if (_isHydrated) return;
    final loaded = await _storage.loadCompletedKeys();
    _completedKeys
      ..clear()
      ..addAll(loaded);
    _isHydrated = true;
  }

  /// Memeriksa apakah panduan sudah pernah diselesaikan/dilewati untuk kombinasi user + role + versi.
  bool hasCompleted({
    required String userKey,
    required TourRole role,
    String version = GuidedTourCatalog.currentVersion,
  }) {
    return _completedKeys.contains(
      buildStorageKey(userKey: userKey, role: role, version: version),
    );
  }

  /// Mengatur apakah auto-start aktif (berguna untuk isolasi pengujian non-tour).
  void setAutoStartEnabled(bool enabled) {
    _autoStartEnabled = enabled;
  }

  /// Mengganti backend storage (mis. untuk unit/widget test).
  void setStorage(GuidedTourStorage storage) {
    _storage = storage;
    _isHydrated = false;
    _completedKeys.clear();
  }

  /// Memulai tour otomatis hanya saat:
  /// - Belum selesai pada versi aktif role terkait, DAN
  /// - Merupakan akun baru (<= 24 jam) ATAU terdapat fitur/menu baru setelah akun dibuat.
  /// - Akun lama tanpa fitur baru tetap bisa membuka panduan manual via Profil/Pengaturan.
  Future<bool> maybeAutoStart({
    required Set<TourRole> allowedShellRoles,
    String? version,
    AuthController? authController,
  }) async {
    if (!_autoStartEnabled) return false;
    await ensureHydrated();

    if (_isActive) return false;
    if (isTransactionInProgress()) return false;

    final auth = authController ?? AuthController();
    final role = resolveRoleForSession(auth);
    if (!allowedShellRoles.contains(role)) return false;

    final effectiveVersion = version ?? GuidedTourCatalog.versionForRole(role);
    final userKey = resolveUserKey(auth);
    if (hasCompleted(userKey: userKey, role: role, version: effectiveVersion)) {
      return false;
    }

    if (version == null && role != TourRole.guest) {
      final createdAt = auth.currentUser?.createdAt;
      if (createdAt != null) {
        final now = DateTime.now().toUtc();
        final isNewAccount =
            now.difference(createdAt.toUtc()) <= const Duration(hours: 24);
        final featureDate = GuidedTourCatalog.featureIntroducedAt(role);
        final hasNewFeatureSinceSignup =
            featureDate != null && featureDate.isAfter(createdAt.toUtc());
        if (!isNewAccount && !hasNewFeatureSinceSignup) {
          return false;
        }
      }
    }

    return _activateTour(
      role: role,
      userKey: userKey,
      version: effectiveVersion,
    );
  }

  /// Memulai ulang panduan secara manual melalui Profil → Panduan Penggunaan.
  /// Selalu mengikuti role sesi terverifikasi (tidak dapat memilih role lain).
  Future<bool> startManualReplay({
    Set<TourRole>? allowedShellRoles,
    String? version,
    AuthController? authController,
  }) async {
    await ensureHydrated();

    final auth = authController ?? AuthController();
    final role = resolveRoleForSession(auth);
    if (allowedShellRoles != null && !allowedShellRoles.contains(role)) {
      return false;
    }

    final userKey = resolveUserKey(auth);
    final effectiveVersion = version ?? GuidedTourCatalog.versionForRole(role);
    return _activateTour(
      role: role,
      userKey: userKey,
      version: effectiveVersion,
    );
  }

  bool _activateTour({
    required TourRole role,
    required String userKey,
    required String version,
  }) {
    final steps = GuidedTourCatalog.stepsForRole(role);
    if (steps.isEmpty) return false;

    _activeRole = role;
    _activeUserKey = userKey;
    _activeVersion = version;
    _steps = steps;
    _currentStepIndex = 0;
    _isActive = true;
    notifyListeners();
    return true;
  }

  /// Pindah ke langkah berikutnya; pada langkah terakhir menyelesaikan panduan.
  Future<void> nextStep() async {
    if (!_isActive) return;
    if (_currentStepIndex + 1 < _steps.length) {
      _currentStepIndex++;
      notifyListeners();
    } else {
      await completeTour();
    }
  }

  /// Kembali ke langkah sebelumnya.
  void previousStep() {
    if (!canGoBack) return;
    _currentStepIndex--;
    notifyListeners();
  }

  /// Melewati panduan dan menyimpannya sebagai selesai agar tidak muncul berulang.
  Future<void> skipTour() async {
    await _finishAndPersist();
  }

  /// Menyelesaikan panduan dan menyimpan status per pengguna, per role, dan per versi.
  Future<void> completeTour() async {
    await _finishAndPersist();
  }

  Future<void> _finishAndPersist() async {
    if (!_isActive) return;
    final role = _activeRole;
    final userKey = _activeUserKey;
    final version = _activeVersion;

    _isActive = false;
    _steps = const <GuidedTourStep>[];
    _currentStepIndex = 0;

    if (role != null && userKey != null) {
      final key = buildStorageKey(
        userKey: userKey,
        role: role,
        version: version,
      );
      _completedKeys.add(key);
      await _storage.markCompleted(key);
    }

    notifyListeners();
  }

  /// Menghentikan tampilan tour tanpa menandai selesai (misal saat logout atau ganti role).
  void stopActiveSession() {
    if (!_isActive) return;
    _isActive = false;
    _activeRole = null;
    _activeUserKey = null;
    _steps = const <GuidedTourStep>[];
    _currentStepIndex = 0;
    notifyListeners();
  }

  /// Menghapus status selesai untuk pengguna/role tertentu (misal saat upgrade versi atau reset uji).
  Future<void> resetCompletion({
    required String userKey,
    required TourRole role,
    String version = GuidedTourCatalog.currentVersion,
  }) async {
    final key = buildStorageKey(
      userKey: userKey,
      role: role,
      version: version,
    );
    _completedKeys.remove(key);
    await _storage.clearKey(key);
    notifyListeners();
  }

  /// Reset penuh khusus pengujian otomatis agar setiap test terisolasi bersih.
  @visibleForTesting
  void resetForTesting({
    GuidedTourStorage? storage,
    bool autoStartEnabled = true,
  }) {
    _storage = storage ?? InMemoryGuidedTourStorage();
    _completedKeys.clear();
    _isHydrated = false;
    _autoStartEnabled = autoStartEnabled;
    _isActive = false;
    _activeRole = null;
    _activeUserKey = null;
    _activeVersion = GuidedTourCatalog.currentVersion;
    _steps = const <GuidedTourStep>[];
    _currentStepIndex = 0;
    notifyListeners();
  }
}
