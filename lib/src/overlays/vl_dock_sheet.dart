import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../icons/vl_icon.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlDockDetent { docked, half, full }

/// Floating geometric bottom dock sheet with smooth capsule-to-sharp expansion
/// across `docked`, `half`, and `full` detents. Matches `VlDockSheet.vue`.
class VlDockSheet extends StatelessWidget {
  const VlDockSheet({
    super.key,
    required this.detent,
    required this.onDetentChanged,
    required this.title,
    this.badge,
    this.actionIcon = 'plus',
    this.expandPillText = '展开',
    this.fullPillText = '全屏',
    this.collapsePillText = '收起',
    this.halfRatio = 0.56,
    this.fullRatio = 0.88,
    this.navBar,
    required this.child,
  });

  final VlDockDetent detent;
  final ValueChanged<VlDockDetent> onDetentChanged;
  final String title;
  final String? badge;
  final String actionIcon;
  final String expandPillText;
  final String fullPillText;
  final String collapsePillText;
  final double halfRatio;
  final double fullRatio;
  final Widget? navBar;
  final Widget child;

  void _cycleDetent() {
    switch (detent) {
      case VlDockDetent.docked:
        onDetentChanged(VlDockDetent.half);
      case VlDockDetent.half:
        onDetentChanged(VlDockDetent.full);
      case VlDockDetent.full:
        onDetentChanged(VlDockDetent.docked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final hostW = constraints.maxWidth;
        final hostH = constraints.maxHeight;
        final navH = navBar != null ? scale.dockCapsuleHeight : 0.0;
        const navFramePad = 6.0;
        const headerH = 44.0;

        final dockedH =
            headerH + (navBar != null ? navH + navFramePad : 0.0);
        final halfH =
            math.max(dockedH + 140, (hostH * halfRatio).roundToDouble());
        final fullH =
            math.max(halfH + 120, (hostH * fullRatio).roundToDouble());

        final targetH = switch (detent) {
          VlDockDetent.docked => dockedH,
          VlDockDetent.half => halfH,
          VlDockDetent.full => fullH,
        };
        final isExpanded = detent != VlDockDetent.docked;
        final morphFactor = isExpanded ? 1.0 : 0.0;

        final dockRadius =
            navBar != null ? (navH / 2 + navFramePad + 1).roundToDouble() : 28.0;
        final targetW =
            isExpanded ? hostW : math.min(380.0, math.max(220.0, hostW - 24.0));
        final insetX = isExpanded ? 0.0 : math.max(12.0, (hostW - targetW) / 2);
        final bottomOffset = isExpanded ? 0.0 : 12.0 + safeBottom;
        final radius = (1.0 - morphFactor) * dockRadius;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isExpanded)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => onDetentChanged(VlDockDetent.docked),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                ),
              ),
            AnimatedPositioned(
              duration: VlMotion.settleDuration,
              curve: VlMotion.slideH,
              left: insetX,
              right: insetX,
              bottom: bottomOffset,
              height: targetH + 2 + (isExpanded ? safeBottom : 0),
              child: GestureDetector(
                onVerticalDragEnd: (d) {
                  final vy = d.primaryVelocity ?? 0;
                  if (vy < -220) {
                    onDetentChanged(
                      detent == VlDockDetent.docked
                          ? VlDockDetent.half
                          : VlDockDetent.full,
                    );
                  } else if (vy > 220) {
                    onDetentChanged(
                      detent == VlDockDetent.full
                          ? VlDockDetent.half
                          : VlDockDetent.docked,
                    );
                  }
                },
                child: AnimatedContainer(
                  duration: VlMotion.settleDuration,
                  curve: VlMotion.slideH,
                  padding: EdgeInsets.only(bottom: isExpanded ? safeBottom : 0),
                  decoration: BoxDecoration(
                    color: t.bgActivity,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: t.dividerStrong,
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header bar
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _cycleDetent,
                        child: Container(
                          height: headerH,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            border: isExpanded
                                ? Border(
                                    bottom: BorderSide(color: t.dividerHairline),
                                  )
                                : null,
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: VlMotion.normal,
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isExpanded
                                      ? t.secondary.base
                                      : t.primary.base,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: VlIcon(
                                    actionIcon,
                                    size: 13,
                                    color: isExpanded
                                        ? t.secondary.ink
                                        : t.primary.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: scale.fontBase,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (badge != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 2,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: t.secondary.soft,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    badge!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: t.secondary.text,
                                      fontSize: scale.fontXs,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              GestureDetector(
                                onTap: () {
                                  if (detent == VlDockDetent.docked) {
                                    onDetentChanged(VlDockDetent.half);
                                  } else if (detent == VlDockDetent.half) {
                                    onDetentChanged(VlDockDetent.full);
                                  } else {
                                    onDetentChanged(VlDockDetent.docked);
                                  }
                                },
                                child: Container(
                                  height: 26,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: isExpanded
                                        ? t.primary.base
                                        : t.bgElevated,
                                    shape: const StadiumBorder(),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    detent == VlDockDetent.docked
                                        ? expandPillText
                                        : (detent == VlDockDetent.half
                                            ? fullPillText
                                            : collapsePillText),
                                    style: TextStyle(
                                      color: isExpanded
                                          ? t.primary.ink
                                          : t.textPrimary,
                                      fontSize: scale.fontSm,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isExpanded)
                        Expanded(
                          child: Container(
                            color: t.bgBase,
                            child: child,
                          ),
                        ),
                      if (navBar != null)
                        AnimatedContainer(
                          duration: VlMotion.settleDuration,
                          curve: VlMotion.slideH,
                          padding: EdgeInsets.only(
                            left: isExpanded ? math.max(12.0, (hostW - 380) / 2) : navFramePad,
                            right: isExpanded ? math.max(12.0, (hostW - 380) / 2) : navFramePad,
                            top: isExpanded ? 6 : 0,
                            bottom: navFramePad,
                          ),
                          decoration: BoxDecoration(
                            color: t.bgActivity,
                            border: isExpanded
                                ? Border(
                                    top: BorderSide(color: t.dividerHairline),
                                  )
                                : null,
                          ),
                          child: navBar,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
