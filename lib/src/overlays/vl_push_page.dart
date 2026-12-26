import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart'
    show SchedulerBinding, SchedulerPhase, Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../navigation/vl_expandable_header.dart'
    show
        VlCollapsibleMobileBar,
        VlExpandableHeaderBodyShift,
        VlExpandableHeaderController,
        VlExpandableHeaderScrollObserver;
import '../navigation/vl_navigation_widgets.dart' show VlTitleToggleButton;
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

/// Descriptor capturing the source title text's global geometry and typography
/// before opening a [VlPushPage], enabling single-element shared title flight
/// with font-size scaling (`Transform.scale`) and optional compact back label.
@immutable
class VlSharedTitleSource {
  const VlSharedTitleSource({
    required this.rect,
    required this.fontSize,
    this.fontWeight = FontWeight.w700,
    this.color,
    this.backLabel,
  });

  /// Global bounding rectangle of the source title element before push.
  final Rect rect;
  final double fontSize;
  final FontWeight fontWeight;
  final Color? color;
  final String? backLabel;
}

/// Exposes live visibility progress (`0.0` closed .. `1.0` fully open) of the
/// enclosing [VlPushPage] so secondary page sections can fade in cleanly after
/// the container has mostly expanded (45%–55% threshold).
class VlPushPageTransitionProgress
    extends InheritedNotifier<ValueListenable<double>> {
  const VlPushPageTransitionProgress({
    super.key,
    required ValueListenable<double> progress,
    required super.child,
  }) : super(notifier: progress);

  static ValueListenable<double>? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<VlPushPageTransitionProgress>()
      ?.notifier;
}

/// Fades secondary content inside a [VlPushPage] after container expansion
/// passes [startThreshold] (default `0.45`), remaining at full opacity under
/// Reduced Motion or outside a [VlPushPage].
class VlPushPageDelayedContent extends StatelessWidget {
  const VlPushPageDelayedContent({
    super.key,
    this.startThreshold = 0.45,
    this.endThreshold = 0.85,
    required this.child,
  });

  final double startThreshold;
  final double endThreshold;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (VlMotion.reducedOf(context)) return child;
    final progress = VlPushPageTransitionProgress.maybeOf(context);
    if (progress == null) return child;
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, inner) {
        final v = progress.value.clamp(0.0, 1.0);
        final span = math.max(0.05, endThreshold - startThreshold);
        final alpha = v >= endThreshold
            ? 1.0
            : ((v - startThreshold) / span).clamp(0.0, 1.0);
        return Opacity(opacity: alpha, child: inner);
      },
    );
  }
}

/// Full-screen secondary push page supporting:
/// - Horizontal slide push/pop with device-matched corners and 0.5x parallax
/// - Optional card/container continuity expansion from [sourceRect] using
///   GPU-only `Transform.translate` + `Transform.scale` on the same track
/// - Optional single-element shared title flight from [sharedTitle] into the
///   mobile top bar with zero-jump handoff
/// - Android predictive-back, left-edge swipe-back, Reduced Motion (`150ms`
///   pure fade), and automatic focus capture/restoration
class VlPushPage extends StatefulWidget {
  const VlPushPage({
    super.key,
    required this.open,
    required this.title,
    required this.onClose,
    this.onClosed,
    this.cornerRadius = 0.0,
    this.sourceRect,
    this.closeSourceRect,
    this.sourceRadius,
    this.closeSourceRadius,
    this.sourceColor,
    this.sourceBorderColor,
    this.sourceElevation = 0.0,
    this.sourceIcon,
    this.sourceIconColor,
    this.sourceIconSize = 22.0,
    this.sharedTitle,
    this.openProgress,
    this.backProgress,
    this.backActive,
    this.progressNotifier,
    this.visibilityNotifier,
    this.parallaxProgress,
    this.showScrollDivider = true,
    this.trailing,
    required this.child,
  });

  final bool open;
  final String title;
  final VoidCallback onClose;
  final VoidCallback? onClosed;

  /// Device screen corner radius in logical pixels. Applied to the sliding
  /// page so it enters and exits with corners matching the physical display.
  final double cornerRadius;

  /// Optional global source rectangle (e.g. summary card or circular `+`
  /// trigger). When provided (and Reduced Motion is off), the page expands
  /// smoothly from [sourceRect] to full screen via clipped container morph.
  final Rect? sourceRect;

  /// Optional global target rectangle used when shrinking the page back on
  /// close / back-swipe (e.g. resting dock button rect after opening from a
  /// dragged orb). Defaults to [sourceRect].
  final Rect? closeSourceRect;

  /// Optional starting corner radius of [sourceRect] (defaults to `10.0`).
  final double? sourceRadius;

  /// Optional closing corner radius of [closeSourceRect] (defaults to
  /// [sourceRadius] or `10.0`).
  final double? closeSourceRadius;

  /// Optional initial fill color of the expanding container (smoothly lerped
  /// into `t.bgBase` so circular FAB/capsule launches have zero color flash).
  final Color? sourceColor;

  /// Optional 1px border color matching the source circular trigger so frame 0
  /// is pixel-identical to the docked button.
  final Color? sourceBorderColor;

  /// Starting shadow elevation matching the source trigger (e.g. `6.0` for the
  /// flush detached FAB) so frame 0 hands off elevation with zero shadow jump.
  final double sourceElevation;

  /// Optional icon rendered centered inside the morphing source circle and
  /// crossfaded out (`0 -> 0.22`) on open / back in on close.
  final String? sourceIcon;

  /// Color of [sourceIcon].
  final Color? sourceIconColor;

  /// Size of [sourceIcon].
  final double sourceIconSize;

  /// Optional source title geometry for single-element shared title flight.
  final VlSharedTitleSource? sharedTitle;

