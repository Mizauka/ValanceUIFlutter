import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart'
    show SchedulerBinding, SchedulerPhase, Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_elastic_press.dart';
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
import 'vl_dock_sheet_metrics.dart';

export 'vl_dock_sheet_metrics.dart'
    show VlDockDetent, VlDockSheetFrame, VlDockSheetMetrics, VlDockStyle;

/// Inherited configuration propagating the active [VlDockStyle] (`floating` vs
/// `flush`) to descendant [VlDockSheet], [VlBottomDock], and
/// [VlDockSheet.dockedClearance] lookups.
class VlDockStyleScope extends InheritedWidget {
  const VlDockStyleScope({
    super.key,
    required this.style,
    required super.child,
  });

  final VlDockStyle style;

  static VlDockStyle of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VlDockStyleScope>()
          ?.style ??
      VlDockStyle.floating;

  @override
  bool updateShouldNotify(VlDockStyleScope oldWidget) => style != oldWidget.style;
}

typedef VlDockNavMotion = ({bool pressed, bool dragging, Offset follow});

/// Internal Inherited bridge allowing an embedded [VlBottomDock] to report
/// continuous press and 2D spring-follow offsets to its hosting [VlDockSheet]
/// without triggering widget rebuilds, and letting [VlDockSheet] forward its
/// active [style] and bottom safe-area inset in flush mode.
class VlDockSheetNavBridge extends InheritedWidget {
  const VlDockSheetNavBridge({
    super.key,
    required this.motion,
    this.style = VlDockStyle.floating,
    this.flushBottomInset = 0.0,
    required super.child,
  });

  final ValueNotifier<VlDockNavMotion> motion;
  final VlDockStyle style;
  final double flushBottomInset;

  static VlDockSheetNavBridge? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VlDockSheetNavBridge>();

  @override
  bool updateShouldNotify(VlDockSheetNavBridge oldWidget) =>
      motion != oldWidget.motion ||
      style != oldWidget.style ||
      (flushBottomInset - oldWidget.flushBottomInset).abs() > 0.1;
}

/// Floating geometric bottom dock sheet with FlClash/UIKit analytical spring
/// settling, velocity projection (`0.099s`), asymptotic rubber-band damping,
/// exact 3-layer concentric radii, and zero-rebuild embedded dock follow.
class VlDockSheet extends StatefulWidget {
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
    this.halfRatio = 0.58,
    this.fullRatio = 0.88,
    this.expandedTopRadius,
    this.expandedBottomRadius = 0.0,
    this.style,
    this.backProgress,
    this.expandProgressNotifier,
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
  final double? expandedTopRadius;
  final double expandedBottomRadius;

  /// Optional explicit dock visual mode (`floating` vs `flush`). When omitted,
  /// inherits from the nearest [VlDockStyleScope] (defaulting to `floating`).
  final VlDockStyle? style;

  /// Android predictive-back progress (0..1). Seeks the same height track as
  /// the normal detent spring so the sheet follows the finger directly.
  final ValueListenable<double>? backProgress;

  /// Optional live expansion ratio (`0.0` = docked, `1.0` = full) updated with
  /// zero parent rebuilds so [VlWorkbenchShell] can scale down the underlying
  /// surface to `0.94` in lockstep with sheet expansion.
  final ValueNotifier<double>? expandProgressNotifier;
  final Widget? navBar;
  final Widget child;

  static double floatingSafeLift(double safeBottom) =>
      VlDockSheetMetrics.floatingSafeLift(safeBottom);

