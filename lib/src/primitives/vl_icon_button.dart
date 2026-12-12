import 'dart:math' as math;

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
    this.circular = false,
    this.surface = VlIconButtonSurface.chip,
    this.disabled = false,
    this.tooltip,
    this.iconTurns = 0.0,
    this.hitPadding = EdgeInsets.zero,
    this.onPressed,
    this.onPressedWithOrigin,
    this.child,
  });

  final String? icon;
  final VlIconButtonSize size;
  final VlIconButtonTone tone;
  final bool active;
  final bool morphOnHover;
  final bool circular;
  final VlIconButtonSurface surface;
  final bool disabled;
  final String? tooltip;
  final double iconTurns;
  /// Optional transparent outer hit-target padding that expands hover, click,
  /// and elastic-press collision bounds (e.g. flush to a window edge) without
  /// changing the visual button box size or swell center.
  final EdgeInsetsGeometry hitPadding;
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
    final pressed = !_isDisabled && (_pressing || _elasticPressing);
    ({Color bg, Color fg}) base;
    if (widget.active || ((hovered || pressed) && widget.morphOnHover)) {
      base = switch (widget.tone) {
        VlIconButtonTone.primary => (bg: t.primary.base, fg: t.primary.ink),
        VlIconButtonTone.secondary =>
          (bg: t.secondary.base, fg: t.secondary.ink),
        VlIconButtonTone.danger => (bg: t.danger.base, fg: t.danger.ink),
        VlIconButtonTone.neutral => (bg: t.bgHover, fg: t.textPrimary),
      };
    } else if (hovered) {
      base = (bg: t.bgHover, fg: t.textPrimary);
    } else {
      final transparentBase = widget.morphOnHover ? _accentBg(t) : t.bgHover;
      base = (
        bg: widget.surface == VlIconButtonSurface.chip
            ? t.bgChip
            : transparentBase.withValues(alpha: 0),
        fg: pressed ? t.textPrimary : t.textSecondary,
      );
    }
    if (!pressed) return base;
    return (bg: vlPressBrighten(base.bg, tokens: t), fg: base.fg);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final s = _boxSize(scale);
    final colors = _colors(t);
    final isCircle =
        widget.circular ||
        (!_isDisabled &&
            (widget.active ||
                _pressing ||
                _elasticPressing ||
                (_hovering && widget.morphOnHover)));

    final pressed = !_isDisabled && (_pressing || _elasticPressing);
    final radius = isCircle ? s / 2.0 : 0.0;
    final resolvedHitPad = widget.hitPadding.resolve(Directionality.of(context));
    final hasHitPadding = resolvedHitPad != EdgeInsets.zero;
    final totalW = s + resolvedHitPad.horizontal;
    final totalH = s + resolvedHitPad.vertical;
    final Alignment transformAlignment = hasHitPadding
        ? Alignment(
            ((resolvedHitPad.left + s / 2.0) / totalW) * 2.0 - 1.0,
            ((resolvedHitPad.top + s / 2.0) / totalH) * 2.0 - 1.0,
          )
        : Alignment.center;

    Widget visual = AnimatedContainer(
      duration: pressed ? VlMotion.fast : VlMotion.morph,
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
            return AnimatedRotation(
              turns: widget.iconTurns,
              duration: VlMotion.medium,
              curve: VlMotion.decel,
              child: inner,
            );
          },
        ),
      ),
    );

    Widget content = GestureDetector(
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
              if (mounted && _pressing) setState(() => _pressing = false);
              final pos = _lastTapGlobalPosition;
              if (pos != null) widget.onPressedWithOrigin?.call(pos);
              widget.onPressed?.call();
            },
      child: hasHitPadding
          ? Padding(padding: resolvedHitPad, child: visual)
          : visual,
    );

    content = VlElasticPress(
      enabled: !_isDisabled,
      maxSwell: hasHitPadding
          ? (7.5 / math.max(38.0, s)).clamp(0.03, 0.18)
          : null,
      transformAlignment: transformAlignment,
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
