import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_push_drawer.dart' show VlGestureIgnoreZone;
import '../overlays/vl_dock_sheet.dart'
    show VlDockSheetNavBridge, VlDockStyle, VlDockStyleScope;
import '../overlays/vl_dock_sheet_metrics.dart' show VlDockSheetMetrics;
import '../primitives/vl_focusable.dart';
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
class VlDockItem {
  const VlDockItem({
    required this.id,
    required this.icon,
    required this.label,
    this.badge,
  });

  final String id;
  final String icon;
  final String label;
  final String? badge;
}

class VlBottomDock extends StatefulWidget {
  const VlBottomDock({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
    this.embedded = false,
    this.embeddedTrackColor,
    this.style,
  });

  final List<VlDockItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;
  final bool embedded;
  final Color? embeddedTrackColor;

  /// Optional explicit dock visual mode (`floating` vs `flush`). When omitted,
  /// inherits from an enclosing [VlDockSheetNavBridge] or [VlDockStyleScope].
  final VlDockStyle? style;

  /// Brightened embedded capsule track color used when [VlBottomDock] is
  /// paired inside a 2-in-1 [VlDockSheet], giving clear luminance separation
  /// from the sheet header (`t.bgActivity`) while remaining strictly achromatic
  /// whenever `t.bgElevated` is achromatic (Simple / OLED modes).
  static Color resolvedEmbeddedTrackColor(VlThemeTokens t) =>
      Color.lerp(t.bgElevated, Colors.white, t.isDark ? 0.11 : 0.72)!;

  /// Background color for the inactive tabs bar of a flush [VlBottomDock].
  /// Brightened when [embedded] inside a 2-in-1 [VlDockSheet] so the bottom
  /// nav visually separates from the sheet header (`t.bgActivity`).
  static Color resolvedFlushTrackColor(
    VlThemeTokens t, {
    required bool embedded,
  }) {
    if (!embedded) return t.bgActivity;
    return t.isDark
        ? Color.lerp(t.bgElevated, Colors.white, 0.06)!
        : Color.lerp(t.bgSurface, Colors.white, 0.45)!;
  }

  /// Background color for the active tab tile of a flush [VlBottomDock].
  static Color resolvedFlushActiveTileColor(
    VlThemeTokens t, {
    required bool embedded,
  }) => t.isDark
      ? Color.lerp(t.bgElevated, Colors.white, embedded ? 0.14 : 0.08)!
      : Color.lerp(t.bgElevated, Colors.white, 0.85)!;

  @override
  State<VlBottomDock> createState() => _VlBottomDockState();
}

