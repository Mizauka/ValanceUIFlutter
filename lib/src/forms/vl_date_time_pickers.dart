import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart'
    show VlGestureIgnoreZone, VlTransitionPreset, VlTransitionSwitcher;
import '../overlays/vl_overlays.dart'
    show VlPredictiveDialogHost, vlDialogTransitionBuilder;
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

/// Shared stage height above the footer across `VlCalendar` (days & months)
/// and `VlTimePicker` (clock dial & manual input) so switching tabs or views
/// inside `VlDateTimePicker` keeps the dialog height completely stationary.
const double _kCalendarBodyHeight = 310.0;
const double _kPickerStageHeight = 356.0;

class VlCalendar extends StatefulWidget {
  const VlCalendar({
    super.key,
    required this.selectedDate,
    required this.onSelectDate,
    this.localeMonths,
    this.weekdays,
    this.firstDayMonday = true,
    this.embedded = false,
    this.showToday = true,
    this.todayText = '今天',
  });

  final DateTime? selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final List<String>? localeMonths;
  final List<String>? weekdays;
  final bool firstDayMonday;
  final bool embedded;
  final bool showToday;
  final String todayText;

  @override
  State<VlCalendar> createState() => _VlCalendarState();
}

class _VlCalendarState extends State<VlCalendar> {
  static const List<String> _defaultMonths = [
    '1月',
    '2月',
    '3月',
    '4月',
    '5月',
    '6月',
    '7月',
    '8月',
    '9月',
    '10月',
    '11月',
    '12月',
  ];

  late int _year;
  late int _month;
  bool _pickingMonths = false;
  int _monthDirection = 1;
  int _yearDirection = 1;

  @override
  void initState() {
    super.initState();
    final base = widget.selectedDate ?? DateTime.now();
    _year = base.year;
    _month = base.month;
  }

