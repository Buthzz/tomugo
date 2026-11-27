import 'package:flutter/material.dart';

/// Registri `GlobalKey` terisolasi per instance shell (BuyerMainScreen / OwnerMainScreen).
/// Mencegah bentrokan duplikat `GlobalKey` saat transisi halaman atau pergantian peran.
class GuidedTourTargetRegistry {
  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};

  GlobalKey keyFor(String targetId) {
    return _keys.putIfAbsent(
      targetId,
      () => GlobalKey(debugLabel: 'tour_target_$targetId'),
    );
  }

  GlobalKey? lookup(String targetId) => _keys[targetId];
}

/// InheritedWidget untuk membagikan `GuidedTourTargetRegistry` ke seluruh sub-halaman
/// tanpa perlu mengubah konstruktor widget yang sudah ada.
class GuidedTourScope extends InheritedWidget {
  final GuidedTourTargetRegistry registry;

  const GuidedTourScope({
    super.key,
    required this.registry,
    required super.child,
  });

  static GuidedTourTargetRegistry? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<GuidedTourScope>()
        ?.registry;
  }

  /// Mengambil `GlobalKey` untuk target tour bila berada di dalam `GuidedTourScope`,
  /// atau `null` bila widget dirender mandiri (mis. unit/widget test terisolasi).
  static GlobalKey? keyOf(BuildContext context, String targetId) {
    return maybeOf(context)?.keyFor(targetId);
  }

  @override
  bool updateShouldNotify(GuidedTourScope oldWidget) =>
      registry != oldWidget.registry;
}
