import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../forms/vl_input_and_textarea.dart';
import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlDialogTone { primary, secondary, danger }

Future<T?> showVlDialog<T>({
  required BuildContext context,
  required String title,
  String? description,
  VlDialogTone tone = VlDialogTone.primary,
  double maxWidth = 460,
  bool closeOnBackdrop = true,
  required Widget Function(BuildContext dialogContext) builder,
  Widget Function(BuildContext dialogContext)? footerBuilder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: closeOnBackdrop,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: VlMotion.medium,
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: VlMotion.decel);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Material(
          color: Colors.transparent,
          child: VlDialogCard(
            title: title,
            description: description,
            tone: tone,
            maxWidth: maxWidth,
            onClose: () => Navigator.of(ctx).pop(),
            footer: footerBuilder?.call(ctx),
            child: builder(ctx),
          ),
        ),
      ),
    ),
  );
}

class VlDialogCard extends StatelessWidget {
  const VlDialogCard({
    super.key,
    required this.title,
    this.description,
    this.tone = VlDialogTone.primary,
    this.maxWidth = 460,
    required this.onClose,
    this.footer,
    required this.child,
  });
  final String title;
  final String? description;
  final VlDialogTone tone;
  final double maxWidth;
  final VoidCallback onClose;
  final Widget? footer;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final barColor = switch (tone) {
      VlDialogTone.primary => t.primary.base,
      VlDialogTone.secondary => t.secondary.base,
      VlDialogTone.danger => t.danger.base,
    };
    final viewH = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: (viewH - 40).clamp(240, 860),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: t.bgBase,
          border: Border.all(color: t.dividerStrong, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3, color: barColor),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              decoration: BoxDecoration(
                color: t.bgSurface,
                border: Border(bottom: BorderSide(color: t.dividerHairline)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontLg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (description != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            description!,
                            style: TextStyle(
                              color: t.textSecondary,
                              fontSize: scale.fontSm,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  VlIconButton(
                    icon: 'close',
                    size: VlIconButtonSize.sm,
                    morphOnHover: true,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
            Flexible(
              child: Padding(padding: const EdgeInsets.all(16), child: child),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.bgSurface,
                  border: Border(top: BorderSide(color: t.dividerHairline)),
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

enum VlToastTone { info, success, warning, error }

class VlToastMessage {
  const VlToastMessage({required this.text, this.tone = VlToastTone.info});
  final String text;
  final VlToastTone tone;
}

class VlToastController extends ChangeNotifier {
  VlToastMessage? _current;
  Timer? _timer;
  VlToastMessage? get current => _current;
  void show(
    String text, {
    VlToastTone tone = VlToastTone.info,
    Duration duration = const Duration(milliseconds: 2400),
  }) {
    _timer?.cancel();
    _current = VlToastMessage(text: text, tone: tone);
    notifyListeners();
    _timer = Timer(duration, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (_current != null) {
      _current = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class VlToastOverlay extends StatelessWidget {
  const VlToastOverlay({
    super.key,
    required this.controller,
    this.bottomOffset = 38,
  });
  final VlToastController controller;
  final double bottomOffset;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final msg = controller.current;
        if (msg == null) return const SizedBox.shrink();
        final colors = switch (msg.tone) {
          VlToastTone.info => (bg: t.primary.base, fg: t.primary.ink),
          VlToastTone.success => (bg: t.secondary.base, fg: t.secondary.ink),
          VlToastTone.warning => (bg: t.warning.base, fg: t.warning.ink),
          VlToastTone.error => (bg: t.danger.base, fg: t.danger.ink),
        };
        return Positioned(
          left: 16,
          right: 16,
          bottom: bottomOffset,
          child: IgnorePointer(
            ignoring: false,
            child: Center(
              child: GestureDetector(
                onTap: controller.dismiss,
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: ShapeDecoration(
                    color: colors.bg,
                    shape: const StadiumBorder(),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colors.fg,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          msg.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.fg,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class VlTooltip extends StatelessWidget {
  const VlTooltip({super.key, required this.message, required this.child});
  final String message;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Tooltip(
      message: message,
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerStrong),
      ),
      textStyle: TextStyle(color: t.textPrimary, fontSize: 12),
      child: child,
    );
  }
}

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

class VlSheet extends StatelessWidget {
  const VlSheet({
    super.key,
    required this.open,
    required this.onClose,
    this.title = '',
    this.halfRatio = 0.56,
    this.fullRatio = 0.9,
    this.expandable = false,
    this.full = false,
    this.onToggleDetent,
    required this.child,
  });
  final bool open;
  final VoidCallback onClose;
  final String title;
  final double halfRatio;
  final double fullRatio;
  final bool expandable;
  final bool full;
  final VoidCallback? onToggleDetent;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!open) return const SizedBox.shrink();
    final t = context.vl;
    final scale = context.vlScale;
    final h = MediaQuery.sizeOf(context).height;
    final sheetH = h * (full ? fullRatio : halfRatio);
    return Positioned.fill(
      child: Stack(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Container(color: Colors.black.withValues(alpha: 0.34)),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: sheetH,
            child: AnimatedContainer(
              duration: VlMotion.medium,
              curve: VlMotion.decel,
              decoration: BoxDecoration(
                color: t.bgBase,
                border: Border(top: BorderSide(color: t.dividerStrong)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: t.bgSurface,
                      border: Border(
                        bottom: BorderSide(color: t.dividerHairline),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: scale.fontBase,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (expandable && onToggleDetent != null) ...[
                          VlButton(
                            size: VlButtonSize.xs,
                            variant: VlButtonVariant.neutral,
                            shape: VlButtonShape.pill,
                            onPressed: onToggleDetent,
                            child: Text(full ? '半屏' : '全高'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        VlIconButton(
                          icon: 'close',
                          size: VlIconButtonSize.sm,
                          onPressed: onClose,
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VlCommandItem {
  const VlCommandItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon = 'compass',
    required this.onTrigger,
  });
  final String id;
  final String title;
  final String? subtitle;
  final String icon;
  final VoidCallback onTrigger;
}

Future<void> showVlCommandPalette({
  required BuildContext context,
  required List<VlCommandItem> items,
  String placeholder = '搜索页面、组件、章节或正则模式…',
}) {
  return showVlDialog<void>(
    context: context,
    title: '快捷命令',
    maxWidth: 520,
    builder: (ctx) => _CommandPaletteBody(
      items: items,
      placeholder: placeholder,
      onDone: () => Navigator.of(ctx).pop(),
    ),
  );
}

class _CommandPaletteBody extends StatefulWidget {
  const _CommandPaletteBody({
    required this.items,
    required this.placeholder,
    required this.onDone,
  });
  final List<VlCommandItem> items;
  final String placeholder;
  final VoidCallback onDone;
  @override
  State<_CommandPaletteBody> createState() => _CommandPaletteBodyState();
}

class _CommandPaletteBodyState extends State<_CommandPaletteBody> {
  String _query = '';
  bool _useRegex = false;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    List<VlCommandItem> matches = widget.items;
    String? regexErr;
    if (_query.trim().isNotEmpty) {
      if (_useRegex) {
        try {
          final rx = RegExp(_query.trim(), caseSensitive: false);
          matches = widget.items
              .where(
                (i) =>
                    rx.hasMatch(i.title) ||
                    (i.subtitle != null && rx.hasMatch(i.subtitle!)),
              )
              .toList();
        } catch (e) {
          regexErr = '$e';
          matches = const [];
        }
      } else {
        final q = _query.trim().toLowerCase();
        matches = widget.items
            .where(
              (i) =>
                  i.title.toLowerCase().contains(q) ||
                  (i.subtitle?.toLowerCase().contains(q) ?? false),
            )
            .toList();
      }
    }
    return SizedBox(
      height: 320,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: VlInput(
                  prefixIcon: 'search',
                  placeholder: widget.placeholder,
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 8),
              VlButton(
                size: VlButtonSize.sm,
                variant: _useRegex
                    ? VlButtonVariant.primary
                    : VlButtonVariant.neutral,
                onPressed: () => setState(() => _useRegex = !_useRegex),
                child: const Text('.*'),
              ),
            ],
          ),
          if (regexErr != null) ...[
            const SizedBox(height: 6),
            Text(
              regexErr,
              style: TextStyle(color: t.danger.text, fontSize: scale.fontXs),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: matches.isEmpty
                ? Center(
                    child: Text(
                      '未找到匹配的命令或页面结果',
                      style: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.fontSm,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: matches.length,
                    separatorBuilder: (_, _) =>
                        Container(height: 1, color: t.dividerHairline),
                    itemBuilder: (_, idx) {
                      final it = matches[idx];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          widget.onDone();
                          it.onTrigger();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              VlIcon(it.icon, size: 14, color: t.primary.text),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  it.title,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: scale.fontMd,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (it.subtitle != null)
                                Text(
                                  it.subtitle!,
                                  style: TextStyle(
                                    color: t.textMuted,
                                    fontSize: scale.fontXs,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
