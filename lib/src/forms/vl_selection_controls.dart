import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart'
    show
        Colors,
        InkRipple,
        InkWell,
        InputBorder,
        InputDecoration,
        Material,
        MaterialType,
        TextField;
import 'package:flutter/widgets.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_focusable.dart';
import '../primitives/vl_primitives.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

class VlCheckbox extends StatelessWidget {
  const VlCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: VlMotion.fast,
              curve: VlMotion.decel,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: value ? t.primary.base : t.bgElevated,
                border: Border.all(
                  color: value ? t.primary.base : t.dividerStrong,
                  width: 1.5,
                ),
              ),
              child: value
                  ? Center(
                      child: VlIcon('check', size: 12, color: t.primary.ink),
                    )
                  : null,
            ),
            if (label != null || description != null) ...[
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Text(
                        label!,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (description != null)
                      Text(
                        description!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum VlRadioVariant { circle, card }

class VlRadioOption<T> {
  const VlRadioOption({
    required this.value,
    required this.label,
    this.description,
    this.disabled = false,
  });

  final T value;
  final String label;
  final String? description;
  final bool disabled;
}

class VlRadioGroup<T> extends StatelessWidget {
  const VlRadioGroup({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.direction = Axis.vertical,
    this.variant = VlRadioVariant.circle,
    this.tone = VlTone.primary,
    this.disabled = false,
  });

  final T value;
  final List<VlRadioOption<T>> options;
  final ValueChanged<T> onChanged;
  final Axis direction;
  final VlRadioVariant variant;
  final VlTone tone;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final accent = tone == VlTone.secondary ? t.secondary : t.primary;
    final isCard = variant == VlRadioVariant.card;

    final children = [
      for (var i = 0; i < options.length; i++) ...[
        if (i > 0)
          SizedBox(
            width: direction == Axis.horizontal ? (isCard ? 8 : 14) : 0,
            height: direction == Axis.vertical ? 8 : 0,
          ),
        () {
          final opt = options[i];
          final active = opt.value == value;
          final isDisabled = disabled || opt.disabled;

          final circle = AnimatedContainer(
            duration: VlMotion.fast,
            curve: VlMotion.standard,
            margin: isCard ? EdgeInsets.zero : const EdgeInsets.only(top: 1),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.bgElevated,
              border: Border.all(
                color: active ? accent.base : t.dividerStrong,
                width: 2,
              ),
            ),
            child: Center(
              child: AnimatedScale(
                scale: active ? 1.0 : 0.0,
                duration: VlMotion.normal,
                curve: VlMotion.expressive,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.base,
                  ),
                ),
              ),
            ),
          );

          final textCol = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                opt.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontMd,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (opt.description != null) ...[
                const SizedBox(height: 2),
                Text(
                  opt.description!,
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontXs,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          );

          Widget item;
          if (isCard) {
            item = AnimatedContainer(
              duration: VlMotion.fast,
              curve: VlMotion.decel,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: active ? accent.soft : t.bgElevated,
                border: Border.all(
                  color: active ? accent.base : t.dividerHairline,
                  width: 1,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  splashFactory: InkRipple.splashFactory,
                  splashColor: accent.base.withValues(alpha: 0.20),
                  highlightColor: accent.base.withValues(alpha: 0.08),
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: isDisabled ? null : () => onChanged(opt.value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        circle,
                        const SizedBox(width: 9),
                        Expanded(child: textCol),
                      ],
                    ),
                  ),
                ),
              ),
            );
          } else {
            item = GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isDisabled ? null : () => onChanged(opt.value),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  circle,
                  const SizedBox(width: 9),
                  Flexible(child: textCol),
                ],
              ),
            );
          }

          if (isDisabled) {
            item = Opacity(opacity: 0.45, child: item);
          }
          return item;
        }(),
      ],
    ];

    return direction == Axis.horizontal
        ? Wrap(spacing: isCard ? 8 : 14, runSpacing: 8, children: children)
        : Column(
            crossAxisAlignment: isCard
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          );
  }
}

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

class _VlSwitchState extends State<VlSwitch> {
  double? _dragRatio;
  bool _pressed = false;
  bool _hovering = false;

