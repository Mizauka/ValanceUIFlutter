import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../theme/valance_theme.dart';
class VlMenuAction {
  const VlMenuAction({
    required this.id,
    required this.label,
    this.icon,
    this.shortcut,
    this.danger = false,
    this.divider = false,
    this.disabled = false,
  });
  final String id;
  final String label;
  final String? icon;
  final String? shortcut;
  final bool danger;
  final bool divider;
  final bool disabled;
}

enum VlFlyoutAlign { left, right }

enum VlPopoverPlacement { bottomStart, bottomEnd, topStart, topEnd }

enum VlPopoverTrigger { click, hover }

enum VlPopconfirmTone { danger, warning, primary }

class VlDropdown extends StatefulWidget {
  const VlDropdown({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
    this.align = VlFlyoutAlign.left,
  });

  final List<VlMenuAction> items;
  final ValueChanged<String> onSelected;
  final Widget child;
  final VlFlyoutAlign align;

  @override
  State<VlDropdown> createState() => _VlDropdownState();
}

class _VlDropdownState extends State<VlDropdown> {
  final MenuController _menu = MenuController();

  @override
  void dispose() {
    _menu.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final right = widget.align == VlFlyoutAlign.right;
    return MenuAnchor(
      controller: _menu,
      alignmentOffset: Offset(right ? -184 : 0, 4),
      style: MenuStyle(
        alignment: right
            ? AlignmentDirectional.bottomEnd
            : AlignmentDirectional.bottomStart,
        backgroundColor: WidgetStatePropertyAll(t.bgElevated),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.dividerStrong),
          ),
        ),
      ),
      menuChildren: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 180),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in widget.items)
                  if (item.divider)
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      color: t.dividerHairline,
                    )
                  else
                    _FlyoutItem(
                      icon: item.icon,
                      label: item.label,
                      shortcut: item.shortcut,
                      danger: item.danger,
                      enabled: !item.disabled,
                      height: 32,
                      radius: 16,
                      fontSize: scale.fontMd,
                      onTap: () {
                        _menu.close();
                        widget.onSelected(item.id);
                      },
                    ),
              ],
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => _ClickRegion(
        onTap: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
        child: widget.child,
      ),
    );
  }
}

class VlPopover extends StatefulWidget {
  const VlPopover({
    super.key,
    this.title,
    required this.content,
    required this.child,
    this.placement = VlPopoverPlacement.bottomStart,
    this.trigger = VlPopoverTrigger.click,
    this.width = 260,
    this.closable = false,
  });

  final String? title;
  final Widget content;
  final Widget child;
  final VlPopoverPlacement placement;
  final VlPopoverTrigger trigger;
  final double width;
  final bool closable;

  @override
  State<VlPopover> createState() => _VlPopoverState();
}

class _VlPopoverState extends State<VlPopover> {
  final MenuController _menu = MenuController();
  Timer? _hoverTimer;

  bool get _above =>
      widget.placement == VlPopoverPlacement.topStart ||
      widget.placement == VlPopoverPlacement.topEnd;

  bool get _right =>
      widget.placement == VlPopoverPlacement.bottomEnd ||
      widget.placement == VlPopoverPlacement.topEnd;

  @override
  void dispose() {
    _hoverTimer?.cancel();
    _menu.close();
    super.dispose();
  }

  void _open() {
    _hoverTimer?.cancel();
    if (!_menu.isOpen) _menu.open();
  }

  void _close() {
    _hoverTimer?.cancel();
    if (_menu.isOpen) _menu.close();
  }

