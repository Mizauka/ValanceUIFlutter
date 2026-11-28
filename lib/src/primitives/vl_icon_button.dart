import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../icons/vl_icon.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlIconButtonSize { xs, sm, md, lg }

enum VlIconButtonTone { primary, secondary, danger, neutral }

enum VlIconButtonSurface { chip, transparent }

/// Compact square icon button that optionally morphs from square (0px) to circle on hover/active.
class VlIconButton extends StatefulWidget {
  const VlIconButton({
    super.key,
    this.icon,
    this.size = VlIconButtonSize.md,
    this.tone = VlIconButtonTone.primary,
    this.active = false,
    this.morphOnHover = false,
    this.surface = VlIconButtonSurface.chip,
    this.disabled = false,
    this.tooltip,
    this.onPressed,
    this.onPressedWithOrigin,
    this.child,
  });

  final String? icon;
  final VlIconButtonSize size;
  final VlIconButtonTone tone;
  final bool active;
  final bool morphOnHover;
  final VlIconButtonSurface surface;
  final bool disabled;
  final String? tooltip;
  final VoidCallback? onPressed;
  final void Function(Offset globalPosition)? onPressedWithOrigin;
  final Widget? child;

  @override
  State<VlIconButton> createState() => _VlIconButtonState();
}

class _VlIconButtonState extends State<VlIconButton> {
  bool _hovering = false;
  bool _pressing = false;
  bool _focused = false;

  bool get _isDisabled =>
      widget.disabled ||
      (widget.onPressed == null && widget.onPressedWithOrigin == null);

  double _boxSize(VlScaleMetrics scale) => switch (widget.size) {
        VlIconButtonSize.xs => 20.0,
        VlIconButtonSize.sm => 28.0,
        VlIconButtonSize.md => scale.rowHeight,
        VlIconButtonSize.lg => 36.0,
      };

  double _iconSize() => switch (widget.size) {
        VlIconButtonSize.xs => 10.0,
        VlIconButtonSize.sm => 13.0,
        VlIconButtonSize.md => 15.0,
        VlIconButtonSize.lg => 18.0,
      };

  Color _accentBg(VlThemeTokens t) => switch (widget.tone) {
        VlIconButtonTone.primary => t.primary.base,
        VlIconButtonTone.secondary => t.secondary.base,
        VlIconButtonTone.danger => t.danger.base,
        VlIconButtonTone.neutral => t.bgHover,
      };

  ({Color bg, Color fg}) _colors(VlThemeTokens t) {
    final hovered = !_isDisabled && _hovering;
    if (widget.active || (hovered && widget.morphOnHover)) {
      return switch (widget.tone) {
        VlIconButtonTone.primary => (bg: t.primary.base, fg: t.primary.ink),
        VlIconButtonTone.secondary =>
          (bg: t.secondary.base, fg: t.secondary.ink),
        VlIconButtonTone.danger => (bg: t.danger.base, fg: t.danger.ink),
        VlIconButtonTone.neutral => (bg: t.bgHover, fg: t.textPrimary),
      };
    }
    if (hovered) {
      return (bg: t.bgHover, fg: t.textPrimary);
    }
    final transparentBase = widget.morphOnHover ? _accentBg(t) : t.bgHover;
    return (
      bg: widget.surface == VlIconButtonSurface.chip
          ? t.bgChip
          : transparentBase.withValues(alpha: 0),
      fg: t.textSecondary,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final s = _boxSize(scale);
    final colors = _colors(t);
    final isCircle =
        !_isDisabled &&
        (widget.active || _pressing || (_hovering && widget.morphOnHover));

    Widget content = AnimatedContainer(
      duration: VlMotion.morph,
      curve: VlMotion.standard,
      width: s,
      height: s,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(isCircle ? s / 2.0 : 0.0),
        border: _focused && !_isDisabled
            ? Border.all(
                color: colors.bg == t.primary.base || colors.bg == t.secondary.base
                    ? t.primary.ink
                    : t.primary.base,
                width: 2,
              )
            : null,
      ),
      child: Center(
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: colors.fg),
          duration: VlMotion.morph,
          curve: VlMotion.standard,
          builder: (context, animatedFg, _) {
            final fg = animatedFg ?? colors.fg;
            return widget.child != null
                ? IconTheme.merge(
                    data: IconThemeData(color: fg, size: _iconSize()),
                    child: widget.child!,
                  )
                : (widget.icon != null
                    ? VlIcon(widget.icon!, size: _iconSize(), color: fg)
                    : const SizedBox.shrink());
          },
        ),
      ),
    );

    if (_isDisabled) {
      content = Opacity(opacity: 0.42, child: content);
    }

    final button = MouseRegion(
      cursor:
          _isDisabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() {
        _hovering = false;
        _pressing = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isDisabled ? null : (_) => setState(() => _pressing = true),
        onTapCancel: () => setState(() => _pressing = false),
        onTapUp: _isDisabled
            ? null
            : (details) {
                setState(() => _pressing = false);
                widget.onPressedWithOrigin?.call(details.globalPosition);
                widget.onPressed?.call();
              },
        child: Semantics(
          button: true,
          enabled: !_isDisabled,
          label: widget.tooltip,
          child: content,
        ),
      ),
    );

    return FocusableActionDetector(
      enabled: !_isDisabled,
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (!_isDisabled) widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: button,
    );
  }
}
