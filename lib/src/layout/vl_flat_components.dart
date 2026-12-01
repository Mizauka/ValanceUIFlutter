import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_shape.dart' show VlTone;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_layout_widgets.dart' show VlCollapse;

/// Shared Valence workbench header and section primitives.
///
/// These are the canonical flat layout standards used by the Valence app:
/// panel chrome, flush section headings, timeline rails and context bars.
class VlPanelHeader extends StatelessWidget {
  const VlPanelHeader({
    super.key,
    required this.title,
    this.badge,
    this.meta,
    this.action,
    this.padding,
  });

  final String title;
  final String? badge;
  final String? meta;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: padding ?? EdgeInsets.all(scale.panePad),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontBase,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (meta != null) ...[
              Text(
                meta!,
                style: TextStyle(
                  color: t.textMuted,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (badge != null || action != null) const SizedBox(width: 8),
            ],
            if (badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: t.secondary.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    color: t.secondary.text,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (action != null) const SizedBox(width: 8),
            ],
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Flush-aligned major section header for flat pages (zero outer horizontal pad;
/// aligns directly to the parent page's `scale.panePad` rail).
class VlSectionHeader extends StatelessWidget {
  const VlSectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.action,
  });

  final String title;
  final String? meta;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontBase,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (meta != null) ...[
            Text(
              meta!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (action != null) const SizedBox(width: 8),
          ],
          ?action,
        ],
      ),
    );
  }
}

/// Flush-aligned subsection header (L2 typography: `scale.fontMd`, w700).
class VlSubHeader extends StatelessWidget {
  const VlSubHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: scale.fontMd,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Flat 1px hairline separator between major sections on a combined page.
class VlSectionDivider extends StatelessWidget {
  const VlSectionDivider({super.key, this.top = 18, this.bottom = 16});

  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Container(height: 1, color: context.vl.dividerHairline),
    );
  }
}

class VlTimelineDateRow extends StatelessWidget {
  const VlTimelineDateRow({
    super.key,
    required this.date,
    required this.count,
    required this.isFirst,
    required this.isLast,
    this.accentColor,
  });

