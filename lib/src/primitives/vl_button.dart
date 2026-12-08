import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_elastic_press.dart';

enum VlButtonVariant {
  primary,
  primarySoft,
  secondary,
  neutral,
  outline,
  ghost,
  danger,
}

enum VlButtonShape { morph, rect, pill, circle }

enum VlButtonSize { xs, sm, md, lg }

/// Flat-geometric Valance button built cleanly atop core pointer/focus semantics.
/// Supports `morph` (0px -> pill radius on hover/press/active), `rect`, `pill`, and `circle`.
class VlButton extends StatefulWidget {
  const VlButton({
    super.key,
    this.variant = VlButtonVariant.neutral,
    this.shape = VlButtonShape.morph,
    this.size = VlButtonSize.md,
    this.icon,
    this.iconRight,
    this.iconTurns = 0.0,
    this.iconRightTurns = 0.0,
    this.loading = false,
    this.disabled = false,
    this.block = false,
    this.active = false,
    this.tooltip,
    this.onPressed,
    this.onPressedWithOrigin,
    this.child,
  });

  final VlButtonVariant variant;
  final VlButtonShape shape;
  final VlButtonSize size;
  final String? icon;
  final String? iconRight;
  final double iconTurns;
  final double iconRightTurns;
  final bool loading;
  final bool disabled;
  final bool block;
  final bool active;
  final String? tooltip;
  final VoidCallback? onPressed;
  final void Function(Offset globalPosition)? onPressedWithOrigin;
  final Widget? child;

  @override
  State<VlButton> createState() => _VlButtonState();
}

class _VlButtonState extends State<VlButton> {
  bool _hovering = false;
  bool _pressing = false;
  bool _elasticPressing = false;
  bool _focused = false;
  Offset? _lastTapGlobalPosition;

  bool get _isDisabled =>
      widget.disabled ||
      widget.loading ||
      (widget.onPressed == null && widget.onPressedWithOrigin == null);

  double _height(VlScaleMetrics scale) => switch (widget.size) {
    VlButtonSize.xs => 22.0,
    VlButtonSize.sm => scale.isPhone ? 32.0 : 26.0,
    VlButtonSize.md => scale.rowHeight,
    VlButtonSize.lg => scale.isPhone ? 48.0 : 38.0,
  };

  double _hPad(VlScaleMetrics scale) => switch (widget.size) {
    VlButtonSize.xs => 9.0,
    VlButtonSize.sm => scale.isPhone ? 12.0 : 11.0,
    VlButtonSize.md => 14.0,
    VlButtonSize.lg => 18.0,
  };

  double _gap() => switch (widget.size) {
    VlButtonSize.xs => 4.0,
    VlButtonSize.sm => 5.0,
    VlButtonSize.md => 6.0,
    VlButtonSize.lg => 7.0,
  };

  double _iconSize(VlScaleMetrics scale) => switch (widget.size) {
    VlButtonSize.xs => 11.0,
    VlButtonSize.sm => scale.isPhone ? 13.0 : 12.0,
    VlButtonSize.md => 14.0,
    VlButtonSize.lg => 15.0,
  };

  double _fontSize(VlScaleMetrics scale) => switch (widget.size) {
    VlButtonSize.xs => scale.fontXs,
    VlButtonSize.sm => scale.isPhone ? 14.0 : scale.fontSm,
    VlButtonSize.md => scale.fontMd,
    VlButtonSize.lg => scale.fontBase,
  };

