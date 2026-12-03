import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_activity_bar.dart';
class VlSideNav extends StatelessWidget {
  const VlSideNav({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items)
          VlFocusable(
            onActivate: () => onSelect(item.id),
            builder: (context, focused) => GestureDetector(
              onTap: () => onSelect(item.id),
              child: Container(
                height: scale.rowHeight,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundDecoration: focused
                    ? BoxDecoration(
                        border: Border.all(color: t.primary.base, width: 2),
                      )
                    : null,
                color: item.id == activeId
                    ? t.primary.soft
                    : Colors.transparent,
                child: Row(
                  children: [
                    VlIcon(
                      item.icon,
                      size: 14,
                      color: item.id == activeId
                          ? t.primary.text
                          : t.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: item.id == activeId
                              ? t.primary.text
                              : t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (item.badge != null)
                      Text(
                        item.badge!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class VlNavRail extends StatelessWidget {
  const VlNavRail({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => VlActivityBar(
    items: items,
    activeId: activeId,
    onSelect: (it) => onSelect(it.id),
  );
}

class VlBreadcrumb extends StatelessWidget {
  const VlBreadcrumb({super.key, required this.items, this.onTap});

  final List<String> items;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    Widget crumb(int i) {
      final enabled = onTap != null && i < items.length - 1;
      final activate = enabled ? () => onTap!(i) : null;
      return VlFocusable(
        enabled: enabled,
        onActivate: activate ?? () {},
        builder: (context, focused) => GestureDetector(
          onTap: activate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: t.primary.base, width: 2),
                  )
                : null,
            child: Text(
              items[i],
              style: TextStyle(
                color: i == items.length - 1 ? t.textPrimary : t.textSecondary,
                fontSize: scale.fontSm,
                fontWeight: i == items.length - 1
                    ? FontWeight.w600
                    : FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) VlIcon('chevron-right', size: 11, color: t.textMuted),
          crumb(i),
        ],
      ],
    );
  }
}

class VlPagination extends StatelessWidget {
  const VlPagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onChanged,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final int clamped = page.clamp(1, math.max(1, totalPages)).toInt();

    Widget button({
      required Widget child,
      required Color background,
      required Color foreground,
      VoidCallback? onTap,
    }) {
      return VlFocusable(
        enabled: onTap != null,
        onActivate: onTap ?? () {},
        builder: (context, focused) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            color: background,
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(
                      color: background == t.primary.base
                          ? t.primary.ink
                          : t.primary.base,
                      width: 2,
                    ),
                  )
                : null,
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: foreground,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(
          background: t.bgChip,
          foreground: t.textPrimary,
          onTap: clamped > 1 ? () => onChanged(clamped - 1) : null,
          child: VlIcon('chevron-left', size: 13, color: t.textPrimary),
        ),
        for (var i = 1; i <= math.min(totalPages, 7); i++)
          button(
            background: i == clamped ? t.primary.base : Colors.transparent,
            foreground: i == clamped ? t.primary.ink : t.textPrimary,
            onTap: () => onChanged(i),
            child: Text('$i'),
          ),
        button(
          background: t.bgChip,
          foreground: t.textPrimary,
          onTap: clamped < totalPages ? () => onChanged(clamped + 1) : null,
          child: VlIcon('chevron-right', size: 13, color: t.textPrimary),
        ),
      ],
    );
  }
}

class VlSteps extends StatelessWidget {
  const VlSteps({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= current ? t.primary.base : t.dividerHairline,
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current ? t.primary.base : t.bgChip,
                ),
                alignment: Alignment.center,
                child: i < current
                    ? VlIcon('check', size: 11, color: t.primary.ink)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: i == current ? t.primary.ink : t.textMuted,
                          fontSize: scale.fontXs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(width: 6),
              Text(
                steps[i],
                style: TextStyle(
                  color: i <= current ? t.textPrimary : t.textMuted,
                  fontSize: scale.fontSm,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class VlBackTop extends StatelessWidget {
  const VlBackTop({super.key, required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    void activate() => controller.animateTo(
      0,
      duration: VlMotion.medium,
      curve: VlMotion.decel,
    );
    return VlFocusable(
      onActivate: activate,
      builder: (context, focused) => GestureDetector(
        onTap: activate,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: t.primary.base,
            shape: BoxShape.circle,
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: t.primary.ink, width: 2),
                )
              : null,
          child: Center(
            child: VlIcon('arrow-up', size: 16, color: t.primary.ink),
          ),
        ),
      ),
    );
  }
}
