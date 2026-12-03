import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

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

class VlGestureIgnoreZone extends StatelessWidget {
  const VlGestureIgnoreZone({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final registry = VlGestureIgnoreScope.maybeRegistryOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => registry?.ignorePointer(e.pointer),
      onPointerUp: (e) => registry?.releasePointer(e.pointer),
      onPointerCancel: (e) => registry?.releasePointer(e.pointer),
      child: child,
    );
  }
}

/// Bidirectional mobile push-drawer (left or right placement) pushing main surface cleanly.
class VlPushDrawer extends StatefulWidget {
  const VlPushDrawer({
    super.key,
    required this.open,
    required this.onOpenChanged,
    required this.drawer,
    required this.child,
    this.overlay,
    this.overlayParallaxProgress,
    this.placement = Alignment.centerLeft,
    this.disabled = false,
    this.contentCornerRadius = 0.0,
    this.backProgress,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final Widget drawer;
  final Widget child;
  final Widget? overlay;

  /// Optional secondary push-page visibility progress (`0..1`). Shifts the
  /// underlying page leftward by `0.5x` screen width in lockstep with the
  /// incoming push page.
  final ValueListenable<double>? overlayParallaxProgress;

  final Alignment placement;
  final bool disabled;
  final double contentCornerRadius;

  /// Android predictive-back progress (0..1); slides the drawer closed in
  /// step with the system back gesture.
  final ValueListenable<double>? backProgress;

  @override
  State<VlPushDrawer> createState() => _VlPushDrawerState();
}

class _VlPushDrawerState extends State<VlPushDrawer>
    with SingleTickerProviderStateMixin {
  late final VlSpring _progress = VlSpring(this, widget.open ? 1.0 : 0.0);
  final VlGestureIgnoreRegistry _ignoreRegistry = VlGestureIgnoreRegistry();
  double _dragWidth = 300;
  double? _stableDrawerWidth;
  double? _stableHostWidth;
  bool _dragging = false;
  int? _activePointer;
  Offset _startPos = Offset.zero;
  double _startProgress = 0.0;
  String _lock = 'none';
  VelocityTracker? _velocityTracker;

  @override
  void didUpdateWidget(covariant VlPushDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && _activePointer != null) {
      _resetGesture();
    }
    if (oldWidget.open != widget.open && !_dragging) {
      final target = widget.open ? 1.0 : 0.0;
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
    final vx = canceled
        ? 0.0
        : (_velocityTracker?.getVelocity().pixelsPerSecond.dx ?? 0.0) *
              (isLeft ? 1 : -1);
    _resetGesture();

    if (!wasHorizontal) return;
    final normV = (vx / math.max(1.0, _dragWidth)).clamp(-3.2, 3.2);
    final fingerProgress = _progress.value;
    final projected = fingerProgress + 0.28 * normV;
    final shouldOpen = projected >= 0.38;

    _progress.springTo(
      shouldOpen ? 1.0 : 0.0,
      VlSprings.drawerRelease,
      velocity: normV,
      endsOnArrival: true,
    );
    if (shouldOpen != widget.open) {
      widget.onOpenChanged(shouldOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final cachedDrawer = RepaintBoundary(child: widget.drawer);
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
              // Lock geometry for the entire open/drag session, not only
              // after the first predictive-back event arrives. Android can
              // report the transient viewport change one frame before the
              // gesture progress reaches Flutter.
              final geometryLocked =
                  predictiveActive || _dragging || _progress.value > 0.002;
              final hostChanged =
                  _stableHostWidth == null ||
                  (_stableHostWidth! - w).abs() > 0.5;
              if (_stableDrawerWidth == null ||
                  (!geometryLocked && hostChanged)) {
                _stableHostWidth = w;
                _stableDrawerWidth = math.min(
                  400.0,
                  math.max(276.0, (w * 0.86).roundToDouble()),
                );
              }
              // Freeze the drawer content width for the whole predictive-back
              // gesture. A one-pixel viewport change is enough to reflow text
              // and palette cards; the visual translation must never relayout
              // the sidebar.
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
                    // Keep the pushed surface clipped to the constant device
                    // corner radius whenever the drawer is visible.
                    final cornerR = p > 0.002
                        ? widget.contentCornerRadius.clamp(0.0, 200.0)
                        : 0.0;
                    final hasRoundedEdge = cornerR > 0.5;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: p > 0.002
                              ? ColoredBox(color: t.bgSurface)
                              : const SizedBox.shrink(),
                        ),
                        // Main surface pushed aside
                        Transform.translate(
                          offset: Offset(shift, 0),
                          child: ClipRRect(
                            borderRadius: hasRoundedEdge
                                ? BorderRadius.horizontal(
                                    left: isLeft
                                        ? Radius.circular(cornerR)
                                        : Radius.zero,
                                    right: !isLeft
                                        ? Radius.circular(cornerR)
                                        : Radius.zero,
                                  )
                                : BorderRadius.zero,
                            clipBehavior: hasRoundedEdge
                                ? Clip.antiAlias
                                : Clip.none,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                cachedChild,
                                if (p > 0.01)
                                  GestureDetector(
                                    onTap: () => widget.onOpenChanged(false),
                                    child: Container(
                                      color: Colors.black.withValues(
                                        alpha: 0.24 * p,
                                      ),
                                    ),
                                  ),
                                // The drawer deliberately has no border; the
                                // rounded clip alone separates it from content.
                              ],
                            ),
                          ),
                        ),
                        // Sliding drawer anchored off-edge, pre-mounted offstage so opening has zero cold-build jank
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
                                child: Transform.translate(
                                  offset: Offset(
                                    (isLeft ? -1.0 : 1.0) * drawerW * (1.0 - p),
                                    0,
                                  ),
                                  child: Container(
                                    color: t.bgSurface,
                                    child: cachedDrawer,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
              final overlayParallax = widget.overlayParallaxProgress;
              if (overlayParallax == null) return drawerHost;
              return AnimatedBuilder(
                animation: overlayParallax,
                builder: (context, child) {
                  final ox = -w * 0.5 * overlayParallax.value.clamp(0.0, 1.0);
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

