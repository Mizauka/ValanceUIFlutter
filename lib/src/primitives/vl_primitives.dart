import 'package:flutter/widgets.dart';
import '../icons/vl_icon.dart';
import '../theme/valance_theme.dart';
import 'vl_shape.dart';

enum VlBadgeVariant { soft, solid }

enum VlBadgeSize { xs, sm, md }

enum VlTagShape { pill, rect }

enum VlTagSize { sm, md }

class VlBadge extends StatelessWidget {
  const VlBadge({
    super.key,
    this.tone = VlTone.primary,
    this.variant = VlBadgeVariant.soft,
    this.size = VlBadgeSize.sm,
    this.dot = false,
    required this.child,
  });

  final VlTone tone;
  final VlBadgeVariant variant;
  final VlBadgeSize size;
  final bool dot;
  final Widget child;

  ({Color bg, Color fg}) _colors(VlThemeTokens t) {
    final accent = switch (tone) {
      VlTone.primary => t.primary,
      VlTone.secondary => t.secondary,
      VlTone.success => t.success,
      VlTone.warning => t.warning,
      VlTone.danger => t.danger,
      VlTone.info => t.info,
      VlTone.neutral => null,
    };
    if (accent == null) {
      return variant == VlBadgeVariant.solid
          ? (bg: t.textPrimary, fg: t.bgBase)
          : (bg: t.bgChip, fg: t.textSecondary);
    }
    return variant == VlBadgeVariant.solid
        ? (bg: accent.base, fg: accent.ink)
        : (bg: accent.soft, fg: accent.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final colors = _colors(t);
    final pad = switch (size) {
      VlBadgeSize.xs => const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      VlBadgeSize.sm => const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      VlBadgeSize.md =>
        const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
    };
    final fontSize = size == VlBadgeSize.md ? scale.fontSm : scale.fontXs;

    return Container(
      padding: pad,
      decoration: ShapeDecoration(
        color: colors.bg,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          DefaultTextStyle.merge(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.fg,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              height: 1.25,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class VlTag extends StatefulWidget {
  const VlTag({
    super.key,
    this.shape = VlTagShape.pill,
    this.tone = VlTone.primary,
    this.active = false,
    this.clickable = false,
    this.closable = false,
    this.icon,
    this.size = VlTagSize.md,
    this.onTap,
    this.onClose,
    required this.child,
  });

  final VlTagShape shape;
  final VlTone tone;
  final bool active;
  final bool clickable;
  final bool closable;
  final String? icon;
  final VlTagSize size;
  final VoidCallback? onTap;
  final VoidCallback? onClose;
  final Widget child;

  @override
  State<VlTag> createState() => _VlTagState();
}

class _VlTagState extends State<VlTag> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = widget.size == VlTagSize.sm ? 22.0 : 26.0;
    final padH = widget.size == VlTagSize.sm ? 9.0 : 11.0;
    final fontSize = widget.size == VlTagSize.sm ? scale.fontXs : scale.fontSm;

    Color bg = t.bgChip;
    Color fg = t.textSecondary;
    if (widget.active) {
      bg = switch (widget.tone) {
        VlTone.primary => t.primary.base,
        VlTone.secondary => t.secondary.base,
        VlTone.success => t.success.base,
        VlTone.warning => t.warning.base,
        VlTone.danger => t.danger.base,
        VlTone.info => t.info.base,
        VlTone.neutral => t.textPrimary,
      };
      fg = switch (widget.tone) {
        VlTone.primary => t.primary.ink,
        VlTone.secondary => t.secondary.ink,
        VlTone.success => t.success.ink,
        VlTone.warning => t.warning.ink,
        VlTone.danger => t.danger.ink,
        VlTone.info => t.info.ink,
        VlTone.neutral => t.bgBase,
      };
    } else if ((widget.clickable || widget.onTap != null) && _hovering) {
      bg = t.bgHover;
      fg = t.textPrimary;
    }

    Widget tag = Container(
      height: h,
      padding: EdgeInsets.symmetric(horizontal: padH),
      decoration: BoxDecoration(
        color: bg,
        borderRadius:
            BorderRadius.circular(widget.shape == VlTagShape.pill ? h / 2 : 0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            VlIcon(
              widget.icon!,
              size: widget.size == VlTagSize.sm ? 11 : 12,
              color: fg,
            ),
            const SizedBox(width: 5),
          ],
          DefaultTextStyle.merge(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
            child: widget.child,
          ),
          if (widget.closable) ...[
            const SizedBox(width: 5),
            GestureDetector(
              onTap: widget.onClose,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: VlIcon('close', size: 9, color: fg),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (widget.clickable || widget.onTap != null) {
      tag = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(onTap: widget.onTap, child: tag),
      );
    }

    return tag;
  }
}

class VlDivider extends StatelessWidget {
  const VlDivider({
    super.key,
    this.vertical = false,
    this.strong = false,
    this.thickness = 1,
    this.margin = EdgeInsets.zero,
  });

  final bool vertical;
  final bool strong;
  final double thickness;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final color = strong ? t.dividerStrong : t.dividerHairline;
    return Padding(
      padding: margin,
      child: vertical
          ? Container(width: thickness, color: color)
          : Container(height: thickness, width: double.infinity, color: color),
    );
  }
}

class VlKbd extends StatelessWidget {
  const VlKbd(this.keys, {super.key});

  final String keys;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: t.bgChip,
        border: Border.all(color: t.dividerStrong, width: 1),
      ),
      child: Text(
        keys,
        style: TextStyle(
          color: t.textSecondary,
          fontSize: scale.fontXs,
          fontFamily: 'Consolas',
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}
