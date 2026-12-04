import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_elastic_press.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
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
  bool _elasticPressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final activePress = _pressing || _elasticPressing;
    final bg = widget.active
        ? (widget.secondary ? t.secondary.base : t.primary.base)
        : (_hover || activePress ? t.bgHover : t.bgChip);
    final fg = widget.active
        ? (widget.secondary ? t.secondary.ink : t.primary.ink)
        : (_hover || activePress ? t.textPrimary : t.textSecondary);
    final round = widget.active || activePress;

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
      child: VlElasticPress(
        enabled: widget.onTap != null,
        onPressedChanged: (active) {
          if (mounted && _elasticPressing != active) {
            setState(() => _elasticPressing = active);
          }
        },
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
      ),
    );
  }
}

