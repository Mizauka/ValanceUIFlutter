import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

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

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final safeTop = mode == VlTitleBarMode.mobile
        ? MediaQuery.paddingOf(context).top
        : 0.0;
    final barH =
        (mode == VlTitleBarMode.mobile ? scale.titlebarHeight : 42.0) + safeTop;
    final btnSize = mode == VlTitleBarMode.mobile
        ? scale.titlebarBtnSize
        : 28.0;
    final iconSize = mode == VlTitleBarMode.mobile
        ? scale.titlebarIconSize
        : 15.0;

    return Container(
      height: barH,
      padding: EdgeInsets.only(
        top: safeTop,
        left: scale.panePad,
        right: scale.panePad,
      ),
      color: t.bgTitlebar,
      child: Row(
        children: [
          if (left != null)
            left!
          else if (mode == VlTitleBarMode.mobile)
            showLeftToggle
                ? _TitleToggleButton(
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
                    fontWeight: FontWeight.w800,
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
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Center(
              child:
                  center ??
                  (centerText != null
                      ? Container(
                          height: mode == VlTitleBarMode.mobile
                              ? scale.titlebarPillHeight
                              : 28,
                          padding: EdgeInsets.symmetric(
                            horizontal: mode == VlTitleBarMode.mobile ? 16 : 14,
                          ),
                          decoration: ShapeDecoration(
                            color: t.bgBase,
                            shape: const StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: mode == VlTitleBarMode.mobile ? 8.5 : 7,
                                height: mode == VlTitleBarMode.mobile ? 8.5 : 7,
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
                                    fontSize: mode == VlTitleBarMode.mobile
                                        ? scale.fontBase
                                        : scale.fontMd,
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
                  _TitleToggleButton(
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
                  _TitleToggleButton(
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

class _TitleToggleButton extends StatelessWidget {
  const _TitleToggleButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.active,
    required this.secondary,
    this.onTap,
  });

  final String icon;
  final double size;
  final double iconSize;
  final bool active;
  final bool secondary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final bg = active
        ? (secondary ? t.secondary.base : t.primary.base)
        : t.bgChip;
    final fg = active
        ? (secondary ? t.secondary.ink : t.primary.ink)
        : t.textSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: VlMotion.normal,
        curve: VlMotion.decel,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(active ? size / 2 : 0),
        ),
        child: Center(
          child: VlIcon(icon, size: iconSize, color: fg),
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
    final w = expanded ? 156.0 : scale.activityBarWidth;
    final btnSize = scale.activityBtnSize;
    final iconSize = scale.activityIconSize;

    Widget buildBtn(VlActivityItem item) {
      final isActive = activeVisible && item.id == activeId;
      final bg = isActive
          ? (item.secondaryTone ? t.secondary.base : t.primary.base)
          : Colors.transparent;
      final fg = isActive
          ? (item.secondaryTone ? t.secondary.ink : t.primary.ink)
          : t.textSecondary;

      return VlFocusable(
        onActivate: () => onSelect(item),
        builder: (context, focused) => GestureDetector(
          onTap: () => onSelect(item),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              AnimatedContainer(
                duration: VlMotion.normal,
                curve: VlMotion.decel,
                width: expanded ? double.infinity : btnSize,
                height: btnSize,
                padding: expanded
                    ? const EdgeInsets.symmetric(horizontal: 11)
                    : EdgeInsets.zero,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(
                    isActive ? btnSize / 2 : 0,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: expanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    VlIcon(item.icon, size: iconSize, color: fg),
                    if (expanded) ...[
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fg,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isActive && !expanded)
                Positioned(
                  left: -(w - btnSize) / 2,
                  child: Container(
                    width: 3.5,
                    height: 22,
                    color: item.secondaryTone
                        ? t.secondary.base
                        : t.primary.base,
                  ),
                ),
              if (item.badge != null)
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
                      item.badge!,
                      style: TextStyle(
                        color: t.secondary.ink,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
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
                          expanded ? 0 : (isActive ? btnSize / 2 : 0),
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

    return Container(
      width: w,
      padding: EdgeInsets.symmetric(
        vertical: scale.activityPadY,
        horizontal: expanded ? 7 : 0,
      ),
      color: t.bgActivity,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(height: scale.activityGap),
            buildBtn(items[i]),
          ],
          const Spacer(),
          for (var i = 0; i < bottomItems.length; i++) ...[
            if (i > 0) SizedBox(height: scale.activityGap),
            buildBtn(bottomItems[i]),
          ],
        ],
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
    this.emptyText = '暂无打开的标签页',
  });

  final List<VlTabItem> tabs;
  final String activeId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onClose;
  final Widget? actions;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      height: 44,
      color: t.bgSurface,
      child: Row(
        children: [
          Expanded(
            child: tabs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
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
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: tabs.length,
                    itemBuilder: (_, i) {
                      final tab = tabs[i];
                      final active = tab.id == activeId;
                      final accentColor = tab.secondaryTone
                          ? t.secondary.base
                          : t.primary.base;
                      return GestureDetector(
                        onTap: () => onSelect(tab.id),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: active ? t.bgBase : Colors.transparent,
                            border: Border(
                              right: BorderSide(color: t.dividerHairline),
                              top: BorderSide(
                                color: active
                                    ? accentColor
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (tab.icon != null) ...[
                                VlIcon(
                                  tab.icon!,
                                  size: 12,
                                  color: active ? accentColor : t.textSecondary,
                                ),
                                const SizedBox(width: 7),
                              ],
                              Text(
                                tab.title,
                                style: TextStyle(
                                  color: active
                                      ? t.textPrimary
                                      : t.textSecondary,
                                  fontSize: scale.fontMd,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              if (!tab.pinned && onClose != null) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => onClose!(tab.id),
                                  child: VlIcon(
                                    'close',
                                    size: 10,
                                    color: t.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          ?actions,
        ],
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
  });

  final List<VlDockItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;
  final bool embedded;

  @override
  State<VlBottomDock> createState() => _VlBottomDockState();
}

class _VlBottomDockState extends State<VlBottomDock> {
  int? _scrubIdx;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.dockCapsuleHeight;
    final count = widget.items.length.clamp(1, 8);
    final activeIdx =
        _scrubIdx ??
        math.max(0, widget.items.indexWhere((i) => i.id == widget.activeId));

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = widget.embedded
            ? constraints.maxWidth
            : math.min(scale.dockFloatingMaxWidth, constraints.maxWidth - 24);
        final innerW = math.max(1.0, w - 10.0);
        final itemW = innerW / count;

        return Center(
          child: GestureDetector(
            onHorizontalDragUpdate: (d) {
              final idx = ((d.localPosition.dx - 5) / innerW * count)
                  .floor()
                  .clamp(0, count - 1);
              if (idx != _scrubIdx) setState(() => _scrubIdx = idx);
            },
            onHorizontalDragEnd: (_) {
              if (_scrubIdx != null) {
                final chosen = widget.items[_scrubIdx!].id;
                setState(() => _scrubIdx = null);
                if (chosen != widget.activeId) widget.onSelect(chosen);
              }
            },
            child: AnimatedContainer(
              duration: VlMotion.fast,
              width: w,
              height: h,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: widget.embedded ? t.bgChip : t.bgActivity,
                borderRadius: BorderRadius.circular(h / 2),
                border: Border.all(
                  color: widget.embedded ? t.dividerHairline : t.dividerStrong,
                ),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: _scrubIdx != null
                        ? Duration.zero
                        : VlMotion.medium,
                    curve: VlMotion.standard,
                    left: activeIdx * itemW,
                    top: 0,
                    bottom: 0,
                    width: itemW,
                    child: Container(
                      decoration: BoxDecoration(
                        color: t.primary.base,
                        borderRadius: BorderRadius.circular((h - 10) / 2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        Expanded(
                          child: VlFocusable(
                            onActivate: () =>
                                widget.onSelect(widget.items[i].id),
                            builder: (context, focused) => GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onSelect(widget.items[i].id),
                              child: Container(
                                decoration: focused
                                    ? BoxDecoration(
                                        border: Border.all(
                                          color: t.primary.base,
                                          width: 2,
                                        ),
                                      )
                                    : null,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        VlIcon(
                                          widget.items[i].icon,
                                          size: scale.dockIconSize,
                                          color: i == activeIdx
                                              ? t.primary.ink
                                              : t.textSecondary,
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
                                                shape: const StadiumBorder(),
                                              ),
                                              child: Text(
                                                widget.items[i].badge!,
                                                style: TextStyle(
                                                  color: t.secondary.ink,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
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
                                        color: i == activeIdx
                                            ? t.primary.ink
                                            : t.textSecondary,
                                        fontSize: scale.dockLabelSize,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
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

    return Container(
      height: 26,
      color: t.bgStatusbar,
      padding: EdgeInsets.only(right: scale.panePad),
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
                    fontWeight: FontWeight.w800,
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

class VlTabs extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.dividerHairline)),
      ),
      child: Row(
        children: [
          for (final item in items)
            VlFocusable(
              onActivate: () => onChanged(item.id),
              builder: (context, focused) => GestureDetector(
                onTap: () => onChanged(item.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  foregroundDecoration: focused
                      ? BoxDecoration(
                          border: Border.all(color: t.primary.base, width: 2),
                        )
                      : null,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: item.id == activeValue
                            ? t.secondary.base
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VlIcon(
                        item.icon,
                        size: 13,
                        color: item.id == activeValue
                            ? t.secondary.text
                            : t.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: item.id == activeValue
                              ? t.textPrimary
                              : t.textSecondary,
                          fontSize: scale.fontMd,
                          fontWeight: item.id == activeValue
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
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
                          fontWeight: item.id == activeId
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (item.badge != null)
                      Text(
                        item.badge!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                          fontWeight: FontWeight.w700,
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
                    ? FontWeight.w800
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
                  fontWeight: FontWeight.w700,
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
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 6),
              Text(
                steps[i],
                style: TextStyle(
                  color: i <= current ? t.textPrimary : t.textMuted,
                  fontSize: scale.fontSm,
                  fontWeight: i == current ? FontWeight.w800 : FontWeight.w600,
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