  /// Optional live interactive opening progress (`0..1`) driven directly by an
  /// ongoing drag gesture (e.g. from [VlDockSheet.onActionTrigger]). When
  /// cleared to `null`, the page continues smoothly from its exact current
  /// progress via spring to either `1.0` (if [open] is `true`) or `0.0` (if
  /// [open] is `false`).
  final ValueListenable<double>? openProgress;

  /// Android predictive-back progress (`0..1`). Seeks the same track as the
  /// open/close spring so commit and cancel are seamless.
  final ValueListenable<double>? backProgress;

  /// Optional boolean notifier reporting whether Android's predictive-back
  /// gesture has crossed the system `ENTRY -> ACTIVE` threshold (the edge `<`
  /// pill popped into an active circle).
  ///
  /// For container-morph pages ([sourceRect] != null):
  /// - `false` (`ENTRY`): gently peels the page (`100% -> 88%`) following
  ///   [backProgress].
  /// - `true` (`ACTIVE`): fires a crisp partial burst (`~65%`) at the pop
  ///   threshold and continues tracking [backProgress] live all the way down
  ///   to the resting source trigger (`z = 0.0` at `progress >= 0.97`).
  /// When omitted on container-morph pages, `ENTRY <-> ACTIVE` is inferred
  /// with hysteresis from [backProgress] (`>= 0.24` active / `<= 0.18` entry).
  final ValueListenable<bool>? backActive;

  /// Optional live horizontal-parallax progress (`0.0` = closed, `1.0` = open)
  /// driven synchronously for underlying primary pages (reports `0.0` for
  /// container-expand pages that do not slide horizontally).
  final ValueNotifier<double>? progressNotifier;

  /// Optional raw visibility progress (`0.0` = closed, `1.0` = fully open)
  /// updated even for container-expand pages so source triggers (e.g.
  /// [VlDockSheet.hideTriggerProgress]) can hand off cleanly with zero overlap.
  final ValueNotifier<double>? visibilityNotifier;

  /// Optional visibility progress (`0..1`) of a higher-level [VlPushPage]
  /// stacked above this page. Shifts this page leftward by `0.5x` width in
  /// lockstep with the incoming tertiary page.
  final ValueListenable<double>? parallaxProgress;

  /// Whether to show the scroll-driven hairline divider at the bottom of the
  /// mobile top bar. Set to `false` when a fixed search box or toolbar sits
  /// directly below the header.
  final bool showScrollDivider;
  final Widget? trailing;
  final Widget child;

  @override
  State<VlPushPage> createState() => _VlPushPageState();
}

class _VlPushPageState extends State<VlPushPage> with TickerProviderStateMixin {
  final ValueNotifier<double> _x = ValueNotifier<double>(1000.0);
  final ValueNotifier<double> _visibility = ValueNotifier<double>(0.0);
  final VlExpandableHeaderController _headerCtrl =
      VlExpandableHeaderController();
  final VlFocusMemory _focusMemory = VlFocusMemory();
  final FocusScopeNode _pageFocusScope = FocusScopeNode(
    debugLabel: 'VlPushPageScope',
  );
  final GlobalKey _hostKey = GlobalKey();
  final GlobalKey _pageBodyKey = GlobalKey();
  final GlobalKey _targetTitleKey = GlobalKey();

  late final Ticker _ticker;
  late final AnimationController _reducedFadeCtrl;
  late final VlSpring _backSpring;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _mountedPage = false;
  bool _closing = false;
  bool _hasSettledOpen = false;
  bool _hasXInit = false;
  bool _dragging = false;
  double _dragStartGlobalX = 0.0;
  double _dragStartX = 0.0;
  double _lastW = 420.0;

  bool _backDriving = false;
  bool _inferredBackActive = false;
  double? _backBaseX;
  bool _openDriving = false;
  double _maxOpenVisibility = 0.0;

  late String _cachedTitle;
  late Widget _cachedChild;
  Widget? _cachedTrailing;
  Rect? _cachedSourceRect;
  Rect? _cachedCloseSourceRect;
  double? _cachedSourceRadius;
  double? _cachedCloseSourceRadius;
  Color? _cachedSourceColor;
  Color? _cachedSourceBorderColor;
  double _cachedSourceElevation = 0.0;
  String? _cachedSourceIcon;
  Color? _cachedSourceIconColor;
  double _cachedSourceIconSize = 22.0;
  VlSharedTitleSource? _cachedSharedTitle;

  Rect? _measuredTargetTitleRect;
  bool _titleMeasureScheduled = false;

