import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

/// Per-pointer registry used by [VlGestureIgnoreZone] to block ancestor [VlPushDrawer] swipes.
class VlGestureIgnoreRegistry {
  final Set<int> _ignoredPointers = <int>{};

  void ignorePointer(int pointer) => _ignoredPointers.add(pointer);

  void releasePointer(int pointer) => _ignoredPointers.remove(pointer);

  bool isIgnored(int pointer) => _ignoredPointers.contains(pointer);

  void clear() => _ignoredPointers.clear();
}

/// Interactive scope signaling inner charts/sliders/controls to block parent drawer swipes.
class VlGestureIgnoreScope extends InheritedWidget {
  const VlGestureIgnoreScope({
    super.key,
    required this.registry,
    required super.child,
  });

  final VlGestureIgnoreRegistry registry;

  static VlGestureIgnoreRegistry? maybeRegistryOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VlGestureIgnoreScope>()
          ?.registry;

  @override
  bool updateShouldNotify(VlGestureIgnoreScope oldWidget) =>
      registry != oldWidget.registry;
}

/// Scoped per-pointer registry provided by [VlExpandableHeaderScrollObserver]
/// so descendant interactive drag controls (4-quadrant canvas, sliders,
/// charts, switches, docks, horizontal scrollers) suppress top-bar
/// expand/collapse without interfering with outer [VlPushDrawer] scopes.
class VlHeaderDragIgnoreScope extends InheritedWidget {
  const VlHeaderDragIgnoreScope({
    super.key,
    required this.registry,
    required super.child,
  });

  final VlGestureIgnoreRegistry registry;

  static VlGestureIgnoreRegistry? maybeRegistryOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VlHeaderDragIgnoreScope>()
          ?.registry;

  @override
  bool updateShouldNotify(VlHeaderDragIgnoreScope oldWidget) =>
      registry != oldWidget.registry;
}

class VlGestureIgnoreZone extends StatelessWidget {
  const VlGestureIgnoreZone({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final drawerRegistry = VlGestureIgnoreScope.maybeRegistryOf(context);
    final headerRegistry = VlHeaderDragIgnoreScope.maybeRegistryOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        drawerRegistry?.ignorePointer(e.pointer);
        headerRegistry?.ignorePointer(e.pointer);
      },
      onPointerUp: (e) {
        drawerRegistry?.releasePointer(e.pointer);
        headerRegistry?.releasePointer(e.pointer);
      },
      onPointerCancel: (e) {
        drawerRegistry?.releasePointer(e.pointer);
        headerRegistry?.releasePointer(e.pointer);
      },
      child: child,
    );
  }
}

