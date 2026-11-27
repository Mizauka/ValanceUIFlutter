import 'package:material_ui/material_ui.dart';
import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../theme/valance_theme.dart';

class VlCalendar extends StatefulWidget {
  const VlCalendar({
    super.key,
    required this.selectedDate,
    required this.onSelectDate,
    this.localeMonths,
    this.weekdays,
    this.firstDayMonday = true,
  });

  final DateTime? selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final List<String>? localeMonths;
  final List<String>? weekdays;
  final bool firstDayMonday;

  @override
  State<VlCalendar> createState() => _VlCalendarState();
}

class _VlCalendarState extends State<VlCalendar> {
  late int _year;
  late int _month;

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

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final now = DateTime.now();
    final weekdays =
        widget.weekdays ?? const ['一', '二', '三', '四', '五', '六', '日'];
    final firstOfMonth = DateTime(_year, _month, 1);
    final leadOffset =
        widget.firstDayMonday ? (firstOfMonth.weekday - 1) : (firstOfMonth.weekday % 7);
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final totalCells = ((leadOffset + daysInMonth + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _year--),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: VlIcon('chevron-left', size: 12, color: t.textMuted),
                ),
              ),
              GestureDetector(
                onTap: () => _shiftMonth(-1),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: VlIcon('chevron-left', size: 14, color: t.textPrimary),
                ),
              ),
              Expanded(
                child: Text(
                  '$_year年 ${_month.toString().padLeft(2, '0')}月',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: scale.fontMd,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _shiftMonth(1),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: VlIcon('chevron-right', size: 14, color: t.textPrimary),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _year++),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: VlIcon('chevron-right', size: 12, color: t.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final w in weekdays)
                Expanded(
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
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.15,
            ),
            itemCount: totalCells,
            itemBuilder: (_, idx) {
              final dayOffset = idx - leadOffset + 1;
              final d = DateTime(_year, _month, dayOffset);
              final inMonth = d.month == _month;
              final isSelected = widget.selectedDate != null &&
                  d.year == widget.selectedDate!.year &&
                  d.month == widget.selectedDate!.month &&
                  d.day == widget.selectedDate!.day;
              final isToday =
                  d.year == now.year && d.month == now.month && d.day == now.day;

              return GestureDetector(
                onTap: () => widget.onSelectDate(d),
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? t.primary.base
                        : (isToday ? t.primary.soft : Colors.transparent),
                    border: isToday && !isSelected
                        ? Border.all(color: t.primary.base, width: 1)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${d.day}',
                    style: TextStyle(
                      color: isSelected
                          ? t.primary.ink
                          : (inMonth ? t.textPrimary : t.textMuted),
                      fontSize: scale.fontSm,
                      fontWeight:
                          isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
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
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  State<VlTimePicker> createState() => _VlTimePickerState();
}

class _VlTimePickerState extends State<VlTimePicker> {
  bool _pickingHour = true;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              VlButton(
                size: VlButtonSize.sm,
                variant:
                    _pickingHour ? VlButtonVariant.primary : VlButtonVariant.neutral,
                shape: VlButtonShape.rect,
                onPressed: () => setState(() => _pickingHour = true),
                child: Text('${widget.hour.toString().padLeft(2, '0')} 时'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ':',
                  style: TextStyle(
                    color: t.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: scale.fontLg,
                  ),
                ),
              ),
              VlButton(
                size: VlButtonSize.sm,
                variant:
                    !_pickingHour ? VlButtonVariant.primary : VlButtonVariant.neutral,
                shape: VlButtonShape.rect,
                onPressed: () => setState(() => _pickingHour = false),
                child: Text('${widget.minute.toString().padLeft(2, '0')} 分'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_pickingHour)
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (var h = 0; h < 24; h++)
                  GestureDetector(
                    onTap: () {
                      widget.onChanged(h, widget.minute);
                      setState(() => _pickingHour = false);
                    },
                    child: Container(
                      width: 34,
                      height: 28,
                      color: h == widget.hour ? t.primary.base : t.bgChip,
                      alignment: Alignment.center,
                      child: Text(
                        h.toString().padLeft(2, '0'),
                        style: TextStyle(
                          color: h == widget.hour ? t.primary.ink : t.textPrimary,
                          fontSize: scale.fontSm,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (var m = 0; m < 60; m += 5)
                  GestureDetector(
                    onTap: () => widget.onChanged(widget.hour, m),
                    child: Container(
                      width: 40,
                      height: 28,
                      color: m == widget.minute ? t.primary.base : t.bgChip,
                      alignment: Alignment.center,
                      child: Text(
                        m.toString().padLeft(2, '0'),
                        style: TextStyle(
                          color: m == widget.minute ? t.primary.ink : t.textPrimary,
                          fontSize: scale.fontSm,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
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
        await showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            child: StatefulBuilder(
              builder: (ctx, setS) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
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

class VlDateTimePicker extends StatelessWidget {
  const VlDateTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = '选择日期与时间…',
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String? label;
  final String placeholder;

  String _formatDateTime(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Column(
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
        GestureDetector(
          onTap: () async {
            var draft = value;
            await showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                child: StatefulBuilder(
                  builder: (ctx, setS) => ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: SingleChildScrollView(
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
                                  selectedDate: draft,
                                  onSelectDate: (d) => setS(() {
                                    draft = DateTime(
                                      d.year,
                                      d.month,
                                      d.day,
                                      draft.hour,
                                      draft.minute,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 10),
                                VlTimePicker(
                                  hour: draft.hour,
                                  minute: draft.minute,
                                  onChanged: (h, m) => setS(() {
                                    draft = DateTime(
                                      draft.year,
                                      draft.month,
                                      draft.day,
                                      h,
                                      m,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    VlButton(
                                      size: VlButtonSize.sm,
                                      variant: VlButtonVariant.secondary,
                                      onPressed: () {
                                        final now = DateTime.now();
                                        onChanged(now);
                                        Navigator.of(ctx).pop();
                                      },
                                      child: const Text('此刻'),
                                    ),
                                    const Spacer(),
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
                                        onChanged(draft);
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
          child: Container(
            height: scale.rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: t.bgElevated,
              border: Border.all(color: t.dividerHairline),
            ),
            child: Row(
              children: [
                VlIcon('clock', size: 14, color: t.primary.text),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDateTime(value),
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontMd,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                VlIcon('calendar', size: 13, color: t.textMuted),
              ],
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
