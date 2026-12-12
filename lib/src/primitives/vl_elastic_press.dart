import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart'
    show VlGestureIgnoreRegistry, VlGestureIgnoreScope;
import '../theme/motion.dart';
import '../theme/vl_spring.dart';
import 'vl_motion_overlay.dart';

/// Live elastic press transform snapshot emitted by [VlElasticPress].
typedef VlElasticMotion = ({Offset offset, double scale, bool pressed});

/// Tactile press & out-of-bounds elastic drag wrapper for buttons.
///
/// While pressed, the child smoothly swells up; dragging the pointer past the
/// button's bounds magnetically pulls the surface in 2D with asymptotic
/// rubber-band resistance (strictly axis-aligned with zero angle tilt/shear).
/// Releasing snaps back with an under-damped spring bounce.
///
/// While actively pressed, dragged, or rebounding, redirects painting of the
/// live child into an [OverlayPortal] anchored via [CompositedTransformTarget]
/// / [CompositedTransformFollower] so the active button dynamically renders at
/// the topmost z-index above adjacent siblings without unmounting state,
/// resetting corner-morph animations, or moving the hit-test target.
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
    this.transformAlignment = Alignment.center,
    this.elevateWhileActive = true,
    this.captureDrag = true,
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

  /// Whether this widget applies the scale/translation [Transform] directly.
  final bool applyTransform;

  /// Origin for the elastic swell scale transform. Useful when the interactive
  /// hit box carries asymmetric padding around a visual surface.
  final AlignmentGeometry transformAlignment;

  /// Whether to dynamically elevate painting to the topmost [OverlayPortal]
  /// layer while pressed, dragged, or rebounding so neighboring widgets never
  /// paint over the dragged button.
  final bool elevateWhileActive;

  /// Whether to register a [GestureArena] drag recognizer to claim drags from
  /// enclosing scrollables. Defaults to `true` for buttons; set to `false` on
  /// text inputs so press feedback never steals taps, long-presses, or text
  /// selection drags from [EditableText].
  final bool captureDrag;

  /// Notified when an elastic press-hold begins or ends so morphing buttons can
  /// keep their rounded pressed & brightened state alive while dragged.
  final ValueChanged<bool>? onPressedChanged;

  /// Notified on every motion tick with the live `(offset, scale, pressed)`
  /// state so composite containers can synchronize shared pills or indicators.
  final ValueChanged<VlElasticMotion>? onMotionChanged;

  final Widget child;

  @override
  State<VlElasticPress> createState() => _VlElasticPressState();
}

