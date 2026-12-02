import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart'
    show VlGestureIgnoreZone, VlScrollArea;
import '../overlays/vl_dock_sheet.dart' show VlDockSheetNavBridge;
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
import 'vl_expandable_header.dart'
    show VlCollapsibleMobileBar, VlExpandableHeaderController;

enum VlTitleBarMode { desktop, tablet, mobile }

class VlTitleBar extends StatelessWidget {
  const VlTitleBar({
    super.key,
    this.mode = VlTitleBarMode.desktop,
    this.brandName = 'VALENCE',
    this.brandTag,
    this.centerText,
    this.centerActive = false,
    this.showLeftToggle = true,
    this.showRightToggle = true,
    this.leftActive = false,
    this.rightActive = false,
    this.leftTitle,
    this.rightTitle,
    this.onToggleLeft,
    this.onToggleRight,
    this.left,
    this.center,
    this.right,
    this.rightPadding,
    this.transparent = false,
    this.headerController,
  });

  final VlTitleBarMode mode;
  final String brandName;
  final String? brandTag;
  final String? centerText;
  final bool centerActive;
  final bool showLeftToggle;
  final bool showRightToggle;
  final bool leftActive;
  final bool rightActive;
  final String? leftTitle;
  final String? rightTitle;
  final VoidCallback? onToggleLeft;
  final VoidCallback? onToggleRight;
  final Widget? left;
  final Widget? center;
  final Widget? right;
  final double? rightPadding;
  final bool transparent;
  final VlExpandableHeaderController? headerController;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final safePadding = MediaQuery.paddingOf(context);
    final safeTop = safePadding.top;
    final btnSize = mode == VlTitleBarMode.mobile ? scale.rowHeight : 28.0;
    final iconSize = mode == VlTitleBarMode.mobile ? 18.0 : 15.0;

    if (mode == VlTitleBarMode.mobile && center == null) {
      final leading =
          left ??
          (showLeftToggle
              ? VlTitleToggleButton(
                  icon: 'panel-left',
                  size: btnSize,
                  iconSize: iconSize,
                  active: leftActive,
                  secondary: false,
                  onTap: onToggleLeft,
                )
              : SizedBox(width: btnSize, height: btnSize));
      final trailing =
          right ??
          (showRightToggle
              ? VlTitleToggleButton(
                  icon: 'comment',
                  size: btnSize,
                  iconSize: iconSize,
                  active: rightActive,
                  secondary: true,
                  onTap: onToggleRight,
                )
              : null);
      return VlCollapsibleMobileBar(
        title: centerText ?? '',
        leading: leading,
        trailing: trailing,
        controller: headerController,
        safeTop: safeTop,
        rightPadding: rightPadding,
      );
    }

    final barH =
        (mode == VlTitleBarMode.mobile
            ? scale.rowHeight + scale.panePad * 2
            : 42.0) +
        safeTop;

