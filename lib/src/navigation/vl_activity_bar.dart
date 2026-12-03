import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_scroll_area.dart' show VlScrollArea;
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
class VlActivityItem {
  const VlActivityItem({
    required this.id,
    required this.icon,
    required this.label,
    this.title,
    this.secondaryTone = false,
    this.badge,
  });

  final String id;
  final String icon;
  final String label;
  final String? title;
  final bool secondaryTone;
  final String? badge;
}

class VlActivityBar extends StatelessWidget {
  const VlActivityBar({
    super.key,
    required this.items,
    this.bottomItems = const [],
    required this.activeId,
    this.activeVisible = true,
    this.mobile = false,
    this.expanded = false,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final List<VlActivityItem> bottomItems;
  final String activeId;
  final bool activeVisible;
  final bool mobile;
  final bool expanded;
  final ValueChanged<VlActivityItem> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final btnSize = scale.activityBtnSize;
    final iconSize = scale.activityIconSize;
    final w = expanded
        ? 156.0
        : math.max(scale.activityBarWidth, btnSize + 18.0);

    Widget buildTopColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          _ActivityRailButton(
            item: items[i],
            isActive: activeVisible && items[i].id == activeId,
            railWidth: w,
            btnSize: btnSize,
            iconSize: iconSize,
            expanded: expanded,
            onTap: () => onSelect(items[i]),
          ),
        ],
      ],
    );

    Widget buildBottomColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < bottomItems.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          _ActivityRailButton(
            item: bottomItems[i],
            isActive: activeVisible && bottomItems[i].id == activeId,
            railWidth: w,
            btnSize: btnSize,
            iconSize: iconSize,
            expanded: expanded,
            onTap: () => onSelect(bottomItems[i]),
          ),
        ],
      ],
    );

    final mediaPad = mobile ? MediaQuery.paddingOf(context) : EdgeInsets.zero;
    final padY = math.max(scale.activityPadY, 12.0);
    final padX = expanded ? 8.0 : 0.0;

    return Container(
      width: w,
      color: t.bgActivity,
      child: LayoutBuilder(
        builder: (context, constraints) => VlScrollArea(
          padding: EdgeInsets.fromLTRB(
            padX,
            padY + mediaPad.top,
            padX,
            padY + mediaPad.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(
                0.0,
                constraints.maxHeight -
                    (padY * 2 + mediaPad.top + mediaPad.bottom),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                buildTopColumn(),
                if (bottomItems.isNotEmpty) ...[
                  SizedBox(height: scale.activityGap),
                  buildBottomColumn(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityRailButton extends StatefulWidget {
  const _ActivityRailButton({
    required this.item,
    required this.isActive,
    required this.railWidth,
    required this.btnSize,
    required this.iconSize,
    required this.expanded,
    required this.onTap,
  });

  final VlActivityItem item;
  final bool isActive;
  final double railWidth;
  final double btnSize;
  final double iconSize;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_ActivityRailButton> createState() => _ActivityRailButtonState();
}

class _ActivityRailButtonState extends State<_ActivityRailButton> {
  bool _hover = false;
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final bg = widget.isActive
        ? (widget.item.secondaryTone
              ? (_hover ? t.secondary.hover : t.secondary.base)
              : (_hover ? t.primary.hover : t.primary.base))
        : ((_hover || _pressing) ? t.bgHover : t.bgHover.withValues(alpha: 0));
    final fg = widget.isActive
        ? (widget.item.secondaryTone ? t.secondary.ink : t.primary.ink)
        : ((_hover || _pressing) ? t.textPrimary : t.textSecondary);
    final round = widget.isActive || _pressing;

    final stripOffsetX = widget.expanded
        ? -8.0
        : -((widget.railWidth - widget.btnSize) / 2);
    final stripColor = widget.item.secondaryTone
        ? t.secondary.base
        : t.primary.base;
    final radius = BorderRadius.circular(round ? widget.btnSize / 2 : 0);

    return VlFocusable(
      onActivate: widget.onTap,
      builder: (context, focused) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (e) {
          if (e.kind == PointerDeviceKind.touch) return;
          if (!_hover) setState(() => _hover = true);
        },
        onExit: (_) {
          if (_hover || _pressing) {
            setState(() {
              _hover = false;
              _pressing = false;
            });
          }
        },
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: stripOffsetX,
              top: (widget.btnSize - 22.0) / 2,
              bottom: (widget.btnSize - 22.0) / 2,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: VlMotion.decel,
                    width: 3.5,
                    height: widget.isActive ? 22.0 : 0.0,
                    color: stripColor,
                  ),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: VlMotion.decel,
              width: widget.expanded ? double.infinity : widget.btnSize,
              height: widget.btnSize,
              decoration: BoxDecoration(color: bg, borderRadius: radius),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: (v) {
                    if (_pressing != v) setState(() => _pressing = v);
                  },
                  borderRadius: BorderRadius.circular(widget.btnSize / 2),
                  splashFactory: InkRipple.splashFactory,
                  splashColor: widget.isActive
                      ? fg.withValues(alpha: 0.22)
                      : stripColor.withValues(alpha: 0.20),
                  highlightColor: widget.isActive
                      ? fg.withValues(alpha: 0.10)
                      : stripColor.withValues(alpha: 0.08),
                  hoverColor: Colors.transparent,
                  child: Padding(
                    padding: widget.expanded
                        ? const EdgeInsets.symmetric(horizontal: 11)
                        : EdgeInsets.zero,
                    child: Row(
                      mainAxisAlignment: widget.expanded
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.center,
                      children: [
                        VlIcon(
                          widget.item.icon,
                          size: widget.iconSize,
                          color: fg,
                        ),
                        if (widget.expanded) ...[
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              widget.item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: fg,
                                fontSize: scale.fontMd,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.item.badge != null)
              Positioned(
                top: -4,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: ShapeDecoration(
                    color: t.secondary.base,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    widget.item.badge!,
                    style: TextStyle(
                      color: t.secondary.ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            if (focused)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: t.primary.base, width: 2),
                      borderRadius: BorderRadius.circular(
                        widget.expanded ? 0 : (round ? widget.btnSize / 2 : 0),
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

