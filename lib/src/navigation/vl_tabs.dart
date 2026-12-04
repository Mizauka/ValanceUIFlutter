import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_push_drawer.dart' show VlGestureIgnoreZone;
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
import 'vl_bottom_dock.dart' show VlDockItem;
class VlTabs extends StatefulWidget {
  const VlTabs({
    super.key,
    required this.items,
    required this.activeValue,
    required this.onChanged,
  });

  final List<VlDockItem> items;
  final String activeValue;
  final ValueChanged<String> onChanged;

  @override
  State<VlTabs> createState() => _VlTabsState();
}

class _VlTabsState extends State<VlTabs> with TickerProviderStateMixin {
  final GlobalKey _trackKey = GlobalKey();
  late List<GlobalKey> _tabKeys;
  late final VlSpring _barX = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _barW = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _lift = VlSpring(this, 0.0);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final ValueNotifier<int> _displayIdx;
  late final Listenable _barMotion = Listenable.merge([
    _barX,
    _barW,
    _lift,
    _jelly,
  ]);

  List<({double start, double width})> _cells = const [];
  bool _ready = false;
  bool _measureScheduled = false;
  int? _pointer;
  int? _pressedIndex;
  Offset _pressDownGlobal = Offset.zero;
  bool _dragging = false;
  bool _dropping = false;
  VelocityTracker? _tracker;

  int get _lastIndex => math.max(0, widget.items.length - 1);
  int get _activeIndex =>
      widget.items.indexWhere((i) => i.id == widget.activeValue);

  @override
  void initState() {
    super.initState();
    _syncKeys();
    _displayIdx = ValueNotifier<int>(math.max(0, _activeIndex));
    _barX
      ..addListener(_onBarMoved)
      ..addListener(_dropLift);
    _lift.addListener(_dropLift);
    _scheduleMeasure(enableAnim: false);
  }

