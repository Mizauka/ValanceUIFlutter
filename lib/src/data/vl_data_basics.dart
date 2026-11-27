import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../icons/vl_icon.dart';
import '../primitives/vl_primitives.dart';
import '../primitives/vl_shape.dart';
import '../theme/color_engine.dart';
import '../theme/locale_controller.dart';
import '../theme/valance_theme.dart';

class VlAlert extends StatelessWidget {
  const VlAlert({
    super.key,
    this.tone = VlTone.info,
    this.title,
    this.icon,
    this.closable = false,
    this.onClose,
    required this.child,
  });

  final VlTone tone;
  final String? title;
  final String? icon;
  final bool closable;
  final VoidCallback? onClose;
  final Widget child;

  String get _defaultIcon => switch (tone) {
        VlTone.primary => 'sparkles',
        VlTone.secondary => 'compass',
        VlTone.info => 'info',
        VlTone.success => 'check-circle',
        VlTone.warning => 'warning',
        VlTone.danger => 'alert-circle',
        VlTone.neutral => 'info',
      };

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final accent = switch (tone) {
      VlTone.primary => t.primary,
      VlTone.secondary => t.secondary,
      VlTone.success => t.success,
      VlTone.warning => t.warning,
      VlTone.danger => t.danger,
      VlTone.info => t.info,
      VlTone.neutral => null,
    };
    final bg = accent?.soft ?? t.bgChip;
    final border = accent?.base ?? t.dividerStrong;
    final fg = accent?.text ?? t.textPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        border: Border(left: BorderSide(color: border, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: VlIcon(icon ?? _defaultIcon, size: 16, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: fg,
                      fontSize: scale.fontMd,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                DefaultTextStyle.merge(
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontMd,
                    height: 1.55,
                  ),
                  child: child,
                ),
              ],
            ),
          ),
          if (closable) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onClose,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(child: VlIcon('close', size: 11, color: fg)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class VlColorSwatch extends StatelessWidget {
  const VlColorSwatch({
    super.key,
    required this.name,
    required this.hex,
    this.token,
    this.onCopied,
  });

  final String name;
  final String hex;
  final String? token;
  final void Function(String hex)? onCopied;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final norm = normalizeHex(hex);
    final fill = hexToColor(norm);
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: norm));
        onCopied?.call(norm);
      },
      child: Container(
        decoration: BoxDecoration(
          color: t.bgSurface,
          border: Border.all(color: t.dividerHairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 44,
              color: fill,
              alignment: Alignment.bottomRight,
              padding: const EdgeInsets.all(6),
              child: Text(
                norm,
                style: TextStyle(
                  color: hexToColor(pickInkForBackground(norm)),
                  fontSize: scale.fontXs,
                  fontFamily: 'Consolas',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (token != null)
                    Text(
                      token!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.fontXs,
                        fontFamily: 'Consolas',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VlProgress extends StatelessWidget {
  const VlProgress({
    super.key,
    required this.value,
    this.max = 100,
    this.tone = VlTone.primary,
    this.height = 6,
    this.showLabel = false,
    this.label,
  });

  final double value;
  final double max;
  final VlTone tone;
  final double height;
  final bool showLabel;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    final fillColor = switch (tone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      VlTone.success => t.success.base,
      VlTone.warning => t.warning.base,
      VlTone.danger => t.danger.base,
      VlTone.info => t.info.base,
      VlTone.neutral => t.textPrimary,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null || showLabel) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (label != null)
                Text(
                  label!,
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (showLabel)
                Text(
                  '${(ratio * 100).round()}%',
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
        ],
        Container(
          height: height,
          color: t.bgChip,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: ratio,
            child: Container(color: fillColor),
          ),
        ),
      ],
    );
  }
}

class VlSkeleton extends StatefulWidget {
  const VlSkeleton({
    super.key,
    this.width,
    this.height = 14,
    this.shape = VlTagShape.rect,
  });

  final double? width;
  final double height;
  final VlTagShape shape;

  @override
  State<VlSkeleton> createState() => _VlSkeletonState();
}

class _VlSkeletonState extends State<VlSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final c = Color.lerp(t.bgChip, t.bgHover, _ctrl.value)!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(
              widget.shape == VlTagShape.pill ? widget.height / 2 : 0,
            ),
          ),
        );
      },
    );
  }
}

/// Placeholder helper when locale messages aren't threaded down cleanly.
VlMessages vlMessagesOf(VlLocale locale) => kVlMessages[locale]!;
