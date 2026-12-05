import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../navigation/vl_expandable_header.dart'
    show
        VlBlurredEdgeScrim,
        VlEdgeScrimOrigin,
        VlExpandableHeaderBodyShift,
        VlExpandableHeaderController,
        VlExpandableHeaderTopInset;
import '../overlays/vl_dock_sheet.dart' show VlDockSheet;
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
import 'vl_push_drawer.dart';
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
    this.leftWidthListenable,
    this.rightWidthListenable,
    this.minLeftWidth = 236,
    this.minRightWidth = 224,
    this.maxLeftWidth = 520,
    this.maxRightWidth = 520,
    this.defaultLeftWidth = 288,
    this.defaultRightWidth = 288,
    this.dualMode = false,
    this.dualSideRatio = 0.4,
    this.dualSideRatioListenable,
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
  final ValueListenable<double>? leftWidthListenable;
  final ValueListenable<double>? rightWidthListenable;
  final double minLeftWidth;
  final double minRightWidth;
  final double maxLeftWidth;
  final double maxRightWidth;
  final double defaultLeftWidth;
  final double defaultRightWidth;
  final bool dualMode;
  final double dualSideRatio;
  final ValueListenable<double>? dualSideRatioListenable;
  final double defaultDualSideRatio;
  final ValueChanged<double>? onLeftWidthChanged;
  final ValueChanged<double>? onRightWidthChanged;
  final ValueChanged<double>? onDualSideRatioChanged;

  @override
  State<VlSplitPane> createState() => _VlSplitPaneState();
}

