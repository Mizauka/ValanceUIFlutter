import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show PredictiveBackEvent, SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../forms/vl_input_and_textarea.dart';
import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

enum VlDialogTone { primary, secondary, danger }

Widget vlDialogTransitionBuilder(
  BuildContext ctx,
  Animation<double> anim,
  Animation<double> secondaryAnim,
  Widget child,
) {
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
}

Future<T?> showVlDialog<T>({
  required BuildContext context,
  required String title,
  String? description,
  VlDialogTone tone = VlDialogTone.primary,
  double maxWidth = 460,
  bool closeOnBackdrop = true,
  bool showCloseButton = true,
  required Widget Function(BuildContext dialogContext) builder,
  Widget Function(BuildContext dialogContext)? footerBuilder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: closeOnBackdrop,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: VlMotion.medium,
    transitionBuilder: vlDialogTransitionBuilder,
    pageBuilder: (ctx, _, _) {
      final viewInsets = MediaQuery.viewInsetsOf(ctx);
      return VlPredictiveDialogHost(
        enabled: closeOnBackdrop,
        child: PopScope(
          canPop: closeOnBackdrop && viewInsets.bottom <= 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (MediaQuery.viewInsetsOf(ctx).bottom > 0) {
              FocusManager.instance.primaryFocus?.unfocus();
              unawaited(
                SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
              );
            }
          },
          child: Center(
            child: Padding(
              padding: viewInsets + const EdgeInsets.all(16),
              child: Material(
                color: Colors.transparent,
                child: RepaintBoundary(
                  child: VlDialogCard(
                    title: title,
                    description: description,
                    tone: tone,
                    maxWidth: maxWidth,
                    showCloseButton: showCloseButton,
                    onClose: () => Navigator.of(ctx).pop(),
                    footer: footerBuilder?.call(ctx),
                    child: builder(ctx),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Gives [showVlDialog] the same follow-the-finger predictive-back behavior as
/// the mobile sheets. The dialog card tracks the system gesture directly and
/// the route is only popped after a successful commit.
class VlPredictiveDialogHost extends StatefulWidget {
  const VlPredictiveDialogHost({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<VlPredictiveDialogHost> createState() => VlPredictiveDialogHostState();
}

class VlPredictiveDialogHostState extends State<VlPredictiveDialogHost>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);
  late final AnimationController _cancel;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cancel =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 200),
        )..addListener(() {
          if (!_active) _progress.value = _cancel.value;
        });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (!widget.enabled || backEvent.isButtonEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return false;
    _cancel.stop();
    _active = true;
    _progress.value = backEvent.progress;
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_active) return;
    _progress.value = backEvent.progress;
  }

  @override
  void handleCommitBackGesture() {
    if (!_active) return;
    _active = false;
    _cancel.stop();
    _progress.value = 1.0;
    Navigator.of(context).pop();
  }

  @override
  void handleCancelBackGesture() {
    if (!_active) return;
    _active = false;
    final from = _progress.value;
    if (from <= 0.001) {
      _progress.value = 0.0;
      return;
    }
    _cancel
      ..value = from
      ..animateBack(
        0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      child: widget.child,
      builder: (context, value, child) {
        final p = value.clamp(0.0, 1.0);
        final safeChild =
            Theme.of(context).platform == TargetPlatform.iOS && child != null
            ? SafeArea(child: child)
            : child;
        return Opacity(
          opacity: (1.0 - 0.18 * p).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 18 * p),
            child: Transform.scale(scale: 1.0 - 0.04 * p, child: safeChild),
          ),
        );
      },
    );
  }
}

class VlDialogCard extends StatelessWidget {
  const VlDialogCard({
    super.key,
    required this.title,
    this.description,
    this.tone = VlDialogTone.primary,
    this.maxWidth = 460,
    this.showCloseButton = true,
    required this.onClose,
    this.footer,
    required this.child,
  });
  final String title;
  final String? description;
  final VlDialogTone tone;
  final double maxWidth;
  final bool showCloseButton;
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
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final safeInsets = MediaQuery.paddingOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: (viewH - viewInsets.vertical - safeInsets.vertical - 40)
            .clamp(180, 860),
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
                  if (showCloseButton) ...[
                    const SizedBox(width: 8),
                    VlIconButton(
                      icon: 'close',
                      size: VlIconButtonSize.sm,
                      morphOnHover: true,
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        unawaited(
                          SystemChannels.textInput.invokeMethod<void>(
                            'TextInput.hide',
                          ),
                        );
                        onClose();
                      },
                    ),
                  ],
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

class VlToastOverlay extends StatefulWidget {
  const VlToastOverlay({
    super.key,
    required this.controller,
    this.bottomOffset = 38,
  });

  final VlToastController controller;
  final double bottomOffset;

  @override
  State<VlToastOverlay> createState() => _VlToastOverlayState();
}

class _VlToastOverlayState extends State<VlToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  VlToastMessage? _displayed;

  @override
  void initState() {
    super.initState();
    _displayed = widget.controller.current;
    _anim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
          reverseDuration: const Duration(milliseconds: 180),
          value: _displayed != null ? 1.0 : 0.0,
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && _displayed != null) {
            setState(() => _displayed = null);
          }
        });
    widget.controller.addListener(_onToastChanged);
  }

  @override
  void didUpdateWidget(covariant VlToastOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onToastChanged);
      widget.controller.addListener(_onToastChanged);
      _onToastChanged();
    }
  }

  void _onToastChanged() {
    final next = widget.controller.current;
    if (next != null) {
      if (!identical(next, _displayed)) {
        setState(() => _displayed = next);
      }
      _anim.forward();
    } else if (_displayed != null) {
      _anim.reverse();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onToastChanged);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final msg = _displayed;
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
      bottom: widget.bottomOffset,
      child: IgnorePointer(
        ignoring: widget.controller.current == null,
        child: Center(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, child) {
              final curved = VlMotion.decel.transform(_anim.value);
              return Opacity(
                opacity: curved.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, (1.0 - curved) * 8.0),
                  child: child,
                ),
              );
            },
            child: GestureDetector(
              onTap: widget.controller.dismiss,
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
      ),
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