class _VlBottomDockState extends State<VlBottomDock>
    with TickerProviderStateMixin {
  static final SpringDescription _liftPressSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 250),
        bounce: 0.14,
      );

  final GlobalKey _trackKey = GlobalKey();
  final LayerLink _trackLayerLink = LayerLink();
  final VlMotionPortalController _overlayCtrl = VlMotionPortalController();
  final ValueNotifier<bool> _overlayActive = ValueNotifier<bool>(false);
  _RenderDockPaintHost? _paintHost;
  _RenderDockOverlayMirror? _overlayMirror;
  bool _hasOverlay = false;
  bool _overlaySyncScheduled = false;
  VlDockSheetNavBridge? _bridge;
  VlDockStyle _resolvedStyle = VlDockStyle.floating;
  bool get _isFlush => _resolvedStyle == VlDockStyle.flush;

  late final VlSpring _pos;
  late final VlSpring _lift = VlSpring(this, 0.0);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final VlSpring _followX = VlSpring(this, 0.0);
  late final VlSpring _followY = VlSpring(this, 0.0);
  late final VlSpring _swell = VlSpring(this, 0.0);
  late final ValueNotifier<int> _displayIdx;

  late final Listenable _pillMotion = Listenable.merge([_pos, _lift, _jelly]);
  late final Listenable _capsuleMotion = Listenable.merge([
    _followX,
    _followY,
    _swell,
  ]);

  int? _pointer;
  int? _pressedIndex;
  Offset _pressDownGlobal = Offset.zero;
  bool _dragging = false;
  bool _dropping = false;
  VelocityTracker? _tracker;

  int get _lastIndex => math.max(0, widget.items.length - 1);
  int get _activeIndex => widget.items
      .indexWhere((i) => i.id == widget.activeId)
      .clamp(0, _lastIndex);

  @override
  void initState() {
    super.initState();
    final idx = _activeIndex;
    _pos = VlSpring(this, idx.toDouble())
      ..addListener(_onPosChanged)
      ..addListener(_dropLift)
      ..addListener(_repaintOverlayMirror);
    _lift
      ..addListener(_dropLift)
      ..addListener(_syncOverlayPortal)
      ..addListener(_repaintOverlayMirror);
    _jelly.addListener(_repaintOverlayMirror);
    _followX.addListener(_syncBridge);
    _followY.addListener(_syncBridge);
    _displayIdx = ValueNotifier<int>(idx);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bridge = VlDockSheetNavBridge.maybeOf(context);
    _resolvedStyle =
        widget.style ?? _bridge?.style ?? VlDockStyleScope.of(context);
    _hasOverlay = VlMotionPortal.hasHostOf(context);
  }

  @override
  void didUpdateWidget(covariant VlBottomDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) {
      _resolvedStyle =
          widget.style ?? _bridge?.style ?? VlDockStyleScope.of(context);
      _syncOverlayPortal();
    }
    final idx = _activeIndex;
    if (oldWidget.items.length != widget.items.length) {
      _pos.jumpTo(idx.toDouble());
      _displayIdx.value = idx;
      return;
    }
    if (_pointer == null && (_pos.target - idx).abs() > 1e-4) {
      if (mounted && VlMotion.reducedOf(context)) {
        _pos.jumpTo(idx.toDouble());
        _jelly.jumpTo(0.0);
      } else {
        _pos.springTo(idx.toDouble(), VlSprings.travel);
      }
    }
    if (_pointer == null && _displayIdx.value != idx && !_pos.isAnimating) {
      _displayIdx.value = idx;
    }
  }

  @override
  void dispose() {
    _pos
      ..removeListener(_onPosChanged)
      ..removeListener(_dropLift)
      ..removeListener(_repaintOverlayMirror)
      ..dispose();
    _lift
      ..removeListener(_dropLift)
      ..removeListener(_syncOverlayPortal)
      ..removeListener(_repaintOverlayMirror)
      ..dispose();
    _jelly
      ..removeListener(_repaintOverlayMirror)
      ..dispose();
    _followX
      ..removeListener(_syncBridge)
      ..dispose();
    _followY
      ..removeListener(_syncBridge)
      ..dispose();
    _swell.dispose();
    _displayIdx.dispose();
    _overlayActive.dispose();
    super.dispose();
  }

  void _repaintOverlayMirror() {
    if (_overlayActive.value) {
      _overlayMirror?.markNeedsPaint();
    }
  }

  void _syncOverlayPortal() {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final wantOverlay =
        !_isFlush &&
        _hasOverlay &&
        !reduced &&
        (_lift.value > 0.002 || _pointer != null);
    if (wantOverlay == _overlayCtrl.isShowing &&
        wantOverlay == _overlayActive.value) {
      return;
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      if (_overlaySyncScheduled) return;
      _overlaySyncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _overlaySyncScheduled = false;
        _syncOverlayPortal();
      });
      return;
    }
    if (wantOverlay) {
      if (!_overlayCtrl.isShowing) _overlayCtrl.show(bringToFront: true);
    } else {
      if (_overlayCtrl.isShowing) _overlayCtrl.hide();
    }
    if (_overlayActive.value != wantOverlay) {
      _overlayActive.value = wantOverlay;
    }
  }

  void _onPosChanged() {
    if (mounted && VlMotion.reducedOf(context)) {
      if (_jelly.value.abs() > 1e-4) _jelly.jumpTo(0.0);
      final nextDisplay = _pos.value.round().clamp(0, _lastIndex);
      if (_displayIdx.value != nextDisplay) {
        _displayIdx.value = nextDisplay;
      }
      return;
    }
    // Velocity-coupled jelly stretch, attenuated at overshot edges so release never twitches.
    final v = _pos.velocity;
    final overshot = _pos.value < -0.01 || _pos.value > _lastIndex + 0.01;
    final braking = math.max(0.0, -_pos.acceleration * v.sign);
    final target = overshot
        ? 0.0
        : (0.09 * vlSaturate(v.abs() / 3.8) -
              0.06 * vlSaturate(braking / 28.0));
    if ((target - _jelly.target).abs() > 1e-4) {
      _jelly.springTo(target, VlSprings.jelly);
    }
    final nextDisplay = _pos.value.round().clamp(0, _lastIndex);
    if (_displayIdx.value != nextDisplay) {
      _displayIdx.value = nextDisplay;
    }
  }

  void _dropLift() {
    if (!_dropping || _pointer != null || _lift.value < 0.96) return;
    if ((_pos.target - _pos.value).abs() > 0.06) return;
    _dropping = false;
    _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
  }

  void _syncBridge() {
    final motion = _bridge?.motion;
    if (motion == null) return;
    final next = (
      pressed: _pointer != null,
      dragging: _dragging,
      follow: Offset(_followX.value, _followY.value),
    );
    if (motion.value != next) {
      motion.value = next;
    }
  }

  double _positionAtGlobal(Offset globalPosition) {
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize || widget.items.isEmpty) {
      return _activeIndex.toDouble();
    }
    final padX = _isFlush ? 0.0 : 6.0;
    final localDx = trackBox.globalToLocal(globalPosition).dx - padX;
    final innerW = math.max(1.0, trackBox.size.width - padX * 2.0);
    final cellW = innerW / widget.items.length;
    final raw = (localDx / cellW) - 0.5;
    if (_isFlush) {
      return raw.clamp(0.0, _lastIndex.toDouble());
    }
    // Generous edge rubber band lets the enlarged active pill visibly overhang
    // past the capsule ends while dragging, matching liquid-glass dock feel.
    final maxOvershoot = (widget.embedded ? 12.0 : 18.0) / math.max(1.0, cellW);
    if (raw < 0) return vlRubberBand(raw, maxOvershoot);
    if (raw > _lastIndex) {
      return _lastIndex + vlRubberBand(raw - _lastIndex, maxOvershoot);
    }
    return raw;
  }

  int _indexForGlobal(Offset globalPosition) =>
      _positionAtGlobal(globalPosition).round().clamp(0, _lastIndex);

  void _onPointerDown(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_pointer != null || widget.items.isEmpty) return;
    _pointer = e.pointer;
    _pressDownGlobal = e.position;
    _dragging = false;
    _dropping = false;
    _tracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);

    final tappedIdx = _indexForGlobal(e.position);
    _pressedIndex = tappedIdx;
    _displayIdx.value = tappedIdx;
    if (mounted && VlMotion.reducedOf(context)) {
      _pos.jumpTo(tappedIdx.toDouble());
      _syncBridge();
      return;
    }
    _lift.springTo(1.0, _liftPressSpring);
    _swell.springTo(1.0, VlSprings.press);
    _pos.springTo(tappedIdx.toDouble(), VlSprings.travel);
    _syncOverlayPortal();
    _syncBridge();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _tracker?.addPosition(e.timeStamp, e.position);
    final delta = e.position - _pressDownGlobal;
    if (!_dragging) {
      if (delta.dx.abs() < 8.0) return;
      _dragging = true;
    }
    final pos = _positionAtGlobal(e.position);
    _pos.springTo(pos, VlSprings.follow);
    _followX.springTo(
      vlRubberBand(delta.dx * 0.18, widget.embedded ? 6.0 : 8.0),
      VlSprings.track,
    );
    _followY.springTo(vlRubberBand(delta.dy * 0.20, 5.0), VlSprings.track);

    final covered = pos.round().clamp(0, _lastIndex);
    if (covered != _pressedIndex) {
      HapticFeedback.selectionClick();
      _pressedIndex = covered;
    }
    _syncBridge();
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    _finishPointer(e.position, commit: true);
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _finishPointer(e.position, commit: false);
  }

  void _finishPointer(Offset globalPosition, {required bool commit}) {
    final pressed = _pressedIndex;
    final wasDragging = _dragging;
    final tracker = _tracker;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;

    var target = pressed ?? _activeIndex;
    var indexVel = 0.0;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox != null && trackBox.hasSize && widget.items.isNotEmpty) {
      final padX = _isFlush ? 0.0 : 6.0;
      final innerW = math.max(1.0, trackBox.size.width - padX * 2.0);
      final cellW = innerW / widget.items.length;
      final vx = tracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
      indexVel = vx / cellW;
      if (commit && wasDragging) {
        final fingerPos = _positionAtGlobal(globalPosition);
        final fingerIdx = fingerPos.round().clamp(0, _lastIndex);
        target = fingerIdx;
        final outwardAtEdge =
            (fingerIdx == 0 && vx < 0) || (fingerIdx == _lastIndex && vx > 0);
        if (vx.abs() > 160 && !outwardAtEdge) {
          final lead = indexVel * 0.1; // FlClash 100ms fling projection
          target = (fingerPos + lead)
              .round()
              .clamp(fingerIdx - 1, fingerIdx + 1)
              .clamp(0, _lastIndex);
        }
      } else if (commit && !wasDragging) {
        final inside = (Offset.zero & trackBox.size)
            .inflate(20.0)
            .contains(trackBox.globalToLocal(globalPosition));
        if (!inside) {
          target = _activeIndex;
          commit = false;
        }
      }
    }

    final finalIdx = commit ? target : _activeIndex;
    _displayIdx.value = finalIdx;
    if (mounted && VlMotion.reducedOf(context)) {
      _pos.jumpTo(finalIdx.toDouble());
      _followX.jumpTo(0.0);
      _followY.jumpTo(0.0);
      _swell.jumpTo(0.0);
      _lift.jumpTo(0.0);
      _jelly.jumpTo(0.0);
      _syncBridge();
      if (commit && widget.items.isNotEmpty) {
        final chosen = widget.items[finalIdx].id;
        if (chosen != widget.activeId) {
          widget.onSelect(chosen);
        }
      }
      return;
    }
    final wasOvershot = _pos.value < -0.01 || _pos.value > _lastIndex + 0.01;
    final outwardAtEdge =
        (finalIdx == 0 && indexVel < 0) ||
        (finalIdx == _lastIndex && indexVel > 0);
    final settleVel = (wasOvershot || outwardAtEdge) ? 0.0 : indexVel;
    final settleSpring = wasOvershot ? VlSprings.edgeReturn : VlSprings.travel;
    _pos.springTo(finalIdx.toDouble(), settleSpring, velocity: settleVel);
    _followX.springTo(0.0, VlSprings.edgeReturn);
    _followY.springTo(0.0, VlSprings.edgeReturn);
    _swell.springTo(0.0, VlSprings.edgeReturn);
    if (wasDragging || wasOvershot) {
      _dropping = false;
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    } else {
      _dropping = true;
      _dropLift();
    }
    _syncOverlayPortal();
    _syncBridge();

    if (commit && widget.items.isNotEmpty) {
      final chosen = widget.items[finalIdx].id;
      if (chosen != widget.activeId) {
        widget.onSelect(chosen);
      }
    }
  }

  Widget _buildDockLayers({
    required VlThemeTokens t,
    required VlScaleMetrics scale,
    required double h,
    required double cellW,
    required double pillGrow,
  }) {
    final labelsRow = AnimatedBuilder(
      animation: _pos,
      builder: (context, _) => Row(
        children: [
          for (var i = 0; i < widget.items.length; i++)
            Expanded(
              child: VlFocusable(
                onActivate: () => widget.onSelect(widget.items[i].id),
                builder: (context, focused) {
                  final overlap = (1.0 - (_pos.value - i).abs()).clamp(0.0, 1.0);
                  final colorT = Curves.easeInOut.transform(
                    ((overlap - 0.15) / 0.70).clamp(0.0, 1.0),
                  );
                  final fg =
                      Color.lerp(t.textSecondary, t.primary.ink, colorT) ??
                      t.textSecondary;
                  return Container(
                    decoration: focused
                        ? BoxDecoration(
                            border: Border.all(color: t.primary.base, width: 2),
                          )
                        : null,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            VlIcon(
                              widget.items[i].icon,
                              size: scale.dockIconSize,
                              color: fg,
                            ),
                            if (widget.items[i].badge != null)
                              Positioned(
                                top: -4,
                                right: -8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: t.secondary.base,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    widget.items[i].badge!,
                                    style: TextStyle(
                                      color: t.secondary.ink,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          strutStyle: StrutStyle(
                            fontSize: scale.dockLabelSize,
                            height: 1.2,
                            leadingDistribution: TextLeadingDistribution.even,
                            forceStrutHeight: true,
                          ),
                          textHeightBehavior: const TextHeightBehavior(
                            applyHeightToFirstAscent: true,
                            applyHeightToLastDescent: true,
                            leadingDistribution: TextLeadingDistribution.even,
                          ),
                          style: TextStyle(
                            color: fg,
                            fontSize: scale.dockLabelSize,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            leadingDistribution: TextLeadingDistribution.even,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _pillMotion,
          builder: (context, _) {
            final reduced = VlMotion.reducedOf(context);
            final lift = reduced ? 0.0 : _lift.value.clamp(0.0, 1.2);
            final jelly = reduced ? 0.0 : _jelly.value;
            // Lock strict 1:1 uniform scaling whenever lifted/dragged so the
            // pill preserves its exact aspect ratio with zero oval distortion.
            final effectiveJelly = jelly * (1.0 - lift.clamp(0.0, 1.0));
            final uniform = 1.0 + pillGrow * lift;
            final sx = (uniform * (1.0 + effectiveJelly)).clamp(0.86, 1.36);
            final sy = (uniform * (1.0 - effectiveJelly * 1.25)).clamp(
              0.86,
              1.36,
            );
            final left = _pos.value * cellW;
            final color = vlPressBrighten(
              t.primary.base,
              tokens: t,
              amount: lift.clamp(0.0, 1.0),
            );
            return Positioned(
              left: left,
              top: 0,
              bottom: 0,
              width: cellW,
              child: IgnorePointer(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(
                        math.max(0.0, (h - 12.0) / 2),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        labelsRow,
      ],
    );
  }

  Widget _buildFlushDock({
    required VlThemeTokens t,
    required VlScaleMetrics scale,
    required double h,
    required double w,
    required double cellW,
    required double bottomInset,
  }) {
    final iconCircleSize = (scale.dockIconSize + 14.0).clamp(32.0, 38.0);
    final flushBarBg = VlBottomDock.resolvedFlushTrackColor(
      t,
      embedded: widget.embedded,
    );
    final flushActiveBg = VlBottomDock.resolvedFlushActiveTileColor(
      t,
      embedded: widget.embedded,
    );
    return VlGestureIgnoreZone(
      child: RepaintBoundary(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: Container(
            key: _trackKey,
            width: w,
            height: h + bottomInset,
            decoration: BoxDecoration(
              color: flushBarBg,
              border: Border(
                top: BorderSide(color: t.dividerHairline, width: 1.0),
              ),
            ),
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedBuilder(
                    animation: _pillMotion,
                    builder: (context, _) {
                      final reduced = VlMotion.reducedOf(context);
                      final rawLift = reduced
                          ? 0.0
                          : _lift.value.clamp(0.0, 1.15);
                      final lift = rawLift.clamp(0.0, 1.0);
                      final accentBarHeight = 3.0 + 2.0 * rawLift;
                      final centerX = (_pos.value + 0.5) * cellW;
                      final sliderHalfW =
                          (cellW * (1.0 + 0.14 * rawLift)) / 2.0;
                      final sliderLeft = (centerX - sliderHalfW).clamp(0.0, w);
                      final sliderRight = (centerX + sliderHalfW).clamp(0.0, w);
                      final sliderWidth = math.max(
                        1.0,
                        sliderRight - sliderLeft,
                      );
                      final activeSliderColor =
                          Color.lerp(
                            flushActiveBg,
                            t.primary.soft,
                            lift * (t.isDark ? 0.35 : 0.45),
                          ) ??
                          flushActiveBg;
                      final barColor = vlPressBrighten(
                        t.primary.base,
                        tokens: t,
                        amount: lift,
                      );
                      return Positioned(
                        left: sliderLeft,
                        top: 0,
                        bottom: bottomInset,
                        width: sliderWidth,
                        child: IgnorePointer(
                          child: ColoredBox(
                            key: const ValueKey('vl-bottom-dock-flush-active'),
                            color: activeSliderColor,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                key: const ValueKey(
                                  'vl-bottom-dock-flush-accent-bar',
                                ),
                                height: accentBarHeight,
                                color: barColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: AnimatedBuilder(
                      animation: _pillMotion,
                      builder: (context, _) {
                        final reduced = VlMotion.reducedOf(context);
                        final rawLift = reduced
                            ? 0.0
                            : _lift.value.clamp(0.0, 1.15);
                        final lift = rawLift.clamp(0.0, 1.0);
                        return Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: VlFocusable(
                                  onActivate: () =>
                                      widget.onSelect(widget.items[i].id),
                                  builder: (context, focused) {
                                    final overlap =
                                        (1.0 - (_pos.value - i).abs()).clamp(
                                          0.0,
                                          1.0,
                                        );
                                    final emergeT = ((overlap - 0.05) / 0.90)
                                        .clamp(0.0, 1.0);
                                    final colorT = Curves.easeInOut.transform(
                                      ((overlap - 0.15) / 0.70).clamp(0.0, 1.0),
                                    );
                                    final iconFg =
                                        Color.lerp(
                                          t.textSecondary,
                                          t.primary.ink,
                                          colorT,
                                        ) ??
                                        t.textSecondary;
                                    final labelFg =
                                        Color.lerp(
                                          t.textSecondary,
                                          t.textPrimary,
                                          colorT,
                                        ) ??
                                        t.textSecondary;
                                    final badgeRadiusT = Curves.easeInOut
                                        .transform(emergeT);
                                    final badgeRadius = reduced
                                        ? iconCircleSize / 2.0
                                        : (iconCircleSize / 2.0) * badgeRadiusT;
                                    final badgeAlpha = reduced
                                        ? colorT
                                        : (emergeT / 0.55).clamp(0.0, 1.0);
                                    // Z-axis pop strictly above 1.0:
                                    // - Quick tap / switch: 1.0 -> ~1.20 -> 1.0
                                    // - Long press / drag hold: holds at ~1.20,
                                    //   then springs smoothly back to 1.0 on release.
                                    final travelPop =
                                        math.sin(math.pi * emergeT) * 0.18;
                                    final liftPop = 0.20 * rawLift * emergeT;
                                    final badgeScale = reduced
                                        ? 1.0
                                        : 1.0 + math.max(liftPop, travelPop);
                                    return Container(
                                      decoration: focused
                                          ? BoxDecoration(
                                              border: Border.all(
                                                color: t.primary.base,
                                                width: 2,
                                              ),
                                            )
                                          : null,
                                      padding: const EdgeInsets.only(top: 4.0),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: iconCircleSize,
                                            height: iconCircleSize,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              clipBehavior: Clip.none,
                                              children: [
                                                if (emergeT > 0.01)
                                                  Transform.scale(
                                                    scale: badgeScale,
                                                    child: DecoratedBox(
                                                      key: ValueKey(
                                                        'vl-bottom-dock-flush-focus-badge-$i',
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: vlPressBrighten(
                                                          t.primary.base,
                                                          tokens: t,
                                                          amount:
                                                              lift * emergeT,
                                                        ).withValues(
                                                          alpha: badgeAlpha,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              badgeRadius,
                                                            ),
                                                      ),
                                                      child: SizedBox(
                                                        width: iconCircleSize,
                                                        height: iconCircleSize,
                                                      ),
                                                    ),
                                                  ),
                                                VlIcon(
                                                  widget.items[i].icon,
                                                  size: scale.dockIconSize,
                                                  color: iconFg,
                                                ),
                                                if (widget.items[i].badge !=
                                                    null)
                                                  Positioned(
                                                    top: -2,
                                                    right: -6,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 4,
                                                            vertical: 1,
                                                          ),
                                                      decoration:
                                                          ShapeDecoration(
                                                            color: t
                                                                .secondary
                                                                .base,
                                                            shape:
                                                                const StadiumBorder(),
                                                          ),
                                                      child: Text(
                                                        widget.items[i].badge!,
                                                        style: TextStyle(
                                                          color:
                                                              t.secondary.ink,
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          decoration:
                                                              TextDecoration
                                                                  .none,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            widget.items[i].label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            strutStyle: StrutStyle(
                                              fontSize: scale.dockLabelSize,
                                              height: 1.2,
                                              leadingDistribution:
                                                  TextLeadingDistribution.even,
                                              forceStrutHeight: true,
                                            ),
                                            textHeightBehavior:
                                                const TextHeightBehavior(
                                                  applyHeightToFirstAscent:
                                                      true,
                                                  applyHeightToLastDescent:
                                                      true,
                                                  leadingDistribution:
                                                      TextLeadingDistribution
                                                          .even,
                                                ),
                                            style: TextStyle(
                                              color: labelFg,
                                              fontSize: scale.dockLabelSize,
                                              fontWeight: colorT > 0.5
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              height: 1.2,
                                              leadingDistribution:
                                                  TextLeadingDistribution.even,
                                              decoration: TextDecoration.none,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.dockCapsuleHeight;
    final count = widget.items.length.clamp(1, 8);
    final isFlush = _isFlush;
    final flushBottomInset = isFlush
        ? (_bridge != null
              ? _bridge!.flushBottomInset
              : MediaQuery.paddingOf(context).bottom)
        : 0.0;
    // Uniform aspect-preserving scale that still visibly overhangs the dock frame.
    final pillGrow = widget.embedded ? 0.25 : 0.27;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (isFlush) {
          final w = constraints.maxWidth;
          final cellW = math.max(1.0, w) / count;
          return _buildFlushDock(
            t: t,
            scale: scale,
            h: h,
            w: w,
            cellW: cellW,
            bottomInset: flushBottomInset,
          );
        }
        final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
        final minSideInset = isIOS
            ? VlDockSheetMetrics.iosMinDockedInset
            : 12.0;
        final w = widget.embedded
            ? constraints.maxWidth
            : math.min(
                scale.dockFloatingMaxWidth,
                math.max(220.0, constraints.maxWidth - minSideInset * 2.0),
              );
        final innerW = math.max(1.0, w - 12.0);
        final innerH = math.max(1.0, h - 12.0);
        final cellW = innerW / count;

        final inlineLayers = _buildDockLayers(
          t: t,
          scale: scale,
          h: h,
          cellW: cellW,
          pillGrow: pillGrow,
        );

        final Widget trackContent = _hasOverlay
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
                            width: innerW,
                            height: innerH,
                            child: _VlDockOverlayMirror(
                              sourceGetter: () => _paintHost,
                              onMirrorChanged: (mirror) =>
                                  _overlayMirror = mirror,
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
                    child: inlineLayers,
                    builder: (context, liftedToOverlay, child) =>
                        _VlDockPaintHost(
                          redirectToOverlay: liftedToOverlay,
                          onHostChanged: (host) => _paintHost = host,
                          onNeedsOverlayRepaint: () =>
                              _overlayMirror?.markNeedsPaint(),
                          child: child,
                        ),
                  ),
                ),
              )
            : inlineLayers;

        final isSplitCapsule = _bridge?.splitCapsule ?? false;
        final capsule = VlGestureIgnoreZone(
          child: RepaintBoundary(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              onPointerCancel: _onPointerCancel,
              child: AnimatedContainer(
                key: _trackKey,
                duration: const Duration(milliseconds: 220),
                curve: VlMotion.decel,
                width: w,
                height: h,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: widget.embedded
                      ? (widget.embeddedTrackColor ??
                            VlBottomDock.resolvedEmbeddedTrackColor(t))
                      : t.bgActivity,
                  borderRadius: BorderRadius.circular(h / 2),
                  border: Border.all(
                    color: (widget.embedded && !isSplitCapsule)
                        ? (t.isDark
                              ? Color.lerp(
                                  t.dividerHairline,
                                  Colors.white,
                                  0.12,
                                )!
                              : t.dividerHairline)
                        : t.dividerStrong,
                  ),
                ),
                clipBehavior: Clip.none,
                child: trackContent,
              ),
            ),
          ),
        );

        if (widget.embedded && !isSplitCapsule) {
          return Center(child: capsule);
        }

        return Center(
          child: AnimatedBuilder(
            animation: _capsuleMotion,
            builder: (context, child) => Transform.translate(
              offset: Offset(_followX.value, _followY.value),
              child: Transform.scale(
                scale: 1.0 + 0.045 * _swell.value,
                child: child,
              ),
            ),
            child: capsule,
          ),
        );
      },
    );
  }
}

class _VlDockPaintHost extends SingleChildRenderObjectWidget {
  const _VlDockPaintHost({
    required this.redirectToOverlay,
    required this.onHostChanged,
    required this.onNeedsOverlayRepaint,
    super.child,
  });

  final bool redirectToOverlay;
  final ValueChanged<_RenderDockPaintHost?> onHostChanged;
  final VoidCallback? onNeedsOverlayRepaint;

  @override
  _RenderDockPaintHost createRenderObject(BuildContext context) {
    final ro = _RenderDockPaintHost(
      redirectToOverlay,
      onNeedsOverlayRepaint: onNeedsOverlayRepaint,
    );
    onHostChanged(ro);
    return ro;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDockPaintHost renderObject,
  ) {
    onHostChanged(renderObject);
    renderObject
      ..redirectToOverlay = redirectToOverlay
      ..onNeedsOverlayRepaint = onNeedsOverlayRepaint;
  }

  @override
  void didUnmountRenderObject(_RenderDockPaintHost renderObject) {
    onHostChanged(null);
  }
}

class _RenderDockPaintHost extends RenderProxyBox {
  _RenderDockPaintHost(
    this._redirectToOverlay, {
    required this.onNeedsOverlayRepaint,
  });

  bool _redirectToOverlay;
  VoidCallback? onNeedsOverlayRepaint;

  bool get redirectToOverlay => _redirectToOverlay;
  set redirectToOverlay(bool value) {
    if (_redirectToOverlay == value) return;
    _redirectToOverlay = value;
    markNeedsPaint();
    if (_redirectToOverlay) {
      onNeedsOverlayRepaint?.call();
    }
  }

  @override
  bool get isRepaintBoundary => true;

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
      return;
    }
    super.paint(context, offset);
  }
}

class _VlDockOverlayMirror extends LeafRenderObjectWidget {
  const _VlDockOverlayMirror({
    required this.sourceGetter,
    required this.onMirrorChanged,
  });

  final _RenderDockPaintHost? Function() sourceGetter;
  final ValueChanged<_RenderDockOverlayMirror?> onMirrorChanged;

  @override
  _RenderDockOverlayMirror createRenderObject(BuildContext context) {
    final ro = _RenderDockOverlayMirror(sourceGetter: sourceGetter);
    onMirrorChanged(ro);
    return ro;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDockOverlayMirror renderObject,
  ) {
    onMirrorChanged(renderObject);
    renderObject.sourceGetter = sourceGetter;
  }

  @override
  void didUnmountRenderObject(_RenderDockOverlayMirror renderObject) {
    onMirrorChanged(null);
  }
}

class _RenderDockOverlayMirror extends RenderBox {
  _RenderDockOverlayMirror({required this.sourceGetter});

  _RenderDockPaintHost? Function() sourceGetter;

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

class VlStatusBar extends StatelessWidget {
  const VlStatusBar({
    super.key,
    this.brand = 'VALENCE',
    this.secondaryBrand = false,
    this.left = const [],
    this.right = const [],
  });

  final String? brand;
  final bool secondaryBrand;
  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final safePadding = MediaQuery.paddingOf(context);
    final safeBottom = safePadding.bottom;

    return Container(
      height: 26 + safeBottom,
      color: t.bgStatusbar,
      padding: EdgeInsets.only(
        left: safePadding.left,
        right: scale.panePad + safePadding.right,
        bottom: safeBottom,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: t.textStatusbar,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        child: Row(
          children: [
            if (brand != null) ...[
              Container(
                height: 26,
                padding: EdgeInsets.symmetric(horizontal: scale.panePad),
                color: secondaryBrand ? t.secondary.base : t.primary.base,
                alignment: Alignment.center,
                child: Text(
                  brand!,
                  style: TextStyle(
                    color: secondaryBrand ? t.secondary.ink : t.primary.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            for (var i = 0; i < left.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              left[i],
            ],
            const Spacer(),
            for (var i = 0; i < right.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              right[i],
            ],
          ],
        ),
      ),
    );
  }
}

