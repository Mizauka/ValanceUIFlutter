import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show Colors, InkRipple, InkWell, Material, MaterialType;

import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlRadioVariant { circle, card }

class VlRadioOption<T> {
  const VlRadioOption({
    required this.value,
    required this.label,
    this.description,
    this.disabled = false,
  });

  final T value;
  final String label;
  final String? description;
  final bool disabled;
}

class VlRadioGroup<T> extends StatelessWidget {
  const VlRadioGroup({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.direction = Axis.vertical,
    this.variant = VlRadioVariant.circle,
    this.tone = VlTone.primary,
    this.disabled = false,
  });

  final T value;
  final List<VlRadioOption<T>> options;
  final ValueChanged<T> onChanged;
  final Axis direction;
  final VlRadioVariant variant;
  final VlTone tone;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final accent = tone == VlTone.secondary ? t.secondary : t.primary;
    final isCard = variant == VlRadioVariant.card;

    final children = [
      for (var i = 0; i < options.length; i++) ...[
        if (i > 0)
          SizedBox(
            width: direction == Axis.horizontal ? (isCard ? 8 : 14) : 0,
            height: direction == Axis.vertical ? 8 : 0,
          ),
        () {
          final opt = options[i];
          final active = opt.value == value;
          final isDisabled = disabled || opt.disabled;

          final circle = AnimatedContainer(
            duration: VlMotion.fast,
            curve: VlMotion.standard,
            margin: isCard ? EdgeInsets.zero : const EdgeInsets.only(top: 1),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.bgElevated,
              border: Border.all(
                color: active ? accent.base : t.dividerStrong,
                width: 2,
              ),
            ),
            child: Center(
              child: AnimatedScale(
                scale: active ? 1.0 : 0.0,
                duration: VlMotion.normal,
                curve: VlMotion.expressive,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.base,
                  ),
                ),
              ),
            ),
          );

          final textCol = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                opt.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontMd,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (opt.description != null) ...[
                const SizedBox(height: 2),
                Text(
                  opt.description!,
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontXs,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          );

          Widget item;
          if (isCard) {
            item = AnimatedContainer(
              duration: VlMotion.fast,
              curve: VlMotion.decel,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: active ? accent.soft : t.bgElevated,
                border: Border.all(
                  color: active ? accent.base : t.dividerHairline,
                  width: 1,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  splashFactory: InkRipple.splashFactory,
                  splashColor: accent.base.withValues(alpha: 0.20),
                  highlightColor: accent.base.withValues(alpha: 0.08),
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: isDisabled ? null : () => onChanged(opt.value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        circle,
                        const SizedBox(width: 9),
                        Expanded(child: textCol),
                      ],
                    ),
                  ),
                ),
              ),
            );
          } else {
            item = GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isDisabled ? null : () => onChanged(opt.value),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  circle,
                  const SizedBox(width: 9),
                  Flexible(child: textCol),
                ],
              ),
            );
          }

          if (isDisabled) {
            item = Opacity(opacity: 0.45, child: item);
          }
          return item;
        }(),
      ],
    ];

    return direction == Axis.horizontal
        ? Wrap(spacing: isCard ? 8 : 14, runSpacing: 8, children: children)
        : Column(
            crossAxisAlignment: isCard
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          );
  }
}