  @override
  void didUpdateWidget(covariant VlTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _syncKeys();
      _ready = false;
      _cells = const [];
    }
    if (oldWidget.activeValue != widget.activeValue) {
      final idx = _activeIndex;
      if (idx >= 0) _displayIdx.value = idx;
      _scheduleMeasure(enableAnim: _ready);
    } else if (oldWidget.items.length != widget.items.length) {
      _scheduleMeasure(enableAnim: false);
    }
  }

  @override
  void dispose() {
    _barX
      ..removeListener(_onBarMoved)
      ..removeListener(_dropLift)
      ..dispose();
    _barW.dispose();
    _lift
      ..removeListener(_dropLift)
      ..dispose();
    _jelly.dispose();
    _displayIdx.dispose();
    super.dispose();
  }

  void _syncKeys() {
    _tabKeys = List<GlobalKey>.generate(
      widget.items.length,
      (_) => GlobalKey(),
    );
  }

  void _onBarMoved() {
    if (mounted && VlMotion.reducedOf(context)) {
      if (_jelly.value.abs() > 1e-4) _jelly.jumpTo(0.0);
      return;
    }
    final v = _barX.velocity;
    final braking = math.max(0.0, -_barX.acceleration * v.sign);
    final target =
        0.10 * vlSaturate(v.abs() / 420.0) -
        0.08 * vlSaturate(braking / 2200.0);
    if ((target - _jelly.target).abs() > 1e-4) {
      _jelly.springTo(target, VlSprings.jelly);
    }
  }

  void _dropLift() {
    if (!_dropping || _pointer != null || _lift.value < 0.96) return;
    if ((_barX.target - _barX.value).abs() > 2.5) return;
    _dropping = false;
    _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
  }

  void _scheduleMeasure({required bool enableAnim}) {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      _measureBar(enableAnim: enableAnim);
    });
  }

  void _collectCells() {
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    final next = <({double start, double width})>[];
    for (var i = 0; i < _tabKeys.length; i++) {
      final box = _tabKeys[i].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final origin = trackBox.globalToLocal(box.localToGlobal(Offset.zero));
      next.add((start: origin.dx, width: box.size.width));
    }
    if (next.length == widget.items.length) {
      _cells = next;
    }
  }

  void _measureBar({required bool enableAnim}) {
    if (!mounted) return;
    _collectCells();
    final idx = _activeIndex;
    if (idx < 0 || idx >= _cells.length) {
      if (_ready) setState(() => _ready = false);
      return;
    }
    final cell = _cells[idx];
    if (!_ready) {
      _barX.jumpTo(cell.start);
      _barW.jumpTo(cell.width);
      setState(() => _ready = cell.width > 0);
      return;
    }
    if (_pointer == null) {
      if (enableAnim && !VlMotion.reducedOf(context)) {
        _barX.springTo(cell.start, VlSprings.travel);
        _barW.springTo(cell.width, VlSprings.travel);
      } else {
        _barX.jumpTo(cell.start);
        _barW.jumpTo(cell.width);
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
    if (_pointer != null || widget.items.isEmpty) return;
    _collectCells();
    if (_cells.isEmpty) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    final localDx = trackBox.globalToLocal(e.position).dx;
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
      _barX.jumpTo(_cells[idx].start);
      _barW.jumpTo(_cells[idx].width);
      return;
    }
    _lift.springTo(1.0, VlSprings.lift, endsOnArrival: true);
    _barX.springTo(_cells[idx].start, VlSprings.travel);
    _barW.springTo(_cells[idx].width, VlSprings.travel);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer || _cells.isEmpty) return;
    _tracker?.addPosition(e.timeStamp, e.position);
    if (!_dragging) {
      if ((e.position.dx - _pressDownGlobal.dx).abs() < 8.0) return;
      _dragging = true;
    }
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;
    final localDx = trackBox.globalToLocal(e.position).dx;
    final idx = _cellIndexAtLocalX(localDx);
    final cell = _cells[idx];
    final clampedStart = (localDx - cell.width / 2).clamp(
      _cells.first.start - 8.0,
      _cells.last.start + 8.0,
    );
    _barX.springTo(clampedStart, VlSprings.follow);
    _barW.springTo(cell.width, VlSprings.follow);
    _pressedIndex = idx;
    _displayIdx.value = idx;
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    final wasDragging = _dragging;
    final pressed = _pressedIndex ?? math.max(0, _activeIndex);
    final vx = _tracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;

    var target = pressed;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    var inside = true;
    if (trackBox != null && trackBox.hasSize && _cells.isNotEmpty) {
      inside = (Offset.zero & trackBox.size)
          .inflate(8.0)
          .contains(trackBox.globalToLocal(e.position));
      if (wasDragging && inside && vx.abs() > 160) {
        final avgW = math.max(
          20.0,
          (_cells.last.start + _cells.last.width - _cells.first.start) /
              widget.items.length,
        );
        final projected =
            _cells[pressed].start + _cells[pressed].width / 2 + vx * 0.1;
        if ((projected - (_cells[pressed].start + _cells[pressed].width / 2))
                .abs() >
            avgW * 0.35) {
          target = _cellIndexAtLocalX(
            projected,
          ).clamp(math.max(0, pressed - 1), math.min(_lastIndex, pressed + 1));
        }
      }
    }

    _dropping = true;
    final finalIdx = inside ? target : math.max(0, _activeIndex);
    _displayIdx.value = finalIdx;
    if (finalIdx >= 0 && finalIdx < _cells.length) {
      if (mounted && VlMotion.reducedOf(context)) {
        _barX.jumpTo(_cells[finalIdx].start);
        _barW.jumpTo(_cells[finalIdx].width);
        _lift.jumpTo(0.0);
        _jelly.jumpTo(0.0);
      } else {
        _barX.springTo(_cells[finalIdx].start, VlSprings.travel, velocity: vx);
        _barW.springTo(_cells[finalIdx].width, VlSprings.travel);
      }
    }
    _dropLift();

    if (inside && widget.items.isNotEmpty) {
      final chosen = widget.items[finalIdx].id;
      if (chosen != widget.activeValue) {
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
    final idx = math.max(0, _activeIndex);
    _displayIdx.value = idx;
    if (idx < _cells.length) {
      _barX.springTo(_cells[idx].start, VlSprings.travel);
      _barW.springTo(_cells[idx].width, VlSprings.travel);
    }
    _dropLift();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;

    return VlGestureIgnoreZone(
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _scheduleMeasure(enableAnim: false);
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                color: t.bgSurface,
                border: Border(bottom: BorderSide(color: t.dividerHairline)),
              ),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onPointerDown,
                onPointerMove: _onPointerMove,
                onPointerUp: _onPointerUp,
                onPointerCancel: _onPointerCancel,
                child: Stack(
                  key: _trackKey,
                  clipBehavior: Clip.none,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.items.length; i++)
                          ValueListenableBuilder<int>(
                            valueListenable: _displayIdx,
                            builder: (context, dispIdx, _) => _VlUnderlinedTab(
                              key: _tabKeys[i],
                              item: widget.items[i],
                              active: i == dispIdx,
                              onTap: () {
                                if (widget.items[i].id != widget.activeValue) {
                                  widget.onChanged(widget.items[i].id);
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                    if (_ready)
                      AnimatedBuilder(
                        animation: _barMotion,
                        builder: (context, _) {
                          final lift = _lift.value.clamp(0.0, 1.0);
                          final jelly = _jelly.value;
                          final sx = (1.0 + 0.08 * lift) * (1.0 + jelly);
                          final sy = (1.0 + 0.50 * lift) * (1.0 - jelly * 0.8);
                          return Positioned(
                            left: _barX.value,
                            bottom: 0,
                            width: math.max(0.0, _barW.value),
                            height: 3,
                            child: IgnorePointer(
                              child: Transform(
                                alignment: Alignment.bottomCenter,
                                transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                                child: Container(color: t.secondary.base),
                              ),
                            ),
                          );
                        },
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

class _VlUnderlinedTab extends StatefulWidget {
  const _VlUnderlinedTab({
    super.key,
    required this.item,
    required this.active,
    required this.onTap,
  });

  final VlDockItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_VlUnderlinedTab> createState() => _VlUnderlinedTabState();
}

class _VlUnderlinedTabState extends State<_VlUnderlinedTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return VlFocusable(
      onActivate: widget.onTap,
      builder: (context, focused) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: VlMotion.decel,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: t.primary.base, width: 2),
                  )
                : null,
            color: _hover && !widget.active
                ? t.bgHover
                : t.bgHover.withValues(alpha: 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VlIcon(
                  widget.item.icon,
                  size: 13,
                  color: widget.active
                      ? t.secondary.text
                      : (_hover ? t.textPrimary : t.textSecondary),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.item.label,
                  style: TextStyle(
                    color: (widget.active || _hover)
                        ? t.textPrimary
                        : t.textSecondary,
                    fontSize: scale.fontMd,
                    fontWeight: FontWeight.w600,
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

