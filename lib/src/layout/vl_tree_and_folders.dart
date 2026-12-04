import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_shape.dart' show VlTone;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_badges_and_dots.dart' show VlPillBadge;
import 'vl_layout_widgets.dart' show VlCollapse;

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
    this.onTapWithTitleRect,
  });

  final String title;
  final String? subtitle;
  final String icon;
  final Color? iconColor;
  final bool active;
  final double indent;
  final List<Widget> trailing;
  final VoidCallback onTap;
  final ValueChanged<Rect>? onTapWithTitleRect;

  @override
  State<VlTreeFileRow> createState() => _VlTreeFileRowState();
}

class _VlTreeFileRowState extends State<VlTreeFileRow> {
  final GlobalKey _titleKey = GlobalKey();
  bool _hover = false;

  void _handleTap() {
    if (widget.onTapWithTitleRect != null) {
      final box = _titleKey.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        widget.onTapWithTitleRect!(box.localToGlobal(Offset.zero) & box.size);
        return;
      }
    }
    widget.onTap();
  }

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
            onTap: _handleTap,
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
                          key: _titleKey,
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
