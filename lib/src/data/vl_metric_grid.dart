import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_flat_components.dart';
import '../primitives/vl_shape.dart';
import '../theme/valance_theme.dart';

/// Responsive equal-height row grid for KPI / metric tiles.
class VlMetricGrid extends StatelessWidget {
  const VlMetricGrid({
    super.key,
    required this.children,
    this.minWidthForMultiCol = 440.0,
    this.targetTileWidth = 220.0,
    this.maxCols = 4,
    this.spacing = 8.0,
  });

  final List<Widget> children;
  final double minWidthForMultiCol;
  final double targetTileWidth;
  final int maxCols;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0;
        final cols = w >= minWidthForMultiCol
            ? (w / targetTileWidth).floor().clamp(1, maxCols)
            : 1;
        final rows = <Widget>[];
        for (var r = 0; r < children.length; r += cols) {
          if (r > 0 && cols > 1) rows.add(SizedBox(height: spacing));
          final rowChildren = <Widget>[];
          for (var c = 0; c < cols; c++) {
            if (c > 0) rowChildren.add(SizedBox(width: spacing));
            final idx = r + c;
            rowChildren.add(
              Expanded(
                child: idx < children.length
                    ? children[idx]
                    : const SizedBox.shrink(),
              ),
            );
          }
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rowChildren,
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// Standardized left-stripe KPI / metric tile with optional primary & secondary
/// pill badges, dot-separated wrapped metadata subtext, right-aligned tabular
/// value, and optional trailing sub-widget (e.g. [VlSeverityDots]).
class VlStripeMetricTile extends StatelessWidget {
  const VlStripeMetricTile({
    super.key,
    required this.stripeColor,
    required this.title,
    this.badgeLabel,
    this.badgeTone = VlTone.secondary,
    this.secondaryBadgeLabel,
    this.secondaryBadgeColor = const Color(0xFF0284C7),
    required this.valueText,
    required this.subText,
    this.trailingBottom,
  });

  final Color stripeColor;
  final String title;
  final String? badgeLabel;
  final VlTone badgeTone;
  final String? secondaryBadgeLabel;
  final Color secondaryBadgeColor;
  final String valueText;
  final String subText;
  final Widget? trailingBottom;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      color: t.bgSurface,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: stripeColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 3,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: t.textSecondary,
                                  fontSize: scale.fontMd,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (badgeLabel != null)
                                VlPillBadge(
                                  label: badgeLabel!,
                                  tone: badgeTone,
                                  fontSize: scale.fontXs,
                                ),
                              if (secondaryBadgeLabel != null)
                                VlPillBadge(
                                  label: secondaryBadgeLabel!,
                                  backgroundColor: secondaryBadgeColor
                                      .withValues(alpha: 0.14),
                                  textColor: secondaryBadgeColor,
                                  fontSize: scale.fontXs,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          _DotWrappedSubText(
                            text: subText,
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: scale.fontXs,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 9,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            valueText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: scale.fontLg,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          ?trailingBottom,
                        ],
                      ),
                    ),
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

class _DotWrappedSubText extends StatelessWidget {
  const _DotWrappedSubText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = text.split(' · ');
    if (parts.length <= 1) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 1,
      children: [
        for (final part in parts)
          Text(
            part,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
      ],
    );
  }
}

/// Standardized left-accent callout / alert banner container.
class VlCalloutBanner extends StatelessWidget {
  const VlCalloutBanner({
    super.key,
    required this.accentColor,
    this.icon,
    this.title,
    this.trailing,
    this.children = const [],
    this.footer,
    this.backgroundAlpha = 0.08,
  });

  final Color accentColor;
  final String? icon;
  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final Widget? footer;
  final double backgroundAlpha;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: backgroundAlpha),
        border: Border(left: BorderSide(color: accentColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null || icon != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 6),
              child: Row(
                children: [
                  if (icon != null) ...[
                    VlIcon(icon!, size: 13, color: accentColor),
                    const SizedBox(width: 7),
                  ],
                  if (title != null)
                    Expanded(
                      child: Text(
                        title!,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: scale.fontSm,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          ...children,
          if (footer != null) ...[
            Container(height: 1, color: accentColor.withValues(alpha: 0.16)),
            footer!,
          ],
        ],
      ),
    );
  }
}
