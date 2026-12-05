import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_motion_overlay.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

enum VlSwitchSize { sm, md }

class VlSwitch extends StatefulWidget {
  const VlSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.tone = VlTone.primary,
    this.size,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final VlTone tone;

  /// Explicit size override. When omitted, resolves to [VlSwitchSize.md] on
  /// phone/mobile layouts (`vlScale.isPhone`) and [VlSwitchSize.sm] on
  /// desktop/tablet layouts.
  final VlSwitchSize? size;
  final bool disabled;

  @override
  State<VlSwitch> createState() => _VlSwitchState();
}

class _VlSwitchState extends State<VlSwitch> with TickerProviderStateMixin {
  static final SpringDescription _liftPressSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 250),
        bounce: 0.16,
      );

  static final SpringDescription _thumbSettleSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 300),
        bounce: 0.18,
      );

  final GlobalKey _trackKey = GlobalKey();
  final LayerLink _trackLayerLink = LayerLink();
  final VlMotionPortalController _overlayCtrl = VlMotionPortalController();
  final ValueNotifier<bool> _overlayActive = ValueNotifier<bool>(false);

  late final VlSpring _pos = VlSpring(
    this,
    widget.value ? 1.0 : 0.0,
    rest: 1e-3,
  );
  late final VlSpring _lift = VlSpring(this, 0.0, rest: 1e-3);
  late final VlSpring _followY = VlSpring(this, 0.0, rest: 0.08);
  late final Listenable _thumbMotion = Listenable.merge([
    _pos,
    _lift,
    _followY,
  ]);

  bool _hasOverlay = false;
  bool _overlaySyncScheduled = false;
  bool _hovering = false;

  int? _pointer;
  Offset _pressDownGlobal = Offset.zero;
  double _dragStartPos = 0.0;
  bool _dragging = false;
  bool _lastMidSide = false;
  VelocityTracker? _tracker;

  VlSwitchSize _resolveSize(BuildContext context) {
    if (widget.size != null) return widget.size!;
    return context.vlScale.isPhone ? VlSwitchSize.md : VlSwitchSize.sm;
  }

  ({double w, double h, double thumb, double maxTravel, double maxOverX, double maxOverY})
  _metrics(VlSwitchSize resolved) {
    if (resolved == VlSwitchSize.sm) {
      return (
        w: 40.0,
        h: 24.0,
        thumb: 16.0,
        maxTravel: 15.0,
        maxOverX: 10.0,
        maxOverY: 7.0,
      );
    }
    return (
      w: 56.0,
      h: 32.0,
      thumb: 24.0,
      maxTravel: 23.0,
      maxOverX: 14.0,
      maxOverY: 10.0,
    );
  }

  @override
  void initState() {
    super.initState();
    _lastMidSide = widget.value;
    _thumbMotion.addListener(_syncOverlayPortal);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasOverlay = VlMotionPortal.hasHostOf(context);
  }

  @override
  void didUpdateWidget(covariant VlSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && _pointer != null) {
      _cancelPointer();
    }
    if (_pointer == null && oldWidget.value != widget.value) {
      final target = widget.value ? 1.0 : 0.0;
      if (mounted && VlMotion.reducedOf(context)) {
        _pos.jumpTo(target);
      } else {
        _pos.springTo(target, _thumbSettleSpring);
      }
      _lastMidSide = widget.value;
    }
  }

  @override
  void dispose() {
    _thumbMotion.removeListener(_syncOverlayPortal);
    _pos.dispose();
    _lift.dispose();
    _followY.dispose();
    _overlayActive.dispose();
    super.dispose();
  }

  void _syncOverlayPortal({bool bringToFront = false}) {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final hasMotion =
        _pointer != null ||
        _lift.value > 0.002 ||
        _followY.value.abs() > 0.05 ||
        _pos.value < -0.005 ||
        _pos.value > 1.005;
    final wantOverlay = _hasOverlay && !reduced && hasMotion;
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
  }

  void _onPointerDown(PointerDownEvent e) {
    if (widget.disabled || _pointer != null) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    _pointer = e.pointer;
    _pressDownGlobal = e.position;
    _dragStartPos = _pos.value.clamp(0.0, 1.0);
    _dragging = false;
    _lastMidSide = _dragStartPos >= 0.5;
    _tracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);

    if (mounted && VlMotion.reducedOf(context)) {
      return;
    }
    _lift.springTo(1.0, _liftPressSpring);
    _syncOverlayPortal(bringToFront: true);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer || widget.disabled) return;
    _tracker?.addPosition(e.timeStamp, e.position);
    final delta = e.position - _pressDownGlobal;
    if (!_dragging) {
      final slop =
          (e.kind == PointerDeviceKind.mouse ||
              e.kind == PointerDeviceKind.trackpad)
          ? 2.0
          : 5.0;
      if (delta.distance < slop) return;
      _dragging = true;
    }
    if (mounted && VlMotion.reducedOf(context)) return;

    final m = _metrics(_resolveSize(context));
    final rawPos = _dragStartPos + delta.dx / m.maxTravel;
    final maxOvershootRatio = m.maxOverX / m.maxTravel;
    final double targetPos;
    if (rawPos < 0.0) {
      targetPos = vlRubberBand(rawPos, maxOvershootRatio, coefficient: 0.55);
    } else if (rawPos > 1.0) {
      targetPos =
          1.0 +
          vlRubberBand(rawPos - 1.0, maxOvershootRatio, coefficient: 0.55);
    } else {
      targetPos = rawPos;
    }
    final targetY = vlRubberBand(
      delta.dy * 0.34,
      m.maxOverY,
      coefficient: 0.55,
    );

    _pos.springTo(targetPos, VlSprings.follow);
    _followY.springTo(targetY, VlSprings.track);

    final side = targetPos >= 0.5;
    if (side != _lastMidSide) {
      _lastMidSide = side;
      HapticFeedback.selectionClick();
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    final wasDragging = _dragging;
    final vx = _tracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
    _pointer = null;
    _dragging = false;
    _tracker = null;

    final bool nextValue;
    bool shouldCommit = true;
    if (wasDragging) {
      final m = _metrics(_resolveSize(context));
      final rawPos = _dragStartPos + (e.position.dx - _pressDownGlobal.dx) / m.maxTravel;
      if (vx.abs() > 140.0) {
        nextValue = vx > 0;
      } else {
        nextValue = rawPos >= 0.5;
      }
    } else {
      final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
      if (trackBox != null && trackBox.hasSize) {
        shouldCommit = (Offset.zero & trackBox.size)
            .inflate(20.0)
            .contains(trackBox.globalToLocal(e.position));
      }
      nextValue = !widget.value;
    }

    final finalBool = shouldCommit ? nextValue : widget.value;
    final target = finalBool ? 1.0 : 0.0;
    _lastMidSide = finalBool;

    if (mounted && VlMotion.reducedOf(context)) {
      _pos.jumpTo(target);
      _followY.jumpTo(0.0);
      _lift.jumpTo(0.0);
      _syncOverlayPortal();
    } else {
      final wasOvershot = _pos.value < -0.01 || _pos.value > 1.01;
      _pos.springTo(
        target,
        wasOvershot ? VlSprings.edgeReturn : _thumbSettleSpring,
      );
      _followY.springTo(0.0, VlSprings.edgeReturn);
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
      _syncOverlayPortal();
    }

    if (shouldCommit && finalBool != widget.value) {
      widget.onChanged(finalBool);
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _cancelPointer();
  }

  void _onScrollClaimed() {
    if (_pointer == null || _dragging) return;
    _cancelPointer();
  }

  void _cancelPointer() {
    _pointer = null;
    _dragging = false;
    _tracker = null;
    final target = widget.value ? 1.0 : 0.0;
    _lastMidSide = widget.value;
    if (mounted && VlMotion.reducedOf(context)) {
      _pos.jumpTo(target);
      _followY.jumpTo(0.0);
      _lift.jumpTo(0.0);
    } else {
      _pos.springTo(target, VlSprings.edgeReturn);
      _followY.springTo(0.0, VlSprings.edgeReturn);
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    }
    _syncOverlayPortal();
  }

  Widget _buildThumbLayer({
    required VlThemeTokens t,
    required VlAccentColors accent,
    required double w,
    required double h,
    required double thumb,
  }) {
    final travelSpan = w - 9.0 - thumb;
    final draggedDiameter = h * 1.22;

    return AnimatedBuilder(
      animation: _thumbMotion,
      builder: (context, _) {
        final reduced = VlMotion.reducedOf(context);
        final rawVal = _pos.value;
        final clampedVal = rawVal.clamp(0.0, 1.0);
        final lift = reduced ? 0.0 : _lift.value.clamp(0.0, 1.2);
        final dy = reduced ? 0.0 : _followY.value;

        final baseThumbColor = Color.lerp(t.textMuted, accent.ink, clampedVal)!;
        // Brighten muted OFF thumb on press while keeping ON accent ink crisp.
        final thumbColor = Color.lerp(
          baseThumbColor,
          vlPressBrighten(t.textMuted, tokens: t),
          lift.clamp(0.0, 1.0) * (1.0 - clampedVal),
        )!;

        // Resting thumb size matches exact design tokens (12..16 for sm, 20..24
        // for md). While pressed/dragged, swells uniformly into a circle larger
        // than the outer track height (1.22x h) with zero oval distortion.
        final restSize = thumb - 4.0 + 4.0 * clampedVal;
        final hoverSize = (_hovering && lift < 0.05 && !widget.disabled)
            ? restSize * 1.08
            : restSize;
        final targetDiameter =
            hoverSize + (draggedDiameter - hoverSize) * lift;
        final uniformScale = (targetDiameter / math.max(1.0, restSize)).clamp(
          0.9,
          2.6,
        );

        // Anchor center along the exact resting travel line plus elastic
        // out-of-bounds overshoot past both left (< 0) and right (> 1) ends.
        final restLeft = 5.0 + rawVal * travelSpan;
        final top = (h - restSize) / 2.0 + dy;

        final thumbRimAlpha = (lift.clamp(0.0, 1.0) * clampedVal).clamp(
          0.0,
          1.0,
        );
        final thumbRimColor = vlPressBrighten(
          accent.base,
          tokens: t,
          amount: lift.clamp(0.0, 1.0) * 0.65,
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: restLeft,
              top: top,
              width: restSize,
              height: restSize,
              child: IgnorePointer(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    uniformScale,
                    uniformScale,
                    1.0,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: thumbColor,
                      shape: BoxShape.circle,
                      border: thumbRimAlpha > 0.02
                          ? Border.all(
                              color: thumbRimColor.withValues(
                                alpha: thumbRimAlpha,
                              ),
                              width: 1.5 / math.max(1.0, uniformScale),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final resolvedSize = _resolveSize(context);
    final m = _metrics(resolvedSize);
    final w = m.w;
    final h = m.h;
    final thumb = m.thumb;
    final accent = widget.tone == VlTone.secondary ? t.secondary : t.primary;

    final trackBg = AnimatedBuilder(
      animation: _thumbMotion,
      builder: (context, _) {
        final reduced = VlMotion.reducedOf(context);
        final v = _pos.value.clamp(0.0, 1.0);
        final lift = reduced ? 0.0 : _lift.value.clamp(0.0, 1.0);
        final baseFill = Color.lerp(t.bgChip, accent.base, v)!;
        final fill = lift > 0.01
            ? vlPressBrighten(baseFill, tokens: t, amount: lift * 0.65)
            : baseFill;
        final baseBorder = Color.lerp(t.dividerStrong, accent.base, v)!;
        final borderColor = lift > 0.01
            ? vlPressBrighten(baseBorder, tokens: t, amount: lift * 0.65)
            : baseBorder;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(h / 2),
            border: Border.all(color: borderColor, width: 1.0 + 2.0 * v),
          ),
        );
      },
    );

    final inlineThumb = _buildThumbLayer(
      t: t,
      accent: accent,
      w: w,
      h: h,
      thumb: thumb,
    );

    final Widget thumbSlot = _hasOverlay
        ? VlMotionPortal(
            controller: _overlayCtrl,
            overlayChildBuilder: (_) => Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: CompositedTransformFollower(
                    link: _trackLayerLink,
                    showWhenUnlinked: false,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: w,
                        height: h,
                        child: _buildThumbLayer(
                          t: t,
                          accent: accent,
                          w: w,
                          h: h,
                          thumb: thumb,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            child: CompositedTransformTarget(
              link: _trackLayerLink,
              child: ValueListenableBuilder<bool>(
                valueListenable: _overlayActive,
                child: inlineThumb,
                builder: (context, liftedToOverlay, child) => Opacity(
                  opacity: liftedToOverlay ? 0.0 : 1.0,
                  child: child,
                ),
              ),
            ),
          )
        : inlineThumb;

    final track = VlGestureIgnoreZone(
      child: MouseRegion(
        cursor: widget.disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        onEnter: (e) {
          if (e.kind == PointerDeviceKind.touch) return;
          if (!_hovering) setState(() => _hovering = true);
        },
        onExit: (_) {
          if (_hovering) setState(() => _hovering = false);
        },
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: widget.disabled
              ? const <Type, GestureRecognizerFactory>{}
              : <Type, GestureRecognizerFactory>{
                  _VlSwitchDragRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        _VlSwitchDragRecognizer
                      >(
                        () => _VlSwitchDragRecognizer(
                          debugOwner: this,
                          onScrollClaimed: _onScrollClaimed,
                        ),
                        (instance) {
                          instance.onScrollClaimed = _onScrollClaimed;
                        },
                      ),
                },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: SizedBox(
              key: _trackKey,
              width: w,
              height: h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: trackBg),
                  Positioned.fill(child: thumbSlot),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Widget row;
    if (widget.label != null || widget.description != null) {
      final textCol = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null)
            Text(
              widget.label!,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontMd,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (widget.description != null) ...[
            const SizedBox(height: 2),
            Text(
              widget.description!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                height: 1.4,
              ),
            ),
          ],
        ],
      );
      final labelTap = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.disabled ? null : () => widget.onChanged(!widget.value),
        child: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: textCol,
        ),
      );
      row = LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedW = constraints.hasBoundedWidth;
          return Row(
            mainAxisSize: hasBoundedW ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: hasBoundedW
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.start,
            children: [
              if (hasBoundedW)
                Expanded(child: labelTap)
              else
                Flexible(fit: FlexFit.loose, child: labelTap),
              track,
            ],
          );
        },
      );
    } else {
      row = track;
    }

    return Opacity(opacity: widget.disabled ? 0.45 : 1.0, child: row);
  }
}

