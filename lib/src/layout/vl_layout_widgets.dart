import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlCardSurface { surface, elevated, base, activity }

enum VlCardAccentSide { none, left, top }

enum VlCardPadding { none, sm, md, lg }

class VlCard extends StatefulWidget {
  const VlCard({
    super.key,
    this.title,
    this.subtitle,
    this.header,
    this.extra,
    this.footer,
    this.surface = VlCardSurface.surface,
    this.accentSide = VlCardAccentSide.none,
    this.accentTone = VlTone.primary,
    this.bordered = true,
    this.interactive = false,
    this.padding = VlCardPadding.md,
    this.onTap,
    required this.child,
  });

  final String? title;
  final String? subtitle;
  final Widget? header;
  final Widget? extra;
  final Widget? footer;
  final VlCardSurface surface;
  final VlCardAccentSide accentSide;
  final VlTone accentTone;
  final bool bordered;
  final bool interactive;
  final VlCardPadding padding;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<VlCard> createState() => _VlCardState();
}

class _VlCardState extends State<VlCard> {
  bool _hovering = false;

  EdgeInsets get _bodyPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.all(12),
    VlCardPadding.md => const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 14,
    ),
    VlCardPadding.lg => const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 18,
    ),
  };

  EdgeInsets get _headPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.fromLTRB(12, 10, 12, 0),
    VlCardPadding.md => const EdgeInsets.fromLTRB(16, 14, 16, 0),
    VlCardPadding.lg => const EdgeInsets.fromLTRB(20, 18, 20, 0),
  };

  EdgeInsets get _footPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    VlCardPadding.md => const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 10,
    ),
    VlCardPadding.lg => const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 12,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final baseBg = switch (widget.surface) {
      VlCardSurface.surface => t.bgSurface,
      VlCardSurface.elevated => t.bgElevated,
      VlCardSurface.base => t.bgBase,
      VlCardSurface.activity => t.bgActivity,
    };
    final bg = (widget.interactive && _hovering) ? t.bgHover : baseBg;
    final accentColor = switch (widget.accentTone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      VlTone.danger => t.danger.base,
      VlTone.success => t.success.base,
      VlTone.warning => t.warning.base,
      VlTone.info => t.info.base,
      VlTone.neutral => t.dividerStrong,
    };

    Widget card = AnimatedContainer(
      duration: VlMotion.fast,
      decoration: BoxDecoration(
        color: bg,
        border: widget.bordered
            ? Border.all(color: t.dividerHairline, width: 1)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.accentSide == VlCardAccentSide.top)
            Container(height: 3, color: accentColor),
          if (widget.header != null || widget.title != null)
            Padding(
              padding: _headPad,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child:
                        widget.header ??
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.title != null)
                              Text(
                                widget.title!,
                                style: TextStyle(
                                  color: t.textPrimary,
                                  fontSize: scale.fontBase,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            if (widget.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: scale.fontSm,
                                ),
                              ),
                            ],
                          ],
                        ),
                  ),
                  if (widget.extra != null) ...[
                    const SizedBox(width: 10),
                    widget.extra!,
                  ],
                ],
              ),
            ),
          Padding(padding: _bodyPad, child: widget.child),
          if (widget.footer != null)
            Container(
              padding: _footPad,
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.dividerHairline)),
              ),
              child: widget.footer,
            ),
        ],
      ),
    );

    if (widget.accentSide == VlCardAccentSide.left) {
      card = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accentColor),
            Expanded(child: card),
          ],
        ),
      );
    }

    if (widget.interactive || widget.onTap != null) {
      card = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(onTap: widget.onTap, child: card),
      );
    }

    return card;
  }
}

class VlPanel extends StatelessWidget {
  const VlPanel({
    super.key,
    required this.title,
    this.headerActions,
    this.surface = VlCardSurface.surface,
    required this.child,
  });

  final String title;
  final Widget? headerActions;
  final VlCardSurface surface;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final bg = switch (surface) {
      VlCardSurface.surface => t.bgSurface,
      VlCardSurface.elevated => t.bgElevated,
      VlCardSurface.base => t.bgBase,
      VlCardSurface.activity => t.bgActivity,
    };

