import 'package:material_ui/material_ui.dart';

import '../theme/valance_theme.dart';

/// Shared Valence workbench header and section primitives.
///
/// These are the canonical flat layout standards used by the Valence app:
/// panel chrome, flush section headings, timeline rails and context bars.
class VlPanelHeader extends StatelessWidget {
  const VlPanelHeader({
    super.key,
    required this.title,
    this.badge,
    this.meta,
    this.action,
    this.padding,
  });

  final String title;
  final String? badge;
  final String? meta;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: padding ?? EdgeInsets.all(scale.panePad),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontBase,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (meta != null) ...[
              Text(
                meta!,
                style: TextStyle(
                  color: t.textMuted,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (badge != null || action != null) const SizedBox(width: 8),
            ],
            if (badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: t.secondary.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    color: t.secondary.text,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (action != null) const SizedBox(width: 8),
            ],
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Flush-aligned major section header for flat pages (zero outer horizontal pad;
/// aligns directly to the parent page's `scale.panePad` rail).
class VlSectionHeader extends StatelessWidget {
  const VlSectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.action,
  });

  final String title;
  final String? meta;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontBase,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (meta != null) ...[
            Text(
              meta!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (action != null) const SizedBox(width: 8),
          ],
          ?action,
        ],
      ),
    );
  }
}

/// Flush-aligned subsection header (L2 typography: `scale.fontMd`, w700).
class VlSubHeader extends StatelessWidget {
  const VlSubHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: scale.fontMd,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Flat 1px hairline separator between major sections on a combined page.
class VlSectionDivider extends StatelessWidget {
  const VlSectionDivider({super.key, this.top = 18, this.bottom = 16});

  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Container(height: 1, color: context.vl.dividerHairline),
    );
  }
}


class VlWorkspaceHeader extends StatelessWidget {
  const VlWorkspaceHeader({
    super.key,
    required this.title,
    this.badge,
    this.secondaryAccent = false,
    this.trailing,
  });

  final String title;
  final String? badge;
  final bool secondaryAccent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final barColor = secondaryAccent ? t.secondary.base : t.primary.base;

    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(width: 5, height: 18, color: barColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontLg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: t.secondary.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  color: t.secondary.text,
                  fontSize: scale.fontXs,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class VlGroupSectionBar extends StatelessWidget {
  const VlGroupSectionBar({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: t.bgActivity,
      child: Row(
        children: [
          Container(width: 3, height: 12, color: t.primary.base),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (count != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: t.primary.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: t.primary.text,
                  fontSize: scale.fontXs,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class VlContextBar extends StatelessWidget {
  const VlContextBar({super.key, required this.label, required this.meta});

  final String label;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      height: 30,
      padding: EdgeInsets.symmetric(horizontal: scale.panePad),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            meta,
            style: TextStyle(
              color: t.textMuted,
              fontSize: scale.fontSm,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standardized flat form field label used above inputs, selects, and segmented
/// controls in settings and editor forms.
class VlFieldLabel extends StatelessWidget {
  const VlFieldLabel(
    this.label, {
    super.key,
    this.padding = const EdgeInsets.only(bottom: 6),
  });

  final String label;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Padding(
      padding: padding,
      child: Text(
        label,
        style: TextStyle(
          color: t.textSecondary,
          fontSize: scale.isPhone ? scale.fontBase : scale.fontMd,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Compact pill badge for counters, tags, and category chips.
