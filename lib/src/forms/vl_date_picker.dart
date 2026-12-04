import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_transitions_and_pager.dart'
    show VlTransitionPreset, VlTransitionSwitcher;
import '../overlays/vl_dialog.dart'
    show VlPredictiveDialogHost, vlDialogTransitionBuilderFor;
import '../primitives/vl_button.dart';
import '../primitives/vl_elastic_press.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_calendar.dart';
import 'vl_time_picker.dart';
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
        final box = context.findRenderObject() as RenderBox?;
        final triggerRect = (box != null && box.hasSize)
            ? box.localToGlobal(Offset.zero) & box.size
            : null;
        final focusMemory = VlFocusMemory()..capture();
        var temp = value ?? DateTime.now();
        await showGeneralDialog<void>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Date',
          barrierColor: Colors.black.withValues(alpha: 0.42),
          transitionDuration: VlMotion.scaledDuration(
            context,
            const Duration(milliseconds: 360),
          ),
          transitionBuilder: vlDialogTransitionBuilderFor(
            sourceRect: triggerRect,
          ),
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
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => focusMemory.restore(),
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
    this.compact = false,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String? label;
  final String placeholder;
  final String doneText;
  final String todayText;
  final String nowText;
  final bool compact;

  @override
  State<VlDateTimePicker> createState() => _VlDateTimePickerState();
}

class _VlDateTimePickerState extends State<VlDateTimePicker> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _open = false;
  bool _elasticPressing = false;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatTime(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _openDialog() async {
    final box =
        _triggerKey.currentContext?.findRenderObject() as RenderBox? ??
        context.findRenderObject() as RenderBox?;
    final triggerRect = (box != null && box.hasSize)
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final focusMemory = VlFocusMemory()..capture();
    setState(() => _open = true);
    var draft = widget.value;
    var activeTab = 0; // 0 = date, 1 = time

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: widget.label ?? '选择日期与时间',
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: VlMotion.scaledDuration(
        context,
        const Duration(milliseconds: 360),
      ),
      transitionBuilder: vlDialogTransitionBuilderFor(
        sourceRect: triggerRect,
      ),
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
                                          duration: VlMotion.reducedOf(ctx)
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 220,
                                                ),
                                          curve: VlMotion.continuity,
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
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => focusMemory.restore(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    if (widget.compact) {
      final now = DateTime.now();
      final isNearNow = now.difference(widget.value).inMinutes.abs() <= 2;
      final isSameDay =
          now.year == widget.value.year &&
          now.month == widget.value.month &&
          now.day == widget.value.day;
      final text = isNearNow
          ? '${widget.nowText} ${_formatTime(widget.value)}'
          : isSameDay
          ? _formatTime(widget.value)
          : '${widget.value.month}/${widget.value.day} ${_formatTime(widget.value)}';

      final baseBg = _open ? t.primary.soft : t.bgChip;
      final chipBg = _elasticPressing
          ? vlPressBrighten(baseBg, tokens: t)
          : baseBg;
      return MouseRegion(
        key: _triggerKey,
        cursor: SystemMouseCursors.click,
        child: VlElasticPress(
          onPressedChanged: (active) {
            if (mounted && _elasticPressing != active) {
              setState(() => _elasticPressing = active);
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openDialog,
            child: AnimatedContainer(
              duration: _elasticPressing ? VlMotion.fast : VlMotion.normal,
              curve: VlMotion.standard,
              decoration: ShapeDecoration(
                color: chipBg,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VlIcon(
                      'clock',
                      size: 12,
                      color: _open ? t.primary.text : t.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      text,
                      style: TextStyle(
                        color: _open ? t.primary.text : t.textSecondary,
                        fontSize: scale.fontXs,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 3),
                    VlIcon(
                      'chevron-down',
                      size: 11,
                      color: _open ? t.primary.text : t.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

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
          key: _triggerKey,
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
