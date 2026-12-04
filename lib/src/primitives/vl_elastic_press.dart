import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart' show VlGestureIgnoreScope;
import '../theme/motion.dart';
import '../theme/vl_spring.dart';

/// Live elastic press transform snapshot emitted by [VlElasticPress].
typedef VlElasticMotion = ({Offset offset, double scale, bool pressed});

/// Tactile press & out-of-bounds elastic drag wrapper for buttons.
///
/// While pressed, the child smoothly swells up; dragging the pointer past the
/// button's bounds magnetically pulls the surface in 2D with asymptotic
/// rubber-band resistance (strictly axis-aligned with zero angle tilt/shear).
/// Releasing snaps back with an under-damped spring bounce.
///
/// Inside scrollable containers, participates in Flutter's [GestureArena] so:
/// - Mouse drags and touch press-and-drag gestures claim the arena and pull the
///   button smoothly in 360° without fighting or triggering page scroll.
/// - Quick vertical touch swipes still yield to the enclosing [Scrollable].
/// - Quick taps and stationary hold-releases continue to trigger child taps.
class VlElasticPress extends StatefulWidget {
  const VlElasticPress({
    super.key,
    this.enabled = true,
    this.maxSwell,
    this.maxPull = 12.0,
    this.applyTransform = true,
    this.onPressedChanged,
    this.onMotionChanged,
    required this.child,
  });

  final bool enabled;

  /// Optional explicit swell factor (e.g. `0.16` scales to `1.16x`). When null,
  /// adapts automatically to the button's measured width so compact circular
  /// icon buttons swell noticeably (`~1.16x`) while wide CTA buttons stay subtle.
  final double? maxSwell;

  /// Maximum asymptotic magnetic pull distance in logical pixels.
  final double maxPull;

  /// Whether this widget applies the scale/translation [Transform] directly to
  /// [child]. Set to `false` when a parent (such as [VlActivityBar]) mirrors
  /// the live transform reported via [onMotionChanged] in an elevated layer.
  final bool applyTransform;

  /// Notified when an elastic press-hold begins or ends so morphing buttons can
  /// keep their rounded pressed & brightened state alive while dragged.
  final ValueChanged<bool>? onPressedChanged;

  /// Notified on every motion tick with the live `(offset, scale, pressed)`
  /// state so composite containers can synchronize shared pills or overlays.
  final ValueChanged<VlElasticMotion>? onMotionChanged;

  final Widget child;

  @override
  State<VlElasticPress> createState() => _VlElasticPressState();
}