/// Bidirectional mobile reveal-drawer: the drawer stays stationary underneath
/// in a subtly scaled-down recessed state and floats smoothly up into focus as
/// the main surface slides aside with gesture or button trigger, with tactile
/// haptic feedback on open and swipe-detent crossings.
class VlPushDrawer extends StatefulWidget {
  const VlPushDrawer({
    super.key,
    required this.open,
    required this.onOpenChanged,
    required this.drawer,
    required this.child,
    this.drawerBackdropBuilder,
    this.overlay,
    this.overlayParallaxProgress,
    this.placement = Alignment.centerLeft,
    this.fullScreen = true,
    this.disabled = false,
    this.contentCornerRadius = 0.0,
    this.backProgress,
    this.enableHaptics = true,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final Widget drawer;
  final Widget child;

  /// Optional full-bleed edge-to-edge backdrop rendered behind the scaling
  /// drawer so multi-tone drawers (e.g. a darker left activity rail beside a
  /// lighter panel) never expose mismatched bands along the top, bottom, or
  /// outer screen edges while scaled down. Receives the live `drawerScale`
  /// (`0.92..1.0`).
  final Widget Function(BuildContext context, double drawerScale)?
  drawerBackdropBuilder;
  final Widget? overlay;

  /// Optional secondary push-page visibility progress (`0..1`). Shifts the
  /// underlying page leftward by `0.5x` screen width in lockstep with the
  /// incoming push page.
  final ValueListenable<double>? overlayParallaxProgress;

  final Alignment placement;

  /// Whether the open drawer expands to fill the full viewport width (`100%`)
  /// instead of stopping at an `86%` partial width. Defaults to `true`.
  final bool fullScreen;
  final bool disabled;
  final double contentCornerRadius;

  /// Android predictive-back progress (0..1); slides the drawer closed in
  /// step with the system back gesture.
  final ValueListenable<double>? backProgress;

  /// Whether to emit native haptic feedback when opening/closing the drawer or
  /// crossing the swipe commit detent.
  final bool enableHaptics;

  @override
  State<VlPushDrawer> createState() => _VlPushDrawerState();
}

class _VlPushDrawerState extends State<VlPushDrawer>
    with SingleTickerProviderStateMixin {
  late final VlSpring _progress = VlSpring(this, widget.open ? 1.0 : 0.0);
  final VlGestureIgnoreRegistry _ignoreRegistry = VlGestureIgnoreRegistry();
  final VlFocusMemory _focusMemory = VlFocusMemory();
  final FocusScopeNode _drawerFocusScope = FocusScopeNode(
    debugLabel: 'VlPushDrawerScope',
  );
  static const double _openThreshold = 0.38;
  static const double _closeHysteresisThreshold = 0.32;
  static const double _sunkenScale = 0.92;

  double _dragWidth = 300;
  double? _stableDrawerWidth;
  double? _stableHostWidth;
  bool _dragging = false;
  bool _crossedOpenThreshold = false;
  int? _activePointer;
  Offset _startPos = Offset.zero;
  double _startProgress = 0.0;
  String _lock = 'none';
  VelocityTracker? _velocityTracker;

  void _triggerOpenHaptic() {
    if (!widget.enableHaptics) return;
    unawaited(HapticFeedback.lightImpact());
  }

  void _triggerDetentHaptic() {
    if (!widget.enableHaptics) return;
    unawaited(HapticFeedback.selectionClick());
  }

  @override
  void didUpdateWidget(covariant VlPushDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && _activePointer != null) {
      _resetGesture();
    }
    if (oldWidget.open != widget.open) {
      if (widget.open) {
        _focusMemory.capture();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.open && !_drawerFocusScope.hasFocus) {
            _drawerFocusScope.requestFocus();
          }
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !widget.open) {
            _focusMemory.restore();
          }
        });
      }
    }
    if (oldWidget.open != widget.open && !_dragging) {
      if (widget.open) {
        _triggerOpenHaptic();
      } else {
        _triggerDetentHaptic();
      }
      final target = widget.open ? 1.0 : 0.0;
      if (mounted && VlMotion.reducedOf(context)) {
        _progress.jumpTo(target);
        return;
      }
      if (!widget.open) {
        // Closing right after a predictive-back gesture: continue the spring
        // from the visually previewed position instead of snapping to open.
        final bp = widget.backProgress?.value ?? 0.0;
        if (bp > 0.0) {
          _progress.jumpTo((_progress.value * (1.0 - bp)).clamp(0.0, 1.0));
        }
      }
      if (!_progress.isAnimating || (_progress.target - target).abs() > 1e-4) {
        _progress.springTo(
          target,
          VlSprings.drawerRelease,
          endsOnArrival: true,
        );
      }
    }
  }

  void _resetGesture() {
    _activePointer = null;
    _lock = 'none';
    _velocityTracker = null;
    _dragging = false;
  }

  @override
  void dispose() {
    _ignoreRegistry.clear();
    _progress.dispose();
    _drawerFocusScope.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    if (widget.disabled) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_ignoreRegistry.isIgnored(e.pointer)) return;
    if (_activePointer != null) return;

    _activePointer = e.pointer;
    _startPos = e.position;
    _startProgress = _progress.value;
    _crossedOpenThreshold = _startProgress >= _openThreshold;
    _lock = 'none';
    _velocityTracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
  }

  void _onPointerMove(PointerMoveEvent e, bool isLeft) {
    if (e.pointer != _activePointer) return;
    if (widget.disabled) {
      _resetGesture();
      _progress.springTo(
        widget.open ? 1.0 : 0.0,
        VlSprings.drawerRelease,
        endsOnArrival: true,
      );
      return;
    }

    final dx = e.position.dx - _startPos.dx;
    final dy = e.position.dy - _startPos.dy;

    if (_lock == 'none') {
      if (dx.abs() < 12 && dy.abs() < 12) return;
      if (dx.abs() > dy.abs() * 1.35) {
        final signedDx = isLeft ? dx : -dx;
        final canTrack =
            (_startProgress <= 0.01 && signedDx > 0) ||
            (_startProgress >= 0.99 && signedDx < 0) ||
            (_startProgress > 0.01 && _startProgress < 0.99);
        if (!canTrack) {
          _resetGesture();
          return;
        }
        _lock = 'horizontal';
        _dragging = true;
      } else {
        _lock = 'vertical';
        _activePointer = null;
        _velocityTracker = null;
        return;
      }
    }

    if (_lock == 'horizontal') {
      _velocityTracker?.addPosition(e.timeStamp, e.position);
      final signedDx = isLeft ? dx : -dx;
      final targetP = (_startProgress + signedDx / math.max(1.0, _dragWidth))
          .clamp(0.0, 1.0);
      if (!_crossedOpenThreshold && targetP >= _openThreshold) {
        _crossedOpenThreshold = true;
        _triggerDetentHaptic();
      } else if (_crossedOpenThreshold &&
          targetP < _closeHysteresisThreshold) {
        _crossedOpenThreshold = false;
        _triggerDetentHaptic();
      }
      _progress.jumpTo(targetP);
    }
  }

  void _onPointerUpOrCancel(
    int pointer,
    bool isLeft, {
    required bool canceled,
  }) {
    _ignoreRegistry.releasePointer(pointer);
    if (pointer != _activePointer) return;
    final wasHorizontal = _lock == 'horizontal';
    final crossedBeforeRelease = _crossedOpenThreshold;
    final vx = canceled
        ? 0.0
        : (_velocityTracker?.getVelocity().pixelsPerSecond.dx ?? 0.0) *
              (isLeft ? 1 : -1);
    _resetGesture();

    if (!wasHorizontal) return;
    final normV = (vx / math.max(1.0, _dragWidth)).clamp(-3.2, 3.2);
    final fingerProgress = _progress.value;
    final projected = fingerProgress + 0.28 * normV;
    final shouldOpen = projected >= _openThreshold;

    if (shouldOpen != widget.open) {
      if (shouldOpen && !crossedBeforeRelease) {
        _triggerOpenHaptic();
      } else if (!shouldOpen && crossedBeforeRelease) {
        _triggerDetentHaptic();
      }
    }

    if (mounted && VlMotion.reducedOf(context)) {
      _progress.jumpTo(shouldOpen ? 1.0 : 0.0);
    } else {
      _progress.springTo(
        shouldOpen ? 1.0 : 0.0,
        VlSprings.drawerRelease,
        velocity: normV,
        endsOnArrival: true,
      );
    }
    if (shouldOpen != widget.open) {
      widget.onOpenChanged(shouldOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final reduced = VlMotion.reducedOf(context);
    final cachedDrawer = RepaintBoundary(
      child: VlMotionOverlay(
        child: FocusScope(node: _drawerFocusScope, child: widget.drawer),
      ),
    );
    final cachedChild = RepaintBoundary(child: widget.child);

    return VlGestureIgnoreScope(
      registry: _ignoreRegistry,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final predictiveActive =
                  (widget.backProgress?.value ?? 0.0) > 0.0001;
              final geometryLocked =
                  predictiveActive || _dragging || _progress.value > 0.002;
              final hostChanged =
                  _stableHostWidth == null ||
                  (_stableHostWidth! - w).abs() > 0.5;
              if (_stableDrawerWidth == null ||
                  (!geometryLocked && hostChanged)) {
                _stableHostWidth = w;
                _stableDrawerWidth = widget.fullScreen
                    ? w
                    : math.min(
                        400.0,
                        math.max(276.0, (w * 0.86).roundToDouble()),
                      );
              }
              final drawerW = _stableDrawerWidth!;
              _dragWidth = drawerW;
              final isLeft = widget.placement == Alignment.centerLeft;

              final drawerHost = Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _onPointerDown,
                onPointerMove: (e) => _onPointerMove(e, isLeft),
                onPointerUp: (e) =>
                    _onPointerUpOrCancel(e.pointer, isLeft, canceled: false),
                onPointerCancel: (e) =>
                    _onPointerUpOrCancel(e.pointer, isLeft, canceled: true),
                child: AnimatedBuilder(
                  animation: widget.backProgress == null
                      ? _progress
                      : Listenable.merge([_progress, widget.backProgress!]),
                  builder: (context, _) {
                    final bp = widget.backProgress?.value ?? 0.0;
                    final p = (_progress.value * (1.0 - bp)).clamp(0.0, 1.0);
                    final shift = drawerW * p * (isLeft ? 1 : -1);
                    final drawerScale = reduced
                        ? 1.0
                        : (_sunkenScale + (1.0 - _sunkenScale) * p);
                    final drawerOpacity = reduced
                        ? (widget.open ? 1.0 : 0.0)
                        : (0.65 + 0.35 * p).clamp(0.0, 1.0);
                    final drawerDimAlpha = reduced
                        ? 0.0
                        : ((t.isDark ? 0.30 : 0.14) * (1.0 - p)).clamp(
                            0.0,
                            1.0,
                          );
                    // Cast edge shadow from the sliding main surface onto the
                    // stationary sidebar underneath: lifts in smoothly at the
                    // start of the gesture and progressively fades down to 0
                    // as the sidebar opens to full visibility.
                    final mainShadowAlpha = (!reduced && p > 0.002 && p < 0.998)
                        ? ((t.isDark ? 0.42 : 0.18) *
                                  math.min(1.0, p / 0.08) *
                                  (1.0 - p))
                              .clamp(0.0, 1.0)
                        : 0.0;
                    final cornerR = (!reduced && p > 0.002)
                        ? widget.contentCornerRadius.clamp(0.0, 200.0)
                        : 0.0;
                    final hasRoundedEdge = cornerR > 0.5;
                    final mainEdgeRadius = hasRoundedEdge
                        ? BorderRadius.horizontal(
                            left: isLeft
                                ? Radius.circular(cornerR)
                                : Radius.zero,
                            right: !isLeft
                                ? Radius.circular(cornerR)
                                : Radius.zero,
                          )
                        : BorderRadius.zero;
                    final drawerScaleAlignment = isLeft
                        ? Alignment.centerLeft
                        : Alignment.centerRight;
                    return ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Full-bleed unscaled drawer backdrop: spans every
                          // screen edge so scaling the drawer never leaks a
                          // contrasting strip at top, bottom, or side bezels.
                          Positioned.fill(
                            child: p > 0.002
                                ? (widget.drawerBackdropBuilder?.call(
                                        context,
                                        drawerScale,
                                      ) ??
                                      ColoredBox(color: t.bgSurface))
                                : const SizedBox.shrink(),
                          ),
                          // Stationary sidebar underneath: anchored flush to the
                          // outer bezel while scaling smoothly up from its
                          // recessed state as the main surface slides aside.
                          Positioned(
                            top: 0,
                            bottom: 0,
                            left: isLeft ? 0 : null,
                            right: isLeft ? null : 0,
                            width: drawerW,
                            child: SizedBox(
                              width: drawerW,
                              child: Offstage(
                                offstage: p <= 0.002,
                                child: TickerMode(
                                  enabled: p > 0.002,
                                  child: AnimatedOpacity(
                                    duration: reduced
                                        ? VlMotion.reducedFade
                                        : Duration.zero,
                                    opacity: drawerOpacity,
                                    child: Transform.scale(
                                      scale: drawerScale,
                                      alignment: drawerScaleAlignment,
                                      child: widget.drawerBackdropBuilder != null
                                          ? cachedDrawer
                                          : Container(
                                              color: t.bgSurface,
                                              child: cachedDrawer,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Full-bleed recessed depth shadow applied across the
                          // sidebar underneath the sliding main surface, fading
                          // smoothly down to 0 as p reaches 1.0.
                          if (p > 0.002 && drawerDimAlpha > 0.001)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ColoredBox(
                                  key: const ValueKey(
                                    'vl-push-drawer-recessed-shadow',
                                  ),
                                  color: Colors.black.withValues(
                                    alpha: drawerDimAlpha,
                                  ),
                                ),
                              ),
                            ),
                          // Main surface sliding cleanly over the stationary
                          // drawer without dimming the main content.
                          IgnorePointer(
                            ignoring: widget.fullScreen && p >= 0.995,
                            child: ExcludeFocus(
                              excluding: p > 0.5,
                              child: Transform.translate(
                                offset: Offset(shift, 0),
                                child: DecoratedBox(
                                  key: const ValueKey(
                                    'vl-push-drawer-main-shell',
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: hasRoundedEdge
                                        ? mainEdgeRadius
                                        : null,
                                    boxShadow: mainShadowAlpha > 0.001
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: mainShadowAlpha,
                                              ),
                                              blurRadius: 24,
                                              offset: Offset(
                                                isLeft ? -4 : 4,
                                                0,
                                              ),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: mainEdgeRadius,
                                    clipBehavior: hasRoundedEdge
                                        ? Clip.antiAlias
                                        : Clip.none,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        cachedChild,
                                        if (p > 0.01 &&
                                            (!widget.fullScreen || p < 0.995))
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () =>
                                                widget.onOpenChanged(false),
                                            child: const SizedBox.expand(),
                                          ),
                                      ],
                                    ),
                                  ),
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
              final overlayParallax = widget.overlayParallaxProgress;
              if (overlayParallax == null) return drawerHost;
              return AnimatedBuilder(
                animation: overlayParallax,
                builder: (context, child) {
                  final ox = reduced
                      ? 0.0
                      : -w * 0.5 * overlayParallax.value.clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(ox, 0),
                    child: child,
                  );
                },
                child: drawerHost,
              );
            },
          ),
          if (widget.overlay != null) widget.overlay!,
        ],
      ),
    );
  }
}
