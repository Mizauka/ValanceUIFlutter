import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

/// Data descriptor for one entry inside [VlDayTimelineGroup].
class VlDayTimelineEntry<T> {
  const VlDayTimelineEntry({
    required this.item,
    required this.timeText,
    required this.dotColor,
    required this.title,
    this.subtitle = '',
    this.isActive = false,
    this.actionIcon,
    this.actionTooltip,
  });

  final T item;
  final String timeText;
  final Color dotColor;
  final String title;
  final String subtitle;
  final bool isActive;
  final String? actionIcon;
  final String? actionTooltip;
}

/// Borderless interactive single-day timeline block containing a date header
/// and all timestamped entries recorded on that day, keeping the vertical
/// timeline rail unbroken across adjacent days.
class VlDayTimelineGroup<T> extends StatefulWidget {
  const VlDayTimelineGroup({
    super.key,
    required this.dateLabel,
    required this.entries,
    required this.onTapGroup,
    this.onEntryAction,
    this.entryActionIcon = 'edit',
    this.entryActionTooltip,
    this.isFirstGroup = true,
    this.isLastGroup = true,
    this.active = false,
    this.surfaceColor,
  });

  final String dateLabel;
  final List<VlDayTimelineEntry<T>> entries;
  final VoidCallback onTapGroup;
  final ValueChanged<T>? onEntryAction;
  final String entryActionIcon;
  final String? entryActionTooltip;
  final bool isFirstGroup;
  final bool isLastGroup;
  final bool active;
  final Color? surfaceColor;

  @override
  State<VlDayTimelineGroup<T>> createState() => _VlDayTimelineGroupState<T>();
}

class _VlDayTimelineGroupState<T> extends State<VlDayTimelineGroup<T>> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final baseBg = widget.surfaceColor ?? t.bgHover.withValues(alpha: 0);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) setState(() => _hover = true);
      },
      onExit: (_) {
        if (_hover) setState(() => _hover = false);
      },
      child: AnimatedContainer(
        duration: VlMotion.fast,
        curve: VlMotion.standard,
        clipBehavior: Clip.antiAlias,
        color: widget.active
            ? t.primary.soft.withValues(alpha: 0.42)
            : _hover
            ? t.bgHover.withValues(alpha: 0.46)
            : baseBg,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            splashFactory: InkRipple.splashFactory,
            splashColor: t.primary.base.withValues(alpha: 0.14),
            highlightColor: t.primary.base.withValues(alpha: 0.06),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            onTap: widget.onTapGroup,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 16,
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color: widget.isFirstGroup
                                      ? Colors.transparent
                                      : t.dividerStrong,
                                ),
                              ),
                              Container(
                                width: 8,
                                height: 8,
                                color: t.primary.base,
                              ),
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color:
                                      (widget.entries.isEmpty &&
                                          widget.isLastGroup)
                                      ? Colors.transparent
                                      : t.dividerStrong,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: widget.isFirstGroup ? 6 : 12,
                              bottom: 4,
                              right: 4,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.dateLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: t.textPrimary,
                                      fontSize: scale.fontSm,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                Text(
                                  '${widget.entries.length}',
                                  style: TextStyle(
                                    color: t.textMuted,
                                    fontSize: scale.fontXs,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                VlIcon(
                                  'chevron-right',
                                  size: 12,
                                  color: _hover || widget.active
                                      ? t.primary.text
                                      : t.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < widget.entries.length; i++)
                    _buildEntryRow(
                      context: context,
                      entry: widget.entries[i],
                      isLastEntry: i == widget.entries.length - 1,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntryRow({
    required BuildContext context,
    required VlDayTimelineEntry<T> entry,
    required bool isLastEntry,
  }) {
    final t = context.vl;
    final scale = context.vlScale;
    final terminateRail = isLastEntry && widget.isLastGroup;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                Expanded(child: Container(width: 2, color: t.dividerStrong)),
                Container(
                  width: entry.isActive ? 10 : 8,
                  height: entry.isActive ? 10 : 8,
                  decoration: BoxDecoration(
                    color: entry.dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: terminateRail ? Colors.transparent : t.dividerStrong,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              color: entry.isActive
                  ? t.primary.soft
                  : t.primary.soft.withValues(alpha: 0),
              padding: EdgeInsets.only(
                top: 6,
                bottom: isLastEntry ? 8 : 6,
                right: 2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: scale.isPhone ? 56 : 48,
                    child: Text(
                      entry.timeText,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: t.secondary.text,
                        fontSize: scale.fontSm,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (entry.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            entry.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: scale.fontXs,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (widget.onEntryAction != null) ...[
                    const SizedBox(width: 8),
                    VlIconButton(
                      size: VlIconButtonSize.md,
                      icon: entry.actionIcon ?? widget.entryActionIcon,
                      tone: entry.isActive
                          ? VlIconButtonTone.primary
                          : VlIconButtonTone.neutral,
                      morphOnHover: true,
                      tooltip: entry.actionTooltip ?? widget.entryActionTooltip,
                      onPressed: () => widget.onEntryAction!(entry.item),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
