import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_transitions_and_pager.dart'
    show VlTransitionPreset, VlTransitionSwitcher;
import '../primitives/vl_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
/// Shared stage height above the footer across `VlCalendar` (days & months)
/// and `VlTimePicker` (clock dial & manual input) so switching tabs or views
/// inside `VlDateTimePicker` keeps the dialog height completely stationary.
const double _kCalendarBodyHeight = 310.0;
const double kVlPickerStageHeight = 356.0;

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