  VlSwitchSize _resolveSize(BuildContext context) {
    if (widget.size != null) return widget.size!;
    return context.vlScale.isPhone ? VlSwitchSize.md : VlSwitchSize.sm;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final resolvedSize = _resolveSize(context);
    final w = resolvedSize == VlSwitchSize.sm ? 40.0 : 56.0;
    final h = resolvedSize == VlSwitchSize.sm ? 24.0 : 32.0;
    final thumb = resolvedSize == VlSwitchSize.sm ? 16.0 : 24.0;
    final maxTravel = resolvedSize == VlSwitchSize.sm ? 16.0 : 24.0;
    final accent = widget.tone == VlTone.secondary ? t.secondary : t.primary;
    final target = _dragRatio ?? (widget.value ? 1.0 : 0.0);
    final settleDuration = _dragRatio != null ? Duration.zero : VlMotion.normal;

    final track = VlGestureIgnoreZone(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.disabled
              ? null
              : (_) => setState(() => _pressed = true),
          onTapUp: widget.disabled
              ? null
              : (_) => setState(() => _pressed = false),
          onTapCancel: widget.disabled
              ? null
              : () => setState(() => _pressed = false),
          onLongPressStart: widget.disabled
              ? null
              : (_) => setState(() => _pressed = true),
          onLongPressEnd: widget.disabled
              ? null
              : (_) => setState(() => _pressed = false),
          onTap: widget.disabled ? null : () => widget.onChanged(!widget.value),
          onHorizontalDragStart: widget.disabled
              ? null
              : (_) => setState(() {
                  _dragRatio = widget.value ? 1.0 : 0.0;
                  _pressed = true;
                }),
          onHorizontalDragUpdate: widget.disabled
              ? null
              : (d) => setState(() {
                  final cur = _dragRatio ?? (widget.value ? 1.0 : 0.0);
                  _dragRatio = (cur + d.delta.dx / maxTravel).clamp(0.0, 1.0);
                }),
          onHorizontalDragEnd: widget.disabled
              ? null
              : (d) {
                  final next =
                      d.primaryVelocity != null && d.primaryVelocity!.abs() > 80
                      ? d.primaryVelocity! > 0
                      : (_dragRatio ?? (widget.value ? 1.0 : 0.0)) >= 0.5;
                  setState(() {
                    _dragRatio = null;
                    _pressed = false;
                  });
                  if (next != widget.value) widget.onChanged(next);
                },
          onHorizontalDragCancel: widget.disabled
              ? null
              : () => setState(() {
                  _dragRatio = null;
                  _pressed = false;
                }),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: target, end: target),
            duration: settleDuration,
            curve: VlMotion.standard,
            builder: (context, value, _) {
              final fill = Color.lerp(t.bgChip, accent.base, value)!;
              final borderColor = Color.lerp(
                t.dividerStrong,
                accent.base,
                value,
              )!;
              final thumbColor = Color.lerp(t.textMuted, accent.ink, value)!;
              final thumbSize = thumb - 4.0 + 4.0 * value;
              final left = 5.0 + value * (w - 9.0 - thumb);
              return SizedBox(
                width: w,
                height: h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(h / 2),
                          border: Border.all(
                            color: borderColor,
                            width: 1.0 + 2.0 * value,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: left,
                      top: (h - thumbSize) / 2,
                      width: thumbSize,
                      height: thumbSize,
                      child: AnimatedScale(
                        scale: _pressed ? 1.25 : (_hovering ? 1.1 : 1.0),
                        duration: VlMotion.fast,
                        curve: VlMotion.decel,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: thumbColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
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
      row = LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedW = constraints.hasBoundedWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.disabled
                ? null
                : () => widget.onChanged(!widget.value),
            child: Row(
              mainAxisSize: hasBoundedW ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: hasBoundedW
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                if (hasBoundedW)
                  Expanded(child: textCol)
                else
                  Flexible(fit: FlexFit.loose, child: textCol),
                const SizedBox(width: 12),
                track,
              ],
            ),
          );
        },
      );
    } else {
      row = track;
    }