class VlSheet extends StatefulWidget {
  const VlSheet({
    super.key,
    required this.open,
    required this.onClose,
    this.onClosed,
    this.title = '',
    this.halfRatio = 0.56,
    this.fullRatio = 0.9,
    this.expandable = false,
    this.full = false,
    this.onToggleDetent,
    this.backProgress,
    required this.child,
  });

  final bool open;
  final VoidCallback onClose;
  final VoidCallback? onClosed;
  final String title;
  final double halfRatio;
  final double fullRatio;
  final bool expandable;
  final bool full;
  final VoidCallback? onToggleDetent;

  /// Android predictive-back gesture progress (0..1). Seeks the normal sheet
  /// close track so the sheet follows the finger directly.
  final ValueListenable<double>? backProgress;
  final Widget child;

  @override
  State<VlSheet> createState() => _VlSheetState();
}

enum _SheetPosTarget { closed, half, full, customY }

class _VlSheetState extends State<VlSheet> with TickerProviderStateMixin {
  final ValueNotifier<double> _y = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _handleHover = ValueNotifier<bool>(false);
  late final Ticker _ticker;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _mountedSheet = false;
  late String _cachedTitle;
  late Widget _cachedChild;

  double _lastFullH = 600;
  double _lastHalfH = 340;
  bool _hasYInit = false;

  bool _closing = false;
  bool _dragging = false;
  double _dragStartGlobalY = 0;
  double _dragStartY = 0;
  double _dragY = 0;

  // Predictive back seeks the exact same _y track used by the normal
  // open/close spring, instead of layering an unrelated transform on top.
  bool _backDriving = false;
  double? _backBaseY;

  _SheetPosTarget _restingTarget(bool full) =>
      full ? _SheetPosTarget.full : _SheetPosTarget.half;

  double _resolveTargetY(
    _SheetPosTarget target,
    double fullH,
    double halfH,
    double customY,
  ) => switch (target) {
    _SheetPosTarget.closed => fullH,
    _SheetPosTarget.half => math.max(0.0, fullH - halfH),
    _SheetPosTarget.full => 0.0,
    _SheetPosTarget.customY => customY,
  };

  @override
  void initState() {
    super.initState();
    _mountedSheet = widget.open;
    _cachedTitle = widget.title;
    _cachedChild = widget.child;
    _ticker = createTicker(_onTick);
    widget.backProgress?.addListener(_onBackProgress);
  }