class _VlElasticPressState extends State<VlElasticPress>
    with TickerProviderStateMixin {
  static final SpringDescription _pressSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.22,
      );

  static final SpringDescription _trackSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 90),
        bounce: 0.0,
      );

  static final SpringDescription _releaseSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
        bounce: 0.28,
      );

  final GlobalKey _boxKey = GlobalKey();

  late final VlSpring _swell = VlSpring(this, 0.0, rest: 1e-3);
  late final VlSpring _followX = VlSpring(this, 0.0, rest: 0.12);
  late final VlSpring _followY = VlSpring(this, 0.0, rest: 0.12);
  late final Listenable _motion = Listenable.merge([
    _swell,
    _followX,
    _followY,
  ]);

  int? _pointer;
  bool _dragAccepted = false;
  Offset _pressDownGlobal = Offset.zero;
  Size _measuredSize = const Size(40, 40);
  ScrollPosition? _observedScroll;

  double get _resolvedMaxSwell =>
      widget.maxSwell ??
      (7.5 / math.max(38.0, _measuredSize.width)).clamp(0.03, 0.18);

  double get _resolvedMaxPull =>
      widget.maxPull.clamp(4.0, math.max(8.0, _measuredSize.shortestSide * 0.42));

  @override
  void initState() {
    super.initState();
    _motion.addListener(_emitMotion);
  }

  @override
  void didUpdateWidget(covariant VlElasticPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointer != null) {
      _releasePointer(animate: true);
    }
  }

  @override
  void dispose() {
    _motion.removeListener(_emitMotion);
    _detachScrollObserver();
    if (_pointer != null) {
      VlGestureIgnoreScope.maybeRegistryOf(context)?.releasePointer(_pointer!);
      _pointer = null;
    }
    _swell.dispose();
    _followX.dispose();
    _followY.dispose();
    super.dispose();
  }

  void _emitMotion() {
    final cb = widget.onMotionChanged;
    if (cb == null) return;
    final s = _swell.value;
    final tx = _followX.value;
    final ty = _followY.value;
    final scale = (1.0 + _resolvedMaxSwell * s).clamp(0.92, 1.32);
    cb((offset: Offset(tx, ty), scale: scale, pressed: _pointer != null));
  }

  Axis? _enclosingScrollAxis() {
    if (!mounted) return null;
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable == null) return null;
    return axisDirectionToAxis(scrollable.axisDirection);
  }

  void _attachScrollObserver() {
    _detachScrollObserver();
    final pos = Scrollable.maybeOf(context)?.position;
    if (pos == null) return;
    _observedScroll = pos;
    pos.isScrollingNotifier.addListener(_onScrollStateChanged);
  }

  void _detachScrollObserver() {
    _observedScroll?.isScrollingNotifier.removeListener(_onScrollStateChanged);
    _observedScroll = null;
  }

  void _onScrollStateChanged() {
    if (_dragAccepted) return;
    if (_observedScroll?.isScrollingNotifier.value == true && _pointer != null) {
      _releasePointer(animate: true);
    }
  }

  void _onArenaAccepted() {
    _dragAccepted = true;
  }

  void _onArenaRejected() {
    // Only release if an ancestor scrollable actually stole the gesture;
    // a child TapGestureRecognizer winning on PointerUp is already handled by
    // _onPointerUp.
    if (_pointer != null && _observedScroll?.isScrollingNotifier.value == true) {
      _releasePointer(animate: true);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (VlMotion.reducedOf(context)) {
      _pointer = e.pointer;
      widget.onPressedChanged?.call(true);
      _emitMotion();
      return;
    }

    final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      _measuredSize = box.size;
    }

    _pointer = e.pointer;
    _dragAccepted = false;
    _pressDownGlobal = e.position;
    VlGestureIgnoreScope.maybeRegistryOf(context)?.ignorePointer(e.pointer);
    _attachScrollObserver();
    widget.onPressedChanged?.call(true);
    _swell.springTo(1.0, _pressSpring);
    _emitMotion();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    if (!widget.enabled || VlMotion.reducedOf(context)) {
      return;
    }
    final delta = e.position - _pressDownGlobal;
    final limit = _resolvedMaxPull;
    final targetX = vlRubberBand(delta.dx * 0.36, limit, coefficient: 0.55);
    final targetY = vlRubberBand(delta.dy * 0.36, limit, coefficient: 0.55);
    _followX.springTo(targetX, _trackSpring);
    _followY.springTo(targetY, _trackSpring);
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    _releasePointer(animate: true);
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _releasePointer(animate: true);
  }

  void _releasePointer({required bool animate}) {
    final ptr = _pointer;
    if (ptr == null) return;
    _pointer = null;
    _dragAccepted = false;
    _detachScrollObserver();
    if (mounted) {
      VlGestureIgnoreScope.maybeRegistryOf(context)?.releasePointer(ptr);
    }
    widget.onPressedChanged?.call(false);

    if (!animate || (mounted && VlMotion.reducedOf(context))) {
      _swell.jumpTo(0.0);
      _followX.jumpTo(0.0);
      _followY.jumpTo(0.0);
      _emitMotion();
      return;
    }
    _swell.springTo(0.0, _releaseSpring);
    _followX.springTo(0.0, _releaseSpring);
    _followY.springTo(0.0, _releaseSpring);
    _emitMotion();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final reduced = VlMotion.reducedOf(context);
    final Widget body = KeyedSubtree(key: _boxKey, child: widget.child);

    final Widget interactive = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: reduced
          ? body
          : AnimatedBuilder(
              animation: _motion,
              child: body,
              builder: (context, child) {
                if (!widget.applyTransform) return child!;
                final s = _swell.value;
                final tx = _followX.value;
                final ty = _followY.value;
                if (s.abs() < 1e-4 && tx.abs() < 0.05 && ty.abs() < 0.05) {
                  return child!;
                }

                final swellScale = (1.0 + _resolvedMaxSwell * s).clamp(
                  0.92,
                  1.32,
                );
                final matrix = Matrix4.identity()
                  ..setEntry(0, 3, tx)
                  ..setEntry(1, 3, ty)
                  ..setEntry(0, 0, swellScale)
                  ..setEntry(1, 1, swellScale);

                return Transform(
                  alignment: Alignment.center,
                  transform: matrix,
                  child: child,
                );
              },
            ),
    );

    if (reduced) {
      return interactive;
    }

    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: <Type, GestureRecognizerFactory>{
        _VlElasticDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_VlElasticDragRecognizer>(
              () => _VlElasticDragRecognizer(
                debugOwner: this,
                onArenaAccepted: _onArenaAccepted,
                onArenaRejected: _onArenaRejected,
                scrollAxisGetter: _enclosingScrollAxis,
              ),
              (instance) {
                instance
                  ..onArenaAccepted = _onArenaAccepted
                  ..onArenaRejected = _onArenaRejected
                  ..scrollAxisGetter = _enclosingScrollAxis;
              },
            ),
      },
      child: interactive,
    );
  }
}

