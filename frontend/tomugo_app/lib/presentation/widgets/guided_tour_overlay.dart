import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/guided_tour_model.dart';
import '../controllers/guided_tour_controller.dart';
import 'guided_tour_scope.dart';

/// Overlay interaktif Material 3 untuk Role-Based Guided Tour TOMUGO.
///
/// Prinsip visual & ergonomi:
/// - Palet TOMUGO (#019FDE) dengan kartu putih minimalis (tanpa efek neon / dekorasi berlebih).
/// - Scrim gelap lembut (~52% alpha) dengan sorotan target yang akurat mengikuti scroll & resize.
/// - Penempatan kartu adaptif di atas atau di bawah elemen target agar tidak terpotong di layar kecil.
/// - Mematuhi `MediaQuery.disableAnimations` (reduced-motion) dan menyediakan `Semantics` lengkap.
class GuidedTourOverlay extends StatefulWidget {
  final GuidedTourTargetRegistry registry;
  final Set<TourRole> allowedRoles;
  final ValueChanged<int>? onSwitchTab;
  final VoidCallback? onTourFinished;
  final Widget child;

  const GuidedTourOverlay({
    super.key,
    required this.registry,
    required this.allowedRoles,
    required this.child,
    this.onSwitchTab,
    this.onTourFinished,
  });

