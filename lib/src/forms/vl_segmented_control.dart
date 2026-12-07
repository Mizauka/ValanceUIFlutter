import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_elastic_press.dart';
import '../primitives/vl_focusable.dart';
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

class VlSegmentOption<T> {
  const VlSegmentOption({
    required this.value,
    required this.label,
    this.icon,
    this.tooltip,
  });

  final T value;
  final String label;
  final String? icon;
  final String? tooltip;
}

enum VlSegmentSize { sm, md }

enum VlSegmentSurface { activity, surface, base }

enum VlSegmentVariant { sliding, morphGrid }

class VlSegmentedControl<T> extends StatefulWidget {
  const VlSegmentedControl({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.onSelectWithOrigin,
    this.size = VlSegmentSize.md,
    this.surface = VlSegmentSurface.activity,
    this.fullWidth = false,
    this.variant = VlSegmentVariant.sliding,
    this.columns,
    this.compactLabels = false,
  });

  final T value;
  final List<VlSegmentOption<T>> options;
  final ValueChanged<T> onChanged;
  final void Function(T value, Offset origin)? onSelectWithOrigin;
  final VlSegmentSize size;
  final VlSegmentSurface surface;
  final bool fullWidth;
  final VlSegmentVariant variant;
  final int? columns;
  final bool compactLabels;

  @override
  State<VlSegmentedControl<T>> createState() => _VlSegmentedControlState<T>();
}