/// Participates in the [GestureArena] alongside ancestor [Scrollable] and child
/// [TapGestureRecognizer] instances so elastic button drags never fight scroll:
/// - Precise pointers (mouse/trackpad): claims the arena as soon as the pointer
///   drags `>= kPrecisePointerHitSlop`, before any enclosing scrollable starts.
/// - Touch/stylus: yields to quick scroll-axis swipes while claiming the arena
///   on any cross-axis drag or after a brief `120ms` press-hold once moved
///   `>= 4px` (well below `kTouchSlop = 18px`), while preserving stationary
///   hold-and-release taps.
class _VlElasticDragRecognizer extends OneSequenceGestureRecognizer {
  _VlElasticDragRecognizer({
    super.debugOwner,
    required this.onArenaAccepted,
    required this.onArenaRejected,
    this.scrollAxisGetter,
  });

  VoidCallback onArenaAccepted;
  VoidCallback onArenaRejected;
  Axis? Function()? scrollAxisGetter;

  static const Duration _touchHoldDuration = Duration(milliseconds: 120);

  int? _pointer;
  PointerDeviceKind _kind = PointerDeviceKind.touch;
  Offset _initialGlobal = Offset.zero;
  Offset _lastGlobal = Offset.zero;
  bool _accepted = false;
  bool _holdReady = false;
  Timer? _holdTimer;

  @override
  String get debugDescription => 'vlElasticDrag';

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    if (_pointer != null) return false;
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons != kPrimaryMouseButton) {
      return false;
    }
    return super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _kind = event.kind;
    _initialGlobal = event.position;
    _lastGlobal = event.position;
    _accepted = false;
    _holdReady = false;
    _cancelTimer();
    if (_kind != PointerDeviceKind.mouse &&
        _kind != PointerDeviceKind.trackpad) {
      _holdTimer = Timer(_touchHoldDuration, _onHoldElapsed);
    }
  }

  void _onHoldElapsed() {
    _holdTimer = null;
    if (_pointer == null || _accepted) return;
    _holdReady = true;
    if ((_lastGlobal - _initialGlobal).distance >= 4.0) {
      _claimArena();
    }
  }

  void _claimArena() {
    if (_accepted || _pointer == null) return;
    _accepted = true;
    _cancelTimer();
    resolve(GestureDisposition.accepted);
    onArenaAccepted();
  }

  void _cancelTimer() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      _lastGlobal = event.position;
      if (!_accepted) {
        final delta = event.position - _initialGlobal;
        if (_kind == PointerDeviceKind.mouse ||
            _kind == PointerDeviceKind.trackpad) {
          if (delta.distance >= kPrecisePointerHitSlop) {
            _claimArena();
          }
        } else {
          if (_holdReady && delta.distance >= 4.0) {
            _claimArena();
          } else {
            final scrollAxis = scrollAxisGetter?.call();
            if (scrollAxis == Axis.vertical &&
                delta.dx.abs() >= 10.0 &&
                delta.dx.abs() > delta.dy.abs() * 1.25) {
              _claimArena();
            } else if (scrollAxis == Axis.horizontal &&
                delta.dy.abs() >= 10.0 &&
                delta.dy.abs() > delta.dx.abs() * 1.25) {
              _claimArena();
            }
          }
        }
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _cancelTimer();
      if (!_accepted) {
        resolve(GestureDisposition.rejected);
      }
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void acceptGesture(int pointer) {
    super.acceptGesture(pointer);
    if (pointer == _pointer && !_accepted) {
      _accepted = true;
      _cancelTimer();
      onArenaAccepted();
    }
  }

  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    if (pointer == _pointer) {
      _cancelTimer();
      _accepted = false;
      _holdReady = false;
      stopTrackingPointer(pointer);
      onArenaRejected();
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _cancelTimer();
    _pointer = null;
    _accepted = false;
    _holdReady = false;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}