  ({Color bg, Color fg, Color? border}) _colors(VlThemeTokens t) {
    final hovered = !_isDisabled && _hovering;
    final pressed = !_isDisabled && (_pressing || _elasticPressing);
    final active = widget.active;

    ({Color bg, Color fg, Color? border}) base;
    switch (widget.variant) {
      case VlButtonVariant.primary:
        base = (
          bg: hovered ? t.primary.hover : t.primary.base,
          fg: t.primary.ink,
          border: null,
        );
      case VlButtonVariant.primarySoft:
        if (active || hovered) {
          base = (bg: t.primary.base, fg: t.primary.ink, border: null);
        } else {
          base = (bg: t.primary.soft, fg: t.primary.text, border: null);
        }
      case VlButtonVariant.secondary:
        if (active || hovered) {
          base = (bg: t.secondary.base, fg: t.secondary.ink, border: null);
        } else {
          base = (bg: t.secondary.soft, fg: t.secondary.text, border: null);
        }
      case VlButtonVariant.neutral:
        if (active) {
          base = (bg: t.primary.base, fg: t.primary.ink, border: null);
        } else {
          base = (
            bg: hovered ? t.bgHover : t.bgChip,
            fg: t.textPrimary,
            border: null,
          );
        }
      case VlButtonVariant.outline:
        if (active) {
          base = (
            bg: t.primary.soft,
            fg: t.primary.text,
            border: t.primary.base,
          );
        } else if (hovered) {
          base = (bg: t.bgHover, fg: t.primary.text, border: t.primary.base);
        } else {
          base = (
            bg: t.bgHover.withValues(alpha: 0),
            fg: pressed ? t.textPrimary : t.textPrimary,
            border: pressed ? t.primary.base : t.dividerStrong,
          );
        }
      case VlButtonVariant.ghost:
        if (active) {
          base = (bg: t.primary.soft, fg: t.primary.text, border: null);
        } else if (hovered) {
          base = (bg: t.bgHover, fg: t.textPrimary, border: null);
        } else {
          base = (
            bg: t.bgHover.withValues(alpha: 0),
            fg: pressed ? t.textPrimary : t.textSecondary,
            border: null,
          );
        }
      case VlButtonVariant.danger:
        if (active || hovered) {
          base = (bg: t.danger.base, fg: t.danger.ink, border: null);
        } else {
          base = (bg: t.danger.soft, fg: t.danger.text, border: null);
        }
    }

    if (!pressed) return base;
    return (
      bg: vlPressBrighten(base.bg, tokens: t),
      fg: base.fg,
      border: base.border,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = _height(scale);
    final colors = _colors(t);

    final bool round = switch (widget.shape) {
      VlButtonShape.rect => false,
      VlButtonShape.pill => true,
      VlButtonShape.circle => true,
      VlButtonShape.morph =>
        !_isDisabled &&
        (_hovering || _pressing || _elasticPressing || widget.active),
    };
    final radius = round ? h / 2.0 : 0.0;

    final row = Row(
      mainAxisSize: widget.block ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.loading) ...[
          VlIcon(
            'refresh',
            size: _iconSize(scale),
            color: colors.fg,
            spin: true,
          ),
          if (widget.child != null) SizedBox(width: _gap()),
        ] else if (widget.icon != null) ...[
          AnimatedRotation(
            turns: widget.iconTurns,
            duration: VlMotion.medium,
            curve: VlMotion.decel,
            child: VlIcon(
              widget.icon!,
              size: _iconSize(scale),
              color: colors.fg,
            ),
          ),
          if (widget.child != null) SizedBox(width: _gap()),
        ],
        if (widget.child != null)
          Flexible(
            fit: FlexFit.loose,
            child: DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.fg,
                fontSize: _fontSize(scale),
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
              child: widget.child!,
            ),
          ),
        if (widget.iconRight != null && !widget.loading) ...[
          if (widget.child != null) SizedBox(width: _gap()),
          AnimatedRotation(
            turns: widget.iconRightTurns,
            duration: VlMotion.medium,
            curve: VlMotion.decel,
            child: VlIcon(
              widget.iconRight!,
              size: _iconSize(scale),
              color: colors.fg,
            ),
          ),
        ],
      ],
    );

    final pressed = !_isDisabled && (_pressing || _elasticPressing);
    Widget btn = AnimatedContainer(
      duration: pressed ? VlMotion.fast : VlMotion.morph,
      curve: VlMotion.standard,
      clipBehavior: Clip.antiAlias,
      height: h,
      width: widget.shape == VlButtonShape.circle
          ? h
          : (widget.block ? double.infinity : null),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(radius),
        border: _focused && !_isDisabled
            ? Border.all(
                color: widget.variant == VlButtonVariant.primary
                    ? t.primary.ink
                    : t.primary.base,
                width: 2,
              )
            : colors.border != null
            ? Border.all(color: colors.border!, width: 1)
            : null,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
                final pos = _lastTapGlobalPosition;
                if (pos != null) widget.onPressedWithOrigin?.call(pos);
                widget.onPressed?.call();
                if (mounted && _pressing) setState(() => _pressing = false);
              },
        child: Padding(
          padding: widget.shape == VlButtonShape.circle
              ? EdgeInsets.zero
              : EdgeInsets.symmetric(horizontal: _hPad(scale)),
          child: Center(widthFactor: widget.block ? null : 1.0, child: row),
        ),
      ),
    );

    btn = VlElasticPress(
      enabled: !_isDisabled,
      onPressedChanged: (active) {
        if (mounted && _elasticPressing != active) {
          setState(() => _elasticPressing = active);
        }
      },
      child: btn,
    );

    if (_isDisabled) {
      btn = Opacity(opacity: 0.42, child: btn);
    }

    btn = MouseRegion(
      cursor: _isDisabled
          ? SystemMouseCursors.forbidden
          : SystemMouseCursors.click,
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
        child: btn,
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
      child: btn,
    );
  }
}
