import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../icons/vl_icon.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_elastic_press.dart';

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
    this.iconTurns = 0.0,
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
  final double iconTurns;
  final VoidCallback? onPressed;
  final void Function(Offset globalPosition)? onPressedWithOrigin;
  final Widget? child;

  @override
  State<VlIconButton> createState() => _VlIconButtonState();
}

class _VlIconButtonState extends State<VlIconButton> {
  bool _hovering = false;
  bool _pressing = false;
  bool _elasticPressing = false;
  bool _focused = false;
  Offset? _lastTapGlobalPosition;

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
        (widget.active ||
            _pressing ||
            _elasticPressing ||
            (_hovering && widget.morphOnHover));

    final radius = isCircle ? s / 2.0 : 0.0;
    final bool isSolidAccent =
        widget.active || (!_isDisabled && _hovering && widget.morphOnHover);
    final Color rippleBase = isSolidAccent
        ? colors.fg
        : switch (widget.tone) {
            VlIconButtonTone.secondary => t.secondary.base,
            VlIconButtonTone.danger => t.danger.base,
            VlIconButtonTone.primary ||
            VlIconButtonTone.neutral => t.primary.base,
          };
    Widget content = AnimatedContainer(
      duration: VlMotion.morph,
      curve: VlMotion.standard,
      clipBehavior: Clip.antiAlias,
      width: s,
      height: s,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(radius),
        border: _focused && !_isDisabled
            ? Border.all(
                color: colors.bg == t.primary.base || colors.bg == t.secondary.base
                    ? t.primary.ink
                    : t.primary.base,
                width: 2,
              )
            : null,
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
          onTapDown: _isDisabled
              ? null
              : (d) {
                  _lastTapGlobalPosition = d.globalPosition;
                  setState(() => _pressing = true);
                },
          onTapCancel: () => setState(() => _pressing = false),
          onTap: _isDisabled
              ? null
              : () {
                  if (mounted && _pressing) setState(() => _pressing = false);
                  final pos = _lastTapGlobalPosition;
                  if (pos != null) widget.onPressedWithOrigin?.call(pos);
                  widget.onPressed?.call();
                },
          child: Center(
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: colors.fg),
              duration: VlMotion.morph,
              curve: VlMotion.standard,
              builder: (context, animatedFg, _) {
                final fg = animatedFg ?? colors.fg;
                final inner = widget.child != null
                    ? IconTheme.merge(
                        data: IconThemeData(color: fg, size: _iconSize()),
                        child: widget.child!,
                      )
                    : (widget.icon != null
                        ? VlIcon(widget.icon!, size: _iconSize(), color: fg)
                        : const SizedBox.shrink());
                if (widget.iconTurns == 0.0 && widget.child == null) {
                  return AnimatedRotation(
                    turns: widget.iconTurns,
                    duration: VlMotion.medium,
                    curve: VlMotion.decel,
                    child: inner,
                  );
                }
                return AnimatedRotation(
                  turns: widget.iconTurns,
                  duration: VlMotion.medium,
                  curve: VlMotion.decel,
                  child: inner,
                );
              },
            ),
          ),
        ),
      ),
    );

    content = VlElasticPress(
      enabled: !_isDisabled,
      onPressedChanged: (active) {
        if (mounted && _elasticPressing != active) {
          setState(() => _elasticPressing = active);
        }
      },
      child: content,
    );

    if (_isDisabled) {
      content = Opacity(opacity: 0.42, child: content);
    }

    final button = MouseRegion(
      cursor:
          _isDisabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) setState(() => _hovering = true);
      },
      onExit: (_) => setState(() {
        _hovering = false;
        _pressing = false;
      }),
      child: Semantics(
        button: true,
        enabled: !_isDisabled,
        label: widget.tooltip,
        child: content,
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