class _VlSplitPaneState extends State<VlSplitPane>
    with TickerProviderStateMixin {
  static const double _sashWidth = 10;

  late final VlSpring _leftSpring;
  late final VlSpring _rightSpring;
  final ValueNotifier<double?> _liveLeftW = ValueNotifier<double?>(null);
  final ValueNotifier<double?> _liveRightW = ValueNotifier<double?>(null);
  final ValueNotifier<double?> _liveDualRatio = ValueNotifier<double?>(null);

  late bool _wantLeft;
  late bool _wantRight;
  double _dragStartGlobalX = 0;
  double _dragStartVal = 0;

  bool _targetLeftVisible(VlSplitPane w) =>
      w.left != null &&
      (w.dualMode
          ? !(w.rightVisible && w.right != null) && w.leftVisible
          : w.leftVisible);

  bool _targetRightVisible(VlSplitPane w) => w.right != null && w.rightVisible;

  @override
  void initState() {
    super.initState();
    _wantLeft = _targetLeftVisible(widget);
    _wantRight = _targetRightVisible(widget);
    _leftSpring = VlSpring(this, _wantLeft ? 1.0 : 0.0);
    _rightSpring = VlSpring(this, _wantRight ? 1.0 : 0.0);
  }

  @override
  void didUpdateWidget(covariant VlSplitPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = mounted && VlMotion.reducedOf(context);
    final enteredDual = widget.dualMode && !oldWidget.dualMode;
    final nextLeft = _targetLeftVisible(widget);
    if (nextLeft != _wantLeft) {
      _wantLeft = nextLeft;
      if (reduced || (enteredDual && !nextLeft)) {
        _leftSpring.jumpTo(nextLeft ? 1.0 : 0.0);
      } else {
        _leftSpring.springTo(
          nextLeft ? 1.0 : 0.0,
          VlSprings.pane,
          endsOnArrival: true,
        );
      }
    }
    final nextRight = _targetRightVisible(widget);
    if (nextRight != _wantRight) {
      _wantRight = nextRight;
      if (reduced || (enteredDual && !nextRight)) {
        _rightSpring.jumpTo(nextRight ? 1.0 : 0.0);
      } else {
        _rightSpring.springTo(
          nextRight ? 1.0 : 0.0,
          VlSprings.pane,
          endsOnArrival: true,
        );
      }
    }
  }

  @override
  void dispose() {
    _liveLeftW.dispose();
    _liveRightW.dispose();
    _liveDualRatio.dispose();
    _leftSpring.dispose();
    _rightSpring.dispose();
    super.dispose();
  }

  Widget _buildAnimatedSide({
    required double targetW,
    required double t,
    required bool isLeft,
    required VlThemeTokens tokens,
    required Widget child,
  }) {
    if (t <= 0.001 || targetW <= 0) return const SizedBox.shrink();
    final op = t.clamp(0.0, 1.0);
    final dx = (1.0 - op) * (isLeft ? -28.0 : 28.0);
    return SizedBox(
      width: targetW * op,
      child: ClipRect(
        child: OverflowBox(
          minWidth: targetW,
          maxWidth: targetW,
          alignment: isLeft ? Alignment.centerRight : Alignment.centerLeft,
          child: Opacity(
            opacity: op,
            child: Transform.translate(
              offset: Offset(dx, 0),
              child: Container(color: tokens.bgSurface, child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedSash({
    required double t,
    required ValueChanged<double> onDragStart,
    required ValueChanged<double> onDragUpdate,
    required VoidCallback onDragEnd,
    required VoidCallback onReset,
  }) {
    if (t <= 0.001) return const SizedBox.shrink();
    final op = t.clamp(0.0, 1.0);
    return SizedBox(
      width: _sashWidth * op,
      child: ClipRect(
        child: OverflowBox(
          minWidth: _sashWidth,
          maxWidth: _sashWidth,
          alignment: Alignment.center,
          child: Opacity(
            opacity: op,
            child: _Sash(
              onDragStart: onDragStart,
              onDragUpdate: onDragUpdate,
              onDragEnd: onDragEnd,
              onReset: onReset,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final cachedLeft = widget.left != null
        ? RepaintBoundary(child: widget.left!)
        : null;
    final cachedRight = widget.right != null
        ? RepaintBoundary(child: widget.right!)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        final actW = widget.activity != null ? scale.activityBarWidth : 0.0;

        return AnimatedBuilder(
          animation: Listenable.merge([
            _leftSpring,
            _rightSpring,
            _liveLeftW,
            _liveRightW,
            _liveDualRatio,
            ?widget.leftWidthListenable,
            ?widget.rightWidthListenable,
            ?widget.dualSideRatioListenable,
          ]),
          builder: (context, centerChild) {
            final lt = _leftSpring.value.clamp(0.0, 1.0);
            final rt = _rightSpring.value.clamp(0.0, 1.0);

            if (widget.dualMode) {
              final avail = math.max(360.0, totalW - actW - _sashWidth);
              final activeRatio =
                  (_liveDualRatio.value ??
                          widget.dualSideRatioListenable?.value ??
                          widget.dualSideRatio)
                      .clamp(0.28, 0.62);
              final sideW = (avail * activeRatio).roundToDouble();

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?widget.activity,
                  if (cachedLeft != null) ...[
                    _buildAnimatedSide(
                      targetW: sideW,
                      t: lt,
                      isLeft: true,
                      tokens: t,
                      child: cachedLeft,
                    ),
                    _buildAnimatedSash(
                      t: lt,
                      onDragStart: (gx) {
                        _dragStartGlobalX = gx;
                        _dragStartVal = activeRatio * avail;
                        _liveDualRatio.value = activeRatio;
                      },
                      onDragUpdate: (gx) {
                        final px = _dragStartVal + (gx - _dragStartGlobalX);
                        _liveDualRatio.value = (px / avail).clamp(0.28, 0.62);
                      },
                      onDragEnd: () {
                        final committed = _liveDualRatio.value;
                        if (committed != null) {
                          widget.onDualSideRatioChanged?.call(committed);
                        }
                        _liveDualRatio.value = null;
                      },
                      onReset: () => widget.onDualSideRatioChanged?.call(
                        widget.defaultDualSideRatio,
                      ),
                    ),
                  ],
                  Expanded(child: centerChild!),
                  if (cachedRight != null) ...[
                    _buildAnimatedSash(
                      t: rt,
                      onDragStart: (gx) {
                        _dragStartGlobalX = gx;
                        _dragStartVal = activeRatio * avail;
                        _liveDualRatio.value = activeRatio;
                      },
                      onDragUpdate: (gx) {
                        final px = _dragStartVal - (gx - _dragStartGlobalX);
                        _liveDualRatio.value = (px / avail).clamp(0.28, 0.62);
                      },
                      onDragEnd: () {
                        final committed = _liveDualRatio.value;
                        if (committed != null) {
                          widget.onDualSideRatioChanged?.call(committed);
                        }
                        _liveDualRatio.value = null;
                      },
                      onReset: () => widget.onDualSideRatioChanged?.call(
                        widget.defaultDualSideRatio,
                      ),
                    ),
                    _buildAnimatedSide(
                      targetW: sideW,
                      t: rt,
                      isLeft: false,
                      tokens: t,
                      child: cachedRight,
                    ),
                  ],
                ],
              );
            }

            final double baseMaxL = math.min(
              widget.maxLeftWidth,
              math.max(widget.minLeftWidth, totalW - actW - 320),
            );
            final double leftW = cachedLeft != null
                ? (_liveLeftW.value ??
                          widget.leftWidthListenable?.value ??
                          widget.leftWidth)
                      .clamp(widget.minLeftWidth, baseMaxL)
                      .toDouble()
                : 0.0;
            final double baseMaxR = math.min(
              widget.maxRightWidth,
              math.max(widget.minRightWidth, totalW - actW - leftW * lt - 300),
            );
            final double rightW = cachedRight != null
                ? (_liveRightW.value ??
                          widget.rightWidthListenable?.value ??
                          widget.rightWidth)
                      .clamp(widget.minRightWidth, baseMaxR)
                      .toDouble()
                : 0.0;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?widget.activity,
                if (cachedLeft != null) ...[
                  _buildAnimatedSide(
                    targetW: leftW,
                    t: lt,
                    isLeft: true,
                    tokens: t,
                    child: cachedLeft,
                  ),
                  _buildAnimatedSash(
                    t: lt,
                    onDragStart: (gx) {
                      _dragStartGlobalX = gx;
                      _dragStartVal = leftW;
                      _liveLeftW.value = leftW;
                    },
                    onDragUpdate: (gx) {
                      final maxAllowed = math.min(
                        widget.maxLeftWidth,
                        math.max(
                          widget.minLeftWidth,
                          totalW - actW - rightW * rt - 320,
                        ),
                      );
                      _liveLeftW.value =
                          (_dragStartVal + (gx - _dragStartGlobalX))
                              .clamp(widget.minLeftWidth, maxAllowed)
                              .toDouble();
                    },
                    onDragEnd: () {
                      final committed = _liveLeftW.value;
                      if (committed != null) {
                        widget.onLeftWidthChanged?.call(committed);
                      }
                      _liveLeftW.value = null;
                    },
                    onReset: () => widget.onLeftWidthChanged?.call(
                      widget.defaultLeftWidth,
                    ),
                  ),
                ],
                Expanded(child: centerChild!),
                if (cachedRight != null) ...[
                  _buildAnimatedSash(
                    t: rt,
                    onDragStart: (gx) {
                      _dragStartGlobalX = gx;
                      _dragStartVal = rightW;
                      _liveRightW.value = rightW;
                    },
                    onDragUpdate: (gx) {
                      final maxAllowed = math.min(
                        widget.maxRightWidth,
                        math.max(
                          widget.minRightWidth,
                          totalW - actW - leftW * lt - 300,
                        ),
                      );
                      _liveRightW.value =
                          (_dragStartVal - (gx - _dragStartGlobalX))
                              .clamp(widget.minRightWidth, maxAllowed)
                              .toDouble();
                    },
                    onDragEnd: () {
                      final committed = _liveRightW.value;
                      if (committed != null) {
                        widget.onRightWidthChanged?.call(committed);
                      }
                      _liveRightW.value = null;
                    },
                    onReset: () => widget.onRightWidthChanged?.call(
                      widget.defaultRightWidth,
                    ),
                  ),
                  _buildAnimatedSide(
                    targetW: rightW,
                    t: rt,
                    isLeft: false,
                    tokens: t,
                    child: cachedRight,
                  ),
                ],
              ],
            );
          },
          child: RepaintBoundary(child: widget.center),
        );
      },
    );
  }
}

class _Sash extends StatefulWidget {
  const _Sash({
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onReset,
  });
  final ValueChanged<double> onDragStart;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onReset;

  @override
  State<_Sash> createState() => _SashState();
}

class _SashState extends State<_Sash> {
  bool _hover = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final active = _hover || _dragging;

    return MouseRegion(
      cursor: SystemMouseCursors.resizeLeftRight,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: widget.onReset,
        onHorizontalDragStart: (d) {
          setState(() => _dragging = true);
          widget.onDragStart(d.globalPosition.dx);
        },
        onHorizontalDragUpdate: (d) => widget.onDragUpdate(d.globalPosition.dx),
        onHorizontalDragEnd: (_) {
          setState(() => _dragging = false);
          widget.onDragEnd();
        },
        onHorizontalDragCancel: () {
          setState(() => _dragging = false);
          widget.onDragEnd();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: VlMotion.decel,
          width: 10,
          color: active ? t.primary.soft : t.bgTitlebar,
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: VlMotion.decel,
            width: active ? 10 : 4,
            height: active ? 92 : 52,
            decoration: BoxDecoration(
              color: active ? t.primary.base : t.sashHandle,
              borderRadius: BorderRadius.circular(active ? 0 : 2),
            ),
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
    this.mobileDrawerDisabled = false,
    this.mobileDrawerCornerRadius = 0.0,
    this.mobileBackProgress,
    this.onMobileDrawerChanged,
    this.dualMode = false,
    this.leftVisible = true,
    this.rightVisible = false,
    this.leftWidth = 288,
    this.rightWidth = 288,
    this.dualSideRatio = 0.4,
    this.leftWidthListenable,
    this.rightWidthListenable,
    this.dualSideRatioListenable,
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
    this.mobileDockProgress,
    this.mobileOverlay,
    this.mobileOverlayProgress,
    this.mobileHeaderController,
  });

  final bool isMobile;
  final bool mobileDrawerOpen;
  final bool mobileDrawerDisabled;
  final double mobileDrawerCornerRadius;
  final ValueListenable<double>? mobileBackProgress;
  final ValueChanged<bool>? onMobileDrawerChanged;
  final bool dualMode;
  final bool leftVisible;
  final bool rightVisible;
  final double leftWidth;
  final double rightWidth;
  final double dualSideRatio;
  final ValueListenable<double>? leftWidthListenable;
  final ValueListenable<double>? rightWidthListenable;
  final ValueListenable<double>? dualSideRatioListenable;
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

  /// Optional live expansion progress (`0.0` = docked, `1.0` = full) reported
  /// by [VlDockSheet.expandProgressNotifier]. Smoothly scales the underlying
  /// mobile page surface down to `0.94` while the sheet expands.
  final ValueListenable<double>? mobileDockProgress;
  final Widget? mobileOverlay;
  final ValueListenable<double>? mobileOverlayProgress;
  final VlExpandableHeaderController? mobileHeaderController;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;

    if (isMobile) {
      final scale = context.vlScale;
      final safeTop = MediaQuery.paddingOf(context).top;
      final collapsedBarH = scale.rowHeight + scale.panePad * 2 + safeTop;
      const bottomBlurSigma = 20.0;
      final bottomSolidExtent = mobileDock != null
          ? VlDockSheet.dockedClearance(context, extraGap: 0.0) * 0.62
          : 0.0;
      final baseSurface = VlMotionOverlay(
        child: ColoredBox(
          color: t.bgBase,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (mobileHeaderController != null && titlebar != null) ...[
                Positioned.fill(
                  top: 0,
                  child: VlExpandableHeaderTopInset(
                    topClearance: collapsedBarH,
                    child: ClipRect(
                      child: VlExpandableHeaderBodyShift(
                        controller: mobileHeaderController!,
                        child: center,
                      ),
                    ),
                  ),
                ),
                Positioned(top: 0, left: 0, right: 0, child: titlebar!),
              ] else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?titlebar,
                    Expanded(child: center),
                  ],
                ),
              if (mobileDock != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: bottomSolidExtent + bottomBlurSigma * 3.4,
                  child: VlBlurredEdgeScrim(
                    color: t.bgBase,
                    origin: VlEdgeScrimOrigin.bottom,
                    solidExtent: bottomSolidExtent,
                    blurSigma: bottomBlurSigma,
                  ),
                ),
            ],
          ),
        ),
      );

      final Widget scaledSurface = mobileDockProgress == null
          ? baseSurface
          : AnimatedBuilder(
              animation: mobileDockProgress!,
              child: baseSurface,
              builder: (context, child) {
                final reduced = VlMotion.reducedOf(context);
                final p = mobileDockProgress!.value.clamp(0.0, 1.0);
                final active = !reduced && p > 0.002;
                final surfaceScale = active ? 1.0 - 0.06 * p : 1.0;
                final devR = mobileDrawerCornerRadius.clamp(0.0, 200.0);
                final cornerR = !active
                    ? 0.0
                    : (devR > 0.5 ? devR : 14.0 * p);
                final recessedBg = !active
                    ? t.bgBase
                    : (t.isDark
                          ? Color.lerp(t.bgBase, Colors.black, 0.55 * p)!
                          : Color.lerp(t.bgBase, t.bgActivity, p)!);
                return ColoredBox(
                  color: recessedBg,
                  child: Transform.scale(
                    scale: surfaceScale,
                    alignment: Alignment.center,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: cornerR > 0.5
                            ? BorderRadius.circular(cornerR)
                            : null,
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.12 * p,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: cornerR > 0.5
                            ? BorderRadius.circular(cornerR)
                            : BorderRadius.zero,
                        clipBehavior: cornerR > 0.5
                            ? Clip.antiAlias
                            : Clip.none,
                        child: child,
                      ),
                    ),
                  ),
                );
              },
            );

      return VlPushDrawer(
        open: mobileDrawerOpen,
        disabled: mobileDrawerDisabled,
        contentCornerRadius: mobileDrawerCornerRadius,
        backProgress: mobileBackProgress,
        onOpenChanged: onMobileDrawerChanged ?? (_) {},
        drawer: mobileDrawer ?? const SizedBox.shrink(),
        overlay: mobileOverlay,
        overlayParallaxProgress: mobileOverlayProgress,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: scaledSurface),
            ?mobileDock,
          ],
        ),
      );
    }

    final safePadding = MediaQuery.paddingOf(context);
    return VlMotionOverlay(
      child: Container(
        color: t.bgBase,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?titlebar,
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: safePadding.left,
                  right: safePadding.right,
                ),
                child: VlSplitPane(
                  activity: activity,
                  left: left,
                  center: center,
                  right: right,
                  leftVisible: leftVisible,
                  rightVisible: rightVisible,
                  leftWidth: leftWidth,
                  rightWidth: rightWidth,
                  leftWidthListenable: leftWidthListenable,
                  rightWidthListenable: rightWidthListenable,
                  dualMode: dualMode,
                  dualSideRatio: dualSideRatio,
                  dualSideRatioListenable: dualSideRatioListenable,
                  onLeftWidthChanged: onLeftWidthChanged,
                  onRightWidthChanged: onRightWidthChanged,
                  onDualSideRatioChanged: onDualSideRatioChanged,
                ),
              ),
            ),
            ?statusbar,
          ],
        ),
      ),
    );
  }
}