  void _onBackProgress() {
    final progress = (widget.backProgress?.value ?? 0.0).clamp(0.0, 1.0);
    if (!widget.open) {
      _backDriving = false;
      _backBaseY = null;
      return;
    }
    if (progress <= 0.0001) {
      if (_backDriving) {
        final base = _backBaseY;
        if (base != null) _y.value = base;
        _backDriving = false;
        _backBaseY = null;
      }
      return;
    }
    if (_dragging) return;
    if (!_backDriving) {
      _backDriving = true;
      _backBaseY = _y.value;
      _stopSpring();
    }
    final base = _backBaseY ?? _y.value;
    final target = _lastFullH;
    _y.value = (base + (target - base) * progress).clamp(0.0, target);
  }

  void _stopSpring() {
    _spring = null;
    if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  void _settleY(
    double targetY, {
    required _SheetPosTarget targetState,
    double? velocity,
    required bool closing,
    required bool overshoots,
  }) {
    _closing = closing;
    final fromY = _y.value;
    final currentVel = (_spring != null && _ticker.isActive)
        ? _spring!.dx(_now - _start)
        : 0.0;
    final initVel = velocity ?? currentVel;
    final distance = targetY - fromY;
    if (distance.abs() < vlSheetSettleTolerance.distance &&
        initVel.abs() < vlSheetSettleTolerance.velocity) {
      _stopSpring();
      _y.value = targetY;
      _onSettled();
      return;
    }
    final launch = vlLaunchSheetSpring(
      distance,
      initVel,
      overshoots: overshoots,
    );
    _spring = VlSheetSpring(
      from: fromY,
      to: targetY,
      velocity: launch.velocity,
      ratio: launch.ratio,
    );
    if (_ticker.isActive) {
      _start = _now;
      _firstTick = false;
      return;
    }
    _now = 0.0;
    _start = 0.0;
    _firstTick = true;
    _ticker.start();
  }

  void _onSettled() {
    if (_closing && !widget.open) {
      _closing = false;
      _hasYInit = false;
      if (mounted) {
        setState(() => _mountedSheet = false);
      }
      widget.onClosed?.call();
    }
  }

  void _onTick(Duration elapsed) {
    final spring = _spring;
    if (spring == null) {
      _ticker.stop();
      return;
    }
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_firstTick) {
      _firstTick = false;
      _start = _now <= 0 ? -1 / 60 : _now - 1 / 60;
    }
    final t = _now - _start;
    if (spring.isDone(t)) {
      _y.value = spring.to;
      _stopSpring();
      _onSettled();
    } else {
      _y.value = spring.x(t);
    }
  }