  final String date;
  final int count;
  final bool isFirst;
  final bool isLast;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return IntrinsicHeight(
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
                    color: isFirst
                        ? t.dividerStrong.withValues(alpha: 0)
                        : t.dividerStrong,
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  color: accentColor ?? t.primary.base,
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? t.dividerStrong.withValues(alpha: 0)
                        : t.dividerStrong,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: isFirst ? 2 : 12,
                bottom: 6,
                right: 10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      date,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: scale.fontSm,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    '$count',
                    style: TextStyle(
                      color: t.textMuted,
                      fontSize: scale.fontXs,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared vertical timeline entry row (borderless, flat, zero dark hover flash).
class VlTimelineEntryRow extends StatefulWidget {
  const VlTimelineEntryRow({
    super.key,
    required this.timeText,
    required this.dotColor,
    required this.title,
    this.subtitle,
    this.badge,
    this.trailing,
    this.active = false,
    required this.isLast,
    required this.onTap,
  });

  final String timeText;
  final Color dotColor;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget? trailing;
  final bool active;
  final bool isLast;
  final VoidCallback onTap;

  @override
  State<VlTimelineEntryRow> createState() => _VlTimelineEntryRowState();
}

class _VlTimelineEntryRowState extends State<VlTimelineEntryRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) setState(() => _hover = true);
      },
      onExit: (_) {
        if (_hover) setState(() => _hover = false);
      },
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 16,
              child: Column(
                children: [
                  Expanded(child: Container(width: 2, color: t.dividerStrong)),
                  Container(
                    width: widget.active ? 10 : 8,
                    height: widget.active ? 10 : 8,
                    decoration: BoxDecoration(
                      color: widget.dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: widget.isLast
                          ? t.dividerStrong.withValues(alpha: 0)
                          : t.dividerStrong,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: AnimatedContainer(
                duration: VlMotion.fast,
                curve: VlMotion.standard,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: widget.active
                      ? t.primary.soft
                      : _hover
                      ? t.bgHover.withValues(alpha: 0.42)
                      : t.bgHover.withValues(alpha: 0),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    splashFactory: InkRipple.splashFactory,
                    splashColor: t.primary.base.withValues(alpha: 0.18),
                    highlightColor: t.primary.base.withValues(alpha: 0.08),
                    hoverColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: scale.isPhone ? 60 : 52,
                            child: Text(
                              widget.timeText,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: t.secondary.text,
                                fontSize: scale.fontSm,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        widget.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: t.textPrimary,
                                          fontSize: scale.fontMd,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (widget.badge != null) ...[
                                      const SizedBox(width: 8),
                                      widget.badge!,
                                    ],
                                  ],
                                ),
                                if (widget.subtitle != null &&
                                    widget.subtitle!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.subtitle!,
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
                          const SizedBox(width: 8),
                          widget.trailing ??
                              VlIcon(
                                'chevron-right',
                                size: 12,
                                color: t.textMuted,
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
      ),
    );
  }
}

class VlWorkspaceHeader extends StatelessWidget {
  const VlWorkspaceHeader({
    super.key,
    required this.title,
    this.badge,
    this.secondaryAccent = false,
    this.trailing,
  });

  final String title;
  final String? badge;
  final bool secondaryAccent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final barColor = secondaryAccent ? t.secondary.base : t.primary.base;

    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(width: 5, height: 18, color: barColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontLg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: t.secondary.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  color: t.secondary.text,
                  fontSize: scale.fontXs,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class VlGroupSectionBar extends StatelessWidget {
  const VlGroupSectionBar({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: t.bgActivity,
      child: Row(
        children: [
          Container(width: 3, height: 12, color: t.primary.base),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (count != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: t.primary.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: t.primary.text,
                  fontSize: scale.fontXs,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class VlContextBar extends StatelessWidget {
  const VlContextBar({super.key, required this.label, required this.meta});

  final String label;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      height: 30,
      padding: EdgeInsets.symmetric(horizontal: scale.panePad),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            meta,
            style: TextStyle(
              color: t.textMuted,
              fontSize: scale.fontSm,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standardized flat form field label used above inputs, selects, and segmented
/// controls in settings and editor forms.
class VlFieldLabel extends StatelessWidget {
  const VlFieldLabel(
    this.label, {
    super.key,
    this.padding = const EdgeInsets.only(bottom: 6),
  });

  final String label;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Padding(
      padding: padding,
      child: Text(
        label,
        style: TextStyle(
          color: t.textSecondary,
          fontSize: scale.isPhone ? scale.fontBase : scale.fontMd,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Compact pill badge for counters, tags, and category chips.
class VlPillBadge extends StatelessWidget {
  const VlPillBadge({
    super.key,
    required this.label,
    this.tone = VlTone.neutral,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
  });

  final String label;
  final VlTone tone;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final (Color bg, Color fg) = switch (tone) {
      VlTone.primary => (t.primary.soft, t.primary.text),
      VlTone.secondary => (t.secondary.soft, t.secondary.text),
      VlTone.success => (t.success.soft, t.success.text),
      VlTone.warning => (t.warning.soft, t.warning.text),
      VlTone.danger => (t.danger.soft, t.danger.text),
      VlTone.info => (t.info.soft, t.info.text),
      VlTone.neutral => (t.bgChip, t.textSecondary),
    };
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor ?? fg,
          fontSize: fontSize ?? (scale.isPhone ? scale.fontXs : 11),
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Flat interactive folder header row with rotating chevron, folder icon,
/// optional count pill or meta text, hover fill, and InkRipple.
class VlFolderRow extends StatefulWidget {
  const VlFolderRow({
    super.key,
    required this.label,
    required this.expanded,
    required this.onTap,
    this.count,
    this.meta,
    this.closedIcon = 'folder',
    this.openIcon = 'folder-open',
    this.height,
    this.horizontalPadding = 8.0,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final bool expanded;
  final VoidCallback onTap;
  final int? count;
  final String? meta;
  final String closedIcon;
  final String openIcon;
  final double? height;
  final double horizontalPadding;
  final FontWeight fontWeight;

  @override
  State<VlFolderRow> createState() => _VlFolderRowState();
}

class _VlFolderRowState extends State<VlFolderRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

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
        curve: VlMotion.decel,
        clipBehavior: Clip.antiAlias,
        height: widget.height ?? scale.rowHeight,
        decoration: BoxDecoration(
          color: _hover
              ? t.bgHover.withValues(alpha: 0.42)
              : t.bgHover.withValues(alpha: 0),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            splashFactory: InkRipple.splashFactory,
            splashColor: t.primary.base.withValues(alpha: 0.18),
            highlightColor: t.primary.base.withValues(alpha: 0.08),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.horizontalPadding,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    child: AnimatedRotation(
                      turns: widget.expanded ? 0.25 : 0.0,
                      duration: VlMotion.morph,
                      curve: VlMotion.decel,
                      child: VlIcon(
                        'chevron-right',
                        size: 13,
                        color: widget.expanded ? t.primary.text : t.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  VlIcon(
                    widget.expanded ? widget.openIcon : widget.closedIcon,
                    size: 14,
                    color: t.primary.base,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: scale.isPhone ? scale.fontBase : 14,
                        fontWeight: widget.fontWeight,
                      ),
                    ),
                  ),
                  if (widget.meta != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      widget.meta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.isPhone ? scale.fontMd : scale.fontSm,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                  if (widget.count != null) ...[
                    const SizedBox(width: 8),
                    VlPillBadge(
                      label: '${widget.count}',
                      tone: VlTone.secondary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Complete collapsible folder section combining [VlFolderRow], [VlCollapse]
/// (with high-initial-velocity decelerating open/close animation), and an
/// optional trailing hairline divider. Supports both controlled and
/// uncontrolled expansion state.
class VlFolderSection extends StatefulWidget {
  const VlFolderSection({
    super.key,
    required this.label,
    required this.child,
    this.expanded,
    this.defaultOpen = false,
    this.onExpandedChanged,
    this.count,
    this.meta,
    this.closedIcon = 'folder',
    this.openIcon = 'folder-open',
    this.headerHeight,
    this.headerHorizontalPadding = 8.0,
    this.bodyPadding = const EdgeInsets.only(top: 2, bottom: 6),
    this.showDivider = false,
    this.topPadding = 0.0,
  });

  final String label;
  final Widget child;
  final bool? expanded;
  final bool defaultOpen;
  final ValueChanged<bool>? onExpandedChanged;
  final int? count;
  final String? meta;
  final String closedIcon;
  final String openIcon;
  final double? headerHeight;
  final double headerHorizontalPadding;
  final EdgeInsetsGeometry bodyPadding;
  final bool showDivider;
  final double topPadding;

  @override
  State<VlFolderSection> createState() => _VlFolderSectionState();
}

class _VlFolderSectionState extends State<VlFolderSection> {
  late bool _internalOpen;

  bool get _isOpen => widget.expanded ?? _internalOpen;

  @override
  void initState() {
    super.initState();
    _internalOpen = widget.expanded ?? widget.defaultOpen;
  }

  @override
  void didUpdateWidget(covariant VlFolderSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded != null) {
      _internalOpen = widget.expanded!;
    }
  }

  void _toggle() {
    final next = !_isOpen;
    if (widget.expanded == null) {
      setState(() => _internalOpen = next);
    }
    widget.onExpandedChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: widget.topPadding),
          child: VlFolderRow(
            label: widget.label,
            expanded: _isOpen,
            onTap: _toggle,
            count: widget.count,
            meta: widget.meta,
            closedIcon: widget.closedIcon,
            openIcon: widget.openIcon,
            height: widget.headerHeight,
            horizontalPadding: widget.headerHorizontalPadding,
          ),
        ),
        VlCollapse(
          open: _isOpen,
          child: Padding(padding: widget.bodyPadding, child: widget.child),
        ),
        if (widget.showDivider) Container(height: 1, color: t.dividerHairline),
      ],
    );
  }
}

/// Flat selectable tree/list row with a 3px animated left active accent bar,
/// leading icon, primary + optional secondary text, and optional trailing tags.
class VlTreeFileRow extends StatefulWidget {
  const VlTreeFileRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = 'doc',
    this.iconColor,
    this.active = false,
    this.indent = 22.0,
    this.trailing = const [],
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String icon;
  final Color? iconColor;
  final bool active;
  final double indent;
  final List<Widget> trailing;
  final VoidCallback onTap;

  @override
  State<VlTreeFileRow> createState() => _VlTreeFileRowState();
}

class _VlTreeFileRowState extends State<VlTreeFileRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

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
        height: scale.rowHeight,
        decoration: BoxDecoration(
          color: widget.active
              ? t.primary.soft
              : _hover
              ? t.bgHover.withValues(alpha: 0.42)
              : t.bgHover.withValues(alpha: 0),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            splashFactory: InkRipple.splashFactory,
            splashColor: t.primary.base.withValues(alpha: 0.18),
            highlightColor: t.primary.base.withValues(alpha: 0.08),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            onTap: widget.onTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 3,
                  child: AnimatedContainer(
                    duration: VlMotion.fast,
                    curve: VlMotion.decel,
                    color: widget.active
                        ? t.primary.base
                        : t.primary.base.withValues(alpha: 0),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(left: widget.indent, right: 8),
                  child: Row(
                    children: [
                      VlIcon(
                        widget.icon,
                        size: 13,
                        color: widget.iconColor ?? t.secondary.text,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: widget.title,
                                style: TextStyle(
                                  color: widget.active || _hover
                                      ? t.textPrimary
                                      : t.textSecondary,
                                  fontSize: scale.isPhone ? scale.fontBase : 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (widget.subtitle != null &&
                                  widget.subtitle!.isNotEmpty)
                                TextSpan(
                                  text: ' · ${widget.subtitle}',
                                  style: TextStyle(
                                    color: t.textMuted,
                                    fontSize: scale.isPhone ? scale.fontXs : 11,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final item in widget.trailing) ...[
                        const SizedBox(width: 4),
                        item,
                      ],
                    ],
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

/// Compact severity/intensity dot meter with optional overflow counter,
/// tier label, and trailing value readout.
class VlSeverityDots extends StatelessWidget {
  const VlSeverityDots({
    super.key,
    required this.dots,
    required this.color,
    required this.label,
    this.overflowDots = 0,
    this.trailingText,
  });

  final int dots;
  final int overflowDots;
  final Color color;
  final String label;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < dots; i++)
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (overflowDots > 0)
                  Text(
                    '+$overflowDots',
                    style: TextStyle(
                      color: color,
                      fontSize: scale.fontXs,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                const SizedBox(width: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (trailingText != null && trailingText!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              trailingText!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
