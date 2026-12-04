import 'package:flutter/widgets.dart';

import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlSwitchSize { sm, md }

class VlSwitch extends StatefulWidget {
  const VlSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.tone = VlTone.primary,
    this.size,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final VlTone tone;

  /// Explicit size override. When omitted, resolves to [VlSwitchSize.md] on
  /// phone/mobile layouts (`vlScale.isPhone`) and [VlSwitchSize.sm] on
  /// desktop/tablet layouts.
  final VlSwitchSize? size;
  final bool disabled;

  @override
  State<VlSwitch> createState() => _VlSwitchState();
}

class _VlSwitchState extends State<VlSwitch> {
  double? _dragRatio;
  bool _pressed = false;
  bool _hovering = false;

  VlSwitchSize _resolveSize(BuildContext context) {
    if (widget.size != null) return widget.size!;
    return context.vlScale.isPhone ? VlSwitchSize.md : VlSwitchSize.sm;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final resolvedSize = _resolveSize(context);
    final w = resolvedSize == VlSwitchSize.sm ? 40.0 : 56.0;
    final h = resolvedSize == VlSwitchSize.sm ? 24.0 : 32.0;
    final thumb = resolvedSize == VlSwitchSize.sm ? 16.0 : 24.0;
    final maxTravel = resolvedSize == VlSwitchSize.sm ? 16.0 : 24.0;
    final accent = widget.tone == VlTone.secondary ? t.secondary : t.primary;
    final target = _dragRatio ?? (widget.value ? 1.0 : 0.0);
    final settleDuration = _dragRatio != null ? Duration.zero : VlMotion.normal;

    final track = VlGestureIgnoreZone(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.disabled
              ? null
              : (_) => setState(() => _pressed = true),
          onTapUp: widget.disabled
              ? null
              : (_) => setState(() => _pressed = false),
          onTapCancel: widget.disabled
              ? null
              : () => setState(() => _pressed = false),
          onLongPressStart: widget.disabled
              ? null
              : (_) => setState(() => _pressed = true),
          onLongPressEnd: widget.disabled
              ? null
              : (_) => setState(() => _pressed = false),
          onTap: widget.disabled ? null : () => widget.onChanged(!widget.value),
          onHorizontalDragStart: widget.disabled
              ? null
              : (_) => setState(() {
                  _dragRatio = widget.value ? 1.0 : 0.0;
                  _pressed = true;
                }),
          onHorizontalDragUpdate: widget.disabled
              ? null
              : (d) => setState(() {
                  final cur = _dragRatio ?? (widget.value ? 1.0 : 0.0);
                  _dragRatio = (cur + d.delta.dx / maxTravel).clamp(0.0, 1.0);
                }),
          onHorizontalDragEnd: widget.disabled
              ? null
              : (d) {
                  final next =
                      d.primaryVelocity != null && d.primaryVelocity!.abs() > 80
                      ? d.primaryVelocity! > 0
                      : (_dragRatio ?? (widget.value ? 1.0 : 0.0)) >= 0.5;
                  setState(() {
                    _dragRatio = null;
                    _pressed = false;
                  });
                  if (next != widget.value) widget.onChanged(next);
                },
          onHorizontalDragCancel: widget.disabled
              ? null
              : () => setState(() {
                  _dragRatio = null;
                  _pressed = false;
                }),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: target, end: target),
            duration: settleDuration,
            curve: VlMotion.standard,
            builder: (context, value, _) {
              final fill = Color.lerp(t.bgChip, accent.base, value)!;
              final borderColor = Color.lerp(
                t.dividerStrong,
                accent.base,
                value,
              )!;
              final thumbColor = Color.lerp(t.textMuted, accent.ink, value)!;
              final thumbSize = thumb - 4.0 + 4.0 * value;
              final left = 5.0 + value * (w - 9.0 - thumb);
              return SizedBox(
                width: w,
                height: h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(h / 2),
                          border: Border.all(
                            color: borderColor,
                            width: 1.0 + 2.0 * value,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: left,
                      top: (h - thumbSize) / 2,
                      width: thumbSize,
                      height: thumbSize,
                      child: AnimatedScale(
                        scale: _pressed ? 1.25 : (_hovering ? 1.1 : 1.0),
                        duration: VlMotion.fast,
                        curve: VlMotion.decel,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: thumbColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    Widget row;
    if (widget.label != null || widget.description != null) {
      final textCol = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null)
            Text(
              widget.label!,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontMd,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (widget.description != null) ...[
            const SizedBox(height: 2),
            Text(
              widget.description!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                height: 1.4,
              ),
            ),
          ],
        ],
      );
      row = LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedW = constraints.hasBoundedWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.disabled
                ? null
                : () => widget.onChanged(!widget.value),
            child: Row(
              mainAxisSize: hasBoundedW ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: hasBoundedW
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                if (hasBoundedW)
                  Expanded(child: textCol)
                else
                  Flexible(fit: FlexFit.loose, child: textCol),
                const SizedBox(width: 12),
                track,
              ],
            ),
          );
        },
      );
    } else {
      row = track;
    }

    return Opacity(opacity: widget.disabled ? 0.45 : 1.0, child: row);
  }
}

