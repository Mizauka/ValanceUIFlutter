import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, VelocityTracker, kPrimaryMouseButton;
import 'package:flutter/scheduler.dart'
    show SchedulerBinding, SchedulerPhase, Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../navigation/vl_bottom_dock.dart' show VlBottomDock;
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
    this.splitCapsule = false,
    required super.child,
  });

  final ValueNotifier<VlDockNavMotion> motion;
  final VlDockStyle style;
  final double flushBottomInset;
  final bool splitCapsule;

  static VlDockSheetNavBridge? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VlDockSheetNavBridge>();

  @override
  bool updateShouldNotify(VlDockSheetNavBridge oldWidget) =>
      motion != oldWidget.motion ||
      style != oldWidget.style ||
      splitCapsule != oldWidget.splitCapsule ||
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
  // Coupled XY <-> Z elastic spring presets:
  // - XY tether tracks 2D pulls with lively elasticity
  // - XY return swings out on throw velocity then snaps cleanly back to center
  // - Z expand/collapse morphs the container elastically rather than linearly
  static final SpringDescription _xyTrackSpring =
      SpringDescription.withDampingRatio(mass: 1.0, stiffness: 520.0, ratio: 0.78);
  static final SpringDescription _xyReturnSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 480),
        bounce: 0.28,
      );
  static final SpringDescription _zPreLiftSpring =
      SpringDescription.withDampingRatio(mass: 1.0, stiffness: 320.0, ratio: 0.72);
  static final SpringDescription _zExpandSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 460),
        bounce: 0.22,
      );
  static final SpringDescription _zCollapseSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 390),
        bounce: 0.14,
      );

  final ValueNotifier<double> _height = ValueNotifier<double>(58.0);
  final ValueNotifier<bool> _handleHover = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _detentPressing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _triggerHover = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _triggerPressing = ValueNotifier<bool>(false);
  final ValueNotifier<VlDockNavMotion> _navMotion =
      ValueNotifier<VlDockNavMotion>((
        pressed: false,
        dragging: false,
        follow: Offset.zero,
      ));
  late final VlSpring _navScaleSpring = VlSpring(this, 1.0);
  late final VlSpring _morph = VlSpring(
    this,
    widget.detent == VlDockDetent.docked ? 0.0 : 1.0,
    rest: 1e-3,
  );
  late final VlSpring _dragX = VlSpring(this, 0.0, rest: 0.25);
  late final VlSpring _dragY = VlSpring(this, 0.0, rest: 0.25);

  late final Ticker _ticker;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _hasHeightInit = false;
  bool _headerDragging = false;
  bool _triggerDragging = false;
  bool _didPopOpenDuringDrag = false;
  bool get _isDragging => _headerDragging || _triggerDragging;

  double _dragStartGlobalY = 0;
  double _dragStartGlobalX = 0;
  double _dragStartH = 0;
  double _dragRawH = 0;
  Offset _panStartGlobal = Offset.zero;
  Offset _lastPanGlobal = Offset.zero;
  Duration _lastPanTime = Duration.zero;
  Offset _smoothedPanVel = Offset.zero;
  int? _triggerPointer;
  VelocityTracker? _triggerTracker;
  double _triggerMaxDist = 0.0;

  double _dockedH = 58;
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
    final rawH = _headerDragging ? _dragRawH : _height.value;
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
        _morph.jumpTo(1.0);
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
      _dragX.jumpTo(0.0);
      _dragY.jumpTo(0.0);
    }
    final base = _backBaseH ?? _height.value;
    final nextH = (base + (_dockedH - base) * progress).clamp(_dockedH, _fullH);
    _height.value = nextH;
    final span = math.max(1.0, _fullH - _dockedH);
    final expandRatio = ((nextH - _dockedH) / span).clamp(0.0, 1.0);
    _morph.jumpTo((expandRatio / 0.35).clamp(0.0, 1.0));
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
    _morph.dispose();
    _dragX.dispose();
    _dragY.dispose();
    _height.dispose();
    _handleHover.dispose();
    _detentPressing.dispose();
    _triggerHover.dispose();
    _triggerPressing.dispose();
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
      final reduced = mounted && VlMotion.reducedOf(context);
      final nextTarget = _targetForDetent(
        widget.detent,
        _dockedH,
        _halfH,
        _fullH,
      );
      final isOpeningFromDocked =
          oldWidget.detent == VlDockDetent.docked &&
          widget.detent != VlDockDetent.docked;
      final isClosingToDocked =
          oldWidget.detent != VlDockDetent.docked &&
          widget.detent == VlDockDetent.docked;
      final nearDocked = (_height.value - _dockedH).abs() < 24.0;
      _settleTo(
        nextTarget,
        velocity: (isOpeningFromDocked && nearDocked) ? 460.0 : null,
        overshoots: nextTarget > _height.value,
      );
      if (reduced) {
        _morph.jumpTo(widget.detent == VlDockDetent.docked ? 0.0 : 1.0);
        _dragX.jumpTo(0.0);
        _dragY.jumpTo(0.0);
      } else if (isOpeningFromDocked) {
        _morph.springTo(
          1.0,
          _zExpandSpring,
          velocity: math.max(_morph.velocity, 1.8),
        );
        _dragX.springTo(0.0, _xyReturnSpring);
        _dragY.springTo(0.0, _xyReturnSpring);
      } else if (isClosingToDocked) {
        _morph.springTo(0.0, _zCollapseSpring);
        _dragX.springTo(0.0, _xyReturnSpring);
        _dragY.springTo(0.0, _xyReturnSpring);
      } else {
        _morph.springTo(1.0, _zExpandSpring);
      }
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
          _morph.jumpTo(widget.detent == VlDockDetent.docked ? 0.0 : 1.0);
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
                splitCapsule: !isFlush,
                child: widget.navBar!,
              )
            : null;

        bool isPureDownwardVector(Offset v, {double minDown = 22.0}) =>
            v.dy > minDown && v.dy.abs() > v.dx.abs() * 1.4;

        void triggerElasticPopOpen({
          required Offset velocity,
          required Offset delta,
        }) {
          if (_didPopOpenDuringDrag) return;
          _didPopOpenDuringDrag = true;
          final speed = velocity.distance;
          final nextDetent = (-velocity.dy > 1100.0 && -delta.dy > 40.0)
              ? VlDockDetent.full
              : VlDockDetent.half;
          final nextTarget = _targetForDetent(nextDetent, dockedH, halfH, fullH);

          if (reduced) {
            _height.value = nextTarget;
            _morph.jumpTo(1.0);
            _dragX.jumpTo(0.0);
            _dragY.jumpTo(0.0);
          } else {
            // XY -> Z pop-open: launch Z elastically while letting the whole
            // expanding sheet carry real 2D throw momentum in the drag/flick
            // direction before Z's restoring spring pulls XY back to center.
            var throwVx = (velocity.dx * 0.44).clamp(-760.0, 760.0);
            var throwVy = (velocity.dy * 0.34).clamp(-560.0, 440.0);
            if (throwVx.abs() < 120.0 && delta.dx.abs() > 14.0) {
              throwVx = delta.dx.sign * 160.0;
            }
            if (throwVy.abs() < 100.0 && delta.dy.abs() > 14.0) {
              throwVy = delta.dy.sign * 130.0;
            }
            _dragX.springTo(0.0, _xyReturnSpring, velocity: throwVx);
            _dragY.springTo(0.0, _xyReturnSpring, velocity: throwVy);
            _morph.springTo(
              1.0,
              _zExpandSpring,
              velocity: (2.2 + speed / 550.0).clamp(2.2, 5.5),
            );
            _settleTo(
              nextTarget,
              velocity: math.max(560.0, speed * 0.72),
              overshoots: true,
            );
          }

          if (nextDetent != widget.detent) {
            widget.onDetentChanged(nextDetent);
          } else {
            setState(() {});
          }
        }

        // 2D elastic pointer handler on the docked `+` circle / flush FAB:
        // zero-slop Listener + VelocityTracker (matching VlBottomDock) so pixel-1
        // XY movement pulls the orb elastically, excites Z pre-lift, and pops
        // open on distance or sudden directional acceleration with XY momentum.
        void onTriggerPointerDown(PointerDownEvent e) {
          if (e.kind == PointerDeviceKind.mouse &&
              e.buttons != kPrimaryMouseButton) {
            return;
          }
          if (isExpanded || _triggerPointer != null) return;
          _triggerPointer = e.pointer;
          _triggerTracker = VelocityTracker.withKind(e.kind)
            ..addPosition(e.timeStamp, e.position);
          _panStartGlobal = e.position;
          _lastPanGlobal = e.position;
          _lastPanTime = e.timeStamp;
          _smoothedPanVel = Offset.zero;
          _triggerMaxDist = 0.0;
          _didPopOpenDuringDrag = false;
          _triggerPressing.value = true;
        }

        void onTriggerPointerMove(PointerMoveEvent e) {
          if (e.pointer != _triggerPointer) return;
          _triggerTracker?.addPosition(e.timeStamp, e.position);
          final delta = e.position - _panStartGlobal;
          final dist = delta.distance;
          if (dist > _triggerMaxDist) _triggerMaxDist = dist;

          final rawDtUs =
              e.timeStamp.inMicroseconds - _lastPanTime.inMicroseconds;
          final dt = rawDtUs > 1000 && rawDtUs < 250000
              ? rawDtUs / Duration.microsecondsPerSecond
              : 1 / 60;
          final step = e.position - _lastPanGlobal;
          final instVel = step / dt;
          final prevSpeed = _smoothedPanVel.distance;
          _smoothedPanVel =
              Offset.lerp(_smoothedPanVel, instVel, 0.55) ?? instVel;
          final speed = _smoothedPanVel.distance;
          final accel = (speed - prevSpeed) / dt;
          _lastPanGlobal = e.position;
          _lastPanTime = e.timeStamp;

          if (!_triggerDragging) {
            if (dist < 4.0) return;
            _triggerDragging = true;
            _triggerPressing.value = false;
            _stopSpring();
            _navScaleSpring.jumpTo(1.0);
          }

          if (_didPopOpenDuringDrag) {
            // Once Z has popped open, keep XY strongly centered (Z -> XY)
            // with only gentle damped sway if the finger keeps pulling.
            if (!reduced) {
              _dragX.springTo(
                vlRubberBand(delta.dx * 0.14, 18.0),
                _xyReturnSpring,
              );
              _dragY.springTo(
                vlRubberBand(delta.dy * 0.10, 14.0),
                _xyReturnSpring,
              );
            }
            return;
          }

          if (reduced) {
            if (!isPureDownwardVector(delta) &&
                (dist >= 44.0 || -delta.dy >= 34.0)) {
              triggerElasticPopOpen(velocity: _smoothedPanVel, delta: delta);
            }
            return;
          }

          final pureDown = isPureDownwardVector(delta);
          final tx = vlRubberBand(
            delta.dx * (pureDown ? 0.45 : 0.88),
            pureDown ? 24.0 : 56.0,
          );
          final ty = vlRubberBand(
            delta.dy * (pureDown ? 0.68 : 0.88),
            pureDown ? 42.0 : 60.0,
          );
          _dragX.springTo(tx, _xyTrackSpring);
          _dragY.springTo(ty, _xyTrackSpring);

          if (pureDown) {
            _morph.springTo(0.0, _zPreLiftSpring);
            return;
          }

          // XY -> Z pre-lift coupling: 2D pull tension lifts & swells Z
          // before crossing the snap-open threshold.
          final xyEnergy =
              ((dist / 50.0) + (speed / 1400.0) * 0.45).clamp(0.0, 1.0);
          _morph.springTo(0.18 * xyEnergy, _zPreLiftSpring);

          final crossedDistance = dist >= 44.0 || -delta.dy >= 34.0;
          final suddenAccel =
              (speed >= 500.0 && dist >= 16.0) ||
              (accel >= 2400.0 && speed >= 320.0 && dist >= 12.0);
          if (crossedDistance || suddenAccel) {
            final launchVel = instVel.distance >= _smoothedPanVel.distance
                ? instVel
                : _smoothedPanVel;
            triggerElasticPopOpen(velocity: launchVel, delta: delta);
          }
        }

        void onTriggerPointerUp(PointerUpEvent e) {
          if (e.pointer != _triggerPointer) return;
          final releaseVel =
              _triggerTracker?.getVelocity().pixelsPerSecond ?? _smoothedPanVel;
          final totalDelta = e.position - _panStartGlobal;
          final wasDragging = _triggerDragging;
          final wasPopped = _didPopOpenDuringDrag;
          final maxDist = _triggerMaxDist;
          _triggerPointer = null;
          _triggerTracker = null;
          _triggerDragging = false;
          _didPopOpenDuringDrag = false;
          if (_triggerPressing.value) _triggerPressing.value = false;

          if (!wasDragging && maxDist < 8.0) {
            widget.onDetentChanged(VlDockDetent.half);
            return;
          }

          if (!wasPopped) {
            final fastNonDownFlick =
                releaseVel.distance >= 320.0 &&
                !isPureDownwardVector(releaseVel, minDown: 180.0);
            if (fastNonDownFlick) {
              triggerElasticPopOpen(velocity: releaseVel, delta: totalDelta);
              return;
            }
            if (reduced) {
              _dragX.jumpTo(0.0);
              _dragY.jumpTo(0.0);
              _morph.jumpTo(0.0);
              _height.value = dockedH;
            } else {
              _dragX.springTo(
                0.0,
                _xyReturnSpring,
                velocity: (releaseVel.dx * 0.28).clamp(-420.0, 420.0),
              );
              _dragY.springTo(
                0.0,
                _xyReturnSpring,
                velocity: (releaseVel.dy * 0.28).clamp(-420.0, 420.0),
              );
              _morph.springTo(0.0, _zCollapseSpring);
              _settleTo(dockedH, overshoots: false);
            }
            setState(() {});
            return;
          }

          if (!reduced) {
            _dragX.springTo(0.0, _xyReturnSpring);
            _dragY.springTo(0.0, _xyReturnSpring);
          }
          setState(() {});
        }

        void onTriggerPointerCancel(PointerCancelEvent e) {
          if (e.pointer != _triggerPointer) return;
          final wasPopped = _didPopOpenDuringDrag;
          _triggerPointer = null;
          _triggerTracker = null;
          _triggerDragging = false;
          _didPopOpenDuringDrag = false;
          if (_triggerPressing.value) _triggerPressing.value = false;
          if (!wasPopped) {
            if (reduced) {
              _dragX.jumpTo(0.0);
              _dragY.jumpTo(0.0);
              _morph.jumpTo(0.0);
              _height.value = dockedH;
            } else {
              _dragX.springTo(0.0, _xyReturnSpring);
              _dragY.springTo(0.0, _xyReturnSpring);
              _morph.springTo(0.0, _zCollapseSpring);
              _settleTo(dockedH, overshoots: false);
            }
          } else if (!reduced) {
            _dragX.springTo(0.0, _xyReturnSpring);
            _dragY.springTo(0.0, _xyReturnSpring);
          }
          setState(() {});
        }

        // 2D elastic pan handler on the expanded sheet header:
        // vertical motion scrubs sheet height; sideways motion gives gentle
        // elastic sway that springs cleanly back to center on release.
        void startHeaderPan(DragStartDetails d) {
          _stopSpring();
          _navScaleSpring.jumpTo(1.0);
          _headerDragging = true;
          _dragStartGlobalY = d.globalPosition.dy;
          _dragStartGlobalX = d.globalPosition.dx;
          _dragStartH = _height.value;
          _dragRawH = _height.value;
          setState(() {});
        }

        void updateHeaderPan(DragUpdateDetails d) {
          final dy = d.globalPosition.dy - _dragStartGlobalY;
          final dx = d.globalPosition.dx - _dragStartGlobalX;
          _dragRawH = _applyRubberBand(_dragStartH - dy, dockedH, fullH);
          _height.value = _dragRawH;
          final collapseZone = math.max(1.0, (halfH - dockedH) * 0.55);
          final targetMorph = ((_dragRawH - dockedH) / collapseZone).clamp(
            0.0,
            1.0,
          );
          if (reduced) {
            _morph.jumpTo(targetMorph);
          } else {
            _morph.springTo(targetMorph, _xyTrackSpring);
            _dragX.springTo(vlRubberBand(dx * 0.20, 26.0), _xyTrackSpring);
          }
        }

        void endHeaderPan(DragEndDetails d) {
          final vel = d.velocity.pixelsPerSecond;
          final finalH = _dragRawH.clamp(dockedH - 42.0, fullH + 42.0);
          final velH = -vel.dy;
          final next = _resolveTargetDetent(
            height: finalH,
            velocityHeight: velH,
            dockedH: dockedH,
            halfH: halfH,
            fullH: fullH,
          );
          _headerDragging = false;
          _height.value = finalH;
          final nextTarget = _targetForDetent(next, dockedH, halfH, fullH);
          _settleTo(
            nextTarget,
            velocity: velH,
            overshoots: next != VlDockDetent.docked,
          );
          if (reduced) {
            _morph.jumpTo(next == VlDockDetent.docked ? 0.0 : 1.0);
            _dragX.jumpTo(0.0);
            _dragY.jumpTo(0.0);
          } else {
            _morph.springTo(
              next == VlDockDetent.docked ? 0.0 : 1.0,
              next == VlDockDetent.docked ? _zCollapseSpring : _zExpandSpring,
              velocity: next == VlDockDetent.docked
                  ? (-velH.abs() / 600.0).clamp(-4.0, -1.2)
                  : null,
            );
            _dragX.springTo(
              0.0,
              _xyReturnSpring,
              velocity: (vel.dx * 0.28).clamp(-480.0, 480.0),
            );
            _dragY.springTo(
              0.0,
              _xyReturnSpring,
              velocity: next == VlDockDetent.docked
                  ? (vel.dy * 0.14).clamp(-200.0, 280.0)
                  : 0.0,
            );
          }
          if (next == VlDockDetent.docked &&
              widget.detent != VlDockDetent.docked) {
            _dismissKeyboard();
          }
          if (next != widget.detent) {
            widget.onDetentChanged(next);
          } else {
            setState(() {});
          }
        }

        void cancelHeaderPan() {
          _headerDragging = false;
          _settleTo(detentTarget, overshoots: false);
          if (reduced) {
            _morph.jumpTo(isExpanded ? 1.0 : 0.0);
            _dragX.jumpTo(0.0);
            _dragY.jumpTo(0.0);
          } else {
            _morph.springTo(
              isExpanded ? 1.0 : 0.0,
              isExpanded ? _zExpandSpring : _zCollapseSpring,
            );
            _dragX.springTo(0.0, _xyReturnSpring);
            _dragY.springTo(0.0, _xyReturnSpring);
          }
          setState(() {});
        }

        return AnimatedBuilder(
          animation: Listenable.merge([
            _height,
            _morph,
            _dragX,
            _dragY,
            _handleHover,
            _triggerHover,
            _triggerPressing,
          ]),
          builder: (context, bodyChild) {
            final rawActiveH = _headerDragging ? _dragRawH : _height.value;
            final rawMorph = reduced
                ? (isExpanded ? 1.0 : 0.0)
                : _morph.value;
            final frame = metrics.frameForHeight(
              rawActiveH,
              morphOverride: rawMorph,
            );
            final rubberDownOffset = frame.rubberDownOffset;
            final expandRatio = frame.expandRatio;
            final morphFactor = frame.morphFactor;
            final morphOvershoot = reduced
                ? 0.0
                : (rawMorph - morphFactor).clamp(-0.08, 0.12);

            final navFade = reduced ? (isExpanded ? 0.0 : 1.0) : frame.navFade;
            final triggerFade = reduced
                ? (isExpanded ? 0.0 : 1.0)
                : frame.triggerFade;
            final headerFade = reduced
                ? (isExpanded ? 1.0 : 0.0)
                : frame.headerFade;
            final bodyFade = reduced
                ? (isExpanded ? 1.0 : 0.0)
                : frame.bodyFade;
            final navShrinkScale = reduced ? 1.0 : frame.navShrinkScale;

            final sheetLeft = frame.sheetLeft;
            final sheetRight = frame.sheetRight;
            final sheetBottom = frame.sheetBottom;
            final topRadius = frame.topRadius;
            final bottomRadius = frame.bottomRadius;
            final bodyKeyboardInset = frame.bodyKeyboardInset;

            final handleActive = _isDragging || _handleHover.value;
            final triggerActive =
                !isExpanded &&
                !_isDragging &&
                (_triggerPressing.value || _triggerHover.value);
            final triggerPressScale =
                (!reduced && !isExpanded && !_isDragging && _triggerPressing.value)
                ? 0.94
                : 1.0;

            final baseDockedBg = isFlush
                ? t.primary.base
                : VlBottomDock.resolvedEmbeddedTrackColor(t);
            final dockedBg = triggerActive
                ? vlPressBrighten(
                    baseDockedBg,
                    tokens: t,
                    amount: _triggerPressing.value ? 1.0 : 0.45,
                  )
                : baseDockedBg;
            // Seamless expanded sheet surface: morph cleanly from the docked
            // trigger pill/FAB surface into `t.bgBase`.
            final bgMorphT = isFlush
                ? (morphFactor * 2.0).clamp(0.0, 1.0)
                : morphFactor;
            final cardBg =
                Color.lerp(dockedBg, t.bgBase, bgMorphT) ?? dockedBg;
            final headerH = frame.headerHeight;
            final headerBtnSize = frame.headerButtonSize;
            final headerIconSize = (headerBtnSize * 0.44).clamp(13.0, 17.0);
            final triggerIconSize = (metrics.actionTriggerSize * 0.36).clamp(
              20.0,
              24.0,
            );
            final triggerIconColor = isFlush ? t.primary.ink : t.textPrimary;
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
            final flushTopBorderColor = t.dividerStrong.withValues(
              alpha: morphFactor.clamp(0.0, 1.0),
            );
            final roundedBorderColor =
                Color.lerp(
                  t.dividerStrong,
                  t.isDark
                      ? t.dividerHairline.withValues(alpha: 0.55)
                      : t.dividerHairline.withValues(alpha: 0.0),
                  morphFactor,
                ) ??
                t.dividerStrong;

            final expandedSheetInterior = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Opacity(
                  opacity: headerFade,
                  child: MouseRegion(
                    cursor: _isDragging
                        ? SystemMouseCursors.grabbing
                        : SystemMouseCursors.grab,
                    onEnter: (_) => _handleHover.value = true,
                    onExit: (_) => _handleHover.value = false,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleHeaderDetent,
                      onPanStart: startHeaderPan,
                      onPanUpdate: updateHeaderPan,
                      onPanEnd: endHeaderPan,
                      onPanCancel: cancelHeaderPan,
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
                                  duration: const Duration(milliseconds: 220),
                                  curve: VlMotion.decel,
                                  width: handleActive
                                      ? 64
                                      : (hasNav ? 48 : 38),
                                  height: handleHeight,
                                  decoration: BoxDecoration(
                                    color: (handleActive || hasNav)
                                        ? t.primary.base
                                        : t.sashHandle,
                                    borderRadius: BorderRadius.circular(2),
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
                                  crossAxisAlignment: CrossAxisAlignment.center,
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
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: t.textPrimary,
                                                fontSize: scale.fontBase,
                                                fontWeight: FontWeight.w800,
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
                                                shape: const StadiumBorder(),
                                              ),
                                              child: Text(
                                                widget.badge!,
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
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: VlElasticPress(
                                        enabled: !_isDragging,
                                        onPressedChanged: (active) {
                                          if (_detentPressing.value != active) {
                                            _detentPressing.value = active;
                                          }
                                        },
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _cycleDetent,
                                          child: ValueListenableBuilder<bool>(
                                            valueListenable: _detentPressing,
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
                                                alignment: Alignment.center,
                                                child: AnimatedSwitcher(
                                                  duration: reduced
                                                      ? VlMotion.reducedFade
                                                      : VlMotion.normal,
                                                  switchInCurve:
                                                      VlMotion.continuity,
                                                  switchOutCurve:
                                                      VlMotion.continuity,
                                                  transitionBuilder:
                                                      (child, anim) =>
                                                          FadeTransition(
                                                            opacity: anim,
                                                            child: reduced
                                                                ? child
                                                                : ScaleTransition(
                                                                    scale: Tween<double>(
                                                                      begin:
                                                                          0.84,
                                                                      end: 1.0,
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
                                                            VlDockDetent.docked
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
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(
                        isExpandedBottomRounded
                            ? bottomRadius
                            : math.max(0.0, bottomRadius - outerBorderW),
                      ),
                    ),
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
                                      availHeight: bodyConstraints.maxHeight,
                                      bodyKeyboardInset: bodyKeyboardInset,
                                    );
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: layout.padBottom,
                                  ),
                                  child: MediaQuery.removeViewInsets(
                                    context: context,
                                    removeBottom: true,
                                    child: OverflowBox(
                                      alignment: Alignment.topCenter,
                                      minWidth: bodyConstraints.maxWidth,
                                      maxWidth: bodyConstraints.maxWidth,
                                      minHeight: layout.targetHeight,
                                      maxHeight: layout.targetHeight,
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
              ],
            );

            final cardContainer = DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: effectiveBorderRadius,
                boxShadow: (!reduced && (morphFactor > 0.02 || isFlush))
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isFlush
                                ? ((t.isDark ? 0.36 : 0.16) *
                                      (1.0 - morphFactor) +
                                  (t.isDark ? 0.36 : 0.14) * morphFactor)
                                : (t.isDark ? 0.36 : 0.14) * morphFactor,
                          ),
                          blurRadius: isFlush
                              ? (14.0 + 10.0 * morphFactor)
                              : 24.0,
                          offset: Offset(
                            0,
                            isFlush ? (4.0 - 8.0 * morphFactor) : -4.0,
                          ),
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
                      key: const ValueKey('vl-dock-sheet-surface'),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: effectiveBorderRadius,
                        border: isFlush
                            ? (isFlushBorder
                                  ? Border(
                                      top: BorderSide(
                                        color: flushTopBorderColor,
                                        width: outerBorderW,
                                      ),
                                    )
                                  : null)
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
                    // Full-width sheet interior revealed smoothly as the
                    // detached circular `+` trigger morphs into the sheet.
                    Positioned.fill(
                      child: ExcludeFocus(
                        excluding: morphFactor < 0.50,
                        child: IgnorePointer(
                          ignoring: morphFactor < 0.50,
                          child: Opacity(
                            opacity: morphFactor.clamp(0.0, 1.0),
                            child: OverflowBox(
                              alignment: Alignment.topRight,
                              minWidth: constraints.maxWidth,
                              maxWidth: constraints.maxWidth,
                              minHeight: math.max(
                                frame.positionedHeight,
                                headerH + 120.0,
                              ),
                              maxHeight: math.max(
                                frame.positionedHeight,
                                headerH + 120.0,
                              ),
                              child: Transform.scale(
                                scale: reduced
                                    ? 1.0
                                    : (0.94 + 0.06 * headerFade),
                                alignment: Alignment.topCenter,
                                child: expandedSheetInterior,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Docked detached circular `+` trigger (or flush FAB) that
                    // responds to taps and 2D elastic pulls / sideways flicks.
                    Positioned.fill(
                      child: ExcludeFocus(
                        excluding: isExpanded,
                        child: IgnorePointer(
                          ignoring: isExpanded && !_triggerDragging,
                          child: Semantics(
                            button: true,
                            label: widget.title,
                            onTap: () =>
                                widget.onDetentChanged(VlDockDetent.half),
                            child: MouseRegion(
                              cursor: _triggerDragging
                                  ? SystemMouseCursors.grabbing
                                  : SystemMouseCursors.click,
                              onEnter: (_) => _triggerHover.value = true,
                              onExit: (_) => _triggerHover.value = false,
                              child: Listener(
                                key: const ValueKey('vl-dock-trigger-btn'),
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: onTriggerPointerDown,
                                onPointerMove: onTriggerPointerMove,
                                onPointerUp: onTriggerPointerUp,
                                onPointerCancel: onTriggerPointerCancel,
                                child: Center(
                                  child: Opacity(
                                    opacity: triggerFade,
                                    child: Transform.scale(
                                      scale: reduced
                                          ? 1.0
                                          : (1.0 - 0.18 * morphFactor),
                                      child: VlIcon(
                                        widget.actionIcon,
                                        key: const ValueKey(
                                          'vl-dock-trigger-icon',
                                        ),
                                        size: triggerIconSize,
                                        color: triggerIconColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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

            final dxOffset = reduced ? 0.0 : _dragX.value;
            final dyOffset = reduced ? 0.0 : _dragY.value;
            final pullMag = math.sqrt(
              dxOffset * dxOffset + dyOffset * dyOffset,
            );
            // Coupled XY <-> Z elastic visual deformation:
            // - Pulling in XY swells & stretches the orb along Z before snap-open
            // - Expanding Z breathes gently with spring overshoot while centering XY
            final preZScale = reduced
                ? 1.0
                : 1.0 +
                      (1.0 - morphFactor) *
                          (0.10 * (pullMag / 48.0).clamp(0.0, 1.0));
            final overshootScale = 1.0 + morphOvershoot * 0.40;
            final stretch = reduced
                ? 0.0
                : (1.0 - morphFactor * 0.72) *
                      0.06 *
                      vlSaturate((dxOffset.abs() - dyOffset.abs()) / 36.0);
            final elasticSx = (overshootScale * preZScale * (1.0 + stretch))
                .clamp(0.92, 1.14);
            final elasticSy = (overshootScale * preZScale * (1.0 - stretch))
                .clamp(0.92, 1.14);

            final sheetCard = VlGestureIgnoreZone(
              child: Transform.translate(
                offset: Offset(dxOffset, dyOffset + rubberDownOffset),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(elasticSx, elasticSy, 1.0),
                  child: AnimatedScale(
                    scale: triggerPressScale,
                    duration: VlMotion.fast,
                    curve: VlMotion.decel,
                    child: cardContainer,
                  ),
                ),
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
                  if (navWidget != null)
                    Positioned(
                      left: isFlush ? 0.0 : metrics.dockedInsetX,
                      width: metrics.dockedNavWidth,
                      bottom: isFlush ? 0.0 : metrics.dockedBottomOffset,
                      height: isFlush
                          ? metrics.navHeight + metrics.safeBottom
                          : metrics.navHeight,
                      child: IgnorePointer(
                        ignoring: morphFactor > 0.05,
                        child: ExcludeFocus(
                          excluding: morphFactor > 0.05,
                          child: Opacity(
                            opacity: navFade,
                            child: Transform.scale(
                              scale: navShrinkScale,
                              alignment: Alignment.bottomCenter,
                              child: navWidget,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: sheetLeft,
                    right: sheetRight,
                    bottom: sheetBottom,
                    height: frame.positionedHeight,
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