/// Claims the GestureArena for [VlSwitch] drags on mouse drags, horizontal
/// touch drags, or brief touch press-holds so enclosing vertical scrollables do
/// not hijack switch out-of-bounds drags, while quick vertical touch flicks
/// still scroll smoothly.
class _VlSwitchDragRecognizer extends OneSequenceGestureRecognizer {
  _VlSwitchDragRecognizer({super.debugOwner, this.onScrollClaimed});

  VoidCallback? onScrollClaimed;

  static const Duration _touchHoldDuration = Duration(milliseconds: 120);

  int? _pointer;
  PointerDeviceKind _kind = PointerDeviceKind.touch;
  Offset _initialGlobal = Offset.zero;
  Offset _lastGlobal = Offset.zero;
  bool _accepted = false;
  bool _holdReady = false;
  bool _selfRejected = false;
  Timer? _holdTimer;

  @override
  String get debugDescription => 'vlSwitchDrag';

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
    _selfRejected = false;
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
      _claim();
    }
  }

  void _claim() {
    if (_accepted || _pointer == null) return;
    _accepted = true;
    _cancelTimer();
    resolve(GestureDisposition.accepted);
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
            _claim();
          }
        } else if ((_holdReady && delta.distance >= 4.0) ||
            (delta.dx.abs() >= 5.0 && delta.dx.abs() >= delta.dy.abs())) {
          _claim();
        }
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _cancelTimer();
      if (!_accepted) {
        _selfRejected = true;
        resolve(GestureDisposition.rejected);
      }
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void acceptGesture(int pointer) {
    super.acceptGesture(pointer);
    if (pointer == _pointer) {
      _accepted = true;
      _cancelTimer();
    }
  }

  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    if (pointer == _pointer) {
      final wasSelf = _selfRejected;
      _cancelTimer();
      _accepted = false;
      _holdReady = false;
      _selfRejected = false;
      stopTrackingPointer(pointer);
      if (!wasSelf) {
        onScrollClaimed?.call();
      }
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _cancelTimer();
    _pointer = null;
    _accepted = false;
    _holdReady = false;
    _selfRejected = false;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}