class _VlSegmentedControlState<T> extends State<VlSegmentedControl<T>>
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
  bool _hasOverlay = false;
  bool _overlaySyncScheduled = false;
  Size _innerTrackSize = Size.zero;

  List<GlobalKey> _itemKeys = [];
  late final VlSpring _thumbX = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _thumbW = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _lift = VlSpring(this, 0.0);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final ValueNotifier<int> _displayIdx = ValueNotifier<int>(0);
  late final Listenable _thumbMotion = Listenable.merge([
    _thumbX,
    _thumbW,
    _lift,
    _jelly,
  ]);

  List<({double start, double width})> _cells = const [];
  List<double> _rawItemWidths = const [];
  int? _hoverIdx;
  bool _hasMeasured = false;
  bool _measureScheduled = false;
  int? _pointer;
  int? _pressedIndex;
  Offset _pressDownGlobal = Offset.zero;
  bool _dragging = false;
  bool _dropping = false;
  VelocityTracker? _tracker;

  int get _lastIndex => math.max(0, widget.options.length - 1);
  int get _activeIdx =>
      widget.options.indexWhere((o) => o.value == widget.value);

  @override
  void initState() {
    super.initState();
    _syncKeys();
    _displayIdx.value = math.max(0, _activeIdx);
    _thumbX
      ..addListener(_onThumbMoved)
      ..addListener(_dropLift);
    _lift
      ..addListener(_dropLift)
      ..addListener(_syncOverlayPortal);
    _scheduleMeasure(enableAnim: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasOverlay = VlMotionPortal.hasHostOf(context);
  }

  @override
  void didUpdateWidget(covariant VlSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.length != widget.options.length) {
      _syncKeys();
      _hasMeasured = false;
      _cells = const [];
      _rawItemWidths = const [];
    }
    if (oldWidget.value != widget.value) {
      final idx = _activeIdx;
      if (idx >= 0) _displayIdx.value = idx;
      _scheduleMeasure(enableAnim: _hasMeasured);
    } else if (oldWidget.options.length != widget.options.length ||
        oldWidget.fullWidth != widget.fullWidth ||
        oldWidget.variant != widget.variant) {
      _scheduleMeasure(enableAnim: false);
    }
  }

  @override
  void dispose() {
    _thumbX
      ..removeListener(_onThumbMoved)
      ..removeListener(_dropLift)
      ..dispose();
    _thumbW.dispose();
    _lift
      ..removeListener(_dropLift)
      ..removeListener(_syncOverlayPortal)
      ..dispose();
    _jelly.dispose();
    _displayIdx.dispose();
    _overlayActive.dispose();
    super.dispose();
  }

  void _syncOverlayPortal() {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final wantOverlay =
        _hasOverlay &&
        _hasMeasured &&
        !reduced &&
        (_lift.value > 0.002 || _pointer != null);
    if (wantOverlay) {
      final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
      if (trackBox != null && trackBox.hasSize) {
        _innerTrackSize = Size(
          math.max(0.0, trackBox.size.width - 4.0),
          math.max(0.0, trackBox.size.height - 4.0),
        );
      }
      if (_innerTrackSize.width <= 0 || _innerTrackSize.height <= 0) {
        return;
      }
    }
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

  void _syncKeys() {
    _itemKeys = List<GlobalKey>.generate(
      widget.options.length,
      (_) => GlobalKey(),
    );
  }

  void _onThumbMoved() {
    if (mounted && VlMotion.reducedOf(context)) {
      if (_jelly.value.abs() > 1e-4) _jelly.jumpTo(0.0);
      return;
    }
    final v = _thumbX.velocity;
    final overshot =
        _cells.isNotEmpty &&
        (_thumbX.value < _cells.first.start - 0.5 ||
            _thumbX.value > _cells.last.start + 0.5);
    final braking = math.max(0.0, -_thumbX.acceleration * v.sign);
    final target = overshot
        ? 0.0
        : (0.08 * vlSaturate(v.abs() / 460.0) -
              0.06 * vlSaturate(braking / 2600.0));
    if ((target - _jelly.target).abs() > 1e-4) {
      _jelly.springTo(target, VlSprings.jelly);
    }
  }

  void _dropLift() {
    if (!_dropping || _pointer != null || _lift.value < 0.96) return;
    if ((_thumbX.target - _thumbX.value).abs() > 2.5) return;
    _dropping = false;
    _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
  }

  void _scheduleMeasure({required bool enableAnim}) {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      _measureActiveThumb(enableAnim: enableAnim);
    });
  }

  void _collectCells() {
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    _innerTrackSize = Size(
      math.max(0.0, trackBox.size.width - 4.0),
      math.max(0.0, trackBox.size.height - 4.0),
    );
    final next = <({double start, double width})>[];
    final nextRawWidths = <double>[];
    final trackH = widget.size == VlSegmentSize.sm
        ? 26.0
        : context.vlScale.rowHeight;
    final minThumbW = trackH - 4.0;
    for (var i = 0; i < _itemKeys.length; i++) {
      final box = _itemKeys[i].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final origin = trackBox.globalToLocal(box.localToGlobal(Offset.zero));
      final width = math.max(box.size.width, minThumbW);
      final extra = width - box.size.width;
      next.add((start: origin.dx - 2.0 - extra / 2.0, width: width));
      nextRawWidths.add(box.size.width);
    }
    if (next.length == widget.options.length) {
      _cells = next;
      _rawItemWidths = nextRawWidths;
    }
  }

  void _measureActiveThumb({required bool enableAnim}) {
    if (!mounted || widget.variant == VlSegmentVariant.morphGrid) return;
    _collectCells();
    final idx = _activeIdx;
    if (idx < 0 || idx >= _cells.length) {
      if (_hasMeasured) setState(() => _hasMeasured = false);
      return;
    }
    final cell = _cells[idx];
    if (!_hasMeasured) {
      _thumbX.jumpTo(cell.start);
      _thumbW.jumpTo(cell.width);
      setState(() => _hasMeasured = cell.width > 0);
      return;
    }
    if (_pointer == null) {
      if (enableAnim && !VlMotion.reducedOf(context)) {
        _thumbX.springTo(cell.start, VlSprings.travel);
        _thumbW.springTo(cell.width, VlSprings.travel);
      } else {
        _thumbX.jumpTo(cell.start);
        _thumbW.jumpTo(cell.width);
      }
    }
  }

  int _cellIndexAtLocalX(double localDx) {
    if (_cells.isEmpty) return 0;
    for (var i = 0; i < _cells.length; i++) {
      final c = _cells[i];
      if (localDx >= c.start && localDx <= c.start + c.width) {
        return i;
      }
    }
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < _cells.length; i++) {
      final mid = _cells[i].start + _cells[i].width / 2;
      final d = (localDx - mid).abs();
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  void _onPointerDown(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_pointer != null || widget.options.isEmpty) return;
    _collectCells();
    if (_cells.isEmpty) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    final localDx = trackBox.globalToLocal(e.position).dx - 2.0;
    final idx = _cellIndexAtLocalX(localDx);

    _pointer = e.pointer;
    _pressDownGlobal = e.position;
    _dragging = false;
    _dropping = false;
    _pressedIndex = idx;
    _displayIdx.value = idx;
    _tracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
    if (mounted && VlMotion.reducedOf(context)) {
      _thumbX.jumpTo(_cells[idx].start);
      _thumbW.jumpTo(_cells[idx].width);
      return;
    }
    _lift.springTo(1.0, _liftPressSpring);
    _thumbX.springTo(_cells[idx].start, VlSprings.travel);
    _thumbW.springTo(_cells[idx].width, VlSprings.travel);
    _syncOverlayPortal();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer || _cells.isEmpty) return;
    _tracker?.addPosition(e.timeStamp, e.position);
    if (!_dragging) {
      if ((e.position.dx - _pressDownGlobal.dx).abs() < 6.0) return;
      _dragging = true;
    }
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    final localDx = trackBox.globalToLocal(e.position).dx - 2.0;
    final idx = _cellIndexAtLocalX(localDx);
    final cell = _cells[idx];
    final rawStart = localDx - cell.width / 2;
    final minX = _cells.first.start;
    final maxX = _cells.last.start;
    final double targetStart;
    if (rawStart < minX) {
      targetStart = minX + vlRubberBand(rawStart - minX, 14.0);
    } else if (rawStart > maxX) {
      targetStart = maxX + vlRubberBand(rawStart - maxX, 14.0);
    } else {
      targetStart = rawStart;
    }
    _thumbX.springTo(targetStart, VlSprings.follow);
    _thumbW.springTo(cell.width, VlSprings.follow);
    if (idx != _pressedIndex) {
      HapticFeedback.selectionClick();
      _pressedIndex = idx;
    }
    _displayIdx.value = idx;
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    final wasDragging = _dragging;
    final pressed = _pressedIndex ?? math.max(0, _activeIdx);
    final vx = _tracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;

    var target = pressed;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    var shouldCommit = true;
    if (trackBox != null && trackBox.hasSize && _cells.isNotEmpty) {
      final localPos = trackBox.globalToLocal(e.position);
      if (wasDragging) {
        // Dragging past either edge ALWAYS clamps and commits to the boundary option.
        final localDx = localPos.dx - 2.0;
        final fingerIdx = _cellIndexAtLocalX(localDx);
        target = fingerIdx;
        if (vx.abs() > 160) {
          final atLeftEdge = fingerIdx == 0 && vx < 0;
          final atRightEdge = fingerIdx == _lastIndex && vx > 0;
          if (!atLeftEdge && !atRightEdge) {
            final avgW = math.max(
              20.0,
              (_cells.last.start + _cells.last.width - _cells.first.start) /
                  widget.options.length,
            );
            final projected =
                _cells[fingerIdx].start +
                _cells[fingerIdx].width / 2 +
                vx * 0.1;
            if ((projected -
                        (_cells[fingerIdx].start + _cells[fingerIdx].width / 2))
                    .abs() >
                avgW * 0.35) {
              target = _cellIndexAtLocalX(projected).clamp(
                math.max(0, fingerIdx - 1),
                math.min(_lastIndex, fingerIdx + 1),
              );
            }
          }
        }
      } else {
        shouldCommit = (Offset.zero & trackBox.size)
            .inflate(20.0)
            .contains(localPos);
      }
    }

    final finalIdx = shouldCommit ? target : math.max(0, _activeIdx);
    _displayIdx.value = finalIdx;
    if (finalIdx >= 0 && finalIdx < _cells.length) {
      final dest = _cells[finalIdx].start;
      if (mounted && VlMotion.reducedOf(context)) {
        _thumbX.jumpTo(dest);
        _thumbW.jumpTo(_cells[finalIdx].width);
        _lift.jumpTo(0.0);
        _jelly.jumpTo(0.0);
      } else {
        final wasOvershot =
            _thumbX.value < _cells.first.start - 0.5 ||
            _thumbX.value > _cells.last.start + 0.5;
        final outwardAtEdge =
            (finalIdx == 0 && vx < 0) || (finalIdx == _lastIndex && vx > 0);
        final settleVel = (wasOvershot || outwardAtEdge) ? 0.0 : vx;
        final springDesc = wasOvershot
            ? VlSprings.edgeReturn
            : VlSprings.travel;
        _thumbX.springTo(dest, springDesc, velocity: settleVel);
        _thumbW.springTo(_cells[finalIdx].width, springDesc);
      }
    }

    if (wasDragging) {
      _dropping = false;
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    } else {
      _dropping = true;
      _dropLift();
    }
    _syncOverlayPortal();

    if (shouldCommit && widget.options.isNotEmpty) {
      final chosen = widget.options[finalIdx].value;
      widget.onSelectWithOrigin?.call(chosen, e.position);
      if (chosen != widget.value) {
        widget.onChanged(chosen);
      }
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;
    _dropping = true;
    final idx = math.max(0, _activeIdx);
    _displayIdx.value = idx;
    if (idx < _cells.length) {
      _thumbX.springTo(_cells[idx].start, VlSprings.travel);
      _thumbW.springTo(_cells[idx].width, VlSprings.travel);
    }
    _dropLift();
    _syncOverlayPortal();
  }

  void _onScrollClaimed() {
    if (_pointer == null || _dragging) return;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;
    _dropping = false;
    final idx = math.max(0, _activeIdx);
    _displayIdx.value = idx;
    if (idx < _cells.length) {
      _thumbX.springTo(_cells[idx].start, VlSprings.travel);
      _thumbW.springTo(_cells[idx].width, VlSprings.travel);
    }
    _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    _syncOverlayPortal();
  }

  Widget _buildSegmentLayers({
    required VlThemeTokens t,
    required VlScaleMetrics scale,
    required double innerH,
    required bool attachKeysAndFocus,
  }) {
    // Uniform aspect-preserving swell clearly larger than the outer track frame
    // without distorting the pill aspect ratio or overflowing narrow margins.
    final double pillGrow = widget.size == VlSegmentSize.sm
        ? 0.24
        : (widget.fullWidth && widget.options.length <= 2 ? 0.16 : 0.22);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (_hasMeasured)
          AnimatedBuilder(
            animation: _thumbMotion,
            builder: (context, _) {
              final reduced = VlMotion.reducedOf(context);
              final lift = reduced ? 0.0 : _lift.value.clamp(0.0, 1.2);
              final jelly = reduced ? 0.0 : _jelly.value;
              final effectiveJelly = jelly * (1.0 - lift.clamp(0.0, 1.0));
              final uniform = 1.0 + pillGrow * lift;
              final sx = (uniform * (1.0 + effectiveJelly)).clamp(0.86, 1.34);
              final sy = (uniform * (1.0 - effectiveJelly * 1.25)).clamp(
                0.86,
                1.34,
              );
              final pillColor = vlPressBrighten(
                t.primary.base,
                tokens: t,
                amount: lift.clamp(0.0, 1.0),
              );
              return Positioned(
                left: _thumbX.value,
                top: 0,
                bottom: 0,
                width: math.max(0.0, _thumbW.value),
                child: IgnorePointer(
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: pillColor,
                        borderRadius: BorderRadius.circular(innerH / 2),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        Row(
          mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.options.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              () {
                Widget buildLabelCell(bool focused) {
                  return AnimatedBuilder(
                    animation: Listenable.merge([
                      _thumbX,
                      _thumbW,
                      _displayIdx,
                    ]),
                    builder: (context, _) {
                      final isHovered = _hoverIdx == i;
                      final idleFg = isHovered
                          ? t.textPrimary
                          : t.textSecondary;
                      final double colorT;
                      if (_hasMeasured && i < _cells.length) {
                        final cell = _cells[i];
                        final pillL = _thumbX.value;
                        final pillR = pillL + _thumbW.value;
                        final cellL = cell.start;
                        final cellR = cellL + cell.width;
                        final overlap =
                            (math.min(pillR, cellR) - math.max(pillL, cellL))
                                .clamp(0.0, cell.width) /
                            math.max(1.0, cell.width);
                        colorT = Curves.easeInOut.transform(
                          ((overlap - 0.15) / 0.70).clamp(0.0, 1.0),
                        );
                      } else {
                        colorT = i == _displayIdx.value ? 1.0 : 0.0;
                      }
                      final fg =
                          Color.lerp(idleFg, t.primary.ink, colorT) ?? idleFg;
                      final isActive = i == _displayIdx.value;
                      return Container(
                        key: attachKeysAndFocus ? _itemKeys[i] : null,
                        height: innerH,
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.fullWidth
                              ? (widget.compactLabels ? 1 : 3)
                              : (widget.size == VlSegmentSize.sm ? 9 : 12),
                        ),
                        foregroundDecoration: focused
                            ? BoxDecoration(
                                border: Border.all(
                                  color: t.primary.ink,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(innerH / 2),
                              )
                            : null,
                        decoration: (!_hasMeasured && isActive)
                            ? BoxDecoration(
                                color: t.primary.base,
                                borderRadius: BorderRadius.circular(innerH / 2),
                              )
                            : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.options[i].icon != null) ...[
                              VlIcon(
                                widget.options[i].icon!,
                                size: widget.size == VlSegmentSize.sm ? 11 : 12,
                                color: fg,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                widget.options[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: widget.compactLabels
                                      ? scale.fontXs - 1
                                      : widget.size == VlSegmentSize.sm
                                      ? scale.fontXs
                                      : scale.fontSm,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }

                final Widget child = attachKeysAndFocus
                    ? VlFocusable(
                        onActivate: () {
                          if (widget.options[i].value != widget.value) {
                            widget.onChanged(widget.options[i].value);
                          }
                        },
                        builder: (context, focused) => MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => setState(() => _hoverIdx = i),
                          onExit: (_) {
                            if (_hoverIdx == i) {
                              setState(() => _hoverIdx = null);
                            }
                          },
                          child: buildLabelCell(focused),
                        ),
                      )
                    : buildLabelCell(false);
                if (!attachKeysAndFocus &&
                    !widget.fullWidth &&
                    i < _rawItemWidths.length) {
                  return SizedBox(width: _rawItemWidths[i], child: child);
                }
                return widget.fullWidth
                    ? Expanded(child: child)
                    : Flexible(fit: FlexFit.loose, child: child);
              }(),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    if (widget.variant == VlSegmentVariant.morphGrid) {
      final cols = widget.columns ?? widget.options.length.clamp(1, 6);
      final h = widget.size == VlSegmentSize.sm ? 26.0 : scale.rowHeight;
      return LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final opt in widget.options)
              SizedBox(
                width: constraints.hasBoundedWidth
                    ? (constraints.maxWidth - (cols - 1) * 6) / cols
                    : null,
                child: _MorphGridOption<T>(
                  option: opt,
                  height: h,
                  small: widget.size == VlSegmentSize.sm,
                  active: opt.value == widget.value,
                  onTap: (origin) {
                    widget.onSelectWithOrigin?.call(opt.value, origin);
                    if (opt.value != widget.value) {
                      widget.onChanged(opt.value);
                    }
                  },
                  onKeyboardActivate: () {
                    if (opt.value != widget.value) {
                      widget.onChanged(opt.value);
                    }
                  },
                ),
              ),
          ],
        ),
      );
    }

    final h = widget.size == VlSegmentSize.sm ? 26.0 : scale.rowHeight;
    final innerH = h - 4;
    final bg = switch (widget.surface) {
      VlSegmentSurface.activity => t.bgActivity,
      VlSegmentSurface.surface => t.bgSurface,
      VlSegmentSurface.base => t.bgBase,
    };

    final inlineLayers = _buildSegmentLayers(
      t: t,
      scale: scale,
      innerH: innerH,
      attachKeysAndFocus: true,
    );

    final inheritedTextStyle = DefaultTextStyle.of(context);
    final inheritedHeightBehavior = DefaultTextHeightBehavior.maybeOf(context);

    final Widget trackContent = _hasOverlay
        ? VlMotionPortal(
            controller: _overlayCtrl,
            overlayChildBuilder: (_) => Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: DefaultTextHeightBehavior(
                    textHeightBehavior:
                        inheritedHeightBehavior ?? const TextHeightBehavior(),
                    child: DefaultTextStyle(
                      style: inheritedTextStyle.style,
                      textHeightBehavior: inheritedTextStyle.textHeightBehavior,
                      child: CompositedTransformFollower(
                        link: _trackLayerLink,
                        showWhenUnlinked: false,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: _innerTrackSize.width,
                            height: _innerTrackSize.height,
                            child: _buildSegmentLayers(
                              t: t,
                              scale: scale,
                              innerH: innerH,
                              attachKeysAndFocus: false,
                            ),
                          ),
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
                builder: (context, liftedToOverlay, child) => Opacity(
                  opacity: liftedToOverlay ? 0.0 : 1.0,
                  child: child,
                ),
              ),
            ),
          )
        : inlineLayers;

    return VlGestureIgnoreZone(
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _scheduleMeasure(enableAnim: false);
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: RepaintBoundary(
            child: RawGestureDetector(
              behavior: HitTestBehavior.translucent,
              gestures: <Type, GestureRecognizerFactory>{
                _VlSegmentDragRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      _VlSegmentDragRecognizer
                    >(
                      () => _VlSegmentDragRecognizer(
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
                child: Container(
                  key: _trackKey,
                  height: h,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(h / 2),
                  ),
                  clipBehavior: Clip.none,
                  child: trackContent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Claims the GestureArena for sliding segmented controls on horizontal touch
/// drags, brief touch holds, or mouse drags so parent vertical scrollables do
/// not cancel the sliding pill mid-drag.
class _VlSegmentDragRecognizer extends OneSequenceGestureRecognizer {
  _VlSegmentDragRecognizer({super.debugOwner, this.onScrollClaimed});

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
  String get debugDescription => 'vlSegmentDrag';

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
            (delta.dx.abs() >= 6.0 && delta.dx.abs() >= delta.dy.abs())) {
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
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}

class _MorphGridOption<T> extends StatefulWidget {
  const _MorphGridOption({
    required this.option,
    required this.height,
    required this.small,
    required this.active,
    required this.onTap,
    required this.onKeyboardActivate,
  });

  final VlSegmentOption<T> option;
  final double height;
  final bool small;
  final bool active;
  final void Function(Offset globalPosition) onTap;
  final VoidCallback onKeyboardActivate;

  @override
  State<_MorphGridOption<T>> createState() => _MorphGridOptionState<T>();
}

class _MorphGridOptionState<T> extends State<_MorphGridOption<T>> {
  bool _hover = false;
  bool _elasticPressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final baseBg = widget.active
        ? t.primary.base
        : (_hover ? t.bgHover : t.bgChip);
    final bg = _elasticPressing
        ? vlPressBrighten(baseBg, tokens: t)
        : baseBg;
    final fg = widget.active
        ? t.primary.ink
        : ((_hover || _elasticPressing) ? t.textPrimary : t.textSecondary);
    final radius = (widget.active || _elasticPressing)
        ? widget.height / 2.0
        : 0.0;

    return VlFocusable(
      onActivate: widget.onKeyboardActivate,
      builder: (context, focused) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: VlElasticPress(
          onPressedChanged: (active) {
            if (mounted && _elasticPressing != active) {
              setState(() => _elasticPressing = active);
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => widget.onTap(d.globalPosition),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: VlMotion.decel,
              height: widget.height,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(radius),
                border: focused
                    ? Border.all(
                        color: widget.active ? t.primary.ink : t.primary.base,
                        width: 2,
                      )
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.option.icon != null) ...[
                    VlIcon(
                      widget.option.icon!,
                      size: widget.small ? 12 : 13,
                      color: fg,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      widget.option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: widget.small ? scale.fontSm : scale.fontMd,
                        fontWeight: FontWeight.w600,
                      ),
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
}