  void _scheduleClose() {
    if (widget.trigger != VlPopoverTrigger.hover) return;
    _hoverTimer?.cancel();
    _hoverTimer = Timer(const Duration(milliseconds: 140), _close);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final showHead =
        (widget.title != null && widget.title!.isNotEmpty) || widget.closable;
    return MenuAnchor(
      controller: _menu,
      alignmentOffset: Offset(0, _above ? -6 : 6),
      style: MenuStyle(
        alignment: _above
            ? (_right
                  ? AlignmentDirectional.topEnd
                  : AlignmentDirectional.topStart)
            : (_right
                  ? AlignmentDirectional.bottomEnd
                  : AlignmentDirectional.bottomStart),
        backgroundColor: WidgetStatePropertyAll(t.bgElevated),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.dividerStrong),
          ),
        ),
      ),
      menuChildren: [
        SizedBox(
          width: widget.width,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHead) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title ?? '',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontSm,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (widget.closable)
                        GestureDetector(
                          onTap: _close,
                          child: Container(
                            width: 20,
                            height: 20,
                            color: t.bgChip,
                            alignment: Alignment.center,
                            child: VlIcon(
                              'close',
                              size: 10,
                              color: t.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(height: 1, color: t.dividerHairline),
                  const SizedBox(height: 8),
                ],
                DefaultTextStyle.merge(
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontSm,
                    height: 1.55,
                  ),
                  child: widget.content,
                ),
              ],
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => MouseRegion(
        onEnter: (_) {
          if (widget.trigger == VlPopoverTrigger.hover) _open();
        },
        onExit: (_) => _scheduleClose(),
        child: _ClickRegion(
          onTap: () {
            if (widget.trigger != VlPopoverTrigger.click) return;
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class VlPopconfirm extends StatefulWidget {
  const VlPopconfirm({
    super.key,
    required this.title,
    this.description,
    this.confirmLabel = '确认',
    this.cancelLabel = '取消',
    this.tone = VlPopconfirmTone.danger,
    this.align = VlFlyoutAlign.left,
    required this.onConfirm,
    this.onCancel,
    required this.child,
  });

  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final VlPopconfirmTone tone;
  final VlFlyoutAlign align;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final Widget child;

  @override
  State<VlPopconfirm> createState() => _VlPopconfirmState();
}

class _VlPopconfirmState extends State<VlPopconfirm> {
  final MenuController _menu = MenuController();

  @override
  void dispose() {
    _menu.close();
    super.dispose();
  }

  Color _toneColor(VlThemeTokens t) => switch (widget.tone) {
    VlPopconfirmTone.warning => t.warning.base,
    VlPopconfirmTone.primary => t.primary.base,
    VlPopconfirmTone.danger => t.danger.base,
  };

  Color _toneText(VlThemeTokens t) => switch (widget.tone) {
    VlPopconfirmTone.warning => t.warning.text,
    VlPopconfirmTone.primary => t.primary.text,
    VlPopconfirmTone.danger => t.danger.text,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final right = widget.align == VlFlyoutAlign.right;
    return MenuAnchor(
      controller: _menu,
      alignmentOffset: const Offset(0, 6),
      style: MenuStyle(
        alignment: right
            ? AlignmentDirectional.bottomEnd
            : AlignmentDirectional.bottomStart,
        backgroundColor: WidgetStatePropertyAll(t.bgElevated),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
      ),
      menuChildren: [
        SizedBox(
          width: 248,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.bgElevated,
              border: Border(
                top: BorderSide(color: t.dividerStrong),
                right: BorderSide(color: t.dividerStrong),
                bottom: BorderSide(color: t.dividerStrong),
                left: BorderSide(color: _toneColor(t), width: 3),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: VlIcon('warning', size: 15, color: _toneText(t)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: scale.fontSm,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (widget.description != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.description!,
                              style: TextStyle(
                                color: t.textSecondary,
                                fontSize: scale.fontXs,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    VlButton(
                      size: VlButtonSize.xs,
                      variant: VlButtonVariant.neutral,
                      shape: VlButtonShape.morph,
                      onPressed: () {
                        _menu.close();
                        widget.onCancel?.call();
                      },
                      child: Text(widget.cancelLabel),
                    ),
                    const SizedBox(width: 6),
                    VlButton(
                      size: VlButtonSize.xs,
                      variant: widget.tone == VlPopconfirmTone.primary
                          ? VlButtonVariant.primary
                          : VlButtonVariant.danger,
                      shape: VlButtonShape.morph,
                      onPressed: () {
                        _menu.close();
                        widget.onConfirm();
                      },
                      child: Text(widget.confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => _ClickRegion(
        onTap: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
        child: widget.child,
      ),
    );
  }
}

class _ClickRegion extends StatefulWidget {
  const _ClickRegion({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_ClickRegion> createState() => _ClickRegionState();
}

class _ClickRegionState extends State<_ClickRegion> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _down = event.position,
      onPointerCancel: (_) => _down = null,
      onPointerUp: (event) {
        final start = _down;
        _down = null;
        if (start == null) return;
        if ((event.position - start).distance <= 8) widget.onTap();
      },
      child: widget.child,
    );
  }
}

class _FlyoutItem extends StatefulWidget {
  const _FlyoutItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.shortcut,
    this.danger = false,
    this.enabled = true,
    this.height = 32,
    this.radius = 16,
    this.fontSize = 12,
  });

  final String label;
  final VoidCallback onTap;
  final String? icon;
  final String? shortcut;
  final bool danger;
  final bool enabled;
  final double height;
  final double radius;
  final double fontSize;

  @override
  State<_FlyoutItem> createState() => _FlyoutItemState();
}

class _FlyoutItemState extends State<_FlyoutItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final tone = widget.danger ? t.danger : t.primary;
    final fg = !widget.enabled
        ? t.textMuted
        : widget.danger
        ? t.danger.text
        : t.textPrimary;
    return Opacity(
      opacity: widget.enabled ? 1 : 0.42,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: _hover && widget.enabled ? tone.soft : Colors.transparent,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: Row(
              children: [
                if (widget.icon != null) ...[
                  VlIcon(widget.icon!, size: 13, color: fg),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.shortcut != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    widget.shortcut!,
                    style: TextStyle(
                      color: t.textMuted,
                      fontSize: 10,
                      fontFamily: 'Consolas',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VlContextMenu extends StatelessWidget {
  const VlContextMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
  });
  final List<VlMenuAction> items;
  final ValueChanged<String> onSelected;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return GestureDetector(
      onSecondaryTapDown: (details) async {
        final selected = await showMenu<String>(
          context: context,
          position: RelativeRect.fromLTRB(
            details.globalPosition.dx,
            details.globalPosition.dy,
            details.globalPosition.dx,
            details.globalPosition.dy,
          ),
          elevation: 0,
          color: t.bgElevated,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.dividerStrong),
          ),
          items: [
            for (final it in items)
              PopupMenuItem<String>(
                value: it.id,
                height: scale.rowHeight,
                child: Row(
                  children: [
                    if (it.icon != null) ...[
                      VlIcon(
                        it.icon!,
                        size: 13,
                        color: it.danger ? t.danger.text : t.textSecondary,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      it.label,
                      style: TextStyle(
                        color: it.danger ? t.danger.text : t.textPrimary,
                        fontSize: scale.fontMd,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
        if (selected != null) onSelected(selected);
      },
      child: child,
    );
  }
}