    return AnimatedContainer(
      duration: VlMotion.fast,
      curve: VlMotion.standard,
      height: barH,
      padding: EdgeInsets.only(
        top: safeTop,
        left: scale.panePad + safePadding.left,
        right: (rightPadding ?? scale.panePad) + safePadding.right,
      ),
      color: transparent ? t.bgTitlebar.withValues(alpha: 0) : t.bgTitlebar,
      child: Row(
        children: [
          if (left != null)
            left!
          else if (mode == VlTitleBarMode.mobile)
            showLeftToggle
                ? VlTitleToggleButton(
                    icon: 'panel-left',
                    size: btnSize,
                    iconSize: iconSize,
                    active: leftActive,
                    secondary: false,
                    onTap: onToggleLeft,
                  )
                : SizedBox(width: btnSize)
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: t.primary.base,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  brandName,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                if (brandTag != null && mode == VlTitleBarMode.desktop) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: t.primary.soft,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      brandTag!,
                      style: TextStyle(
                        color: t.primary.text,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(width: 10),
          Expanded(
            child: mode == VlTitleBarMode.mobile
                ? Align(
                    alignment: Alignment.centerLeft,
                    child:
                        center ??
                        (centerText != null
                            ? Text(
                                centerText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: t.textPrimary,
                                  fontSize: scale.fontLg,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : const SizedBox.shrink()),
                  )
                : Center(
                    child:
                        center ??
                        (centerText != null
                            ? Container(
                                height: 28,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: ShapeDecoration(
                                  color: t.bgBase,
                                  shape: const StadiumBorder(),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: centerActive
                                            ? t.primary.base
                                            : t.textMuted,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        centerText!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: t.textSecondary,
                                          fontSize: scale.fontMd,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink()),
                  ),
          ),
          const SizedBox(width: 10),
          if (right != null)
            right!
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (mode != VlTitleBarMode.mobile && showLeftToggle) ...[
                  VlTitleToggleButton(
                    icon: 'panel-left',
                    size: btnSize,
                    iconSize: iconSize,
                    active: leftActive,
                    secondary: false,
                    onTap: onToggleLeft,
                  ),
                  const SizedBox(width: 8),
                ],
                if (showRightToggle)
                  VlTitleToggleButton(
                    icon: mode == VlTitleBarMode.mobile
                        ? 'comment'
                        : 'panel-right',
                    size: btnSize,
                    iconSize: iconSize,
                    active: rightActive,
                    secondary: true,
                    onTap: onToggleRight,
                  )
                else if (mode == VlTitleBarMode.mobile)
                  SizedBox(width: btnSize),
              ],
            ),
        ],
      ),
    );
  }
}

class VlTitleToggleButton extends StatefulWidget {
  const VlTitleToggleButton({
    super.key,
    required this.icon,
    required this.size,
    required this.iconSize,
    this.active = false,
    this.secondary = false,
    this.onTap,
  });

  final String icon;
  final double size;
  final double iconSize;
  final bool active;
  final bool secondary;
  final VoidCallback? onTap;

  @override
  State<VlTitleToggleButton> createState() => _VlTitleToggleButtonState();
}

class _VlTitleToggleButtonState extends State<VlTitleToggleButton> {
  bool _hover = false;
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final bg = widget.active
        ? (widget.secondary ? t.secondary.base : t.primary.base)
        : (_hover || _pressing ? t.bgHover : t.bgChip);
    final fg = widget.active
        ? (widget.secondary ? t.secondary.ink : t.primary.ink)
        : (_hover || _pressing ? t.textPrimary : t.textSecondary);
    final round = widget.active || _pressing;

    final radius = round ? widget.size / 2 : 0.0;
    final rippleBase = widget.active
        ? fg
        : (widget.secondary ? t.secondary.base : t.primary.base);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) setState(() => _hover = true);
      },
      onExit: (_) => setState(() {
        _hover = false;
        _pressing = false;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: VlMotion.decel,
        clipBehavior: Clip.antiAlias,
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            splashFactory: InkRipple.splashFactory,
            splashColor: rippleBase.withValues(alpha: 0.20),
            highlightColor: rippleBase.withValues(alpha: 0.08),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(radius),
            onTapDown: (_) => setState(() => _pressing = true),
            onTapCancel: () => setState(() => _pressing = false),
            onTap: () {
              if (mounted && _pressing) setState(() => _pressing = false);
              widget.onTap?.call();
            },
            child: Center(
              child: VlIcon(widget.icon, size: widget.iconSize, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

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

class VlTabItem {
  const VlTabItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
    this.secondaryTone = false,
    this.pinned = false,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? icon;
  final bool secondaryTone;
  final bool pinned;
}

class VlTabBar extends StatelessWidget {
  const VlTabBar({
    super.key,
    required this.tabs,
    required this.activeId,
    required this.onSelect,
    this.onClose,
    this.actions,
    this.actionsRightPadding = 6.0,
    this.emptyText = '暂无打开的标签页',
  });

  final List<VlTabItem> tabs;
  final String activeId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onClose;
  final Widget? actions;
  final double actionsRightPadding;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      height: 44,
      color: t.bgSurface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: tabs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        emptyText,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontSm,
                        ),
                      ),
                    ),
                  )
                : VlScrollArea.scrollable(
                    axis: Axis.horizontal,
                    builder: (context, controller) => ListView.separated(
                      controller: controller,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: 4),
                      itemCount: tabs.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 2),
                      itemBuilder: (_, i) {
                        final tab = tabs[i];
                        return _VlTabTile(
                          tab: tab,
                          active: tab.id == activeId,
                          onSelect: () => onSelect(tab.id),
                          onClose: (!tab.pinned && onClose != null)
                              ? () => onClose!(tab.id)
                              : null,
                        );
                      },
                    ),
                  ),
          ),
          if (actions != null)
            Container(
              padding: EdgeInsets.fromLTRB(6, 0, actionsRightPadding, 4),
              color: t.bgSurface,
              alignment: Alignment.center,
              child: actions!,
            ),
        ],
      ),
    );
  }
}