  /// Total vertical clearance from the viewport bottom required so scrollable
  /// lists behind a docked [VlDockSheet] are never obscured.
  static double dockedClearance(
    BuildContext context, {
    VlDockStyle? style,
    bool hasNav = true,
    double extraGap = 16.0,
  }) {
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    return VlDockSheetMetrics.computeDockedClearance(
      style: style ?? VlDockStyleScope.of(context),
      platform: Theme.of(context).platform,
      viewportWidth: media.size.width,
      dockCapsuleHeight: scale.dockCapsuleHeight,
      dockFloatingInset: scale.dockFloatingInset,
      paddingBottom: media.padding.bottom,
      viewPaddingBottom: media.viewPadding.bottom,
      imeBottom: media.viewInsets.bottom,
      hasNav: hasNav,
      extraGap: extraGap,
    );
  }

  @override
  State<VlDockSheet> createState() => _VlDockSheetState();
}

class _VlDockSheetState extends State<VlDockSheet>
    with TickerProviderStateMixin {
  final ValueNotifier<double> _height = ValueNotifier<double>(114.0);
  final ValueNotifier<bool> _handleHover = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _detentPressing = ValueNotifier<bool>(false);
  final ValueNotifier<VlDockNavMotion> _navMotion =
      ValueNotifier<VlDockNavMotion>((
        pressed: false,
        dragging: false,
        follow: Offset.zero,
      ));
  late final VlSpring _navScaleSpring = VlSpring(this, 1.0);

  late final Ticker _ticker;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _hasHeightInit = false;
  bool _isDragging = false;
  double _dragStartGlobalY = 0;
  double _dragStartH = 0;
  double _dragRawH = 0;

  double _dockedH = 114;
  double _halfH = 420;
  double _fullH = 660;

  // Predictive back seeks the real sheet height track (the same one used by
  // the normal detent spring) rather than adding a separate translate/scale.
  bool _backDriving = false;
  double? _backBaseH;

  final VlFocusMemory _focusMemory = VlFocusMemory();
  final FocusScopeNode _sheetFocusScope = FocusScopeNode(
    debugLabel: 'VlDockSheetScope',
  );

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _navMotion.addListener(_onNavMotionChanged);
    _height.addListener(_syncExpandProgress);
    widget.backProgress?.addListener(_onBackProgress);
  }

  void _writeProgress(ValueNotifier<double>? notifier, double value) {
    if (notifier == null) return;
    if ((notifier.value - value).abs() <= 1e-4) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if ((notifier.value - value).abs() > 1e-4) {
          notifier.value = value;
        }
      });
    } else {
      notifier.value = value;
    }
  }

  void _syncExpandProgress() {
    final rawH = _isDragging ? _dragRawH : _height.value;
    final span = math.max(1.0, _fullH - _dockedH);
    final ratio = ((math.max(_dockedH, rawH) - _dockedH) / span).clamp(
      0.0,
      1.0,
    );
    _writeProgress(widget.expandProgressNotifier, ratio);
  }

  void _onBackProgress() {
    final progress = (widget.backProgress?.value ?? 0.0).clamp(0.0, 1.0);
    if (widget.detent == VlDockDetent.docked) {
      _backDriving = false;
      _backBaseH = null;
      return;
    }
    if (progress <= 0.0001) {
      if (_backDriving && _backBaseH != null) {
        _height.value = _backBaseH!;
      }
      _backDriving = false;
      _backBaseH = null;
      return;
    }
    if (_isDragging) return;
    if (!_backDriving) {
      _backDriving = true;
      _backBaseH = _height.value;
      _stopSpring();
    }
    final base = _backBaseH ?? _height.value;
    _height.value = (base + (_dockedH - base) * progress).clamp(
      _dockedH,
      _fullH,
    );
  }

  void _onNavMotionChanged() {
    if (mounted && VlMotion.reducedOf(context)) {
      if ((_navScaleSpring.value - 1.0).abs() > 1e-4) {
        _navScaleSpring.jumpTo(1.0);
      }
      return;
    }
    final m = _navMotion.value;
    final active = m.pressed || m.dragging;
    final nextScale = active ? 1.02 : 1.0;
    if ((_navScaleSpring.target - nextScale).abs() > 1e-4) {
      _navScaleSpring.springTo(
        nextScale,
        active ? VlSprings.press : VlSprings.edgeReturn,
        velocity: active ? null : 0.0,
        endsOnArrival: !active,
      );
    }
  }

  @override
  void dispose() {
    widget.backProgress?.removeListener(_onBackProgress);
    _height.removeListener(_syncExpandProgress);
    _navMotion.removeListener(_onNavMotionChanged);
    _ticker.dispose();
    _navScaleSpring.dispose();
    _height.dispose();
    _handleHover.dispose();
    _detentPressing.dispose();
    _navMotion.dispose();
    _sheetFocusScope.dispose();
    super.dispose();
  }

  double _targetForDetent(
    VlDockDetent detent,
    double dockedH,
    double halfH,
    double fullH,
  ) => switch (detent) {
    VlDockDetent.docked => dockedH,
    VlDockDetent.half => halfH,
    VlDockDetent.full => fullH,
  };

  void _settleTo(double target, {double? velocity, required bool overshoots}) {
    if (mounted && VlMotion.reducedOf(context)) {
      _stopSpring();
      _height.value = target;
      return;
    }
    final current = _height.value;
    final currentVel = (_spring != null && _ticker.isActive)
        ? _spring!.dx(_now - _start)
        : 0.0;
    final initVel = velocity ?? currentVel;
    final distance = target - current;
    if (distance.abs() < vlSheetSettleTolerance.distance &&
        initVel.abs() < vlSheetSettleTolerance.velocity) {
      _stopSpring();
      _height.value = target;
      return;
    }
    final launch = vlLaunchSheetSpring(
      distance,
      initVel,
      overshoots: overshoots,
    );
    _spring = VlSheetSpring(
      from: current,
      to: target,
      velocity: launch.velocity,
      ratio: launch.ratio,
    );
    if (_ticker.isActive) {
      _start = _now;
      _firstTick = false;
      return;
    }
    _now = 0.0;
    _start = 0.0;
    _firstTick = true;
    _ticker.start();
  }

  void _stopSpring() {
    _spring = null;
    if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  void _onTick(Duration elapsed) {
    final spring = _spring;
    if (spring == null) {
      _ticker.stop();
      return;
    }
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_firstTick) {
      _firstTick = false;
      _start = _now <= 0 ? -1 / 60 : _now - 1 / 60;
    }
    final t = _now - _start;
    if (spring.isDone(t)) {
      _height.value = spring.to;
      _stopSpring();
    } else {
      _height.value = spring.x(t);
    }
  }

  @override
  void didUpdateWidget(covariant VlDockSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backProgress != widget.backProgress) {
      oldWidget.backProgress?.removeListener(_onBackProgress);
      widget.backProgress?.addListener(_onBackProgress);
    }
    if (oldWidget.expandProgressNotifier != widget.expandProgressNotifier) {
      _writeProgress(oldWidget.expandProgressNotifier, 0.0);
      _syncExpandProgress();
    }
    if (oldWidget.detent == VlDockDetent.docked &&
        widget.detent != VlDockDetent.docked) {
      _focusMemory.capture();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.detent != VlDockDetent.docked &&
            !_sheetFocusScope.hasFocus) {
          _sheetFocusScope.requestFocus();
        }
      });
    } else if (oldWidget.detent != VlDockDetent.docked &&
        widget.detent == VlDockDetent.docked) {
      _dismissKeyboard();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.detent == VlDockDetent.docked) {
          _focusMemory.restore();
        }
      });
    }
    if (oldWidget.detent != widget.detent) {
      _backDriving = false;
      _backBaseH = null;
    }
    if (oldWidget.detent != widget.detent && _hasHeightInit && !_isDragging) {
      final nextTarget = _targetForDetent(
        widget.detent,
        _dockedH,
        _halfH,
        _fullH,
      );
      _settleTo(nextTarget, overshoots: false);
    }
  }

  void _toggleHeaderDetent() {
    if (widget.detent != VlDockDetent.docked) {
      _dismissKeyboard();
    }
    widget.onDetentChanged(
      widget.detent == VlDockDetent.docked
          ? VlDockDetent.half
          : VlDockDetent.docked,
    );
  }

  void _cycleDetent() {
    switch (widget.detent) {
      case VlDockDetent.docked:
        widget.onDetentChanged(VlDockDetent.half);
      case VlDockDetent.half:
        widget.onDetentChanged(VlDockDetent.full);
      case VlDockDetent.full:
        _dismissKeyboard();
        widget.onDetentChanged(VlDockDetent.docked);
    }
  }

  double _applyRubberBand(double val, double minH, double maxH) {
    if (val < minH) {
      return minH - vlRubberBand(minH - val, 42.0);
    }
    if (val > maxH) {
      return maxH + vlRubberBand(val - maxH, 42.0);
    }
    return val;
  }

  VlDockDetent _resolveTargetDetent({
    required double height,
    required double velocityHeight,
    required double dockedH,
    required double halfH,
    required double fullH,
  }) {
    final projected = height + velocityHeight * vlSheetProjectionTime;
    final candidates = [
      (VlDockDetent.docked, (projected - dockedH).abs()),
      (VlDockDetent.half, (projected - halfH).abs()),
      (VlDockDetent.full, (projected - fullH).abs()),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    var chosen = candidates.first.$1;

    // Preserve quick directional flick intent even on short throws.
    if (chosen == widget.detent && velocityHeight.abs() > 260) {
      if (velocityHeight > 0) {
        if (widget.detent == VlDockDetent.docked) {
          chosen = VlDockDetent.half;
        } else if (widget.detent == VlDockDetent.half) {
          chosen = VlDockDetent.full;
        }
      } else {
        if (widget.detent == VlDockDetent.full) {
          chosen = VlDockDetent.half;
        } else if (widget.detent == VlDockDetent.half) {
          chosen = VlDockDetent.docked;
        }
      }
    }
    return chosen;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final platform = Theme.of(context).platform;
    final reduced = VlMotion.reducedOf(context);
    final effectiveStyle = widget.style ?? VlDockStyleScope.of(context);
    final isFlush = effectiveStyle == VlDockStyle.flush;
    final cachedBody = RepaintBoundary(
      child: FocusScope(
        node: _sheetFocusScope,
        child: Container(color: t.bgBase, child: widget.child),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasNav = widget.navBar != null;
        final metrics = VlDockSheetMetrics.compute(
          style: effectiveStyle,
          platform: platform,
          hostWidth: constraints.maxWidth,
          hostHeight: constraints.maxHeight,
          paddingTop: media.padding.top,
          viewPaddingTop: media.viewPadding.top,
          paddingBottom: media.padding.bottom,
          viewPaddingBottom: media.viewPadding.bottom,
          imeBottom: media.viewInsets.bottom,
          hasNav: hasNav,
          dockCapsuleHeight: scale.dockCapsuleHeight,
          dockFloatingInset: scale.dockFloatingInset,
          halfRatio: widget.halfRatio,
          fullRatio: widget.fullRatio,
          expandedTopRadius: widget.expandedTopRadius,
          expandedBottomRadius: widget.expandedBottomRadius,
        );
        const outerBorderW = VlDockSheetMetrics.outerBorderWidth;
        final dockedH = metrics.dockedHeight;
        final halfH = metrics.halfHeight;
        final fullH = metrics.fullHeight;

        _dockedH = dockedH;
        _halfH = halfH;
        _fullH = fullH;

        final detentTarget = metrics.targetHeightFor(widget.detent);
        if (!_hasHeightInit) {
          _hasHeightInit = true;
          _height.value = detentTarget;
        } else if (!_isDragging && !_backDriving) {
          if (_spring == null) {
            if ((_height.value - detentTarget).abs() > 0.5) {
              _height.value = detentTarget;
            }
          } else if ((_spring!.to - detentTarget).abs() > 0.5) {
            _settleTo(detentTarget, overshoots: false);
          }
        }

        final isExpanded = widget.detent != VlDockDetent.docked;

        final navWidget = hasNav
            ? VlDockSheetNavBridge(
                motion: _navMotion,
                style: effectiveStyle,
                flushBottomInset: isFlush ? metrics.safeBottom : 0.0,
                child: widget.navBar!,
              )
            : null;

        return AnimatedBuilder(
          animation: Listenable.merge([_height, _handleHover]),
          builder: (context, bodyChild) {
            final rawActiveH = _isDragging ? _dragRawH : _height.value;
            final frame = metrics.frameForHeight(rawActiveH);
            final rubberDownOffset = frame.rubberDownOffset;
            final boxH = frame.boxHeight;
            final expandRatio = frame.expandRatio;
            final morphFactor = frame.morphFactor;

            final navFade = frame.navFade;
            final bodyFade = reduced ? (isExpanded ? 1.0 : 0.0) : frame.bodyFade;
            final navShrinkScale = reduced ? 1.0 : frame.navShrinkScale;

            final insetX = frame.insetX;
            final bottomOffset = frame.bottomOffset;
            final topRadius = frame.topRadius;
            final bottomRadius = frame.bottomRadius;
            final safePadBottom = frame.safePadBottom;
            final navPadX = frame.navPadX;
            final navPadTop = frame.navPadTop;
            final navPadBottom = frame.navPadBottom;
            final bodyKeyboardInset = frame.bodyKeyboardInset;

            final handleActive = _isDragging || _handleHover.value;
            final applyNavFollow =
                hasNav && !isFlush && !isExpanded && !_isDragging;

            // Seamless expanded sheet surface: remove distinct header background
            // fill by transitioning the outer shell directly to `t.bgBase`.
            final cardBg =
                Color.lerp(t.bgActivity, t.bgBase, morphFactor) ?? t.bgActivity;
            final headerH = frame.headerHeight;
            final headerBtnSize = frame.headerButtonSize;
            final headerIconSize = (headerBtnSize * 0.44).clamp(13.0, 17.0);
            final headerPadX = frame.headerPadX;
            final headerPadTop = frame.headerPadTop;
            final headerPadBottom = frame.headerPadBottom;
            final handleHeight = handleActive ? 5.0 : 4.0;
            final handleTop = ((headerPadTop - handleHeight) / 2.0).clamp(
              4.0,
              10.0,
            );
            final isFlushBorder = topRadius <= 0.5 && bottomRadius <= 0.5;
            final isExpandedBottomRounded =
                topRadius <= 0.5 && bottomRadius > 0.5;
            final effectiveBorderRadius = isFlushBorder
                ? null
                : BorderRadius.vertical(
                    top: Radius.circular(topRadius.clamp(0.0, 200.0)),
                    bottom: Radius.circular(bottomRadius.clamp(0.0, 200.0)),
                  );
            final sideBorderColor =
                Color.lerp(
                  t.dividerStrong,
                  t.dividerStrong.withValues(alpha: 0),
                  morphFactor,
                ) ??
                t.dividerStrong;
            final roundedBorderColor =
                Color.lerp(
                  t.dividerStrong,
                  t.isDark
                      ? t.dividerHairline.withValues(alpha: 0.55)
                      : t.dividerHairline.withValues(alpha: 0.0),
                  morphFactor,
                ) ??
                t.dividerStrong;

            final cardContainer = DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: effectiveBorderRadius,
                boxShadow: (!reduced && morphFactor > 0.02)
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: (t.isDark ? 0.36 : 0.14) * morphFactor,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, -4),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: effectiveBorderRadius ?? BorderRadius.zero,
                clipBehavior: effectiveBorderRadius != null
                    ? Clip.antiAlias
                    : Clip.none,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: effectiveBorderRadius,
                        border: isFlush
                            ? Border(
                                top: BorderSide(
                                  color: t.dividerStrong,
                                  width: outerBorderW,
                                ),
                              )
                            : isFlushBorder
                            ? Border(
                                top: BorderSide(
                                  color: t.dividerStrong,
                                  width: outerBorderW,
                                ),
                                left: BorderSide(
                                  color: sideBorderColor,
                                  width: outerBorderW,
                                ),
                                right: BorderSide(
                                  color: sideBorderColor,
                                  width: outerBorderW,
                                ),
                                bottom: BorderSide(
                                  color: sideBorderColor,
                                  width: outerBorderW,
                                ),
                              )
                            : isExpandedBottomRounded
                            ? null
                            : Border.all(
                                color: roundedBorderColor,
                                width: outerBorderW,
                              ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MouseRegion(
                          cursor: _isDragging
                              ? SystemMouseCursors.grabbing
                              : SystemMouseCursors.grab,
                          onEnter: (_) => _handleHover.value = true,
                          onExit: (_) => _handleHover.value = false,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _toggleHeaderDetent,
                            onVerticalDragStart: (d) {
                              _stopSpring();
                              _navScaleSpring.jumpTo(1.0);
                              _isDragging = true;
                              _dragStartGlobalY = d.globalPosition.dy;
                              _dragStartH = _height.value;
                              _dragRawH = _height.value;
                              setState(() {});
                            },
                            onVerticalDragUpdate: (d) {
                              final dy =
                                  d.globalPosition.dy - _dragStartGlobalY;
                              _dragRawH = _applyRubberBand(
                                _dragStartH - dy,
                                dockedH,
                                fullH,
                              );
                              _height.value = _dragRawH;
                            },
                            onVerticalDragEnd: (d) {
                              final finalH = _dragRawH.clamp(
                                dockedH - 42.0,
                                fullH + 42.0,
                              );
                              final velH = -(d.primaryVelocity ?? 0.0);
                              final next = _resolveTargetDetent(
                                height: finalH,
                                velocityHeight: velH,
                                dockedH: dockedH,
                                halfH: halfH,
                                fullH: fullH,
                              );
                              _isDragging = false;
                              _height.value = finalH;
                              final nextTarget = _targetForDetent(
                                next,
                                dockedH,
                                halfH,
                                fullH,
                              );
                              _settleTo(
                                nextTarget,
                                velocity: velH,
                                overshoots: false,
                              );
                              if (next == VlDockDetent.docked &&
                                  widget.detent != VlDockDetent.docked) {
                                _dismissKeyboard();
                              }
                              if (next != widget.detent) {
                                widget.onDetentChanged(next);
                              } else {
                                setState(() {});
                              }
                            },
                            onVerticalDragCancel: () {
                              _isDragging = false;
                              _settleTo(detentTarget, overshoots: false);
                              setState(() {});
                            },
                            child: SizedBox(
                              key: const ValueKey('vl-dock-sheet-header'),
                              height: headerH,
                              child: Stack(
                                children: [
                                  Positioned(
                                    top: handleTop,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        curve: VlMotion.decel,
                                        width: handleActive
                                            ? 64
                                            : (hasNav ? 48 : 38),
                                        height: handleHeight,
                                        decoration: BoxDecoration(
                                          color: (handleActive || hasNav)
                                              ? t.primary.base
                                              : t.sashHandle,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        headerPadX,
                                        headerPadTop,
                                        headerPadX,
                                        headerPadBottom,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                AnimatedContainer(
                                                  duration: VlMotion.normal,
                                                  curve: VlMotion.decel,
                                                  width: headerBtnSize,
                                                  height: headerBtnSize,
                                                  decoration: BoxDecoration(
                                                    color: isExpanded
                                                        ? t.secondary.base
                                                        : t.primary.base,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Center(
                                                    child: VlIcon(
                                                      widget.actionIcon,
                                                      size: headerIconSize,
                                                      color: isExpanded
                                                          ? t.secondary.ink
                                                          : t.primary.ink,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 9),
                                                Flexible(
                                                  child: Text(
                                                    widget.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: t.textPrimary,
                                                      fontSize: scale.fontBase,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                if (widget.badge != null) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 9,
                                                          vertical: 2,
                                                        ),
                                                    decoration: ShapeDecoration(
                                                      color: t.secondary.soft,
                                                      shape:
                                                          const StadiumBorder(),
                                                    ),
                                                    child: Text(
                                                      widget.badge!,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: t.secondary.text,
                                                        fontSize: scale.fontXs,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            child: VlElasticPress(
                                              enabled: !_isDragging,
                                              onPressedChanged: (active) {
                                                if (_detentPressing.value !=
                                                    active) {
                                                  _detentPressing.value =
                                                      active;
                                                }
                                              },
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: _cycleDetent,
                                                child: ValueListenableBuilder<bool>(
                                                  valueListenable:
                                                      _detentPressing,
                                                  builder: (context, pressing, _) {
                                                    final baseBg = isExpanded
                                                        ? t.primary.base
                                                        : t.bgElevated;
                                                    final btnBg = pressing
                                                        ? vlPressBrighten(
                                                            baseBg,
                                                            tokens: t,
                                                          )
                                                        : baseBg;
                                                    return AnimatedContainer(
                                                      key: const ValueKey(
                                                        'vl-dock-detent-btn',
                                                      ),
                                                      duration: pressing
                                                          ? VlMotion.fast
                                                          : VlMotion.normal,
                                                      curve: VlMotion.decel,
                                                      height: headerBtnSize,
                                                      width: headerBtnSize,
                                                      decoration: BoxDecoration(
                                                        color: btnBg,
                                                        shape: BoxShape.circle,
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: AnimatedSwitcher(
                                                        duration: reduced
                                                            ? VlMotion
                                                                  .reducedFade
                                                            : VlMotion.normal,
                                                        switchInCurve:
                                                            VlMotion.continuity,
                                                        switchOutCurve:
                                                            VlMotion.continuity,
                                                        transitionBuilder:
                                                            (
                                                              child,
                                                              anim,
                                                            ) => FadeTransition(
                                                              opacity: anim,
                                                              child: reduced
                                                                  ? child
                                                                  : ScaleTransition(
                                                                      scale: Tween<double>(
                                                                        begin:
                                                                            0.84,
                                                                        end:
                                                                            1.0,
                                                                      ).animate(
                                                                        anim,
                                                                      ),
                                                                      child:
                                                                          child,
                                                                    ),
                                                            ),
                                                        child: VlIcon(
                                                          key: ValueKey(
                                                            widget.detent,
                                                          ),
                                                          widget.detent ==
                                                                  VlDockDetent
                                                                      .docked
                                                              ? 'chevron-up'
                                                              : (widget.detent ==
                                                                        VlDockDetent
                                                                            .half
                                                                    ? 'expand'
                                                                    : 'chevron-down'),
                                                          size: headerIconSize,
                                                          color: isExpanded
                                                              ? t.primary.ink
                                                              : t.textPrimary,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.vertical(
                                  bottom: Radius.circular(
                                    isExpandedBottomRounded
                                        ? bottomRadius
                                        : math.max(
                                            0.0,
                                            bottomRadius - outerBorderW,
                                          ),
                                  ),
                                ),
                                child: ExcludeFocus(
                                  excluding: morphFactor < 0.05,
                                  child: IgnorePointer(
                                    ignoring: morphFactor < 0.05,
                                    child: Opacity(
                                      opacity: morphFactor.clamp(0.0, 1.0),
                                      child: ColoredBox(
                                        color: t.bgBase,
                                        child: AnimatedOpacity(
                                          opacity: bodyFade,
                                          duration: reduced
                                              ? VlMotion.reducedFade
                                              : Duration.zero,
                                          child: VlMotionOverlay(
                                            child: TickerMode(
                                              enabled: morphFactor > 0.02,
                                              child: LayoutBuilder(
                                                builder: (context, bodyConstraints) {
                                                  final layout =
                                                      VlDockSheetMetrics.resolveBodyLayout(
                                                        availHeight:
                                                            bodyConstraints
                                                                .maxHeight,
                                                        bodyKeyboardInset:
                                                            bodyKeyboardInset,
                                                      );
                                                  return Padding(
                                                    padding: EdgeInsets.only(
                                                      bottom: layout.padBottom,
                                                    ),
                                                    child: MediaQuery.removeViewInsets(
                                                      context: context,
                                                      removeBottom: true,
                                                      child: OverflowBox(
                                                        alignment:
                                                            Alignment.topCenter,
                                                        minWidth:
                                                            bodyConstraints
                                                                .maxWidth,
                                                        maxWidth:
                                                            bodyConstraints
                                                                .maxWidth,
                                                        minHeight:
                                                            layout.targetHeight,
                                                        maxHeight:
                                                            layout.targetHeight,
                                                        child: bodyChild!,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (navWidget != null)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: isFlush ? 0.0 : safePadBottom,
                                  child: IgnorePointer(
                                    ignoring: morphFactor > 0.05,
                                    child: ExcludeFocus(
                                      excluding: morphFactor > 0.05,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: isFlush
                                              ? null
                                              : LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    cardBg.withValues(
                                                      alpha: 0.0,
                                                    ),
                                                    cardBg.withValues(
                                                      alpha:
                                                          0.88 *
                                                          morphFactor.clamp(
                                                            0.0,
                                                            1.0,
                                                          ) *
                                                          navFade,
                                                    ),
                                                  ],
                                                ),
                                        ),
                                        child: Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            navPadX,
                                            navPadTop,
                                            navPadX,
                                            navPadBottom,
                                          ),
                                          child: Opacity(
                                            opacity: navFade,
                                            child: Transform.scale(
                                              scale: navShrinkScale,
                                              alignment: Alignment.center,
                                              child: navWidget,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (isExpandedBottomRounded)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: outerBorderW,
                        child: IgnorePointer(
                          child: ColoredBox(color: t.dividerStrong),
                        ),
                      ),
                  ],
                ),
              ),
            );

            final sheetCard = VlGestureIgnoreZone(
              child: AnimatedBuilder(
                animation: Listenable.merge([_navMotion, _navScaleSpring]),
                builder: (context, card) {
                  final followOffset = (applyNavFollow && !reduced)
                      ? _navMotion.value.follow
                      : Offset.zero;
                  final navScale = (applyNavFollow && !reduced)
                      ? _navScaleSpring.value
                      : 1.0;
                  return Transform.translate(
                    offset: Offset(
                      followOffset.dx,
                      followOffset.dy + rubberDownOffset,
                    ),
                    child: Transform.scale(
                      scale: navScale,
                      alignment: Alignment.bottomCenter,
                      child: card,
                    ),
                  );
                },
                child: cardContainer,
              ),
            );

            return VlMotionOverlay(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: expandRatio <= 0.02 && !_isDragging,
                      child: GestureDetector(
                        onTap: () {
                          _dismissKeyboard();
                          widget.onDetentChanged(VlDockDetent.docked);
                        },
                        child: AnimatedOpacity(
                          duration: reduced
                              ? VlMotion.reducedFade
                              : Duration.zero,
                          opacity: (expandRatio * 0.30).clamp(0.0, 1.0),
                          child: Container(color: Colors.black),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: insetX,
                    right: insetX,
                    bottom: bottomOffset,
                    height: boxH + safePadBottom,
                    child: sheetCard,
                  ),
                ],
              ),
            );
          },
          child: cachedBody,
        );
      },
    );
  }
}
