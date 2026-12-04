import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart' show VlGestureIgnoreScope;
import '../theme/motion.dart';
import '../theme/vl_spring.dart';

/// Tactile liquid-glass press & out-of-bounds elastic drag wrapper for buttons.
///
/// While pressed, the child smoothly swells up; dragging the pointer past the
/// button's bounds magnetically pulls the surface with asymptotic rubber-band
/// resistance and applies a volume-preserving 2D directional stretch along the
/// exact pull vector. Releasing snaps back with an under-damped liquid-glass
/// spring bounce. Automatically yields to enclosing [Scrollable] drags and
/// disables all displacement/scale under Reduced Motion.
class VlElasticPress extends StatefulWidget {
  const VlElasticPress({
    super.key,
    this.enabled = true,
    this.maxSwell,
    this.maxPull = 12.0,
    this.stretchStrength = 0.14,
    this.onPressedChanged,
    required this.child,
  });

  final bool enabled;

  /// Optional explicit swell factor (e.g. `0.16` scales to `1.16x`). When null,
  /// adapts automatically to the button's measured width so compact circular
  /// icon buttons swell noticeably (`~1.17x`) while wide CTA buttons stay subtle.
  final double? maxSwell;

  /// Maximum asymptotic magnetic pull distance in logical pixels.
  final double maxPull;

  /// Directional liquid-glass elongation strength along the pull axis.
  final double stretchStrength;

  /// Notified when an elastic press-hold begins or ends so morphing buttons can
  /// keep their rounded pressed state alive while dragged past their bounds.
  final ValueChanged<bool>? onPressedChanged;

  final Widget child;

  @override
  State<VlElasticPress> createState() => _VlElasticPressState();
}

class _VlElasticPressState extends State<VlElasticPress>
    with TickerProviderStateMixin {
  static final SpringDescription _pressSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.24,
      );

  static final SpringDescription _trackSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 90),
        bounce: 0.0,
      );

  static final SpringDescription _releaseSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
        bounce: 0.30,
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
  Offset _pressDownGlobal = Offset.zero;
  Size _measuredSize = const Size(40, 40);
  ScrollPosition? _observedScroll;

  double get _resolvedMaxSwell =>
      widget.maxSwell ??
      (7.5 / math.max(38.0, _measuredSize.width)).clamp(0.03, 0.18);

  double get _resolvedMaxPull =>
      widget.maxPull.clamp(4.0, math.max(8.0, _measuredSize.shortestSide * 0.42));

  @override
  void didUpdateWidget(covariant VlElasticPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointer != null) {
      _releasePointer(animate: true);
    }
  }

  @override
  void dispose() {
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
    if (_observedScroll?.isScrollingNotifier.value == true && _pointer != null) {
      _releasePointer(animate: true);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (VlMotion.reducedOf(context)) return;

    final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      _measuredSize = box.size;
    }

    _pointer = e.pointer;
    _pressDownGlobal = e.position;
    VlGestureIgnoreScope.maybeRegistryOf(context)?.ignorePointer(e.pointer);
    _attachScrollObserver();
    widget.onPressedChanged?.call(true);
    _swell.springTo(1.0, _pressSpring);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    if (!widget.enabled || VlMotion.reducedOf(context)) {
      _releasePointer(animate: false);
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
    _detachScrollObserver();
    if (mounted) {
      VlGestureIgnoreScope.maybeRegistryOf(context)?.releasePointer(ptr);
    }
    widget.onPressedChanged?.call(false);

    if (!animate || (mounted && VlMotion.reducedOf(context))) {
      _swell.jumpTo(0.0);
      _followX.jumpTo(0.0);
      _followY.jumpTo(0.0);
      return;
    }
    _swell.springTo(0.0, _releaseSpring);
    _followX.springTo(0.0, _releaseSpring);
    _followY.springTo(0.0, _releaseSpring);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || VlMotion.reducedOf(context)) {
      return widget.child;
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: AnimatedBuilder(
        animation: _motion,
        child: KeyedSubtree(key: _boxKey, child: widget.child),
        builder: (context, child) {
          final s = _swell.value;
          final tx = _followX.value;
          final ty = _followY.value;
          if (s.abs() < 1e-4 && tx.abs() < 0.05 && ty.abs() < 0.05) {
            return child!;
          }

          final swellScale = (1.0 + _resolvedMaxSwell * s).clamp(0.92, 1.32);
          final dist = math.sqrt(tx * tx + ty * ty);
          double m00 = swellScale;
          double m01 = 0.0;
          double m10 = 0.0;
          double m11 = swellScale;

          if (dist > 0.15 && widget.stretchStrength > 0.0) {
            final c = tx / dist;
            final sn = ty / dist;
            final norm = vlSaturate(
              dist / math.max(4.0, _resolvedMaxPull * 0.72),
            );
            final widthAtten = (68.0 / math.max(68.0, _measuredSize.width))
                .clamp(0.35, 1.0);
            final k = widget.stretchStrength * widthAtten * norm;
            final a = 1.0 + k;
            final b = 1.0 / math.sqrt(a);
            m00 = swellScale * (a * c * c + b * sn * sn);
            m01 = swellScale * ((a - b) * c * sn);
            m10 = m01;
            m11 = swellScale * (a * sn * sn + b * c * c);
          }

          final matrix = Matrix4(
            m00,
            m10,
            0.0,
            0.0,
            m01,
            m11,
            0.0,
            0.0,
            0.0,
            0.0,
            1.0,
            0.0,
            tx,
            ty,
            0.0,
            1.0,
          );

          return Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: child,
          );
        },
      ),
    );
  }
}