  @override
  void initState() {
    super.initState();
    _cachedTitle = widget.title;
    _cachedChild = widget.child;
    _cachedTrailing = widget.trailing;
    _cachedSourceRect = widget.sourceRect;
    _cachedCloseSourceRect = widget.closeSourceRect;
    _cachedSourceRadius = widget.sourceRadius;
    _cachedCloseSourceRadius = widget.closeSourceRadius;
    _cachedSourceColor = widget.sourceColor;
    _cachedSourceBorderColor = widget.sourceBorderColor;
    _cachedSourceElevation = widget.sourceElevation;
    _cachedSourceIcon = widget.sourceIcon;
    _cachedSourceIconColor = widget.sourceIconColor;
    _cachedSourceIconSize = widget.sourceIconSize;
    _cachedSharedTitle = widget.sharedTitle;
    _mountedPage = widget.open;
    _ticker = createTicker(_onTick);
    _backSpring = VlSpring(this, 0.0, rest: 0.25)
      ..addListener(_onBackSpringTick);
    _reducedFadeCtrl =
        AnimationController(
            vsync: this,
            duration: VlMotion.reducedFade,
            value: widget.open ? 1.0 : 0.0,
          )
          ..addListener(_syncProgress)
          ..addStatusListener((status) {
            if (status == AnimationStatus.dismissed &&
                _closing &&
                !widget.open) {
              _onSettled();
            }
          });
    _x.addListener(_syncProgress);
    widget.openProgress?.addListener(_onOpenProgress);
    widget.backProgress?.addListener(_onBackProgress);
    widget.backActive?.addListener(_onBackProgress);
    if (widget.open) {
      _scheduleTitleMeasure();
    }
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

  void _syncProgress() {
    final reduced = mounted && VlMotion.reducedOf(context);
    final next = (!_mountedPage && !widget.open) || _lastW <= 0
        ? 0.0
        : reduced
        ? _reducedFadeCtrl.value.clamp(0.0, 1.0)
        : (1.0 - (_x.value / _lastW).clamp(0.0, 1.0));
    _writeProgress(_visibility, next);
    _writeProgress(widget.visibilityNotifier, next);
    // Container-expand pages sit over the host rather than pushing horizontally,
    // so only slide-push pages report horizontal parallax to the base layer.
    final parallaxOut = _cachedSourceRect != null ? 0.0 : next;
    _writeProgress(widget.progressNotifier, parallaxOut);
  }

  void _onOpenProgress() {
    final listenable = widget.openProgress;
    if (listenable == null || !widget.open || _closing) return;
    final p = listenable.value.clamp(0.0, 1.0);
    if (mounted && VlMotion.reducedOf(context)) {
      _reducedFadeCtrl.value = p;
      return;
    }
    _openDriving = true;
    _backDriving = false;
    _inferredBackActive = false;
    _backBaseX = null;
    _backSpring.stop();
    _stopSpring();
    _x.value = _lastW * (1.0 - p);
  }

  void _scheduleTitleMeasure() {
    if (_titleMeasureScheduled) return;
    _titleMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _titleMeasureScheduled = false;
      if (!mounted) return;
      final bodyBox =
          _pageBodyKey.currentContext?.findRenderObject() as RenderBox?;
      final titleBox =
          _targetTitleKey.currentContext?.findRenderObject() as RenderBox?;
      if (bodyBox == null ||
          !bodyBox.hasSize ||
          titleBox == null ||
          !titleBox.hasSize) {
        return;
      }
      final rect = MatrixUtils.transformRect(
        titleBox.getTransformTo(bodyBox),
        Offset.zero & titleBox.size,
      );
      if (_measuredTargetTitleRect != rect) {
        setState(() => _measuredTargetTitleRect = rect);
      }
    });
  }

  static SpringDescription _backTrackSpring(double normalizedGap) {
    // Tight 100ms critically-damped follow during continuous finger tracking,
    // lengthening up to 230ms on ENTRY <-> ACTIVE burst jumps so the pop is
    // smooth and physical rather than teleporting.
    final t = ((normalizedGap - 0.06) / 0.30).clamp(0.0, 1.0);
    final ms = ui.lerpDouble(100.0, 230.0, t)!.round();
    return SpringDescription.withDurationAndBounce(
      duration: Duration(milliseconds: ms),
      bounce: 0.0,
    );
  }

  void _onBackSpringTick() {
    if (!_backDriving || !widget.open || _closing) return;
    _x.value = _backSpring.value.clamp(0.0, _lastW);
  }

  void _onBackProgress() {
    final progress = (widget.backProgress?.value ?? 0.0).clamp(0.0, 1.0);
    if (!widget.open || _closing) {
      _backDriving = false;
      _inferredBackActive = false;
      _backBaseX = null;
      _backSpring.stop();
      return;
    }
    if (mounted && VlMotion.reducedOf(context)) {
      _reducedFadeCtrl.value = (1.0 - progress).clamp(0.0, 1.0);
      return;
    }
    final isContainerMorph = _cachedSourceRect != null;
    final bool isActive;
    if (!isContainerMorph) {
      isActive = false;
    } else if (widget.backActive != null) {
      isActive = widget.backActive!.value;
      _inferredBackActive = isActive;
    } else {
      if (!_inferredBackActive && progress >= 0.24) {
        _inferredBackActive = true;
      } else if (_inferredBackActive && progress <= 0.18) {
        _inferredBackActive = false;
      }
      isActive = _inferredBackActive;
    }
    if (progress <= 0.0001 && !isActive) {
      final wasDriving = _backDriving;
      final carryVel = _backSpring.isAnimating ? _backSpring.velocity : null;
      _backDriving = false;
      _inferredBackActive = false;
      _backBaseX = null;
      _backSpring.stop();
      if ((wasDriving || _x.value.abs() > 0.5) && !_dragging && !_openDriving) {
        _settleX(0.0, velocity: carryVel, closing: false);
      }
      return;
    }
    if (_dragging) {
      _dragging = false;
    }
    double? entryVel;
    if (!_backDriving) {
      _backDriving = true;
      _backBaseX = _x.value;
      entryVel = (_spring != null && _ticker.isActive)
          ? _spring!.dx(_now - _start)
          : 0.0;
      _stopSpring();
      if (isContainerMorph) {
        _backSpring.jumpTo(_x.value);
      }
    }
    final target = _lastW;
    if (!isContainerMorph) {
      final base = _backBaseX ?? 0.0;
      _x.value = (base + (target - base) * progress).clamp(0.0, target);
      return;
    }
    // Two-stage ENTRY <-> ACTIVE return morph for container-morph pages:
    // - ENTRY (`<` rounded-square, not armed): taut peel 0.00 -> 0.12
    //   (z: 100% -> 88%) following progress.
    // - ACTIVE (`<` circle, armed): fires a crisp partial burst (floor 0.32,
    //   z -> ~65%) right at the ENTRY -> ACTIVE pop, then continues tracking
    //   progress live across the rest of the screen to exact z = 0.0 at
    //   progress >= 0.97.
    final double collapse;
    if (isActive) {
      const burstFloor = 0.32;
      final activeP = (progress / 0.97).clamp(0.0, 1.0);
      collapse = burstFloor + (1.0 - burstFloor) * activeP;
    } else {
      final entryT = math
          .pow((progress / 0.20).clamp(0.0, 1.0), 0.65)
          .toDouble();
      collapse = 0.12 * entryT;
    }
    final desiredX = (target * collapse).clamp(0.0, target);
    final normalizedGap =
        (desiredX - _backSpring.value).abs() / math.max(1.0, target);
    _backSpring.springTo(
      desiredX,
      _backTrackSpring(normalizedGap),
      velocity: entryVel,
      endsOnArrival: true,
    );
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

  void _settleX(
    double targetX, {
    double? velocity,
    required bool closing,
  }) {
    _closing = closing;
    if (mounted && VlMotion.reducedOf(context)) {
      _stopSpring();
      _x.value = targetX;
      if (closing) {
        _reducedFadeCtrl.reverse();
      } else {
        _reducedFadeCtrl.forward();
      }
      return;
    }
    final fromX = _x.value;
    final currentVel = (_spring != null && _ticker.isActive)
        ? _spring!.dx(_now - _start)
        : 0.0;
    final initVel = velocity ?? currentVel;
    final distance = targetX - fromX;
    if (distance.abs() < vlSheetSettleTolerance.distance &&
        initVel.abs() < vlSheetSettleTolerance.velocity) {
      _stopSpring();
      _x.value = targetX;
      _onSettled();
      return;
    }
    final launch = vlLaunchSheetSpring(
      distance,
      initVel,
      overshoots: false,
    );
    _spring = VlSheetSpring(
      from: fromX,
      to: targetX,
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

  void _onSettled() {
    if (!_closing && widget.open) {
      _hasSettledOpen = true;
      return;
    }
    if (_closing && !widget.open) {
      _closing = false;
      _hasSettledOpen = false;
      _openDriving = false;
      _backDriving = false;
      _inferredBackActive = false;
      _backBaseX = null;
      _backSpring.stop();
      _maxOpenVisibility = 0.0;
      _hasXInit = false;
      _measuredTargetTitleRect = null;
      _writeProgress(_visibility, 0.0);
      _writeProgress(widget.visibilityNotifier, 0.0);
      _writeProgress(widget.progressNotifier, 0.0);
      final inBuild =
          SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
      if (mounted) {
        if (inBuild) {
          _mountedPage = false;
        } else {
          setState(() => _mountedPage = false);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !widget.open) _focusMemory.restore();
        });
      }
      if (inBuild) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !widget.open && !_mountedPage) {
            widget.onClosed?.call();
          }
        });
      } else {
        widget.onClosed?.call();
      }
    }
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
      _x.value = spring.to;
      _stopSpring();
      _onSettled();
    } else {
      _x.value = spring.x(t);
    }
  }

  @override
  void didUpdateWidget(covariant VlPushPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openProgress != widget.openProgress) {
      oldWidget.openProgress?.removeListener(_onOpenProgress);
      widget.openProgress?.addListener(_onOpenProgress);
    }
    if (oldWidget.backProgress != widget.backProgress) {
      oldWidget.backProgress?.removeListener(_onBackProgress);
      widget.backProgress?.addListener(_onBackProgress);
    }
    if (oldWidget.backActive != widget.backActive) {
      oldWidget.backActive?.removeListener(_onBackProgress);
      widget.backActive?.addListener(_onBackProgress);
    }
    if (oldWidget.progressNotifier != widget.progressNotifier) {
      _writeProgress(oldWidget.progressNotifier, 0.0);
      _syncProgress();
    }
    if (oldWidget.visibilityNotifier != widget.visibilityNotifier) {
      _writeProgress(oldWidget.visibilityNotifier, 0.0);
      _syncProgress();
    }
    if (widget.open) {
      _cachedTitle = widget.title;
      _cachedChild = widget.child;
      _cachedTrailing = widget.trailing;
      _cachedSourceRect = widget.sourceRect;
      _cachedCloseSourceRect = widget.closeSourceRect;
      _cachedSourceRadius = widget.sourceRadius;
      _cachedCloseSourceRadius = widget.closeSourceRadius;
      _cachedSourceColor = widget.sourceColor;
      _cachedSourceBorderColor = widget.sourceBorderColor;
      _cachedSourceElevation = widget.sourceElevation;
      _cachedSourceIcon = widget.sourceIcon;
      _cachedSourceIconColor = widget.sourceIconColor;
      _cachedSourceIconSize = widget.sourceIconSize;
      _cachedSharedTitle = widget.sharedTitle;
      if (!oldWidget.open) {
        final wasHidden = !_mountedPage;
        _mountedPage = true;
        _hasSettledOpen = false;
        _backDriving = false;
        _inferredBackActive = false;
        _backBaseX = null;
        _backSpring.stop();
        _maxOpenVisibility = 0.0;
        _measuredTargetTitleRect = null;
        _headerCtrl.reset();
        _focusMemory.capture();
        if (wasHidden) {
          // Let LayoutBuilder measure the exact live viewport width `w` on
          // this frame before launching `_settleX` (avoids stale `_lastW`).
          _hasXInit = false;
          _openDriving = false;
          _reducedFadeCtrl.value = 0.0;
          _scheduleTitleMeasure();
        } else {
          _hasXInit = true;
          final initOpen = widget.openProgress?.value.clamp(0.0, 1.0);
          if (initOpen != null && !VlMotion.reducedOf(context)) {
            _openDriving = true;
            _stopSpring();
            _x.value = _lastW * (1.0 - initOpen);
            _scheduleTitleMeasure();
          } else {
            _openDriving = false;
            _scheduleTitleMeasure();
            _settleX(0.0, closing: false);
          }
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.open && !_pageFocusScope.hasFocus) {
            _pageFocusScope.requestFocus();
          }
        });
      } else if (oldWidget.openProgress != null && widget.openProgress == null) {
        // Interactive drag committed: seamlessly spring from current progress
        // straight to 100% open without jumping!
        _openDriving = false;
        _settleX(0.0, closing: false);
      } else if (oldWidget.title != widget.title) {
        _scheduleTitleMeasure();
      }
    } else if (oldWidget.open && !widget.open) {
      final backVel = _backSpring.isAnimating ? _backSpring.velocity : null;
      _dragging = false;
      _backDriving = false;
      _inferredBackActive = false;
      _openDriving = false;
      _backBaseX = null;
      _backSpring.stop();
      _dismissKeyboard();
      if (!(_closing &&
          _spring != null &&
          (_spring!.to - _lastW).abs() < 0.5)) {
        _settleX(_lastW, velocity: backVel, closing: true);
      }
    }
  }

  @override
  void dispose() {
    widget.openProgress?.removeListener(_onOpenProgress);
    widget.backProgress?.removeListener(_onBackProgress);
    widget.backActive?.removeListener(_onBackProgress);
    _x.removeListener(_syncProgress);
    _backSpring.removeListener(_onBackSpringTick);
    _backSpring.dispose();
    _ticker.dispose();
    _reducedFadeCtrl.dispose();
    _headerCtrl.dispose();
    _x.dispose();
    _visibility.dispose();
    _pageFocusScope.dispose();
    super.dispose();
  }

  Rect? _localRectOfGlobal(Rect? globalRect, Size hostSize) {
    if (globalRect == null) return null;
    // Resolve via our own RenderBox once laid out; on frame 0 (before our
    // Positioned.fill has a RenderBox), fall back to the already-laid-out
    // ancestor RenderBox so top offsets (e.g. Windows 42px title bar) NEVER
    // cause a frame-0 -> frame-1 vertical teleport!
    RenderBox? hostBox =
        _hostKey.currentContext?.findRenderObject() as RenderBox?;
    if (hostBox == null || !hostBox.hasSize) {
      hostBox = context.findAncestorRenderObjectOfType<RenderBox>();
    }
    final topLeft = (hostBox != null && hostBox.hasSize)
        ? hostBox.globalToLocal(globalRect.topLeft)
        : globalRect.topLeft;
    final clampedL = topLeft.dx
        .clamp(0.0, math.max(0.0, hostSize.width - 16.0))
        .toDouble();
    final clampedT = topLeft.dy
        .clamp(0.0, math.max(0.0, hostSize.height - 16.0))
        .toDouble();
    final clampedW = globalRect.width
        .clamp(24.0, math.max(24.0, hostSize.width))
        .toDouble();
    final clampedH = globalRect.height
        .clamp(20.0, math.max(20.0, hostSize.height))
        .toDouble();
    return Rect.fromLTWH(clampedL, clampedT, clampedW, clampedH);
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedPage && !widget.open) {
      return const SizedBox.shrink();
    }

    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final reduced = VlMotion.reducedOf(context);
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    final enableEdgeSwipe =
        widget.open && !_closing && (!isAndroid || widget.backProgress == null);
    final imeBottom = media.viewInsets.bottom;
    final safeTop = math.max(media.padding.top, media.viewPadding.top);
    final btnSize = scale.rowHeight;
    final collapsedBarH = scale.rowHeight + scale.panePad * 2 + safeTop;
    final cornerR = widget.cornerRadius.clamp(0.0, 200.0);

    final Widget leadingWidget = VlTitleToggleButton(
      key: const ValueKey('vl-push-page-back-btn'),
      icon: 'chevron-left',
      size: btnSize,
      iconSize: 18.0,
      circular: true,
      onTap: () {
        _dismissKeyboard();
        widget.onClose();
      },
    );

    return Positioned.fill(
      key: _hostKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = math.max(1.0, constraints.maxWidth);
          final h = math.max(1.0, constraints.maxHeight);
          _lastW = w;

          if (!_hasXInit) {
            _hasXInit = true;
            if (widget.open) {
              final initOpen = widget.openProgress?.value.clamp(0.0, 1.0);
              if (initOpen != null && !reduced) {
                _openDriving = true;
                _x.value = w * (1.0 - initOpen);
                _syncProgress();
              } else {
                _x.value = reduced ? 0.0 : w;
                _reducedFadeCtrl.value = 0.0;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted &&
                      widget.open &&
                      !_dragging &&
                      !_backDriving &&
                      !_openDriving) {
                    _settleX(0.0, closing: false);
                  }
                });
              }
            } else {
              _x.value = w;
              _reducedFadeCtrl.value = 0.0;
            }
          } else if (widget.open &&
              !_closing &&
              !_dragging &&
              !_backDriving &&
              !_openDriving &&
              _spring == null &&
              _x.value.abs() > 0.5) {
            _x.value = 0.0;
          }

          final localOpenSourceRect = _localRectOfGlobal(
            _cachedSourceRect,
            Size(w, h),
          );
          final localCloseSourceRect = _localRectOfGlobal(
            _cachedCloseSourceRect ?? _cachedSourceRect,
            Size(w, h),
          );
          final openSourceRadius = _cachedSourceRadius ?? 10.0;
          final closeSourceRadius =
              _cachedCloseSourceRadius ?? _cachedSourceRadius ?? 10.0;
          final localSharedTitleRect = _cachedSharedTitle != null
              ? _localRectOfGlobal(_cachedSharedTitle!.rect, Size(w, h))
              : null;
          final fallbackTargetTitleRect = Rect.fromLTWH(
            scale.panePad + media.padding.left + btnSize + 12.0,
            safeTop + (scale.rowHeight + scale.panePad * 2 - scale.fontLg * 1.25) / 2,
            math.max(80.0, w - btnSize - scale.panePad * 2 - 24.0),
            scale.fontLg * 1.35,
          );
          final targetTitleRect =
              _measuredTargetTitleRect ?? fallbackTargetTitleRect;

          final listenables = <Listenable>[
            _x,
            _reducedFadeCtrl,
            if (widget.parallaxProgress != null) widget.parallaxProgress!,
          ];

          return VlPushPageTransitionProgress(
            progress: _visibility,
            child: FocusScope(
              node: _pageFocusScope,
              child: AnimatedBuilder(
                animation: Listenable.merge(listenables),
                builder: (context, _) {
                  final curX = reduced ? 0.0 : _x.value.clamp(0.0, w);
                  final visibility = reduced
                      ? _reducedFadeCtrl.value.clamp(0.0, 1.0)
                      : (1.0 - curX / w).clamp(0.0, 1.0);
                  final nextP = reduced
                      ? 0.0
                      : (widget.parallaxProgress?.value.clamp(0.0, 1.0) ?? 0.0);
                  final parallaxOffset = -w * 0.5 * nextP;
                  final isFlyingTitle =
                      !reduced &&
                      localSharedTitleRect != null &&
                      visibility > 0.005 &&
                      visibility < 0.992;

                  final pageBody = RepaintBoundary(
                    key: _pageBodyKey,
                    child: VlMotionOverlay(
                      child: ColoredBox(
                        color: t.bgBase,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned.fill(
                              top: collapsedBarH,
                              child: ClipRect(
                                child: VlExpandableHeaderBodyShift(
                                  controller: _headerCtrl,
                                  child: VlExpandableHeaderScrollObserver(
                                    controller: _headerCtrl,
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        bottom: imeBottom,
                                      ),
                                      child: MediaQuery.removeViewInsets(
                                        context: context,
                                        removeBottom: true,
                                        child: _cachedChild,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: VlCollapsibleMobileBar(
                                title: _cachedTitle,
                                titleKey: _targetTitleKey,
                                titleOpacity: isFlyingTitle ? 0.0 : 1.0,
                                controller: _headerCtrl,
                                safeTop: safeTop,
                                showScrollDivider: widget.showScrollDivider,
                                leading: leadingWidget,
                                trailing: _cachedTrailing,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );

                  final edgeSwipeOverlay = enableEdgeSwipe
                      ? Positioned(
                          key: const ValueKey('vl-push-page-edge-swipe'),
                          top: 0,
                          bottom: 0,
                          left: 0,
                          width: 28,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onHorizontalDragStart: (d) {
                              if (_backDriving) return;
                              _stopSpring();
                              _dragging = true;
                              _dragStartGlobalX = d.globalPosition.dx;
                              _dragStartX = _x.value;
                            },
                            onHorizontalDragUpdate: (d) {
                              if (!_dragging || _backDriving) return;
                              final dx =
                                  d.globalPosition.dx - _dragStartGlobalX;
                              _x.value = (_dragStartX + dx).clamp(0.0, w);
                            },
                            onHorizontalDragEnd: (d) {
                              if (!_dragging) return;
                              _dragging = false;
                              if (_backDriving) return;
                              final vx = d.primaryVelocity ?? 0.0;
                              final projected =
                                  _x.value + vx * vlSheetProjectionTime;
                              if (projected > w * 0.36 || vx > 450.0) {
                                _dismissKeyboard();
                                _settleX(w, velocity: vx, closing: true);
                                widget.onClose();
                              } else {
                                _settleX(0.0, velocity: vx, closing: false);
                              }
                            },
                            onHorizontalDragCancel: () {
                              if (!_dragging) return;
                              _dragging = false;
                              if (_backDriving) return;
                              if (_x.value > w * 0.5) {
                                _dismissKeyboard();
                                _settleX(w, closing: true);
                                widget.onClose();
                              } else {
                                _settleX(0.0, closing: false);
                              }
                            },
                          ),
                        )
                      : null;

                  // Reduced Motion: pure 150ms opacity fade with zero motion.
                  if (reduced) {
                    return Opacity(
                      opacity: visibility,
                      child: VlGestureIgnoreZone(child: pageBody),
                    );
                  }

                  // Mode b/e: Center-based 3D kinematic container morph from
                  // sourceRect -> full screen:
                  // - Origin (0, 0) is screen center (w / 2, h / 2).
                  // - Center (x, y) travels to (0, 0) at rate k, reaching dead
                  //   center cleanly by z = 3/5 (0.60).
                  // - Size z expands 0 -> 1 at rate (3/5) k, so the container
                  //   arrives at screen center as a balanced 60% card and then
                  //   blooms symmetrically from center to full screen.
                  // - Page interior scales isotropically by `curW / w` so
                  //   left/right edges always fit with zero clipped text.
                  if (localOpenSourceRect != null &&
                      localCloseSourceRect != null) {
                    if (visibility > _maxOpenVisibility) {
                      _maxOpenVisibility = visibility;
                    }
                    final anchorBlend =
                        (_hasSettledOpen || _closing || _backDriving)
                        ? 1.0
                        : (_maxOpenVisibility / 0.34).clamp(0.0, 1.0);
                    final activeLocalSourceRect = Rect.lerp(
                      localOpenSourceRect,
                      localCloseSourceRect,
                      anchorBlend,
                    )!;
                    final activeSourceRadius = ui.lerpDouble(
                      openSourceRadius,
                      closeSourceRadius,
                      anchorBlend,
                    )!;

                    final z = visibility.clamp(0.0, 1.0);
                    final isCircularSource =
                        _cachedSourceColor != null || activeSourceRadius > 16.0;
                    // Exact analytical ODE solution for:
                    //   dx/dt = -k * x,  dy/dt = -k * y,  dz/dt = (3/5) * k * (1 - z)
                    // Eliminating t yields:
                    //   x(z) = x0 * (1 - z)^(5/3),  y(z) = y0 * (1 - z)^(5/3)
                    //   => xyT = 1 - (1 - z)^(5/3)
                    // C-infinity smooth, zero kink, and calm early displacement
                    // without shooting the tiny button across the screen!
                    final xyT = isCircularSource
                        ? (1.0 - math.pow(1.0 - z, 5.0 / 3.0).toDouble())
                        : z;
                    final srcCenter = activeLocalSourceRect.center;
                    final cx = ui.lerpDouble(srcCenter.dx, w * 0.5, xyT)!;
                    final cy = ui.lerpDouble(srcCenter.dy, h * 0.5, xyT)!;
                    final curW = ui.lerpDouble(
                      activeLocalSourceRect.width,
                      w,
                      z,
                    )!;
                    final curH = ui.lerpDouble(
                      activeLocalSourceRect.height,
                      h,
                      z,
                    )!;
                    final currentRect = Rect.fromCenter(
                      center: Offset(cx, cy),
                      width: curW,
                      height: curH,
                    );
                    final maxAllowedR =
                        math.min(currentRect.width, currentRect.height) * 0.5;
                    final radiusT = isCircularSource
                        ? math.pow(z, 0.85).toDouble()
                        : z;
                    final curRadius =
                        ui
                            .lerpDouble(activeSourceRadius, cornerR, radiusT)!
                            .clamp(0.0, maxAllowedR);
                    final hasSourceColor = _cachedSourceColor != null;
                    final surfaceBg = hasSourceColor
                        ? (Color.lerp(
                                _cachedSourceColor,
                                t.bgBase,
                                (z / 0.34).clamp(0.0, 1.0),
                              ) ??
                              t.bgBase)
                        : t.bgBase;
                    final borderColor = _cachedSourceBorderColor != null
                        ? Color.lerp(
                            _cachedSourceBorderColor,
                            _cachedSourceBorderColor!.withValues(alpha: 0.0),
                            (z / 0.40).clamp(0.0, 1.0),
                          )
                        : null;
                    // Mutually exclusive handoff at 0.001 with VlDockSheet's
                    // hideTriggerProgress so there is NEVER a 2-object overlap
                    // or a translucent ghost fading over the docked button!
                    final containerFade = hasSourceColor
                        ? (z > 0.001 ? 1.0 : 0.0)
                        : const Interval(
                            0.0,
                            0.22,
                            curve: Curves.easeOut,
                          ).transform(z);
                    final contentFade = isCircularSource
                        ? const Interval(
                            0.14,
                            0.48,
                            curve: Curves.easeOut,
                          ).transform(z)
                        : const Interval(
                            0.14,
                            0.56,
                            curve: Curves.easeOut,
                          ).transform(z);
                    final iconFade = _cachedSourceIcon != null
                        ? (1.0 - ((z - 0.04) / 0.26)).clamp(0.0, 1.0)
                        : 0.0;
                    final fitScale = isCircularSource
                        ? (currentRect.width / w).clamp(0.01, 1.0)
                        : ui.lerpDouble(0.94, 1.0, z)!;
                    final isSettled = z >= 0.995;

                    Widget innerSurface = isSettled
                        ? pageBody
                        : ColoredBox(
                            color: surfaceBg,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (contentFade > 0.001)
                                  Transform.translate(
                                    offset: currentRect.topLeft,
                                    child: Opacity(
                                      opacity: contentFade.clamp(0.0, 1.0),
                                      child: Transform.scale(
                                        scale: fitScale,
                                        alignment: Alignment.topLeft,
                                        child: pageBody,
                                      ),
                                    ),
                                  ),
                                if (_cachedSourceIcon != null &&
                                    iconFade > 0.001)
                                  Positioned.fromRect(
                                    rect: currentRect,
                                    child: IgnorePointer(
                                      child: Center(
                                        child: Opacity(
                                          opacity: iconFade,
                                          child: Transform.scale(
                                            scale: 1.0 + visibility * 0.45,
                                            child: VlIcon(
                                              _cachedSourceIcon!,
                                              size: _cachedSourceIconSize,
                                              color:
                                                  _cachedSourceIconColor ??
                                                  t.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );

                    Widget clippedSurface;
                    if (isSettled) {
                      clippedSurface = cornerR > 0.5
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(cornerR),
                              clipBehavior: Clip.antiAlias,
                              child: innerSurface,
                            )
                          : innerSurface;
                    } else {
                      clippedSurface = ClipRRect(
                        clipper: _VlRectClipper(
                          rect: currentRect,
                          radius: curRadius,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: innerSurface,
                      );
                    }

                    // Smooth geometric elevation shadow (Canvas.drawShadow)
                    // instead of BoxShadow MaskFilter.blur: avoids Impeller
                    // OpenGLES RRect blur shader twitching at near-circular
                    // radii, matches resting FAB elevation at z = 0 with zero
                    // blink, and fades cleanly to 0 before settling at full.
                    final shadowTailFade =
                        (1.0 - ((z - 0.72) / 0.24).clamp(0.0, 1.0));
                    final midLiftElev =
                        math.max(_cachedSourceElevation + 4.0, 9.0) *
                        (z / 0.28).clamp(0.0, 1.0);
                    final morphElevation =
                        ui.lerpDouble(
                          _cachedSourceElevation,
                          midLiftElev,
                          (z / 0.28).clamp(0.0, 1.0),
                        )! *
                        shadowTailFade *
                        containerFade;
                    final morphShadowColor = Colors.black.withValues(
                      alpha:
                          (t.isDark ? 0.52 : 0.28) *
                          shadowTailFade *
                          containerFade,
                    );

                    return ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              ignoring: !widget.open || _closing,
                              child: ColoredBox(
                                color: Colors.black.withValues(
                                  alpha: 0.22 * visibility,
                                ),
                              ),
                            ),
                          ),
                          if (!isSettled && containerFade > 0.001)
                            Positioned.fromRect(
                              key: const ValueKey('vl-push-page-morph-card'),
                              rect: currentRect.shift(
                                Offset(parallaxOffset, 0),
                              ),
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _VlMorphShadowPainter(
                                    radius: curRadius.clamp(0.0, 200.0),
                                    fillColor: surfaceBg.withValues(
                                      alpha:
                                          surfaceBg.a *
                                          containerFade.clamp(0.0, 1.0),
                                    ),
                                    shadowColor: morphShadowColor,
                                    elevation: morphElevation,
                                  ),
                                ),
                              ),
                            ),
                          Transform.translate(
                            offset: Offset(parallaxOffset, 0),
                            child: Opacity(
                              opacity: isSettled
                                  ? 1.0
                                  : containerFade.clamp(0.0, 1.0),
                              child: VlGestureIgnoreZone(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    clippedSurface,
                                    if (!isSettled &&
                                        borderColor != null &&
                                        borderColor.a > 0.005)
                                      Positioned.fromRect(
                                        key: const ValueKey(
                                          'vl-push-page-morph-border',
                                        ),
                                        rect: currentRect,
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    curRadius.clamp(0.0, 200.0),
                                                  ),
                                              border: Border.all(
                                                color: borderColor,
                                                width: 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ?edgeSwipeOverlay,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (isFlyingTitle)
                            _buildFlyingTitle(
                              t: t,
                              targetFontSize: scale.fontLg,
                              src: _cachedSharedTitle!,
                              localSrcRect: localSharedTitleRect,
                              targetRect: targetTitleRect,
                              visibility: visibility,
                              parallaxOffset: parallaxOffset,
                            ),
                        ],
                      ),
                    );
                  }

                  // Standard horizontal push slide (+ optional Mode a shared title).
                  final isSliding = curX > 0.5;
                  final hasRadius = cornerR > 0.5;

                  Widget surface = pageBody;
                  if (hasRadius) {
                    surface = ClipRRect(
                      borderRadius: BorderRadius.circular(cornerR),
                      clipBehavior: Clip.antiAlias,
                      child: surface,
                    );
                  }

                  surface = DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: hasRadius
                          ? BorderRadius.circular(cornerR)
                          : null,
                      boxShadow: isSliding
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.12 * visibility,
                                ),
                                blurRadius: 16,
                                offset: const Offset(-3, 0),
                              ),
                            ]
                          : null,
                    ),
                    child: surface,
                  );

                  return ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            ignoring: !widget.open || _closing,
                            child: ColoredBox(
                              color: Colors.black.withValues(
                                alpha: 0.14 * visibility,
                              ),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(curX + parallaxOffset, 0),
                          child: VlGestureIgnoreZone(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [surface, ?edgeSwipeOverlay],
                            ),
                          ),
                        ),
                        if (isFlyingTitle)
                          _buildFlyingTitle(
                            t: t,
                            targetFontSize: scale.fontLg,
                            src: _cachedSharedTitle!,
                            localSrcRect: localSharedTitleRect,
                            targetRect: targetTitleRect,
                            visibility: visibility,
                            parallaxOffset: parallaxOffset,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFlyingTitle({
    required VlThemeTokens t,
    required double targetFontSize,
    required VlSharedTitleSource src,
    required Rect localSrcRect,
    required Rect targetRect,
    required double visibility,
    required double parallaxOffset,
  }) {
    final srcScale = (src.fontSize / math.max(1.0, targetFontSize)).clamp(
      0.55,
      1.6,
    );
    final curScale = ui.lerpDouble(srcScale, 1.0, visibility)!;
    final curLeft =
        ui.lerpDouble(localSrcRect.left, targetRect.left, visibility)! +
        parallaxOffset;
    final curTop = ui.lerpDouble(localSrcRect.top, targetRect.top, visibility)!;
    final color =
        Color.lerp(src.color ?? t.textPrimary, t.textPrimary, visibility) ??
        t.textPrimary;

    return Positioned(
      left: curLeft,
      top: curTop,
      child: IgnorePointer(
        child: Transform.scale(
          scale: curScale,
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(100.0, targetRect.width),
            ),
            child: Text(
              _cachedTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: targetFontSize,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VlRectClipper extends CustomClipper<RRect> {
  const _VlRectClipper({required this.rect, required this.radius});

  final Rect rect;
  final double radius;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(
    rect,
    Radius.circular(radius.clamp(0.0, 200.0)),
  );

  @override
  bool shouldReclip(covariant _VlRectClipper oldClipper) =>
      oldClipper.rect != rect || oldClipper.radius != radius;
}

class _VlMorphShadowPainter extends CustomPainter {
  const _VlMorphShadowPainter({
    required this.radius,
    required this.fillColor,
    required this.shadowColor,
    required this.elevation,
  });

  final double radius;
  final Color fillColor;
  final Color shadowColor;
  final double elevation;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = radius.clamp(0.0, math.min(size.width, size.height) * 0.5);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));
    if (elevation > 0.05 && shadowColor.a > 0.004) {
      final path = Path()..addRRect(rrect);
      canvas.drawShadow(path, shadowColor, elevation, false);
    }
    if (fillColor.a > 0.004) {
      canvas.drawRRect(rrect, Paint()..color = fillColor);
    }
  }

  @override
  bool shouldRepaint(covariant _VlMorphShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.elevation != elevation;
}
