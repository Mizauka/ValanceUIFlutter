import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_scroll_area.dart' show VlScrollArea;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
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