  @override
  State<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<GuidedTourOverlay>
    with WidgetsBindingObserver {
  final GuidedTourController _tourController = GuidedTourController();
  final GlobalKey _overlayStackKey = GlobalKey();
  Rect? _targetRect;
  String? _lastSyncedStepId;
  bool _isSyncingGeometry = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tourController.addListener(_onTourChanged);
    if (_tourController.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncCurrentStep());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tourController.removeListener(_onTourChanged);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (_tourController.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTargetRect());
    }
  }

  void _onTourChanged() {
    if (!mounted) return;
    if (!_tourController.isActive) {
      _lastSyncedStepId = null;
      _targetRect = null;
      setState(() {});
      return;
    }

    final activeRole = _tourController.activeRole;
    if (activeRole == null || !widget.allowedRoles.contains(activeRole)) {
      return;
    }

    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncCurrentStep());
  }

  Future<void> _syncCurrentStep() async {
    if (!mounted || _isSyncingGeometry) return;
    final step = _tourController.currentStep;
    if (step == null) return;
    final activeRole = _tourController.activeRole;
    if (activeRole == null || !widget.allowedRoles.contains(activeRole)) {
      return;
    }

    _isSyncingGeometry = true;
    try {
      final isNewStep = _lastSyncedStepId != step.id;
      _lastSyncedStepId = step.id;

      // Pindah tab otomatis bila langkah menyorot elemen pada tab lain.
      if (isNewStep &&
          step.requiredTabIndex != null &&
          widget.onSwitchTab != null) {
        widget.onSwitchTab!(step.requiredTabIndex!);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        if (!mounted || !_tourController.isActive) return;
      }

      // Gulir agar elemen target masuk ke area pandang sebelum diukur.
      final targetContext = _resolveTargetContext(step);
      if (targetContext != null && targetContext.mounted) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        try {
          await Scrollable.ensureVisible(
            targetContext,
            alignment: 0.35,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        } catch (_) {
          // Elemen berada di luar Scrollable (misal AppBar / Header) — aman untuk langsung diukur.
        }
      }

      if (!mounted || !_tourController.isActive) return;
      _measureTargetRect();
    } finally {
      _isSyncingGeometry = false;
    }
  }

  BuildContext? _resolveTargetContext(GuidedTourStep step) {
    final primary = widget.registry.lookup(step.targetId)?.currentContext;
    if (primary != null && primary.mounted) {
      final box = primary.findRenderObject() as RenderBox?;
      if (box != null &&
          box.hasSize &&
          box.size.width > 0 &&
          box.size.height > 0) {
        return primary;
      }
    }
    if (step.fallbackTargetId != null) {
      final fallback =
          widget.registry.lookup(step.fallbackTargetId!)?.currentContext;
      if (fallback != null && fallback.mounted) {
        final box = fallback.findRenderObject() as RenderBox?;
        if (box != null &&
            box.hasSize &&
            box.size.width > 0 &&
            box.size.height > 0) {
          return fallback;
        }
      }
    }
    return null;
  }

  void _measureTargetRect() {
    if (!mounted || !_tourController.isActive) return;
    final step = _tourController.currentStep;
    if (step == null) return;

    final stackBox =
        _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) return;

    final targetContext = _resolveTargetContext(step);
    if (targetContext == null || !targetContext.mounted) {
      if (_targetRect != null) {
        setState(() => _targetRect = null);
      }
      return;
    }

    final targetBox = targetContext.findRenderObject() as RenderBox?;
    if (targetBox == null || !targetBox.hasSize || !targetBox.attached) {
      if (_targetRect != null) {
        setState(() => _targetRect = null);
      }
      return;
    }

    final topLeft = targetBox.localToGlobal(Offset.zero, ancestor: stackBox);
    final rawRect = topLeft & targetBox.size;
    final viewportRect = Offset.zero & stackBox.size;

    // Pastikan rect target benar-benar berada dalam layar dan memiliki ukuran valid.
    final clamped = rawRect.intersect(viewportRect);
    final nextRect = (clamped.width >= 8 && clamped.height >= 8)
        ? rawRect.inflate(4).intersect(viewportRect)
        : null;

    if (nextRect != _targetRect) {
      setState(() => _targetRect = nextRect);
    }
  }

  Future<void> _handleNext() async {
    final wasLast = _tourController.isLastStep;
    await _tourController.nextStep();
    if (wasLast) {
      widget.onTourFinished?.call();
    }
  }

  Future<void> _handleSkip() async {
    await _tourController.skipTour();
    widget.onTourFinished?.call();
  }

  @override
  Widget build(BuildContext context) {
    final activeRole = _tourController.activeRole;
    final step = _tourController.currentStep;
    final showOverlay = _tourController.isActive &&
        step != null &&
        activeRole != null &&
        widget.allowedRoles.contains(activeRole);

    return PopScope(
      canPop: !showOverlay,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && showOverlay) {
          _handleSkip();
        }
      },
      child: GuidedTourScope(
        registry: widget.registry,
        child: NotificationListener<ScrollNotification>(
          onNotification: (_) {
            if (showOverlay) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _measureTargetRect());
            }
            return false;
          },
          child: Stack(
            key: _overlayStackKey,
            children: [
              widget.child,
              if (showOverlay) _buildOverlayLayer(context, step, activeRole),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayLayer(
    BuildContext context,
    GuidedTourStep step,
    TourRole activeRole,
  ) {
    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final safeTop = media.padding.top + 12;
          final safeBottom = media.padding.bottom + 12;
          final viewportWidth = constraints.maxWidth;
          final viewportHeight = constraints.maxHeight;
          const horizontalMargin = 16.0;
          final cardMaxWidth = math.min(
              380.0, math.max(240.0, viewportWidth - horizontalMargin * 2));

          final Rect? spotlight = _targetRect;
          final double usableHeight =
              math.max(180.0, viewportHeight - safeTop - safeBottom);
          final double spaceBelow = spotlight != null
              ? viewportHeight - safeBottom - spotlight.bottom - 14
              : usableHeight;
          final double spaceAbove =
              spotlight != null ? spotlight.top - safeTop - 14 : 0;

          final double textScale = media.textScaler.scale(14.0) / 14.0;
          final double minTooltipHeight = math.min(
            usableHeight,
            textScale >= 1.3 ? 250.0 : 170.0,
          );
          final bool useFallbackCenter = spotlight == null ||
              (spaceBelow < minTooltipHeight && spaceAbove < minTooltipHeight);
          final bool placeBelow = !useFallbackCenter &&
              (spaceBelow >= math.max(210.0, minTooltipHeight) ||
                  spaceBelow >= spaceAbove);
          final double maxAvailableHeight = useFallbackCenter
              ? math.min(
                  usableHeight,
                  textScale >= 1.3
                      ? math.max(340.0, usableHeight * 0.78)
                      : 340.0,
                )
              : math.min(
                  usableHeight,
                  math.max(
                      minTooltipHeight, placeBelow ? spaceBelow : spaceAbove),
                );

          return Semantics(
            container: true,
            liveRegion: true,
            label:
                'Panduan penggunaan ${activeRole.label}, langkah ${_tourController.currentStepIndex + 1} dari ${_tourController.totalSteps}. ${step.title}. ${step.description}',
            child: Stack(
              children: [
                // Backdrop lembut dengan lubang sorotan (spotlight cutout)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap:
                        () {}, // Menyerap sentuhan agar langkah tidak loncat tak sengaja
                    child: CustomPaint(
                      key: const ValueKey('guided_tour_spotlight_backdrop'),
                      painter: _TourSpotlightPainter(
                        targetRect: spotlight,
                        scrimColor: const Color(0x850F172A),
                        highlightBorderColor: AppColors.primary,
                      ),
                    ),
                  ),
                ),

                // Kartu Tooltip Material 3 responsif dan anti-overflow
                if (useFallbackCenter)
                  Center(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalMargin,
                        safeTop,
                        horizontalMargin,
                        safeBottom,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: cardMaxWidth,
                          maxHeight: maxAvailableHeight,
                        ),
                        child: _buildTooltipCard(
                          step: step,
                          activeRole: activeRole,
                          animDuration: animDuration,
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    left: horizontalMargin,
                    right: horizontalMargin,
                    top: placeBelow ? spotlight.bottom + 12 : null,
                    bottom: placeBelow
                        ? null
                        : (viewportHeight - spotlight.top) + 12,
                    child: Align(
                      alignment: Alignment.center,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: cardMaxWidth,
                          maxHeight: maxAvailableHeight,
                        ),
                        child: _buildTooltipCard(
                          step: step,
                          activeRole: activeRole,
                          animDuration: animDuration,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTooltipCard({
    required GuidedTourStep step,
    required TourRole activeRole,
    required Duration animDuration,
  }) {
    final stepNumber = _tourController.currentStepIndex + 1;
    final total = _tourController.totalSteps;
    final progress = total > 0 ? stepNumber / total : 1.0;

    return AnimatedSwitcher(
      duration: animDuration,
      child: Material(
        key: ValueKey('guided_tour_card_${step.id}'),
        color: AppColors.surface,
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris progress langkah + tombol Lewati (teremat tetap terlihat)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Langkah $stepNumber dari $total',
                            key: const ValueKey('guided_tour_progress_label'),
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Panduan ${activeRole.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    key: const ValueKey('guided_tour_skip_button'),
                    onPressed: _handleSkip,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      minimumSize: const Size(48, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: const Text(
                      'Lewati',
                      semanticsLabel: 'Lewati panduan penggunaan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Bilah progress halus
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: progress),
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 4,
                    backgroundColor: AppColors.primaryLight,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Area konten bergulir (judul + deskripsi) agar tombol aksi tidak pernah terpotong
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              step.icon,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              step.title,
                              key: const ValueKey('guided_tour_step_title'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Deskripsi ringkas Bahasa Indonesia
                      Text(
                        step.description,
                        key: const ValueKey('guided_tour_step_description'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Tombol aksi besar dan mudah disentuh (selalu terlihat di bawah kartu)
              Row(
                children: [
                  if (_tourController.canGoBack) ...[
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('guided_tour_back_button'),
                        onPressed: _tourController.previousStep,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Kembali',
                            semanticsLabel: 'Kembali ke langkah sebelumnya',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      key: const ValueKey('guided_tour_next_button'),
                      onPressed: _handleNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _tourController.isLastStep ? 'Selesai' : 'Lanjut',
                          semanticsLabel: _tourController.isLastStep
                              ? 'Selesaikan panduan penggunaan'
                              : 'Lanjut ke langkah berikutnya',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CustomPainter untuk menggambar backdrop lembut dengan lubang sorotan presisi.
class _TourSpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final Color scrimColor;
  final Color highlightBorderColor;

  const _TourSpotlightPainter({
    required this.targetRect,
    required this.scrimColor,
    required this.highlightBorderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final scrimPaint = Paint()..color = scrimColor;

    if (targetRect == null) {
      canvas.drawPath(fullPath, scrimPaint);
      return;
    }

    final cutoutRRect = RRect.fromRectAndRadius(
      targetRect!,
      const Radius.circular(12),
    );
    final cutoutPath = Path()..addRRect(cutoutRRect);
    final combinedPath = Path.combine(
      PathOperation.difference,
      fullPath,
      cutoutPath,
    );

    canvas.drawPath(combinedPath, scrimPaint);

    // Garis tepi bersih TOMUGO #019FDE tanpa efek neon
    final borderPaint = Paint()
      ..color = highlightBorderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(cutoutRRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TourSpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.highlightBorderColor != highlightBorderColor;
  }
}
