import 'dart:math' as math;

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
      _year = d.year;
      _month = d.month;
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
        ? GridView.builder(
            key: const ValueKey('cal-months'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              mainAxisExtent: 36,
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
          )
        : Column(
            key: const ValueKey('cal-days'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    for (final w in weekdays)
                      Expanded(
                        child: SizedBox(
                          height: 22,
                          child: Center(
                            child: Text(
                              w,
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: scale.fontXs,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              for (var row = 0; row < 6; row++) ...[
                if (row > 0) const SizedBox(height: 2),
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
                                  setState(() {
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
          );

    return Container(
      width: widget.embedded ? double.infinity : 312,
      padding: const EdgeInsets.all(12),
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
                size: 12,
                onTap: () => setState(() => _year--),
              ),
              if (!_pickingMonths) ...[
                const SizedBox(width: 4),
                _CircleNavBtn(
                  icon: 'arrow-left',
                  size: 11,
                  onTap: () => _shiftMonth(-1),
                ),
              ],
              const SizedBox(width: 4),
              Expanded(
                child: _CalendarTitlePill(
                  label: '$_year年 ${_month.toString().padLeft(2, '0')}月',
                  onTap: () => setState(() => _pickingMonths = !_pickingMonths),
                ),
              ),
              const SizedBox(width: 4),
              if (!_pickingMonths) ...[
                _CircleNavBtn(
                  icon: 'arrow-right',
                  size: 11,
                  onTap: () => _shiftMonth(1),
                ),
                const SizedBox(width: 4),
              ],
              _CircleNavBtn(
                icon: 'chevron-right',
                size: 12,
                onTap: () => setState(() => _year++),
              ),
            ],
          ),
          const SizedBox(height: 8),
          VlTransitionSwitcher(
            activeKey: _pickingMonths ? 'months' : 'days',
            preset: VlTransitionPreset.panelFade,
            child: body,
          ),
          if (widget.showToday) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.dividerHairline)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.selectedDate != null
                        ? _formatDate(widget.selectedDate!)
                        : '未选择',
                    style: TextStyle(
                      color: t.textMuted,
                      fontSize: scale.fontXs,
                      fontFamily: 'Consolas',
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  VlButton(
                    size: VlButtonSize.xs,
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
          width: 26,
          height: 26,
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
  const _CalendarTitlePill({required this.label, required this.onTap});

  final String label;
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
          height: 26,
          decoration: ShapeDecoration(
            color: _hover ? t.bgHover : t.bgSurface,
            shape: const StadiumBorder(),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              VlIcon('chevron-down', size: 11, color: t.textMuted),
            ],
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
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(round ? 17.0 : 0.0),
              border: border,
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.day}',
              style: TextStyle(
                color: !widget.inMonth && !widget.isSelected ? t.textMuted : fg,
                fontSize: scale.fontSm,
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

class _CalendarMonthButton extends StatelessWidget {
  const _CalendarMonthButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: VlMotion.fast,
        curve: VlMotion.decel,
        decoration: ShapeDecoration(
          color: active ? t.primary.base : t.bgSurface,
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? t.primary.base : t.dividerHairline,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? t.primary.ink : t.textPrimary,
            fontSize: scale.fontSm,
            fontWeight: FontWeight.w700,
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
  static const double _dialSize = 220.0;
  static const double _center = 110.0;
  static const double _outerR = 84.0;
  static const double _innerR = 54.0;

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
      widget.onChanged(nextHour, widget.minute);
    } else {
      final nextMin = (deg / 6.0).round() % 60;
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
      width: widget.embedded ? double.infinity : 288,
      padding: const EdgeInsets.all(12),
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
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      ':',
                      style: TextStyle(
                        color: t.textMuted,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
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
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          VlTransitionSwitcher(
            activeKey: _manualInput ? 'manual' : 'dial',
            preset: VlTransitionPreset.panelFade,
            child: _manualInput
                ? Padding(
                    key: const ValueKey('manual'),
                    padding: const EdgeInsets.symmetric(vertical: 28),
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
                            left: 8,
                            right: 8,
                            top: 16,
                          ),
                          child: Text(
                            ':',
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: 20,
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
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) {
                          _dragging = true;
                          _updateFromGlobalPointer(d.globalPosition);
                        },
                        onTapUp: (_) {
                          _dragging = false;
                          if (_pickingHour) {
                            _setMode(false);
                          }
                        },
                        onPanStart: (d) {
                          _dragging = true;
                          _updateFromGlobalPointer(d.globalPosition);
                        },
                        onPanUpdate: (d) =>
                            _updateFromGlobalPointer(d.globalPosition),
                        onPanEnd: (_) {
                          _dragging = false;
                          if (_pickingHour) {
                            _setMode(false);
                          }
                        },
                        onPanCancel: () => _dragging = false,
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
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _manualInput = !_manualInput),
                  child: Container(
                    width: 28,
                    height: 28,
                    color: t.bgChip,
                    alignment: Alignment.center,
                    child: VlIcon(
                      _manualInput ? 'clock' : 'type',
                      size: 13,
                      color: t.textSecondary,
                    ),
                  ),
                ),
                VlButton(
                  size: VlButtonSize.xs,
                  variant: VlButtonVariant.neutral,
                  shape: VlButtonShape.rect,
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
        width: 52,
        height: 40,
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
            fontSize: 20,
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
            fontSize: scale.fontXs,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 68,
          height: 42,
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
              fontSize: 18,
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

  static const double _c = 110.0;
  static const double _outerR = 84.0;
  static const double _innerR = 54.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 220.0;
    canvas.save();
    canvas.scale(scale, scale);

    // Outer face
    canvas.drawCircle(
      const Offset(_c, _c),
      102,
      Paint()..color = tokens.bgActivity,
    );
    canvas.drawCircle(
      const Offset(_c, _c),
      102,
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
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 16.0, Paint()..color = tokens.primary.base);
    if (!pickingHour && minute % 5 != 0) {
      canvas.drawCircle(tip, 2.8, Paint()..color = tokens.primary.ink);
    }
    canvas.drawCircle(
      const Offset(_c, _c),
      4.0,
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
            fontSize: inner ? 11.0 : 12.0,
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
          pageBuilder: (ctx, _, _) => VlPredictiveDialogHost(
            enabled: true,
            child: Dialog(
              child: StatefulBuilder(
                builder: (ctx, setS) => ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 3, color: t.primary.base),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VlCalendar(
                              embedded: true,
                              selectedDate: temp,
                              onSelectDate: (d) => setS(() => temp = d),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                VlButton(
                                  size: VlButtonSize.sm,
                                  variant: VlButtonVariant.ghost,
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('取消'),
                                ),
                                const SizedBox(width: 8),
                                VlButton(
                                  size: VlButtonSize.sm,
                                  variant: VlButtonVariant.primary,
                                  onPressed: () {
                                    onChanged(temp);
                                    Navigator.of(ctx).pop();
                                  },
                                  child: const Text('确定'),
                                ),
                              ],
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
            final maxH = math.max(360.0, MediaQuery.sizeOf(ctx).height - 32.0);
            return Dialog(
              backgroundColor: t.bgElevated,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
                side: BorderSide(color: t.dividerStrong),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 332, maxHeight: maxH),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 3, color: t.primary.base),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: t.bgSurface,
                          border: Border(
                            bottom: BorderSide(color: t.dividerHairline),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.label ?? '选择日期与时间',
                                style: TextStyle(
                                  color: t.textPrimary,
                                  fontSize: scale.fontBase,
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
                            bottom: BorderSide(color: t.dividerHairline),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setS(() => activeTab = 0),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      curve: VlMotion.decel,
                                      height: 38,
                                      color: activeTab == 0
                                          ? t.primary.soft
                                          : t.bgSurface.withValues(alpha: 0),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          VlIcon(
                                            'calendar',
                                            size: 12,
                                            color: activeTab == 0
                                                ? t.primary.text
                                                : t.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _formatDate(draft),
                                            style: TextStyle(
                                              color: activeTab == 0
                                                  ? t.primary.text
                                                  : t.textSecondary,
                                              fontSize: scale.fontXs,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: 'Consolas',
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
                                Container(
                                  width: 1,
                                  height: 38,
                                  color: t.dividerHairline,
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setS(() => activeTab = 1),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      curve: VlMotion.decel,
                                      height: 38,
                                      color: activeTab == 1
                                          ? t.primary.soft
                                          : t.bgSurface.withValues(alpha: 0),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          VlIcon(
                                            'clock',
                                            size: 12,
                                            color: activeTab == 1
                                                ? t.primary.text
                                                : t.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _formatTime(draft),
                                            style: TextStyle(
                                              color: activeTab == 1
                                                  ? t.primary.text
                                                  : t.textSecondary,
                                              fontSize: scale.fontXs,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: 'Consolas',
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
                              ],
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 3,
                              child: IgnorePointer(
                                child: AnimatedAlign(
                                  duration: const Duration(milliseconds: 220),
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
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: t.dividerHairline),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            VlButton(
                              size: VlButtonSize.sm,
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