  @override
  void didUpdateWidget(covariant VlSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backProgress != widget.backProgress) {
      oldWidget.backProgress?.removeListener(_onBackProgress);
      widget.backProgress?.addListener(_onBackProgress);
    }
    if (widget.open) {
      _cachedTitle = widget.title;
      _cachedChild = widget.child;
      final rest = _restingTarget(widget.expandable && widget.full);
      final targetY = _resolveTargetY(rest, _lastFullH, _lastHalfH, 0.0);
      if (!oldWidget.open) {
        final wasHidden = !_mountedSheet;
        _mountedSheet = true;
        _hasYInit = true;
        if (wasHidden) {
          _y.value = _lastFullH;
        }
        _settleY(targetY, targetState: rest, closing: false, overshoots: false);
      } else if (oldWidget.full != widget.full && !_dragging) {
        _settleY(targetY, targetState: rest, closing: false, overshoots: true);
      }
    } else if (oldWidget.open && !widget.open) {
      _dragging = false;
      _backDriving = false;
      _backBaseY = null;
      _dismissKeyboard();
      _settleY(
        _lastFullH,
        targetState: _SheetPosTarget.closed,
        closing: true,
        overshoots: false,
      );
    }
  }

  @override
  void dispose() {
    widget.backProgress?.removeListener(_onBackProgress);
    _ticker.dispose();
    _y.dispose();
    _handleHover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedSheet && !widget.open) {
      return const SizedBox.shrink();
    }
    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final imeBottom = media.viewInsets.bottom;
    final safeTop = media.viewPadding.top;
    final safeBottom = math.max(
      media.padding.bottom,
      math.min(media.viewPadding.bottom, media.padding.bottom + imeBottom),
    );

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          final maxSheetH = math.max(240.0, h - safeTop - 12.0);
          final baseHalfH = (h * widget.halfRatio).roundToDouble();
          final baseFullH = math
              .max(baseHalfH + 80.0, (h * widget.fullRatio).roundToDouble())
              .clamp(baseHalfH, maxSheetH)
              .toDouble();
          final fullH = imeBottom > 0
              ? math.max(baseFullH, maxSheetH)
              : baseFullH;
          final halfCap = math.min(
            fullH,
            math.max(baseHalfH, maxSheetH - 36.0),
          );
          final halfH = imeBottom > 0
              ? (baseHalfH + imeBottom).clamp(baseHalfH, halfCap).toDouble()
              : baseHalfH;
          final halfOffY = math.max(0.0, fullH - halfH);
          _lastFullH = fullH;
          _lastHalfH = halfH;

          if (!_hasYInit) {
            _hasYInit = true;
            if (widget.open) {
              _y.value = fullH;
              final rest = _restingTarget(widget.expandable && widget.full);
              final targetY = _resolveTargetY(rest, fullH, halfH, 0.0);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && widget.open && !_dragging) {
                  _settleY(
                    targetY,
                    targetState: rest,
                    closing: false,
                    overshoots: false,
                  );
                }
              });
            } else {
              _y.value = fullH;
            }
          } else if (widget.open && !_closing && !_dragging) {
            final rest = _restingTarget(widget.expandable && widget.full);
            final targetY = _resolveTargetY(rest, fullH, halfH, _y.value);
            if (_spring == null) {
              if ((_y.value - targetY).abs() > 0.5) {
                _y.value = targetY;
              }
            } else if ((_spring!.to - targetY).abs() > 0.5) {
              _settleY(
                targetY,
                targetState: rest,
                closing: false,
                overshoots: false,
              );
            }
          }

          final sheetContent = RepaintBoundary(
            child: Container(
              height: fullH,
              decoration: BoxDecoration(
                color: t.bgBase,
                border: Border(
                  top: BorderSide(color: t.primary.base, width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MouseRegion(
                    cursor: _dragging
                        ? SystemMouseCursors.grabbing
                        : SystemMouseCursors.grab,
                    onEnter: (_) => _handleHover.value = true,
                    onExit: (_) => _handleHover.value = false,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (d) {
                        _stopSpring();
                        _dragging = true;
                        _dragStartGlobalY = d.globalPosition.dy;
                        _dragStartY = _y.value;
                        _dragY = _y.value;
                        setState(() {});
                      },
                      onVerticalDragUpdate: (d) {
                        final rawY =
                            _dragStartY +
                            (d.globalPosition.dy - _dragStartGlobalY);
                        final nextY = rawY < 0
                            ? -vlRubberBand(-rawY, 32.0)
                            : rawY.clamp(0.0, fullH);
                        _dragY = nextY;
                        _y.value = nextY;
                      },
                      onVerticalDragEnd: (d) {
                        final curY = _dragY;
                        final vy = d.primaryVelocity ?? 0.0;
                        final projectedY = curY + vy * vlSheetProjectionTime;
                        final pastHalf = math.max(0.0, projectedY - halfOffY);
                        _dragging = false;

                        if (widget.expandable) {
                          if (pastHalf > math.min(130.0, halfH * 0.24) ||
                              (vy > 480 && curY > halfOffY - 12)) {
                            _settleY(
                              fullH,
                              targetState: _SheetPosTarget.closed,
                              velocity: vy,
                              closing: true,
                              overshoots: false,
                            );
                            _dismissKeyboard();
                            widget.onClose();
                            return;
                          }
                          final bool wantFull;
                          if (vy < -320) {
                            wantFull = true;
                          } else if (vy > 320) {
                            wantFull = false;
                          } else {
                            wantFull = projectedY <= halfOffY / 2.0;
                          }
                          final target = _restingTarget(wantFull);
                          _settleY(
                            _resolveTargetY(target, fullH, halfH, curY),
                            targetState: target,
                            velocity: vy,
                            closing: false,
                            overshoots: true,
                          );
                          if (wantFull != widget.full &&
                              widget.onToggleDetent != null) {
                            widget.onToggleDetent!();
                          } else {
                            setState(() {});
                          }
                        } else {
                          if (vy > 420 ||
                              projectedY > math.min(160.0, fullH * 0.26)) {
                            _settleY(
                              fullH,
                              targetState: _SheetPosTarget.closed,
                              velocity: vy,
                              closing: true,
                              overshoots: false,
                            );
                            _dismissKeyboard();
                            widget.onClose();
                          } else {
                            _settleY(
                              0.0,
                              targetState: _SheetPosTarget.full,
                              velocity: vy,
                              closing: false,
                              overshoots: true,
                            );
                            setState(() {});
                          }
                        }
                      },
                      onVerticalDragCancel: () {
                        _dragging = false;
                        final rest = _restingTarget(
                          widget.expandable && widget.full,
                        );
                        _settleY(
                          _resolveTargetY(rest, fullH, halfH, _dragY),
                          targetState: rest,
                          closing: false,
                          overshoots: false,
                        );
                        setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                        decoration: BoxDecoration(
                          color: t.bgSurface,
                          border: Border(
                            bottom: BorderSide(color: t.dividerHairline),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _handleHover,
                                  builder: (context, hovered, _) =>
                                      AnimatedContainer(
                                        duration: VlMotion.normal,
                                        curve: VlMotion.decel,
                                        width: (_dragging || hovered) ? 72 : 48,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: (_dragging || hovered)
                                              ? t.primary.base
                                              : t.sashHandle,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 5,
                                  height: 16,
                                  color: t.primary.base,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _cachedTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: t.textPrimary,
                                      fontSize: scale.fontLg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Builder(
                                  builder: (context) {
                                    final canExpand =
                                        widget.expandable &&
                                        widget.onToggleDetent != null;
                                    final isFull = canExpand && widget.full;
                                    final pillIcon = canExpand
                                        ? (isFull ? 'chevron-down' : 'expand')
                                        : 'close';
                                    return MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          if (canExpand && !isFull) {
                                            widget.onToggleDetent!();
                                          } else {
                                            _dismissKeyboard();
                                            widget.onClose();
                                          }
                                        },
                                        child: AnimatedContainer(
                                          key: const ValueKey(
                                            'vl-sheet-detent-btn',
                                          ),
                                          duration: VlMotion.normal,
                                          curve: VlMotion.decel,
                                          height: 26,
                                          width: 34,
                                          decoration: ShapeDecoration(
                                            color: isFull
                                                ? t.primary.base
                                                : t.bgElevated,
                                            shape: const StadiumBorder(),
                                          ),
                                          alignment: Alignment.center,
                                          child: VlIcon(
                                            pillIcon,
                                            size: 13,
                                            color: isFull
                                                ? t.primary.ink
                                                : t.textPrimary,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ExcludeFocus(
                      excluding: !widget.open,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: math.min(
                            math.max(safeBottom, imeBottom),
                            math.max(0.0, fullH - 120.0),
                          ),
                        ),
                        child: MediaQuery.removeViewInsets(
                          context: context,
                          removeBottom: true,
                          child: _cachedChild,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

          return VlGestureIgnoreZone(
            child: IgnorePointer(
              ignoring: !widget.open,
              child: AnimatedBuilder(
                animation: _y,
                builder: (context, child) {
                  final curY = _dragging ? _dragY : _y.value;
                  final progress = (1.0 - (curY / math.max(1.0, fullH))).clamp(
                    0.0,
                    1.0,
                  );
                  final downPastHalf = math.max(0.0, curY - halfOffY);
                  final dragFade = _dragging && downPastHalf > 0
                      ? (1.0 - downPastHalf / math.max(1.0, halfH)).clamp(
                          0.05,
                          1.0,
                        )
                      : 1.0;
                  final backdropAlpha = (0.36 * progress * dragFade).clamp(
                    0.0,
                    0.36,
                  );

                  final double boxH;
                  final double translateY;
                  if (widget.expandable) {
                    if (curY <= halfOffY) {
                      boxH = (fullH - curY).clamp(0.0, fullH + 40.0);
                      translateY = 0.0;
                    } else {
                      boxH = halfH;
                      translateY = curY - halfOffY;
                    }
                  } else {
                    boxH = fullH;
                    translateY = curY;
                  }

                  return Stack(
                    children: [
                      GestureDetector(
                        onTap: () {
                          _dismissKeyboard();
                          widget.onClose();
                        },
                        child: Container(
                          color: Colors.black.withValues(alpha: backdropAlpha),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: boxH,
                        child: Transform.translate(
                          offset: Offset(0, translateY),
                          child: child,
                        ),
                      ),
                    ],
                  );
                },
                child: sheetContent,
              ),
            ),
          );
        },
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
