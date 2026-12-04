import 'package:material_ui/material_ui.dart';

import '../primitives/vl_shape.dart' show VlTone;
import '../theme/valance_theme.dart';

class VlPillBadge extends StatelessWidget {
  const VlPillBadge({
    super.key,
    required this.label,
    this.tone = VlTone.neutral,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
  });

  final String label;
  final VlTone tone;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final (Color bg, Color fg) = switch (tone) {
      VlTone.primary => (t.primary.soft, t.primary.text),
      VlTone.secondary => (t.secondary.soft, t.secondary.text),
      VlTone.success => (t.success.soft, t.success.text),
      VlTone.warning => (t.warning.soft, t.warning.text),
      VlTone.danger => (t.danger.soft, t.danger.text),
      VlTone.info => (t.info.soft, t.info.text),
      VlTone.neutral => (t.bgChip, t.textSecondary),
    };
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor ?? fg,
          fontSize: fontSize ?? (scale.isPhone ? scale.fontXs : 11),
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Flat interactive folder header row with rotating chevron, folder icon,
/// optional count pill or meta text, hover fill, and InkRipple.

class VlSeverityDots extends StatelessWidget {
  const VlSeverityDots({
    super.key,
    required this.dots,
    required this.color,
    required this.label,
    this.overflowDots = 0,
    this.trailingText,
  });

  final int dots;
  final int overflowDots;
  final Color color;
  final String label;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < dots; i++)
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (overflowDots > 0)
                  Text(
                    '+$overflowDots',
                    style: TextStyle(
                      color: color,
                      fontSize: scale.fontXs,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                const SizedBox(width: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (trailingText != null && trailingText!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              trailingText!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