  @override
  void didUpdateWidget(covariant VlCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != null &&
        widget.selectedDate != oldWidget.selectedDate) {
      _year = widget.selectedDate!.year;
      _month = widget.selectedDate!.month;
    }
  }

  void _shiftMonth(int delta) {
    final d = DateTime(_year, _month + delta, 1);
    setState(() {
      _monthDirection = delta >= 0 ? 1 : -1;
      _year = d.year;
      _month = d.month;
    });
  }

  void _shiftYear(int delta) {
    setState(() {
      _yearDirection = delta >= 0 ? 1 : -1;
      _year += delta;
    });
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final now = DateTime.now();
    final weekdays =
        widget.weekdays ?? const ['一', '二', '三', '四', '五', '六', '日'];
    final months = widget.localeMonths ?? _defaultMonths;
    final firstOfMonth = DateTime(_year, _month, 1);
    final leadOffset = widget.firstDayMonday
        ? (firstOfMonth.weekday - 1)
        : (firstOfMonth.weekday % 7);

    final body = _pickingMonths
        ? SizedBox(
            key: const ValueKey('cal-months'),
            height: _kCalendarBodyHeight,
            child: _CalendarPageSwitcher(
              pageKey: ValueKey('cal-months-$_year'),
              direction: _yearDirection,
              child: SizedBox(
                height: _kCalendarBodyHeight,
                child: Center(
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 58,
                        ),
                    itemCount: 12,
                    itemBuilder: (_, idx) {
                      final m = idx + 1;
                      final active = m == _month;
                      final label = idx < months.length ? months[idx] : '$m月';
                      return _CalendarMonthButton(
                        label: label,
                        active: active,
                        onTap: () => setState(() {
                          _month = m;
                          _pickingMonths = false;
                        }),
                      );
                    },
                  ),
                ),
              ),
            ),
          )
        : SizedBox(
            key: const ValueKey('cal-days'),
            height: _kCalendarBodyHeight,
            child: _CalendarPageSwitcher(
              pageKey: ValueKey('cal-days-$_year-$_month'),
              direction: _monthDirection,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        for (final w in weekdays)
                          Expanded(
                            child: SizedBox(
                              height: 28,
                              child: Center(
                                child: Text(
                                  w,
                                  style: TextStyle(
                                    color: t.textMuted,
                                    fontSize: scale.fontSm,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var row = 0; row < 6; row++) ...[
                    if (row > 0) const SizedBox(height: 4),
                    Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Expanded(
                            child: Center(
                              child: () {
                                final idx = row * 7 + col;
                                final d = DateTime(
                                  _year,
                                  _month,
                                  idx - leadOffset + 1,
                                );
                                final inMonth = d.month == _month;
                                final isSelected =
                                    widget.selectedDate != null &&
                                    d.year == widget.selectedDate!.year &&
                                    d.month == widget.selectedDate!.month &&
                                    d.day == widget.selectedDate!.day;
                                final isToday =
                                    d.year == now.year &&
                                    d.month == now.month &&
                                    d.day == now.day;
                                return _CalendarDayCell(
                                  day: d.day,
                                  inMonth: inMonth,
                                  isSelected: isSelected,
                                  isToday: isToday,
                                  onTap: () {
                                    if (!inMonth) {
                                      final nextIdx = d.year * 12 + d.month;
                                      final currIdx = _year * 12 + _month;
                                      setState(() {
                                        _monthDirection =
                                            nextIdx >= currIdx ? 1 : -1;
                                        _year = d.year;
                                        _month = d.month;
                                      });
                                    }
                                    widget.onSelectDate(d);
                                  },
                                );
                              }(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );

    return Container(
      width: widget.embedded ? double.infinity : 420,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: widget.embedded ? null : Border.all(color: t.dividerStrong),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _CircleNavBtn(
                icon: 'chevron-left',
                size: 16,
                onTap: () =>
                    _pickingMonths ? _shiftYear(-1) : _shiftMonth(-1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CalendarTitlePill(
                  label: '$_year年 ${_month.toString().padLeft(2, '0')}月',
                  expanded: _pickingMonths,
                  onTap: () => setState(() => _pickingMonths = !_pickingMonths),
                ),
              ),
              const SizedBox(width: 8),
              _CircleNavBtn(
                icon: 'chevron-right',
                size: 16,
                onTap: () => _pickingMonths ? _shiftYear(1) : _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          VlTransitionSwitcher(
            activeKey: _pickingMonths ? 'months' : 'days',
            preset: VlTransitionPreset.panelFade,
            child: body,
          ),
          if (widget.showToday) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.dividerHairline)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      widget.selectedDate != null
                          ? _formatDate(widget.selectedDate!)
                          : '未选择',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.fontMd,
                        fontFamily: 'Consolas',
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  VlButton(
                    size: VlButtonSize.md,
                    variant: VlButtonVariant.secondary,
                    shape: VlButtonShape.morph,
                    onPressed: () {
                      final today = DateTime.now();
                      setState(() {
                        _year = today.year;
                        _month = today.month;
                        _pickingMonths = false;
                      });
                      widget.onSelectDate(
                        DateTime(today.year, today.month, today.day),
                      );
                    },
                    child: Text(widget.todayText),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarPageSwitcher extends StatelessWidget {
  const _CalendarPageSwitcher({
    required this.pageKey,
    required this.direction,
    required this.child,
  });

  final ValueKey<String> pageKey;
  final int direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dir = direction >= 0 ? 1.0 : -1.0;
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        reverseDuration: const Duration(milliseconds: 200),
        switchInCurve: VlMotion.decel,
        switchOutCurve: VlMotion.exit,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        ),
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == pageKey;
          final beginX = isIncoming ? dir * 0.22 : -dir * 0.22;
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset(beginX, 0),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
        child: KeyedSubtree(key: pageKey, child: child),
      ),
    );
  }
}

class _CircleNavBtn extends StatefulWidget {
  const _CircleNavBtn({
    required this.icon,
    required this.size,
    required this.onTap,
  });

  final String icon;
  final double size;
  final VoidCallback onTap;

  @override
  State<_CircleNavBtn> createState() => _CircleNavBtnState();
}

class _CircleNavBtnState extends State<_CircleNavBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: VlMotion.decel,
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _hover ? t.bgHover : t.bgChip,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: VlIcon(
            widget.icon,
            size: widget.size,
            color: _hover ? t.textPrimary : t.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _CalendarTitlePill extends StatefulWidget {
  const _CalendarTitlePill({
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  final String label;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_CalendarTitlePill> createState() => _CalendarTitlePillState();
}

class _CalendarTitlePillState extends State<_CalendarTitlePill> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: VlMotion.decel,
          height: 36,
          decoration: ShapeDecoration(
            color: _hover ? t.bgHover : t.bgSurface,
            shape: const StadiumBorder(),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: scale.fontBase,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: widget.expanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  curve: VlMotion.decel,
                  child: VlIcon('chevron-down', size: 14, color: t.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatefulWidget {
  const _CalendarDayCell({
    required this.day,
    required this.inMonth,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final int day;
  final bool inMonth;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  State<_CalendarDayCell> createState() => _CalendarDayCellState();
}

class _CalendarDayCellState extends State<_CalendarDayCell> {
  bool _hover = false;
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final round = widget.isSelected || widget.isToday || _hover || _pressing;
    final bg = widget.isSelected
        ? t.primary.base
        : (_hover && !widget.isSelected
              ? t.bgHover
              : t.bgHover.withValues(alpha: 0));
    final border = widget.isToday && !widget.isSelected
        ? Border.all(color: t.primary.base, width: 1.5)
        : null;
    final fg = widget.isSelected
        ? t.primary.ink
        : (widget.isToday ? t.primary.text : t.textPrimary);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _pressing = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressing = true),
        onTapCancel: () => setState(() => _pressing = false),
        onTapUp: (_) {
          setState(() => _pressing = false);
          widget.onTap();
        },
        child: Opacity(
          opacity: (!widget.inMonth && !widget.isSelected) ? 0.62 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: VlMotion.decel,
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(round ? 21.0 : 0.0),
              border: border,
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.day}',
              style: TextStyle(
                color: !widget.inMonth && !widget.isSelected ? t.textMuted : fg,
                fontSize: scale.fontBase,
                fontWeight: widget.isSelected || widget.isToday
                    ? FontWeight.w800
                    : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarMonthButton extends StatefulWidget {
  const _CalendarMonthButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_CalendarMonthButton> createState() => _CalendarMonthButtonState();
}

class _CalendarMonthButtonState extends State<_CalendarMonthButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final bg = widget.active
        ? t.primary.base
        : (_hover ? t.bgHover : t.bgSurface);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: VlMotion.fast,
          curve: VlMotion.decel,
          decoration: ShapeDecoration(
            color: bg,
            shape: StadiumBorder(
              side: BorderSide(
                color: widget.active ? t.primary.base : t.dividerHairline,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.active ? t.primary.ink : t.textPrimary,
              fontSize: scale.fontBase,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class VlTimePicker extends StatefulWidget {
  const VlTimePicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.embedded = false,
    this.nowText = '此刻',
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final bool embedded;
  final String nowText;

  @override
  State<VlTimePicker> createState() => _VlTimePickerState();
}

class _VlTimePickerState extends State<VlTimePicker>
    with SingleTickerProviderStateMixin {
  static const double _dialSize = 276.0;
  static const double _center = 138.0;
  static const double _outerR = 106.0;
  static const double _innerR = 68.0;

  final GlobalKey _dialKey = GlobalKey();
  bool _pickingHour = true;
  bool _manualInput = false;
  bool _dragging = false;

  late final TextEditingController _hourCtrl;
  late final TextEditingController _minCtrl;

  late final AnimationController _handAnim;
  late double _handAngle;
  late double _handAngleFrom;
  late double _handAngleTo;
  late double _handRadius;
  late double _handRadiusFrom;
  late double _handRadiusTo;

  double _targetAngleFor(int h, int m, bool hourMode) =>
      hourMode ? ((h % 12) * 30.0) : (m * 6.0);

  double _targetRadiusFor(int h, bool hourMode) {
    if (!hourMode) return _outerR;
    return (h == 0 || h >= 13) ? _innerR : _outerR;
  }

  @override
  void initState() {
    super.initState();
    _hourCtrl = TextEditingController(
      text: widget.hour.toString().padLeft(2, '0'),
    );
    _minCtrl = TextEditingController(
      text: widget.minute.toString().padLeft(2, '0'),
    );
    _handAngle = _targetAngleFor(widget.hour, widget.minute, _pickingHour);
    _handAngleFrom = _handAngle;
    _handAngleTo = _handAngle;
    _handRadius = _targetRadiusFor(widget.hour, _pickingHour);
    _handRadiusFrom = _handRadius;
    _handRadiusTo = _handRadius;
    _handAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    )..addListener(_onHandTick);
  }

  void _onHandTick() {
    final p = VlMotion.decel.transform(_handAnim.value);
    setState(() {
      _handAngle = _handAngleFrom + (_handAngleTo - _handAngleFrom) * p;
      _handRadius = _handRadiusFrom + (_handRadiusTo - _handRadiusFrom) * p;
    });
  }

  void _animateHandTo({required bool immediate}) {
    final targetAngle = _targetAngleFor(
      widget.hour,
      widget.minute,
      _pickingHour,
    );
    final targetRadius = _targetRadiusFor(widget.hour, _pickingHour);
    final normCurr = ((_handAngle % 360.0) + 360.0) % 360.0;
    var delta = (((targetAngle - normCurr) % 360.0) + 360.0) % 360.0;
    if (delta > 180.0) delta -= 360.0;
    final nextAngle = _handAngle + delta;

    if (immediate) {
      _handAnim.stop();
      _handAngle = nextAngle;
      _handAngleFrom = nextAngle;
      _handAngleTo = nextAngle;
      _handRadius = targetRadius;
      _handRadiusFrom = targetRadius;
      _handRadiusTo = targetRadius;
      return;
    }

    _handAngleFrom = _handAngle;
    _handAngleTo = nextAngle;
    _handRadiusFrom = _handRadius;
    _handRadiusTo = targetRadius;
    _handAnim.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant VlTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hour != widget.hour) {
      final s = widget.hour.toString().padLeft(2, '0');
      if (_hourCtrl.text != s) _hourCtrl.text = s;
    }
    if (oldWidget.minute != widget.minute) {
      final s = widget.minute.toString().padLeft(2, '0');
      if (_minCtrl.text != s) _minCtrl.text = s;
    }
    if (oldWidget.hour != widget.hour || oldWidget.minute != widget.minute) {
      _animateHandTo(immediate: _dragging);
    }
  }

  @override
  void dispose() {
    _handAnim
      ..removeListener(_onHandTick)
      ..dispose();
    _hourCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  void _setMode(bool pickingHour) {
    if (_pickingHour == pickingHour) return;
    setState(() => _pickingHour = pickingHour);
    _animateHandTo(immediate: false);
  }

  void _updateFromGlobalPointer(Offset globalPos) {
    final box = _dialKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(globalPos);
    final dx = local.dx * (_dialSize / math.max(1.0, box.size.width)) - _center;
    final dy =
        local.dy * (_dialSize / math.max(1.0, box.size.height)) - _center;

    var deg = (math.atan2(dy, dx) * 180.0) / math.pi + 90.0;
    if (deg < 0) deg += 360.0;

    if (_pickingHour) {
      final sector = (deg / 30.0).round() % 12;
      final dist = math.sqrt(dx * dx + dy * dy);
      final isInner = dist < (_innerR + _outerR) / 2.0;
      final nextHour = isInner
          ? (sector == 0 ? 0 : sector + 12)
          : (sector == 0 ? 12 : sector);
      if (nextHour == widget.hour && _handAnim.isAnimating) {
        setState(() => _animateHandTo(immediate: true));
      }
      widget.onChanged(nextHour, widget.minute);
    } else {
      final nextMin = (deg / 6.0).round() % 60;
      if (nextMin == widget.minute && _handAnim.isAnimating) {
        setState(() => _animateHandTo(immediate: true));
      }
      widget.onChanged(widget.hour, nextMin);
    }
  }

  void _applyManual() {
    final h = (int.tryParse(_hourCtrl.text.trim()) ?? widget.hour).clamp(0, 23);
    final m = (int.tryParse(_minCtrl.text.trim()) ?? widget.minute).clamp(
      0,
      59,
    );
    _hourCtrl.text = h.toString().padLeft(2, '0');
    _minCtrl.text = m.toString().padLeft(2, '0');
    widget.onChanged(h, m);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      width: widget.embedded ? double.infinity : 420,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: widget.embedded ? null : Border.all(color: t.dividerStrong),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TimeDigitBox(
                    text: widget.hour.toString().padLeft(2, '0'),
                    active: _pickingHour,
                    onTap: () => _setMode(true),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      ':',
                      style: TextStyle(
                        color: t.textMuted,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  _TimeDigitBox(
                    text: widget.minute.toString().padLeft(2, '0'),
                    active: !_pickingHour,
                    onTap: () => _setMode(false),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: ShapeDecoration(
                  color: t.bgSurface,
                  shape: StadiumBorder(
                    side: BorderSide(color: t.dividerHairline),
                  ),
                ),
                child: Text(
                  '24H',
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            height: _kPickerStageHeight - 48.0,
            child: Center(
              child: VlTransitionSwitcher(
                activeKey: _manualInput ? 'manual' : 'dial',
                preset: VlTransitionPreset.panelFade,
                child: _manualInput
                    ? Center(
                        key: const ValueKey('manual'),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _ManualNumBox(
                              controller: _hourCtrl,
                              label: '时',
                              onSubmitted: _applyManual,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 10,
                                right: 10,
                                top: 18,
                              ),
                              child: Text(
                                ':',
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _ManualNumBox(
                              controller: _minCtrl,
                              label: '分',
                              onSubmitted: _applyManual,
                            ),
                          ],
                        ),
                      )
                    : Center(
                        key: const ValueKey('dial'),
                        child: VlGestureIgnoreZone(
                          child: RawGestureDetector(
                            behavior: HitTestBehavior.opaque,
                            gestures: {
                              _EagerDialGestureRecognizer:
                                  GestureRecognizerFactoryWithHandlers<
                                    _EagerDialGestureRecognizer
                                  >(
                                    () => _EagerDialGestureRecognizer(),
                                    (instance) {
                                      instance
                                        ..onStart = (globalPos) {
                                          _dragging = true;
                                          _updateFromGlobalPointer(globalPos);
                                        }
                                        ..onUpdate = (globalPos) {
                                          _updateFromGlobalPointer(globalPos);
                                        }
                                        ..onEnd = () {
                                          _dragging = false;
                                          if (_pickingHour) {
                                            _setMode(false);
                                          }
                                        }
                                        ..onCancel = () {
                                          _dragging = false;
                                        };
                                    },
                                  ),
                            },
                            child: SizedBox(
                              key: _dialKey,
                              width: _dialSize,
                              height: _dialSize,
                              child: CustomPaint(
                                painter: _ClockDialPainter(
                                  tokens: t,
                                  pickingHour: _pickingHour,
                                  hour: widget.hour,
                                  minute: widget.minute,
                                  handAngleDeg: _handAngle,
                                  handRadius: _handRadius,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                VlIconButton(
                  icon: _manualInput ? 'clock' : 'type',
                  size: VlIconButtonSize.md,
                  tone: VlIconButtonTone.neutral,
                  morphOnHover: true,
                  onPressed: () => setState(() => _manualInput = !_manualInput),
                ),
                VlButton(
                  size: VlButtonSize.md,
                  variant: VlButtonVariant.neutral,
                  shape: VlButtonShape.morph,
                  onPressed: () {
                    final now = DateTime.now();
                    widget.onChanged(now.hour, now.minute);
                  },
                  child: Text(widget.nowText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeDigitBox extends StatelessWidget {
  const _TimeDigitBox({
    required this.text,
    required this.active,
    required this.onTap,
  });

  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: VlMotion.fast,
        curve: VlMotion.decel,
        width: 64,
        height: 48,
        decoration: BoxDecoration(
          color: active ? t.primary.soft : t.bgChip,
          border: Border.all(
            color: active ? t.primary.base : t.dividerHairline,
            width: active ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            color: active ? t.primary.text : t.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            fontFamily: 'Consolas',
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _ManualNumBox extends StatelessWidget {
  const _ManualNumBox({
    required this.controller,
    required this.label,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: t.textMuted,
            fontSize: scale.fontSm,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 80,
          height: 48,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (_) => onSubmitted(),
            onSubmitted: (_) => onSubmitted(),
            style: TextStyle(
              color: t.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFamily: 'Consolas',
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: t.bgSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.dividerHairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.dividerHairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.primary.base, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EagerDialGestureRecognizer extends OneSequenceGestureRecognizer {
  ValueChanged<Offset>? onStart;
  ValueChanged<Offset>? onUpdate;
  VoidCallback? onEnd;
  VoidCallback? onCancel;

  int? _activePointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryMouseButton) == 0) {
      return false;
    }
    return super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    startTrackingPointer(event.pointer, event.transform);
    // Claim the gesture arena immediately on pointer down so ancestor
    // ScrollViews (especially iOS AlwaysScrollableScrollPhysics) never steal
    // vertical or diagonal drags on the hour/minute clock dial.
    resolve(GestureDisposition.accepted);
    onStart?.call(event.position);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      onUpdate?.call(event.position);
    } else if (event is PointerUpEvent) {
      _activePointer = null;
      stopTrackingPointer(event.pointer);
      onEnd?.call();
    } else if (event is PointerCancelEvent) {
      _activePointer = null;
      stopTrackingPointer(event.pointer);
      onCancel?.call();
    }
  }

  @override
  String get debugDescription => 'eagerClockDial';

  @override
  void didStopTrackingLastPointer(int pointer) {
    if (_activePointer == pointer) {
      _activePointer = null;
    }
  }
}

class _ClockDialPainter extends CustomPainter {
  const _ClockDialPainter({
    required this.tokens,
    required this.pickingHour,
    required this.hour,
    required this.minute,
    required this.handAngleDeg,
    required this.handRadius,
  });

  final VlThemeTokens tokens;
  final bool pickingHour;
  final int hour;
  final int minute;
  final double handAngleDeg;
  final double handRadius;

  static const double _baseSize = 276.0;
  static const double _c = 138.0;
  static const double _faceR = 129.0;
  static const double _outerR = 106.0;
  static const double _innerR = 68.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _baseSize;
    canvas.save();
    canvas.scale(scale, scale);

    // Outer face
    canvas.drawCircle(
      const Offset(_c, _c),
      _faceR,
      Paint()..color = tokens.bgActivity,
    );
    canvas.drawCircle(
      const Offset(_c, _c),
      _faceR,
      Paint()
        ..color = tokens.dividerHairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    if (pickingHour) {
      canvas.drawCircle(
        const Offset(_c, _c),
        _innerR,
        Paint()
          ..color = tokens.dividerHairline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Hand
    final rad = (handAngleDeg - 90.0) * math.pi / 180.0;
    final tip = Offset(
      _c + math.cos(rad) * handRadius,
      _c + math.sin(rad) * handRadius,
    );
    canvas.drawLine(
      const Offset(_c, _c),
      tip,
      Paint()
        ..color = tokens.primary.base
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 20.0, Paint()..color = tokens.primary.base);
    if (!pickingHour && minute % 5 != 0) {
      canvas.drawCircle(tip, 3.2, Paint()..color = tokens.primary.ink);
    }
    canvas.drawCircle(
      const Offset(_c, _c),
      4.5,
      Paint()..color = tokens.primary.base,
    );

    void paintNum(String text, Offset pos, bool selected, bool inner) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: selected
                ? tokens.primary.ink
                : (inner ? tokens.textMuted : tokens.textPrimary),
            fontSize: inner ? 13.0 : 14.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    if (pickingHour) {
      for (var i = 1; i <= 12; i++) {
        final a = ((i * 30 - 90) * math.pi) / 180.0;
        final val = i == 12 ? 12 : i;
        paintNum(
          '$i',
          Offset(_c + math.cos(a) * _outerR, _c + math.sin(a) * _outerR),
          val == hour,
          false,
        );
      }
      for (var i = 1; i <= 12; i++) {
        final val = i == 12 ? 0 : i + 12;
        final a = ((i * 30 - 90) * math.pi) / 180.0;
        paintNum(
          val == 0 ? '00' : '$val',
          Offset(_c + math.cos(a) * _innerR, _c + math.sin(a) * _innerR),
          val == hour,
          true,
        );
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final val = i * 5;
        final a = ((val * 6 - 90) * math.pi) / 180.0;
        paintNum(
          val.toString().padLeft(2, '0'),
          Offset(_c + math.cos(a) * _outerR, _c + math.sin(a) * _outerR),
          val == minute,
          false,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter oldDelegate) =>
      oldDelegate.tokens != tokens ||
      oldDelegate.pickingHour != pickingHour ||
      oldDelegate.hour != hour ||
      oldDelegate.minute != minute ||
      oldDelegate.handAngleDeg != handAngleDeg ||
      oldDelegate.handRadius != handRadius;
}

/// Opens a standalone standard-width (460px) 24H time picker dialog sharing the
/// exact chrome, button sizing, and non-bouncing scroll clamping of
/// [VlDateTimePicker].
Future<({int hour, int minute})?> showVlTimePickerDialog({
  required BuildContext context,
  required int initialHour,
  required int initialMinute,
  String title = '选择时间',
  String? subtitle,
  String cancelText = '取消',
  String confirmText = '确定',
  String nowText = '此刻',
}) async {
  var pickedHour = initialHour.clamp(0, 23);
  var pickedMinute = initialMinute.clamp(0, 59);

  return showGeneralDialog<({int hour, int minute})>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: VlMotion.medium,
    transitionBuilder: vlDialogTransitionBuilder,
    pageBuilder: (ctx, _, _) => VlPredictiveDialogHost(
      enabled: true,
      child: StatefulBuilder(
        builder: (ctx, setS) {
          final t = context.vl;
          final scale = context.vlScale;
          final viewInsets = MediaQuery.viewInsetsOf(ctx);
          final safeInsets = MediaQuery.paddingOf(ctx);
          final maxH = (MediaQuery.sizeOf(ctx).height -
                  viewInsets.vertical -
                  safeInsets.vertical -
                  40)
              .clamp(240.0, 860.0);
          return Center(
            child: Padding(
              padding: viewInsets + const EdgeInsets.all(16),
              child: Material(
                color: Colors.transparent,
                child: RepaintBoundary(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 460,
                      maxHeight: maxH,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: t.bgElevated,
                        border: Border.all(
                          color: t.dividerStrong,
                          width: 1,
                        ),
                      ),
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(ctx).copyWith(
                          overscroll: false,
                          physics: const ClampingScrollPhysics(),
                        ),
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(height: 3, color: t.primary.base),
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  12,
                                  10,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: t.dividerHairline,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: TextStyle(
                                              color: t.textPrimary,
                                              fontSize: scale.fontLg,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if (subtitle != null &&
                                              subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              subtitle,
                                              style: TextStyle(
                                                color: t.primary.text,
                                                fontSize: scale.fontSm,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    VlIconButton(
                                      icon: 'close',
                                      size: VlIconButtonSize.sm,
                                      morphOnHover: true,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                              ),
                              VlTimePicker(
                                embedded: true,
                                hour: pickedHour,
                                minute: pickedMinute,
                                nowText: nowText,
                                onChanged: (h, m) => setS(() {
                                  pickedHour = h;
                                  pickedMinute = m;
                                }),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    top: BorderSide(color: t.dividerHairline),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    VlButton(
                                      size: VlButtonSize.md,
                                      variant: VlButtonVariant.neutral,
                                      shape: VlButtonShape.morph,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      child: Text(cancelText),
                                    ),
                                    const SizedBox(width: 8),
                                    VlButton(
                                      size: VlButtonSize.md,
                                      variant: VlButtonVariant.primary,
                                      shape: VlButtonShape.morph,
                                      onPressed: () => Navigator.of(ctx).pop((
                                        hour: pickedHour,
                                        minute: pickedMinute,
                                      )),
                                      child: Text(confirmText),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class VlDatePicker extends StatelessWidget {
  const VlDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = '选择日期 (YYYY-MM-DD)',
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String? label;
  final String placeholder;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return GestureDetector(
      onTap: () async {
        var temp = value ?? DateTime.now();
        await showGeneralDialog<void>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Date',
          barrierColor: Colors.black.withValues(alpha: 0.42),
          transitionDuration: VlMotion.medium,
          transitionBuilder: vlDialogTransitionBuilder,
          pageBuilder: (ctx, _, _) {
            final viewInsets = MediaQuery.viewInsetsOf(ctx);
            final safeInsets = MediaQuery.paddingOf(ctx);
            final maxH = (MediaQuery.sizeOf(ctx).height -
                    viewInsets.vertical -
                    safeInsets.vertical -
                    40)
                .clamp(240.0, 860.0);
            return VlPredictiveDialogHost(
              enabled: true,
              child: Center(
                child: Padding(
                  padding: viewInsets + const EdgeInsets.all(16),
                  child: Material(
                    color: Colors.transparent,
                    child: RepaintBoundary(
                      child: StatefulBuilder(
                        builder: (ctx, setS) => ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 460,
                            maxHeight: maxH,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.bgElevated,
                              border: Border.all(
                                color: t.dividerStrong,
                                width: 1,
                              ),
                            ),
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(ctx).copyWith(
                                overscroll: false,
                                physics: const ClampingScrollPhysics(),
                              ),
                              child: SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(height: 3, color: t.primary.base),
                                  VlCalendar(
                                    embedded: true,
                                    selectedDate: temp,
                                    onSelectDate: (d) => setS(() => temp = d),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: t.bgSurface,
                                      border: Border(
                                        top: BorderSide(
                                          color: t.dividerHairline,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        VlButton(
                                          size: VlButtonSize.md,
                                          variant: VlButtonVariant.ghost,
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(),
                                          child: const Text('取消'),
                                        ),
                                        const SizedBox(width: 8),
                                        VlButton(
                                          size: VlButtonSize.md,
                                          variant: VlButtonVariant.primary,
                                          onPressed: () {
                                            onChanged(temp);
                                            Navigator.of(ctx).pop();
                                          },
                                          child: const Text('确定'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) ...[
            Text(
              label!,
              style: TextStyle(
                color: t.textSecondary,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
          ],
          Container(
            height: scale.rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: t.bgElevated,
              border: Border.all(color: t.dividerHairline),
            ),
            child: Row(
              children: [
                VlIcon('calendar', size: 14, color: t.primary.text),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value != null ? _formatDate(value!) : placeholder,
                    style: TextStyle(
                      color: value != null ? t.textPrimary : t.textMuted,
                      fontSize: scale.fontMd,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VlDateTimePicker extends StatefulWidget {
  const VlDateTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = '选择日期与时间…',
    this.doneText = '完成选择',
    this.todayText = '今天',
    this.nowText = '此刻',
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String? label;
  final String placeholder;
  final String doneText;
  final String todayText;
  final String nowText;

  @override
  State<VlDateTimePicker> createState() => _VlDateTimePickerState();
}

class _VlDateTimePickerState extends State<VlDateTimePicker> {
  bool _open = false;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatTime(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _openDialog() async {
    setState(() => _open = true);
    var draft = widget.value;
    var activeTab = 0; // 0 = date, 1 = time

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: widget.label ?? '选择日期与时间',
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: VlMotion.medium,
      transitionBuilder: vlDialogTransitionBuilder,
      pageBuilder: (ctx, _, _) => VlPredictiveDialogHost(
        enabled: true,
        child: StatefulBuilder(
          builder: (ctx, setS) {
            final t = context.vl;
            final scale = context.vlScale;
            final viewInsets = MediaQuery.viewInsetsOf(ctx);
            final safeInsets = MediaQuery.paddingOf(ctx);
            final maxH = (MediaQuery.sizeOf(ctx).height -
                    viewInsets.vertical -
                    safeInsets.vertical -
                    40)
                .clamp(240.0, 860.0);
            return Center(
              child: Padding(
                padding: viewInsets + const EdgeInsets.all(16),
                child: Material(
                  color: Colors.transparent,
                  child: RepaintBoundary(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 460,
                        maxHeight: maxH,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: t.bgElevated,
                          border: Border.all(
                            color: t.dividerStrong,
                            width: 1,
                          ),
                        ),
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(ctx).copyWith(
                            overscroll: false,
                            physics: const ClampingScrollPhysics(),
                          ),
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(height: 3, color: t.primary.base),
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  12,
                                  10,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: t.dividerHairline,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        widget.label ?? '选择日期与时间',
                                        style: TextStyle(
                                          color: t.textPrimary,
                                          fontSize: scale.fontLg,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    VlIconButton(
                                      icon: 'close',
                                      size: VlIconButtonSize.sm,
                                      morphOnHover: true,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: t.dividerHairline,
                                    ),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () =>
                                                setS(() => activeTab = 0),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              curve: VlMotion.decel,
                                              height: 44,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              color: activeTab == 0
                                                  ? t.primary.soft
                                                  : t.bgSurface.withValues(
                                                      alpha: 0,
                                                    ),
                                              child: Center(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      VlIcon(
                                                        'calendar',
                                                        size: 15,
                                                        color: activeTab == 0
                                                            ? t.primary.text
                                                            : t.textSecondary,
                                                      ),
                                                      const SizedBox(width: 7),
                                                      Text(
                                                        _formatDate(draft),
                                                        style: TextStyle(
                                                          color: activeTab == 0
                                                              ? t.primary.text
                                                              : t.textSecondary,
                                                          fontSize:
                                                              scale.fontMd,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontFamily:
                                                              'Consolas',
                                                          fontFeatures: const [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 44,
                                          color: t.dividerHairline,
                                        ),
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () =>
                                                setS(() => activeTab = 1),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              curve: VlMotion.decel,
                                              height: 44,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              color: activeTab == 1
                                                  ? t.primary.soft
                                                  : t.bgSurface.withValues(
                                                      alpha: 0,
                                                    ),
                                              child: Center(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      VlIcon(
                                                        'clock',
                                                        size: 15,
                                                        color: activeTab == 1
                                                            ? t.primary.text
                                                            : t.textSecondary,
                                                      ),
                                                      const SizedBox(width: 7),
                                                      Text(
                                                        _formatTime(draft),
                                                        style: TextStyle(
                                                          color: activeTab == 1
                                                              ? t.primary.text
                                                              : t.textSecondary,
                                                          fontSize:
                                                              scale.fontMd,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontFamily:
                                                              'Consolas',
                                                          fontFeatures: const [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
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
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      height: 3,
                                      child: IgnorePointer(
                                        child: AnimatedAlign(
                                          duration: const Duration(
                                            milliseconds: 220,
                                          ),
                                          curve: VlMotion.decel,
                                          alignment: activeTab == 0
                                              ? Alignment.centerLeft
                                              : Alignment.centerRight,
                                          child: FractionallySizedBox(
                                            widthFactor: 0.5,
                                            child: Container(
                                              height: 3,
                                              decoration: ShapeDecoration(
                                                color: t.primary.base,
                                                shape: const StadiumBorder(),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              VlTransitionSwitcher(
                                activeKey: activeTab == 0 ? 'date' : 'time',
                                preset: VlTransitionPreset.slideFadeH,
                                direction: activeTab == 1 ? 1 : -1,
                                child: activeTab == 0
                                    ? VlCalendar(
                                        key: const ValueKey('dt-cal'),
                                        embedded: true,
                                        selectedDate: draft,
                                        todayText: widget.todayText,
                                        onSelectDate: (d) {
                                          final next = DateTime(
                                            d.year,
                                            d.month,
                                            d.day,
                                            draft.hour,
                                            draft.minute,
                                          );
                                          widget.onChanged(next);
                                          setS(() {
                                            draft = next;
                                            activeTab = 1;
                                          });
                                        },
                                      )
                                    : VlTimePicker(
                                        key: const ValueKey('dt-time'),
                                        embedded: true,
                                        hour: draft.hour,
                                        minute: draft.minute,
                                        nowText: widget.nowText,
                                        onChanged: (h, m) {
                                          final next = DateTime(
                                            draft.year,
                                            draft.month,
                                            draft.day,
                                            h,
                                            m,
                                          );
                                          widget.onChanged(next);
                                          setS(() => draft = next);
                                        },
                                      ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    top: BorderSide(color: t.dividerHairline),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    VlButton(
                                      size: VlButtonSize.md,
                                      variant: VlButtonVariant.primary,
                                      shape: VlButtonShape.morph,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      child: Text(widget.doneText),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (mounted) {
      setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
        ],
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: _openDialog,
            child: Container(
              height: scale.rowHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: t.bgElevated,
                border: Border.all(
                  color: _open ? t.primary.base : t.dividerHairline,
                  width: _open ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  VlIcon('calendar', size: 14, color: t.primary.text),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_formatDate(widget.value)} · ${_formatTime(widget.value)}',
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: scale.fontMd,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Consolas',
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  VlIcon('clock', size: 13, color: t.textMuted),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class VlFileDropzone extends StatelessWidget {
  const VlFileDropzone({
    super.key,
    required this.onTapUpload,
    this.fileName,
    this.onClearFile,
    this.title = '拖入文件到此处，或点击选择上传',
    this.subtitle = '支持 JSON、Markdown、CSV 等本地文件导入',
  });

  final VoidCallback onTapUpload;
  final String? fileName;
  final VoidCallback? onClearFile;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return GestureDetector(
      onTap: onTapUpload,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: t.bgSurface,
          border: Border.all(color: t.dividerStrong, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VlIcon('upload', size: 22, color: t.primary.text),
            const SizedBox(height: 8),
            Text(
              fileName ?? title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontMd,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: t.textMuted, fontSize: scale.fontXs),
            ),
            if (fileName != null && onClearFile != null) ...[
              const SizedBox(height: 8),
              VlButton(
                size: VlButtonSize.xs,
                variant: VlButtonVariant.danger,
                onPressed: onClearFile,
                child: const Text('移除文件'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