class _VlElasticPressState extends State<VlElasticPress>
    with TickerProviderStateMixin {
  static final Matrix4 _identityMatrix = Matrix4.identity();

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

  final LayerLink _layerLink = LayerLink();
  final VlMotionPortalController _overlayCtrl = VlMotionPortalController();
  final ValueNotifier<bool> _overlayActive = ValueNotifier<bool>(false);
  final ValueNotifier<Size> _hostSize = ValueNotifier<Size>(const Size(40, 40));

  _RenderElasticPaintHost? _paintHost;
  _RenderElasticOverlayMirror? _overlayMirror;
  VlGestureIgnoreRegistry? _gestureRegistry;
  bool _hasOverlay = false;
  bool _overlaySyncScheduled = false;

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

  bool get _hasActiveMotion =>
      _pointer != null ||
      _swell.value.abs() >= 1e-4 ||
      _followX.value.abs() >= 0.05 ||
      _followY.value.abs() >= 0.05;

  @override
  void initState() {
    super.initState();
    _motion.addListener(_onMotionTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasOverlay = VlMotionPortal.hasHostOf(context);
    _gestureRegistry = VlGestureIgnoreScope.maybeRegistryOf(context);
  }

  @override
  void didUpdateWidget(covariant VlElasticPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointer != null) {
      _releasePointer(animate: true);
    }
    if (!widget.elevateWhileActive && _overlayActive.value) {
      _syncOverlayPortal();
    }
  }

  @override
  void dispose() {
    _motion.removeListener(_onMotionTick);
    _detachScrollObserver();
    if (_pointer != null) {
      _gestureRegistry?.releasePointer(_pointer!);
      _pointer = null;
    }
    _paintHost = null;
    _overlayMirror = null;
    _overlayActive.dispose();
    _hostSize.dispose();
    _swell.dispose();
    _followX.dispose();
    _followY.dispose();
    super.dispose();
  }

  void _onMotionTick() {
    _emitMotion();
    _syncOverlayPortal();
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

  void _syncOverlayPortal({bool bringToFront = false}) {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final wantOverlay =
        widget.enabled &&
        widget.applyTransform &&
        widget.elevateWhileActive &&
        _hasOverlay &&
        !reduced &&
        _hasActiveMotion;
    if (wantOverlay) {
      final host = _paintHost;
      if (host != null && host.hasSize) {
        _measuredSize = host.size;
        if (_hostSize.value != host.size) {
          _hostSize.value = host.size;
        }
      }
      if (_measuredSize.isEmpty) return;
    }
    if (!bringToFront &&
        wantOverlay == _overlayCtrl.isShowing &&
        wantOverlay == _overlayActive.value) {
      return;
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      if (_overlaySyncScheduled) return;
      _overlaySyncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _overlaySyncScheduled = false;
        _syncOverlayPortal(bringToFront: bringToFront);
      });
      return;
    }
    if (wantOverlay) {
      // Calling show() assigns a fresh monotonic zOrderIndex in Flutter's
      // OverlayPortal so the most recently pressed/dragged button is always
      // dynamically painted on top of every other sibling and rebounding layer.
      if (bringToFront || !_overlayCtrl.isShowing) {
        _overlayCtrl.show(bringToFront: true);
      }
    } else {
      if (_overlayCtrl.isShowing) {
        _overlayCtrl.hide();
      }
    }
    if (_overlayActive.value != wantOverlay) {
      _overlayActive.value = wantOverlay;
    }
    _paintHost?.redirectToOverlay = wantOverlay;
    if (wantOverlay) {
      _overlayMirror?.markNeedsPaint();
    }
  }

  void _onSourceMarkedNeedsPaint() {
    final mirror = _overlayMirror;
    if (mirror != null && mirror.attached) {
      mirror.markNeedsPaint();
    }
  }

  void _onHostLayout(Size size) {
    _measuredSize = size;
    if (_hostSize.value == size) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _hostSize.value != size) {
          _hostSize.value = size;
        }
      });
    } else {
      _hostSize.value = size;
    }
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

    final host = _paintHost;
    if (host != null && host.hasSize) {
      _measuredSize = host.size;
      if (_hostSize.value != host.size) {
        _hostSize.value = host.size;
      }
    }

    _pointer = e.pointer;
    _dragAccepted = false;
    _pressDownGlobal = e.position;
    _gestureRegistry?.ignorePointer(e.pointer);
    _attachScrollObserver();
    widget.onPressedChanged?.call(true);
    _swell.springTo(1.0, _pressSpring);
    _emitMotion();
    _syncOverlayPortal(bringToFront: true);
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
    _gestureRegistry?.releasePointer(ptr);
    widget.onPressedChanged?.call(false);

    if (!animate || (mounted && VlMotion.reducedOf(context))) {
      _swell.jumpTo(0.0);
      _followX.jumpTo(0.0);
      _followY.jumpTo(0.0);
      _emitMotion();
      _syncOverlayPortal();
      return;
    }
    _swell.springTo(0.0, _releaseSpring);
    _followX.springTo(0.0, _releaseSpring);
    _followY.springTo(0.0, _releaseSpring);
    _emitMotion();
    _syncOverlayPortal();
  }

  Matrix4 _currentMatrix() {
    final s = _swell.value;
    final tx = _followX.value;
    final ty = _followY.value;
    final swellScale = (1.0 + _resolvedMaxSwell * s).clamp(0.92, 1.32);
    return Matrix4.identity()
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty)
      ..setEntry(0, 0, swellScale)
      ..setEntry(1, 1, swellScale);
  }

  Widget _buildElevatedOverlay() {
    return Positioned.fill(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            child: Align(
              alignment: Alignment.topLeft,
              child: ValueListenableBuilder<Size>(
                valueListenable: _hostSize,
                builder: (context, size, _) => SizedBox(
                  width: size.width,
                  height: size.height,
                  child: AnimatedBuilder(
                    animation: _motion,
                    builder: (context, mirror) => Transform(
                      alignment: widget.transformAlignment,
                      transform: _currentMatrix(),
                      child: mirror,
                    ),
                    child: _VlElasticOverlayMirror(
                      sourceGetter: () => _paintHost,
                      onMirrorChanged: (mirror) => _overlayMirror = mirror,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final reduced = VlMotion.reducedOf(context);
    final useOverlay =
        widget.applyTransform && widget.elevateWhileActive && _hasOverlay;

    Widget content;
    if (reduced) {
      content = widget.child;
    } else if (useOverlay) {
      final paintHost = ValueListenableBuilder<bool>(
        valueListenable: _overlayActive,
        child: widget.child,
        builder: (context, redirected, child) => _VlElasticPaintHost(
          redirectToOverlay: redirected,
          onHostChanged: (host) => _paintHost = host,
          onNeedsOverlayRepaint: _onSourceMarkedNeedsPaint,
          onLayoutSize: _onHostLayout,
          child: child,
        ),
      );
      content = VlMotionPortal(
        controller: _overlayCtrl,
        overlayChildBuilder: (_) => _buildElevatedOverlay(),
        child: CompositedTransformTarget(link: _layerLink, child: paintHost),
      );
    } else {
      final paintHost = _VlElasticPaintHost(
        redirectToOverlay: false,
        onHostChanged: (host) => _paintHost = host,
        onNeedsOverlayRepaint: null,
        onLayoutSize: _onHostLayout,
        child: widget.child,
      );
      content = widget.applyTransform
          ? AnimatedBuilder(
              animation: _motion,
              child: paintHost,
              builder: (context, child) {
                final s = _swell.value;
                final tx = _followX.value;
                final ty = _followY.value;
                final transform =
                    (s.abs() < 1e-4 && tx.abs() < 0.05 && ty.abs() < 0.05)
                    ? _identityMatrix
                    : _currentMatrix();
                // Always keep the Transform node mounted (with identity at
                // rest) so animating in/out of swell never reparents or
                // unmounts stateful children such as EditableText/TextField.
                return Transform(
                  alignment: widget.transformAlignment,
                  transform: transform,
                  child: child,
                );
              },
            )
          : paintHost;
    }

    final Widget interactive = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: content,
    );

    if (reduced || !widget.captureDrag) {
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

/// Inline host for [VlElasticPress]'s live child. Keeps layout, state,
/// hit-testing, and semantics completely intact in-place while optionally
/// suppressing inline painting so [_VlElasticOverlayMirror] can paint the exact
/// same live child in the topmost [OverlayPortal] layer.
class _VlElasticPaintHost extends SingleChildRenderObjectWidget {
  const _VlElasticPaintHost({
    required this.redirectToOverlay,
    required this.onHostChanged,
    required this.onNeedsOverlayRepaint,
    required this.onLayoutSize,
    super.child,
  });

  final bool redirectToOverlay;
  final ValueChanged<_RenderElasticPaintHost?> onHostChanged;
  final VoidCallback? onNeedsOverlayRepaint;
  final ValueChanged<Size> onLayoutSize;

  @override
  _RenderElasticPaintHost createRenderObject(BuildContext context) {
    final ro = _RenderElasticPaintHost(
      redirectToOverlay,
      onNeedsOverlayRepaint: onNeedsOverlayRepaint,
      onLayoutSize: onLayoutSize,
    );
    onHostChanged(ro);
    return ro;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderElasticPaintHost renderObject,
  ) {
    onHostChanged(renderObject);
    renderObject
      ..redirectToOverlay = redirectToOverlay
      ..onNeedsOverlayRepaint = onNeedsOverlayRepaint
      ..onLayoutSize = onLayoutSize;
  }

  @override
  void didUnmountRenderObject(_RenderElasticPaintHost renderObject) {
    onHostChanged(null);
  }
}

class _RenderElasticPaintHost extends RenderProxyBox {
  _RenderElasticPaintHost(
    this._redirectToOverlay, {
    required this.onNeedsOverlayRepaint,
    required this.onLayoutSize,
  });

  bool _redirectToOverlay;
  VoidCallback? onNeedsOverlayRepaint;
  ValueChanged<Size> onLayoutSize;

  bool get redirectToOverlay => _redirectToOverlay;
  set redirectToOverlay(bool value) {
    if (_redirectToOverlay == value) return;
    _redirectToOverlay = value;
    markNeedsPaint();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  void performLayout() {
    super.performLayout();
    if (hasSize) {
      onLayoutSize(size);
    }
  }

  @override
  void markNeedsPaint() {
    super.markNeedsPaint();
    if (_redirectToOverlay) {
      onNeedsOverlayRepaint?.call();
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_redirectToOverlay) {
      // Child painting is redirected to _RenderElasticOverlayMirror in the
      // OverlayPortal so the dragged button paints dynamically on top of all
      // siblings without double-painting or reparenting its Element tree.
      return;
    }
    super.paint(context, offset);
  }
}

/// Topmost [OverlayPortal] mirror that paints [_RenderElasticPaintHost.child]
/// directly inside the elevated [Transform] layer.
class _VlElasticOverlayMirror extends LeafRenderObjectWidget {
  const _VlElasticOverlayMirror({
    required this.sourceGetter,
    required this.onMirrorChanged,
  });

  final _RenderElasticPaintHost? Function() sourceGetter;
  final ValueChanged<_RenderElasticOverlayMirror?> onMirrorChanged;

  @override
  _RenderElasticOverlayMirror createRenderObject(BuildContext context) {
    final ro = _RenderElasticOverlayMirror(sourceGetter: sourceGetter);
    onMirrorChanged(ro);
    return ro;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderElasticOverlayMirror renderObject,
  ) {
    onMirrorChanged(renderObject);
    renderObject.sourceGetter = sourceGetter;
  }

  @override
  void didUnmountRenderObject(_RenderElasticOverlayMirror renderObject) {
    onMirrorChanged(null);
  }
}

class _RenderElasticOverlayMirror extends RenderBox {
  _RenderElasticOverlayMirror({required this.sourceGetter});

  _RenderElasticPaintHost? Function() sourceGetter;

  @override
  bool get isRepaintBoundary => true;

  @override
  void performLayout() {
    size = constraints.biggest;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final source = sourceGetter();
    if (source == null || !source.attached || source.debugNeedsLayout) return;
    final child = source.child;
    if (child == null || !child.attached || child.debugNeedsLayout) return;
    context.paintChild(child, offset);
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