class _VlTabTile extends StatefulWidget {
  const _VlTabTile({
    required this.tab,
    required this.active,
    required this.onSelect,
    this.onClose,
  });

  final VlTabItem tab;
  final bool active;
  final VoidCallback onSelect;
  final VoidCallback? onClose;

  @override
  State<_VlTabTile> createState() => _VlTabTileState();
}

class _VlTabTileState extends State<_VlTabTile> {
  bool _hover = false;
  bool _closeHover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final accentColor = widget.tab.secondaryTone
        ? t.secondary.base
        : t.primary.base;
    final accentSoft = widget.tab.secondaryTone
        ? t.secondary.soft
        : t.primary.soft;
    final accentText = widget.tab.secondaryTone
        ? t.secondary.text
        : t.primary.text;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) {
          if (widget.onClose != null && e.buttons == kMiddleMouseButton) {
            widget.onClose!();
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSelect,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120, maxWidth: 240),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: VlMotion.standard,
              color: widget.active
                  ? t.bgBase
                  : (_hover ? t.bgHover : t.bgActivity),
              child: Stack(
                fit: StackFit.passthrough,
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 3,
                    child: IgnorePointer(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: widget.active ? 1.0 : 0.0),
                        duration: const Duration(milliseconds: 200),
                        curve: VlMotion.decel,
                        builder: (context, sx, child) => Transform.scale(
                          scaleX: sx,
                          alignment: Alignment.center,
                          child: child,
                        ),
                        child: Container(color: accentColor),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.tab.icon != null) ...[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: VlMotion.decel,
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: widget.active
                                  ? accentSoft
                                  : accentSoft.withValues(alpha: 0),
                              borderRadius: BorderRadius.circular(
                                widget.active ? 10.0 : 0.0,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: VlIcon(
                              widget.tab.icon!,
                              size: 12,
                              color: accentText,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (widget.tab.subtitle != null &&
                            widget.tab.subtitle!.isNotEmpty) ...[
                          Text(
                            widget.tab.subtitle!,
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            widget.tab.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: (widget.active || _hover)
                                  ? t.textPrimary
                                  : t.textMuted,
                              fontSize: scale.fontMd,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (widget.onClose != null) ...[
                          const SizedBox(width: 6),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) => setState(() => _closeHover = true),
                            onExit: (_) => setState(() => _closeHover = false),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: widget.onClose,
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 140),
                                opacity: (widget.active || _hover) ? 1.0 : 0.65,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  curve: VlMotion.standard,
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: _closeHover
                                        ? t.primary.base
                                        : t.primary.base.withValues(alpha: 0),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: VlIcon(
                                    'close',
                                    size: 10,
                                    color: _closeHover
                                        ? t.primary.ink
                                        : t.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
  }
}

class VlDockItem {
  const VlDockItem({
    required this.id,
    required this.icon,
    required this.label,
    this.badge,
  });

  final String id;
  final String icon;
  final String label;
  final String? badge;
}

class VlBottomDock extends StatefulWidget {
  const VlBottomDock({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
    this.embedded = false,
    this.embeddedTrackColor,
  });

  final List<VlDockItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;
  final bool embedded;
  final Color? embeddedTrackColor;

  @override
  State<VlBottomDock> createState() => _VlBottomDockState();
}

class _VlBottomDockState extends State<VlBottomDock>
    with TickerProviderStateMixin {
  final GlobalKey _trackKey = GlobalKey();
  VlDockSheetNavBridge? _bridge;

  late final VlSpring _pos;
  late final VlSpring _lift = VlSpring(this, 0.0);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final VlSpring _followX = VlSpring(this, 0.0);
  late final VlSpring _followY = VlSpring(this, 0.0);
  late final VlSpring _swell = VlSpring(this, 0.0);
  late final ValueNotifier<int> _displayIdx;

  late final Listenable _pillMotion = Listenable.merge([_pos, _lift, _jelly]);
  late final Listenable _capsuleMotion = Listenable.merge([
    _followX,
    _followY,
    _swell,
  ]);

  int? _pointer;
  int? _pressedIndex;
  Offset _pressDownGlobal = Offset.zero;
  bool _dragging = false;
  bool _dropping = false;
  VelocityTracker? _tracker;

  int get _lastIndex => math.max(0, widget.items.length - 1);
  int get _activeIndex => widget.items
      .indexWhere((i) => i.id == widget.activeId)
      .clamp(0, _lastIndex);

  @override
  void initState() {
    super.initState();
    final idx = _activeIndex;
    _pos = VlSpring(this, idx.toDouble())
      ..addListener(_onPosChanged)
      ..addListener(_dropLift);
    _lift.addListener(_dropLift);
    _followX.addListener(_syncBridge);
    _followY.addListener(_syncBridge);
    _displayIdx = ValueNotifier<int>(idx);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bridge = VlDockSheetNavBridge.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant VlBottomDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idx = _activeIndex;
    if (oldWidget.items.length != widget.items.length) {
      _pos.jumpTo(idx.toDouble());
      _displayIdx.value = idx;
      return;
    }
    if (_pointer == null && (_pos.target - idx).abs() > 1e-4) {
      _pos.springTo(idx.toDouble(), VlSprings.travel);
    }
    if (_pointer == null && _displayIdx.value != idx && !_pos.isAnimating) {
      _displayIdx.value = idx;
    }
  }

  @override
  void dispose() {
    _pos
      ..removeListener(_onPosChanged)
      ..removeListener(_dropLift)
      ..dispose();
    _lift
      ..removeListener(_dropLift)
      ..dispose();
    _jelly.dispose();
    _followX
      ..removeListener(_syncBridge)
      ..dispose();
    _followY
      ..removeListener(_syncBridge)
      ..dispose();
    _swell.dispose();
    _displayIdx.dispose();
    super.dispose();
  }

  void _onPosChanged() {
    // Velocity-coupled jelly stretch, attenuated at overshot edges so release never twitches.
    final v = _pos.velocity;
    final overshot = _pos.value < -0.01 || _pos.value > _lastIndex + 0.01;
    final braking = math.max(0.0, -_pos.acceleration * v.sign);
    final target = overshot
        ? 0.0
        : (0.09 * vlSaturate(v.abs() / 3.8) -
              0.06 * vlSaturate(braking / 28.0));
    if ((target - _jelly.target).abs() > 1e-4) {
      _jelly.springTo(target, VlSprings.jelly);
    }
    final nextDisplay = _pos.value.round().clamp(0, _lastIndex);
    if (_displayIdx.value != nextDisplay) {
      _displayIdx.value = nextDisplay;
    }
  }

  void _dropLift() {
    if (!_dropping || _pointer != null || _lift.value < 0.96) return;
    if ((_pos.target - _pos.value).abs() > 0.06) return;
    _dropping = false;
    _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
  }

  void _syncBridge() {
    final motion = _bridge?.motion;
    if (motion == null) return;
    final next = (
      pressed: _pointer != null,
      dragging: _dragging,
      follow: Offset(_followX.value, _followY.value),
    );
    if (motion.value != next) {
      motion.value = next;
    }
  }

  double _positionAtGlobal(Offset globalPosition) {
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize || widget.items.isEmpty) {
      return _activeIndex.toDouble();
    }
    final localDx = trackBox.globalToLocal(globalPosition).dx - 6.0;
    final innerW = math.max(1.0, trackBox.size.width - 12.0);
    final cellW = innerW / widget.items.length;
    final raw = (localDx / cellW) - 0.5;
    // Pixel-bounded edge rubber band keeps the lifted pill within the outer
    // dock/viewport margin even on narrow phone windows so it is never clipped.
    final maxOvershoot = (widget.embedded ? 7.0 : 12.0) / math.max(1.0, cellW);
    if (raw < 0) return vlRubberBand(raw, maxOvershoot);
    if (raw > _lastIndex) {
      return _lastIndex + vlRubberBand(raw - _lastIndex, maxOvershoot);
    }
    return raw;
  }

  int _indexForGlobal(Offset globalPosition) =>
      _positionAtGlobal(globalPosition).round().clamp(0, _lastIndex);

  void _onPointerDown(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_pointer != null || widget.items.isEmpty) return;
    _pointer = e.pointer;
    _pressDownGlobal = e.position;
    _dragging = false;
    _dropping = false;
    _tracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);

    final tappedIdx = _indexForGlobal(e.position);
    _pressedIndex = tappedIdx;
    _displayIdx.value = tappedIdx;
    _lift.springTo(1.0, VlSprings.lift, endsOnArrival: true);
    _swell.springTo(1.0, VlSprings.press);
    _pos.springTo(tappedIdx.toDouble(), VlSprings.travel);
    _syncBridge();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _tracker?.addPosition(e.timeStamp, e.position);
    final delta = e.position - _pressDownGlobal;
    if (!_dragging) {
      if (delta.dx.abs() < 8.0) return;
      _dragging = true;
    }
    final pos = _positionAtGlobal(e.position);
    _pos.springTo(pos, VlSprings.follow);
    _followX.springTo(
      vlRubberBand(delta.dx * 0.18, widget.embedded ? 6.0 : 8.0),
      VlSprings.track,
    );
    _followY.springTo(vlRubberBand(delta.dy * 0.20, 5.0), VlSprings.track);

    final covered = pos.round().clamp(0, _lastIndex);
    if (covered != _pressedIndex) {
      HapticFeedback.selectionClick();
      _pressedIndex = covered;
    }
    _syncBridge();
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    _finishPointer(e.position, commit: true);
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _finishPointer(e.position, commit: false);
  }

  void _finishPointer(Offset globalPosition, {required bool commit}) {
    final pressed = _pressedIndex;
    final wasDragging = _dragging;
    final tracker = _tracker;
    _pointer = null;
    _pressedIndex = null;
    _dragging = false;
    _tracker = null;

    var target = pressed ?? _activeIndex;
    var indexVel = 0.0;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox != null && trackBox.hasSize && widget.items.isNotEmpty) {
      final innerW = math.max(1.0, trackBox.size.width - 12.0);
      final cellW = innerW / widget.items.length;
      final vx = tracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
      indexVel = vx / cellW;
      if (commit && wasDragging) {
        final fingerPos = _positionAtGlobal(globalPosition);
        final fingerIdx = fingerPos.round().clamp(0, _lastIndex);
        target = fingerIdx;
        final outwardAtEdge =
            (fingerIdx == 0 && vx < 0) || (fingerIdx == _lastIndex && vx > 0);
        if (vx.abs() > 160 && !outwardAtEdge) {
          final lead = indexVel * 0.1; // FlClash 100ms fling projection
          target = (fingerPos + lead)
              .round()
              .clamp(fingerIdx - 1, fingerIdx + 1)
              .clamp(0, _lastIndex);
        }
      } else if (commit && !wasDragging) {
        final inside = (Offset.zero & trackBox.size)
            .inflate(20.0)
            .contains(trackBox.globalToLocal(globalPosition));
        if (!inside) {
          target = _activeIndex;
          commit = false;
        }
      }
    }

    final finalIdx = commit ? target : _activeIndex;
    _displayIdx.value = finalIdx;
    final wasOvershot = _pos.value < -0.01 || _pos.value > _lastIndex + 0.01;
    final outwardAtEdge =
        (finalIdx == 0 && indexVel < 0) ||
        (finalIdx == _lastIndex && indexVel > 0);
    final settleVel = (wasOvershot || outwardAtEdge) ? 0.0 : indexVel;
    final settleSpring = wasOvershot ? VlSprings.edgeReturn : VlSprings.travel;
    _pos.springTo(finalIdx.toDouble(), settleSpring, velocity: settleVel);
    _followX.springTo(0.0, VlSprings.edgeReturn);
    _followY.springTo(0.0, VlSprings.edgeReturn);
    _swell.springTo(0.0, VlSprings.edgeReturn);
    if (wasDragging || wasOvershot) {
      _dropping = false;
      _lift.springTo(0.0, VlSprings.lift, endsOnArrival: true);
    } else {
      _dropping = true;
      _dropLift();
    }
    _syncBridge();

    if (commit && widget.items.isNotEmpty) {
      final chosen = widget.items[finalIdx].id;
      if (chosen != widget.activeId) {
        widget.onSelect(chosen);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.dockCapsuleHeight;
    final count = widget.items.length.clamp(1, 8);
    final pillGrowX = widget.embedded ? 0.06 : 0.10;
    final pillGrowY = widget.embedded ? 0.08 : 0.10;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = widget.embedded
            ? constraints.maxWidth
            : math.min(scale.dockFloatingMaxWidth, constraints.maxWidth - 24);
        final innerW = math.max(1.0, w - 12.0);
        final cellW = innerW / count;

        final capsule = VlGestureIgnoreZone(
          child: RepaintBoundary(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              onPointerCancel: _onPointerCancel,
              child: AnimatedContainer(
                key: _trackKey,
                duration: const Duration(milliseconds: 220),
                curve: VlMotion.decel,
                width: w,
                height: h,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: widget.embedded
                      ? (widget.embeddedTrackColor ?? t.bgElevated)
                      : t.bgActivity,
                  borderRadius: BorderRadius.circular(h / 2),
                  border: Border.all(
                    color: widget.embedded
                        ? t.dividerHairline
                        : t.dividerStrong,
                  ),
                ),
                clipBehavior: Clip.none,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedBuilder(
                      animation: _pillMotion,
                      builder: (context, _) {
                        final lift = _lift.value.clamp(0.0, 1.0);
                        final jelly = _jelly.value;
                        final sx = (1.0 + pillGrowX * lift) * (1.0 + jelly);
                        final sy =
                            (1.0 + pillGrowY * lift) * (1.0 - jelly * 1.2);
                        final left = _pos.value * cellW;
                        final color =
                            Color.lerp(t.primary.base, t.primary.hover, lift) ??
                            t.primary.base;
                        return Positioned(
                          left: left,
                          top: 0,
                          bottom: 0,
                          width: cellW,
                          child: IgnorePointer(
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(
                                    math.max(0.0, (h - 12.0) / 2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    AnimatedBuilder(
                      animation: _pos,
                      builder: (context, _) => Row(
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            Expanded(
                              child: VlFocusable(
                                onActivate: () =>
                                    widget.onSelect(widget.items[i].id),
                                builder: (context, focused) {
                                  final overlap = (1.0 - (_pos.value - i).abs())
                                      .clamp(0.0, 1.0);
                                  final colorT = Curves.easeInOut.transform(
                                    ((overlap - 0.15) / 0.70).clamp(0.0, 1.0),
                                  );
                                  final fg =
                                      Color.lerp(
                                        t.textSecondary,
                                        t.primary.ink,
                                        colorT,
                                      ) ??
                                      t.textSecondary;
                                  return Container(
                                    decoration: focused
                                        ? BoxDecoration(
                                            border: Border.all(
                                              color: t.primary.base,
                                              width: 2,
                                            ),
                                          )
                                        : null,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            VlIcon(
                                              widget.items[i].icon,
                                              size: scale.dockIconSize,
                                              color: fg,
                                            ),
                                            if (widget.items[i].badge != null)
                                              Positioned(
                                                top: -4,
                                                right: -8,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                        vertical: 1,
                                                      ),
                                                  decoration: ShapeDecoration(
                                                    color: t.secondary.base,
                                                    shape:
                                                        const StadiumBorder(),
                                                  ),
                                                  child: Text(
                                                    widget.items[i].badge!,
                                                    style: TextStyle(
                                                      color: t.secondary.ink,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.items[i].label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: fg,
                                            fontSize: scale.dockLabelSize,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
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

        if (widget.embedded) {
          return Center(child: capsule);
        }

        return Center(
          child: AnimatedBuilder(
            animation: _capsuleMotion,
            builder: (context, child) => Transform.translate(
              offset: Offset(_followX.value, _followY.value),
              child: Transform.scale(
                scale: 1.0 + 0.045 * _swell.value,
                child: child,
              ),
            ),
            child: capsule,
          ),
        );
      },
    );
  }
}

class VlStatusBar extends StatelessWidget {
  const VlStatusBar({
    super.key,
    this.brand = 'VALENCE',
    this.secondaryBrand = false,
    this.left = const [],
    this.right = const [],
  });

  final String? brand;
  final bool secondaryBrand;
  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final safePadding = MediaQuery.paddingOf(context);
    final safeBottom = safePadding.bottom;

    return Container(
      height: 26 + safeBottom,
      color: t.bgStatusbar,
      padding: EdgeInsets.only(
        left: safePadding.left,
        right: scale.panePad + safePadding.right,
        bottom: safeBottom,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: t.textStatusbar,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        child: Row(
          children: [
            if (brand != null) ...[
              Container(
                height: 26,
                padding: EdgeInsets.symmetric(horizontal: scale.panePad),
                color: secondaryBrand ? t.secondary.base : t.primary.base,
                alignment: Alignment.center,
                child: Text(
                  brand!,
                  style: TextStyle(
                    color: secondaryBrand ? t.secondary.ink : t.primary.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            for (var i = 0; i < left.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              left[i],
            ],
            const Spacer(),
            for (var i = 0; i < right.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              right[i],
            ],
          ],
        ),
      ),
    );
  }
}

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
      if (enableAnim) {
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
      _barX.springTo(_cells[finalIdx].start, VlSprings.travel, velocity: vx);
      _barW.springTo(_cells[finalIdx].width, VlSprings.travel);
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

class VlSideNav extends StatelessWidget {
  const VlSideNav({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items)
          VlFocusable(
            onActivate: () => onSelect(item.id),
            builder: (context, focused) => GestureDetector(
              onTap: () => onSelect(item.id),
              child: Container(
                height: scale.rowHeight,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundDecoration: focused
                    ? BoxDecoration(
                        border: Border.all(color: t.primary.base, width: 2),
                      )
                    : null,
                color: item.id == activeId
                    ? t.primary.soft
                    : Colors.transparent,
                child: Row(
                  children: [
                    VlIcon(
                      item.icon,
                      size: 14,
                      color: item.id == activeId
                          ? t.primary.text
                          : t.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: item.id == activeId
                              ? t.primary.text
                              : t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (item.badge != null)
                      Text(
                        item.badge!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class VlNavRail extends StatelessWidget {
  const VlNavRail({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => VlActivityBar(
    items: items,
    activeId: activeId,
    onSelect: (it) => onSelect(it.id),
  );
}

class VlBreadcrumb extends StatelessWidget {
  const VlBreadcrumb({super.key, required this.items, this.onTap});

  final List<String> items;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    Widget crumb(int i) {
      final enabled = onTap != null && i < items.length - 1;
      final activate = enabled ? () => onTap!(i) : null;
      return VlFocusable(
        enabled: enabled,
        onActivate: activate ?? () {},
        builder: (context, focused) => GestureDetector(
          onTap: activate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: t.primary.base, width: 2),
                  )
                : null,
            child: Text(
              items[i],
              style: TextStyle(
                color: i == items.length - 1 ? t.textPrimary : t.textSecondary,
                fontSize: scale.fontSm,
                fontWeight: i == items.length - 1
                    ? FontWeight.w600
                    : FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) VlIcon('chevron-right', size: 11, color: t.textMuted),
          crumb(i),
        ],
      ],
    );
  }
}

class VlPagination extends StatelessWidget {
  const VlPagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onChanged,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final int clamped = page.clamp(1, math.max(1, totalPages)).toInt();

    Widget button({
      required Widget child,
      required Color background,
      required Color foreground,
      VoidCallback? onTap,
    }) {
      return VlFocusable(
        enabled: onTap != null,
        onActivate: onTap ?? () {},
        builder: (context, focused) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            color: background,
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(
                      color: background == t.primary.base
                          ? t.primary.ink
                          : t.primary.base,
                      width: 2,
                    ),
                  )
                : null,
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: foreground,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(
          background: t.bgChip,
          foreground: t.textPrimary,
          onTap: clamped > 1 ? () => onChanged(clamped - 1) : null,
          child: VlIcon('chevron-left', size: 13, color: t.textPrimary),
        ),
        for (var i = 1; i <= math.min(totalPages, 7); i++)
          button(
            background: i == clamped ? t.primary.base : Colors.transparent,
            foreground: i == clamped ? t.primary.ink : t.textPrimary,
            onTap: () => onChanged(i),
            child: Text('$i'),
          ),
        button(
          background: t.bgChip,
          foreground: t.textPrimary,
          onTap: clamped < totalPages ? () => onChanged(clamped + 1) : null,
          child: VlIcon('chevron-right', size: 13, color: t.textPrimary),
        ),
      ],
    );
  }
}

class VlSteps extends StatelessWidget {
  const VlSteps({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= current ? t.primary.base : t.dividerHairline,
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current ? t.primary.base : t.bgChip,
                ),
                alignment: Alignment.center,
                child: i < current
                    ? VlIcon('check', size: 11, color: t.primary.ink)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: i == current ? t.primary.ink : t.textMuted,
                          fontSize: scale.fontXs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(width: 6),
              Text(
                steps[i],
                style: TextStyle(
                  color: i <= current ? t.textPrimary : t.textMuted,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class VlBackTop extends StatelessWidget {
  const VlBackTop({super.key, required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    void activate() => controller.animateTo(
      0,
      duration: VlMotion.medium,
      curve: VlMotion.decel,
    );
    return VlFocusable(
      onActivate: activate,
      builder: (context, focused) => GestureDetector(
        onTap: activate,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: t.primary.base,
            shape: BoxShape.circle,
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: t.primary.ink, width: 2),
                )
              : null,
          child: Center(
            child: VlIcon('arrow-up', size: 16, color: t.primary.ink),
          ),
        ),
      ),
    );
  }
}