    return Opacity(opacity: widget.disabled ? 0.45 : 1.0, child: row);
  }
}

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
  final GlobalKey _trackKey = GlobalKey();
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
    _lift.addListener(_dropLift);
    _scheduleMeasure(enableAnim: false);
  }

  @override
  void didUpdateWidget(covariant VlSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.length != widget.options.length) {
      _syncKeys();
      _hasMeasured = false;
      _cells = const [];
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
      ..dispose();
    _jelly.dispose();
    _displayIdx.dispose();
    super.dispose();
  }

  void _syncKeys() {
    _itemKeys = List<GlobalKey>.generate(
      widget.options.length,
      (_) => GlobalKey(),
    );
  }

  void _onThumbMoved() {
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
    final next = <({double start, double width})>[];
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
    }
    if (next.length == widget.options.length) {
      _cells = next;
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
      if (enableAnim) {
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
    _lift.springTo(1.0, VlSprings.lift, endsOnArrival: true);
    _thumbX.springTo(_cells[idx].start, VlSprings.travel);
    _thumbW.springTo(_cells[idx].width, VlSprings.travel);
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
    final clampedStart = (localDx - cell.width / 2).clamp(
      _cells.first.start - 6.0,
      _cells.last.start + 6.0,
    );
    _thumbX.springTo(clampedStart, VlSprings.follow);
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
      final wasOvershot =
          _thumbX.value < _cells.first.start - 0.5 ||
          _thumbX.value > _cells.last.start + 0.5;
      final outwardAtEdge =
          (finalIdx == 0 && vx < 0) || (finalIdx == _lastIndex && vx > 0);
      final settleVel = (wasOvershot || outwardAtEdge) ? 0.0 : vx;
      final springDesc = wasOvershot ? VlSprings.edgeReturn : VlSprings.travel;
      _thumbX.springTo(dest, springDesc, velocity: settleVel);
      _thumbW.springTo(_cells[finalIdx].width, springDesc);
    }

    if (wasDragging) {
      _dropping = false;
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    } else {
      _dropping = true;
      _dropLift();
    }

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

    return VlGestureIgnoreZone(
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _scheduleMeasure(enableAnim: false);
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: RepaintBoundary(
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
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (_hasMeasured)
                      AnimatedBuilder(
                        animation: _thumbMotion,
                        builder: (context, _) {
                          final lift = _lift.value.clamp(0.0, 1.0);
                          final jelly = _jelly.value;
                          final sx = (1.0 + 0.08 * lift) * (1.0 + jelly);
                          final sy = (1.0 + 0.08 * lift) * (1.0 - jelly * 0.8);
                          return Positioned(
                            left: _thumbX.value,
                            top: 0,
                            bottom: 0,
                            width: math.max(0.0, _thumbW.value),
                            child: IgnorePointer(
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: t.primary.base,
                                    borderRadius: BorderRadius.circular(
                                      innerH / 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    Row(
                      mainAxisSize: widget.fullWidth
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.options.length; i++) ...[
                          if (i > 0) const SizedBox(width: 2),
                          () {
                            final child = VlFocusable(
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
                                child: AnimatedBuilder(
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
                                          (math.min(pillR, cellR) -
                                                  math.max(pillL, cellL))
                                              .clamp(0.0, cell.width) /
                                          math.max(1.0, cell.width);
                                      colorT = Curves.easeInOut.transform(
                                        ((overlap - 0.15) / 0.70).clamp(
                                          0.0,
                                          1.0,
                                        ),
                                      );
                                    } else {
                                      colorT = i == _displayIdx.value
                                          ? 1.0
                                          : 0.0;
                                    }
                                    final fg =
                                        Color.lerp(
                                          idleFg,
                                          t.primary.ink,
                                          colorT,
                                        ) ??
                                        idleFg;
                                    final isActive = i == _displayIdx.value;
                                    return Container(
                                      key: _itemKeys[i],
                                      height: innerH,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: widget.fullWidth
                                            ? (widget.compactLabels ? 1 : 3)
                                            : (widget.size == VlSegmentSize.sm
                                                  ? 9
                                                  : 12),
                                      ),
                                      foregroundDecoration: focused
                                          ? BoxDecoration(
                                              border: Border.all(
                                                color: t.primary.ink,
                                                width: 2,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    innerH / 2,
                                                  ),
                                            )
                                          : null,
                                      decoration: (!_hasMeasured && isActive)
                                          ? BoxDecoration(
                                              color: t.primary.base,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    innerH / 2,
                                                  ),
                                            )
                                          : null,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (widget.options[i].icon !=
                                              null) ...[
                                            VlIcon(
                                              widget.options[i].icon!,
                                              size:
                                                  widget.size ==
                                                      VlSegmentSize.sm
                                                  ? 11
                                                  : 12,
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
                                                    : widget.size ==
                                                          VlSegmentSize.sm
                                                    ? scale.fontXs
                                                    : scale.fontSm,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                            return widget.fullWidth
                                ? Expanded(child: child)
                                : Flexible(fit: FlexFit.loose, child: child);
                          }(),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final bg = widget.active ? t.primary.base : (_hover ? t.bgHover : t.bgChip);
    final fg = widget.active
        ? t.primary.ink
        : (_hover ? t.textPrimary : t.textSecondary);
    final radius = widget.active ? widget.height / 2.0 : 0.0;

    return VlFocusable(
      onActivate: widget.onKeyboardActivate,
      builder: (context, focused) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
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
    );
  }
}

class VlTagInput extends StatefulWidget {
  const VlTagInput({
    super.key,
    required this.tags,
    required this.onChanged,
    this.placeholder = '输入标签后按 Enter 添加…',
    this.maxItems = 12,
  });

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;
  final String placeholder;
  final int maxItems;

  @override
  State<VlTagInput> createState() => _VlTagInputState();
}

class _VlTagInputState extends State<VlTagInput> {
  final TextEditingController _ctrl = TextEditingController();

  void _add(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty ||
        widget.tags.contains(clean) ||
        widget.tags.length >= widget.maxItems) {
      _ctrl.clear();
      return;
    }
    widget.onChanged([...widget.tags, clean]);
    _ctrl.clear();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tag in widget.tags)
            VlTag(
              shape: VlTagShape.pill,
              size: VlTagSize.sm,
              closable: true,
              onClose: () =>
                  widget.onChanged(widget.tags.where((e) => e != tag).toList()),
              child: Text(tag),
            ),
          if (widget.tags.length < widget.maxItems)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 110, maxWidth: 220),
              child: TextField(
                controller: _ctrl,
                onSubmitted: _add,
                style: TextStyle(color: t.textPrimary, fontSize: scale.fontSm),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: widget.placeholder,
                  hintStyle: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontSm,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
