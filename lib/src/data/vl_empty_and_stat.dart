import 'package:flutter/widgets.dart';
import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../primitives/vl_primitives.dart';
import '../primitives/vl_shape.dart';
import '../theme/m3_shapes.dart';
import '../theme/valance_theme.dart';

class VlEmptyState extends StatelessWidget {
  const VlEmptyState({
    super.key,
    required this.title,
    this.description,
    this.ctaLabel,
    this.ctaIcon,
    this.compact = false,
    this.shape = M3ShapeName.clover4,
    this.morphShapes = const [
      M3ShapeName.clover4,
      M3ShapeName.cookie7,
      M3ShapeName.flower,
      M3ShapeName.puffy,
    ],
    this.icon = 'sparkles',
    this.tone = VlTone.primary,
    this.onAction,
    this.action,
  });

  final String title;
  final String? description;
  final String? ctaLabel;
  final String? ctaIcon;
  final bool compact;
  final M3ShapeName shape;
  final List<M3ShapeName> morphShapes;
  final String icon;
  final VlTone tone;
  final VoidCallback? onAction;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final innerShape = morphShapes.length > 1 ? morphShapes[1] : M3ShapeName.cookie7;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 22,
        vertical: compact ? 12 : 36,
      ),
      child: Center(
        heightFactor: compact ? 1.0 : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VlShape(
              shape: shape,
              hoverShape: M3ShapeName.sunny,
              autoMorph: morphShapes.length >= 2 ? morphShapes : null,
              cycleInterval: const Duration(milliseconds: 2400),
              morphDuration: const Duration(milliseconds: 720),
              tone: tone,
              variant: VlShapeVariant.soft,
              size: compact ? 48 : 68,
              interactive: true,
              // The Vue cascade paints nested descendant paths with the
              // outer soft tone, so the inner mark reads as a same-tone glyph
              // plate with a white icon. Reproduce that visible result.
              child: VlShape(
                shape: innerShape,
                autoMorph: morphShapes.length >= 2
                    ? morphShapes.reversed.toList()
                    : null,
                cycleInterval: const Duration(milliseconds: 2400),
                morphDuration: const Duration(milliseconds: 720),
                tone: tone,
                variant: VlShapeVariant.soft,
                size: compact ? 26 : 30,
                child: VlIcon(
                  icon,
                  size: compact ? 12 : 14,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
            SizedBox(height: compact ? 12 : 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontLg,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (description != null) ...[
              SizedBox(height: compact ? 8 : 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontMd,
                    height: compact ? 1.65 : 1.55,
                  ),
                ),
              ),
            ],
            if (action != null || ctaLabel != null) ...[
              SizedBox(height: compact ? 14 : 12),
              action ??
                  VlButton(
                    variant: VlButtonVariant.primary,
                    shape: VlButtonShape.pill,
                    iconRight: ctaIcon,
                    onPressed: onAction,
                    child: Text(ctaLabel!),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class VlStatTile extends StatelessWidget {
  const VlStatTile({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.badge,
    this.tone = VlTone.primary,
    this.badgeTone = VlTone.secondary,
    this.m3Shape,
    this.icon,
  });

  final String title;
  final String value;
  final String? subtitle;
  final String? badge;
  final VlTone tone;
  final VlTone badgeTone;
  final M3ShapeName? m3Shape;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final accentColor = switch (tone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      VlTone.danger => t.danger.base,
      VlTone.success => t.success.base,
      VlTone.warning => t.warning.base,
      VlTone.info => t.info.base,
      VlTone.neutral => t.dividerStrong,
    };

    return Container(
      decoration: BoxDecoration(
        color: t.bgSurface,
        border: Border.all(color: t.dividerHairline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (m3Shape != null) ...[
                                VlShape(
                                  shape: m3Shape!,
                                  hoverShape: M3ShapeName.sunny,
                                  tone: tone,
                                  variant: VlShapeVariant.soft,
                                  size: 24,
                                  child: icon != null
                                      ? VlIcon(icon!, size: 11)
                                      : null,
                                ),
                                const SizedBox(width: 7),
                              ],
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.textSecondary,
                                    fontSize: scale.fontMd,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          VlBadge(
                            tone: badgeTone,
                            size: VlBadgeSize.xs,
                            child: Text(badge!),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      value,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: scale.fontLg + 5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontSm,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