    return Container(
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textSecondary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                ?headerActions,
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class VlAccordion extends StatefulWidget {
  const VlAccordion({
    super.key,
    required this.title,
    this.open,
    this.defaultOpen = false,
    this.onToggle,
    this.count,
    this.icon,
    this.headerRight,
    this.bordered = false,
    this.transparent = false,
    required this.child,
  });

  final String title;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onToggle;
  final String? count;
  final String? icon;
  final Widget? headerRight;
  final bool bordered;
  final bool transparent;
  final Widget child;

  @override
  State<VlAccordion> createState() => _VlAccordionState();
}

class _VlAccordionState extends State<VlAccordion> {
  late bool _open;

  @override
  void initState() {
    super.initState();
    _open = widget.open ?? widget.defaultOpen;
  }

  @override
  void didUpdateWidget(covariant VlAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != null) _open = widget.open!;
  }

  void _toggle() {
    final next = !_open;
    setState(() => _open = next);
    widget.onToggle?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      decoration: BoxDecoration(
        color: widget.transparent ? Colors.transparent : t.bgSurface,
        border: widget.bordered ? Border.all(color: t.dividerHairline) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Container(
              height: scale.rowHeight,
              padding: EdgeInsets.symmetric(horizontal: scale.panePad),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: VlMotion.normal,
                    curve: VlMotion.decel,
                    child: VlIcon(
                      'chevron-right',
                      size: 13,
                      color: _open ? t.primary.text : t.textSecondary,
                    ),
                  ),
                  if (widget.icon != null) ...[
                    const SizedBox(width: 6),
                    VlIcon(widget.icon!, size: 14, color: t.primary.text),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: scale.fontSm,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  if (widget.headerRight != null)
                    widget.headerRight!
                  else if (widget.count != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      decoration: ShapeDecoration(
                        color: t.primary.soft,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        widget.count!,
                        style: TextStyle(
                          color: t.primary.text,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: VlMotion.normal,
            sizeCurve: VlMotion.decel,
            crossFadeState: _open
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: widget.child,
          ),
        ],
      ),
    );
  }
}

class VlScrollArea extends StatefulWidget {
  const VlScrollArea({
    super.key,
    required this.child,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.axis = Axis.vertical,
  });

  final Widget child;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;
  final Axis axis;

  @override
  State<VlScrollArea> createState() => _VlScrollAreaState();
}

class _VlScrollAreaState extends State<VlScrollArea> {
  final ScrollController _fallback = ScrollController();

  ScrollController get _controller => widget.controller ?? _fallback;

  @override
  void dispose() {
    _fallback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: widget.axis,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

class VlPullRefresh extends StatelessWidget {
  const VlPullRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return RefreshIndicator(
      color: t.primary.base,
      backgroundColor: t.bgElevated,
      elevation: 0,
      onRefresh: onRefresh,
      child: child,
    );
  }
}

class VlSnapPage {
  const VlSnapPage({required this.id, required this.child});
  final String id;
  final Widget child;
}

/// Persistent GPU-friendly page switcher supporting horizontal slide & subtle fade.
class VlSnapPager extends StatefulWidget {
  const VlSnapPager({
    super.key,
    required this.activeId,
    required this.pages,
    this.fade = false,
  });

  final String activeId;
  final List<VlSnapPage> pages;
  final bool fade;

  @override
  State<VlSnapPager> createState() => _VlSnapPagerState();
}

class _VlSnapPagerState extends State<VlSnapPager> {
  int _prevIdx = 0;
  int _currIdx = 0;

  @override
  void initState() {
    super.initState();
    _currIdx = math.max(
      0,
      widget.pages.indexWhere((p) => p.id == widget.activeId),
    );
    _prevIdx = _currIdx;
  }

  @override
  void didUpdateWidget(covariant VlSnapPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIdx = widget.pages.indexWhere((p) => p.id == widget.activeId);
    if (nextIdx >= 0 && nextIdx != _currIdx) {
      _prevIdx = _currIdx;
      _currIdx = nextIdx;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePage = widget.pages.firstWhere(
      (p) => p.id == widget.activeId,
      orElse: () => widget.pages.first,
    );
    final forward = _currIdx >= _prevIdx;

    return ClipRect(
      child: AnimatedSwitcher(
        duration: widget.fade ? VlMotion.medium : VlMotion.slideDuration,
        switchInCurve: widget.fade ? VlMotion.decel : VlMotion.slideH,
        switchOutCurve: widget.fade ? VlMotion.decel : VlMotion.slideH,
        transitionBuilder: (child, anim) {
          if (widget.fade) {
            return FadeTransition(opacity: anim, child: child);
          }
          final isIncoming = child.key == ValueKey(activePage.id);
          final begin = isIncoming
              ? Offset(forward ? 0.16 : -0.16, 0)
              : Offset(forward ? -0.16 : 0.16, 0);
          return SlideTransition(
            position: Tween<Offset>(
              begin: begin,
              end: Offset.zero,
            ).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey(activePage.id),
          child: activePage.child,
        ),
      ),
    );
  }
}

/// Interactive scope signaling inner charts/sliders to block parent drawer edge drags.
class VlGestureIgnoreScope extends InheritedWidget {
  const VlGestureIgnoreScope({
    super.key,
    required this.ignored,
    required super.child,
  });

  final ValueNotifier<bool> ignored;

  static ValueNotifier<bool>? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<VlGestureIgnoreScope>()
      ?.ignored;

  @override
  bool updateShouldNotify(VlGestureIgnoreScope oldWidget) =>
      ignored != oldWidget.ignored;
}

class VlGestureIgnoreZone extends StatelessWidget {
  const VlGestureIgnoreZone({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final notifier = VlGestureIgnoreScope.maybeOf(context);
    return Listener(
      onPointerDown: (_) => notifier?.value = true,
      onPointerUp: (_) => notifier?.value = false,
      onPointerCancel: (_) => notifier?.value = false,
      child: child,
    );
  }
}

/// Bidirectional mobile push-drawer (left or right placement) pushing main surface cleanly.
class VlPushDrawer extends StatefulWidget {
  const VlPushDrawer({
    super.key,
    required this.open,
    required this.onOpenChanged,
    required this.drawer,
    required this.child,
    this.overlay,
    this.placement = Alignment.centerLeft,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final Widget drawer;
  final Widget child;
  final Widget? overlay;
  final Alignment placement;

  @override
  State<VlPushDrawer> createState() => _VlPushDrawerState();
}

class _VlPushDrawerState extends State<VlPushDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final ValueNotifier<bool> _gestureIgnored = ValueNotifier(false);
  double _dragWidth = 300;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: VlMotion.settleDuration,
      value: widget.open ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant VlPushDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open && !_dragging) {
      _ctrl.animateTo(
        widget.open ? 1.0 : 0.0,
        duration: VlMotion.settleDuration,
        curve: VlMotion.settle,
      );
    }
  }

  @override
  void dispose() {
    _gestureIgnored.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return VlGestureIgnoreScope(
      ignored: _gestureIgnored,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final drawerW = math.min(
            400.0,
            math.max(276.0, (w * 0.86).roundToDouble()),
          );
          _dragWidth = drawerW;
          final isLeft = widget.placement == Alignment.centerLeft;

          return GestureDetector(
            onHorizontalDragStart: (_) {
              if (_gestureIgnored.value && !widget.open) return;
              _dragging = true;
            },
            onHorizontalDragUpdate: (d) {
              if (!_dragging) return;
              final delta = (d.delta.dx / _dragWidth) * (isLeft ? 1 : -1);
              _ctrl.value = (_ctrl.value + delta).clamp(0.0, 1.0);
            },
            onHorizontalDragEnd: (d) {
              if (!_dragging) return;
              _dragging = false;
              final vx = (d.primaryVelocity ?? 0) * (isLeft ? 1 : -1);
              final shouldOpen = vx.abs() > 260 ? vx > 0 : _ctrl.value > 0.45;
              _ctrl.animateTo(
                shouldOpen ? 1.0 : 0.0,
                duration: VlMotion.settleDuration,
                curve: VlMotion.settle,
              );
              if (shouldOpen != widget.open) {
                widget.onOpenChanged(shouldOpen);
              }
            },
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final p = _ctrl.value;
                final shift = drawerW * p * (isLeft ? 1 : -1);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Main surface pushed aside
                    Transform.translate(
                      offset: Offset(shift, 0),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          widget.child,
                          if (p > 0.01)
                            GestureDetector(
                              onTap: () => widget.onOpenChanged(false),
                              child: Container(
                                color: Colors.black.withValues(alpha: 0.24 * p),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Sliding drawer anchored off-edge
                    if (p > 0.005)
                      Positioned(
                        top: 0,
                        bottom: 0,
                        left: isLeft ? -drawerW + drawerW * p : null,
                        right: isLeft ? null : -drawerW + drawerW * p,
                        width: drawerW,
                        child: Container(
                          decoration: BoxDecoration(
                            color: t.bgSurface,
                            border: Border(
                              right: isLeft
                                  ? BorderSide(color: t.dividerStrong)
                                  : BorderSide.none,
                              left: !isLeft
                                  ? BorderSide(color: t.dividerStrong)
                                  : BorderSide.none,
                            ),
                          ),
                          child: widget.drawer,
                        ),
                      ),
                    if (widget.overlay != null) widget.overlay!,
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class VlSplitPane extends StatefulWidget {
  const VlSplitPane({
    super.key,
    this.activity,
    this.left,
    required this.center,
    this.right,
    this.leftVisible = true,
    this.rightVisible = false,
    this.leftWidth = 288,
    this.rightWidth = 288,
    this.minLeftWidth = 236,
    this.minRightWidth = 224,
    this.maxLeftWidth = 520,
    this.maxRightWidth = 520,
    this.defaultLeftWidth = 288,
    this.defaultRightWidth = 288,
    this.dualMode = false,
    this.dualSideRatio = 0.4,
    this.defaultDualSideRatio = 0.4,
    this.onLeftWidthChanged,
    this.onRightWidthChanged,
    this.onDualSideRatioChanged,
  });

  final Widget? activity;
  final Widget? left;
  final Widget center;
  final Widget? right;
  final bool leftVisible;
  final bool rightVisible;
  final double leftWidth;
  final double rightWidth;
  final double minLeftWidth;
  final double minRightWidth;
  final double maxLeftWidth;
  final double maxRightWidth;
  final double defaultLeftWidth;
  final double defaultRightWidth;
  final bool dualMode;
  final double dualSideRatio;
  final double defaultDualSideRatio;
  final ValueChanged<double>? onLeftWidthChanged;
  final ValueChanged<double>? onRightWidthChanged;
  final ValueChanged<double>? onDualSideRatioChanged;

  @override
  State<VlSplitPane> createState() => _VlSplitPaneState();
}

class _VlSplitPaneState extends State<VlSplitPane> {
  static const double _sashWidth = 10;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        final actW = widget.activity != null ? scale.activityBarWidth : 0.0;

        if (widget.dualMode) {
          final showRight = widget.rightVisible && widget.right != null;
          final showLeft =
              !showRight && widget.leftVisible && widget.left != null;
          final avail = math.max(
            360.0,
            totalW - actW - (showLeft || showRight ? _sashWidth : 0),
          );
          final sideW = (avail * widget.dualSideRatio.clamp(0.28, 0.62))
              .roundToDouble();

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.activity != null) widget.activity!,
              if (showLeft) ...[
                SizedBox(
                  width: sideW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.bgSurface,
                      border: Border(
                        right: BorderSide(color: t.dividerHairline),
                      ),
                    ),
                    child: widget.left,
                  ),
                ),
                _Sash(
                  onDrag: (dx) {
                    final next = ((sideW + dx) / avail).clamp(0.28, 0.62);
                    widget.onDualSideRatioChanged?.call(next);
                  },
                  onReset: () => widget.onDualSideRatioChanged?.call(
                    widget.defaultDualSideRatio,
                  ),
                ),
              ],
              Expanded(child: widget.center),
              if (showRight) ...[
                _Sash(
                  onDrag: (dx) {
                    final next = ((sideW - dx) / avail).clamp(0.28, 0.62);
                    widget.onDualSideRatioChanged?.call(next);
                  },
                  onReset: () => widget.onDualSideRatioChanged?.call(
                    widget.defaultDualSideRatio,
                  ),
                ),
                SizedBox(
                  width: sideW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.bgSurface,
                      border: Border(
                        left: BorderSide(color: t.dividerHairline),
                      ),
                    ),
                    child: widget.right,
                  ),
                ),
              ],
            ],
          );
        }

        final hasLeft = widget.leftVisible && widget.left != null;
        final hasRight = widget.rightVisible && widget.right != null;
        final double maxAllowedL = math.min(
          widget.maxLeftWidth,
          math.max(widget.minLeftWidth, totalW - actW - 320),
        );
        final double leftW = hasLeft
            ? widget.leftWidth
                  .clamp(widget.minLeftWidth, maxAllowedL)
                  .toDouble()
            : 0.0;
        final double maxAllowedR = math.min(
          widget.maxRightWidth,
          math.max(widget.minRightWidth, totalW - actW - leftW - 300),
        );
        final double rightW = hasRight
            ? widget.rightWidth
                  .clamp(widget.minRightWidth, maxAllowedR)
                  .toDouble()
            : 0.0;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?widget.activity,
            if (hasLeft) ...[
              SizedBox(
                width: leftW,
                child: Container(
                  decoration: BoxDecoration(
                    color: t.bgSurface,
                    border: Border(right: BorderSide(color: t.dividerHairline)),
                  ),
                  child: widget.left,
                ),
              ),
              _Sash(
                onDrag: (dx) => widget.onLeftWidthChanged?.call(
                  (leftW + dx)
                      .clamp(widget.minLeftWidth, maxAllowedL)
                      .toDouble(),
                ),
                onReset: () =>
                    widget.onLeftWidthChanged?.call(widget.defaultLeftWidth),
              ),
            ],
            Expanded(child: widget.center),
            if (hasRight) ...[
              _Sash(
                onDrag: (dx) => widget.onRightWidthChanged?.call(
                  (rightW - dx)
                      .clamp(widget.minRightWidth, maxAllowedR)
                      .toDouble(),
                ),
                onReset: () =>
                    widget.onRightWidthChanged?.call(widget.defaultRightWidth),
              ),
              SizedBox(
                width: rightW,
                child: Container(
                  decoration: BoxDecoration(
                    color: t.bgSurface,
                    border: Border(left: BorderSide(color: t.dividerHairline)),
                  ),
                  child: widget.right,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Sash extends StatefulWidget {
  const _Sash({required this.onDrag, required this.onReset});
  final ValueChanged<double> onDrag;
  final VoidCallback onReset;

  @override
  State<_Sash> createState() => _SashState();
}

class _SashState extends State<_Sash> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeLeftRight,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: widget.onReset,
        onHorizontalDragUpdate: (d) => widget.onDrag(d.delta.dx),
        child: Container(
          width: 10,
          color: t.bgBase,
          alignment: Alignment.center,
          child: Container(
            width: _hover ? 3 : 1,
            height: _hover ? 42 : double.infinity,
            color: _hover ? t.primary.base : t.dividerHairline,
          ),
        ),
      ),
    );
  }
}

class VlWorkbenchShell extends StatelessWidget {
  const VlWorkbenchShell({
    super.key,
    required this.isMobile,
    this.mobileDrawerOpen = false,
    this.onMobileDrawerChanged,
    this.dualMode = false,
    this.leftVisible = true,
    this.rightVisible = false,
    this.leftWidth = 288,
    this.rightWidth = 288,
    this.dualSideRatio = 0.4,
    this.onLeftWidthChanged,
    this.onRightWidthChanged,
    this.onDualSideRatioChanged,
    this.titlebar,
    this.activity,
    this.left,
    required this.center,
    this.right,
    this.statusbar,
    this.mobileDrawer,
    this.mobileDock,
    this.mobileOverlay,
  });

  final bool isMobile;
  final bool mobileDrawerOpen;
  final ValueChanged<bool>? onMobileDrawerChanged;
  final bool dualMode;
  final bool leftVisible;
  final bool rightVisible;
  final double leftWidth;
  final double rightWidth;
  final double dualSideRatio;
  final ValueChanged<double>? onLeftWidthChanged;
  final ValueChanged<double>? onRightWidthChanged;
  final ValueChanged<double>? onDualSideRatioChanged;
  final Widget? titlebar;
  final Widget? activity;
  final Widget? left;
  final Widget center;
  final Widget? right;
  final Widget? statusbar;
  final Widget? mobileDrawer;
  final Widget? mobileDock;
  final Widget? mobileOverlay;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;

    if (isMobile) {
      return VlPushDrawer(
        open: mobileDrawerOpen,
        onOpenChanged: onMobileDrawerChanged ?? (_) {},
        drawer: mobileDrawer ?? const SizedBox.shrink(),
        overlay: mobileOverlay,
        child: Container(
          color: t.bgBase,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?titlebar,
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [center, ?mobileDock],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: t.bgBase,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?titlebar,
          Expanded(
            child: VlSplitPane(
              activity: activity,
              left: left,
              center: center,
              right: right,
              leftVisible: leftVisible,
              rightVisible: rightVisible,
              leftWidth: leftWidth,
              rightWidth: rightWidth,
              dualMode: dualMode,
              dualSideRatio: dualSideRatio,
              onLeftWidthChanged: onLeftWidthChanged,
              onRightWidthChanged: onRightWidthChanged,
              onDualSideRatioChanged: onDualSideRatioChanged,
            ),
          ),
          ?statusbar,
        ],
      ),
    );
  }
}
