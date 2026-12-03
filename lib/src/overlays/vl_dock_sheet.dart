import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

enum VlDockDetent { docked, half, full }

typedef VlDockNavMotion = ({bool pressed, bool dragging, Offset follow});

/// Internal Inherited bridge allowing an embedded [VlBottomDock] to report
/// continuous press and 2D spring-follow offsets to its hosting [VlDockSheet]
/// without triggering widget rebuilds.
class VlDockSheetNavBridge extends InheritedWidget {
  const VlDockSheetNavBridge({
    super.key,
    required this.motion,
    required super.child,
  });

  final ValueNotifier<VlDockNavMotion> motion;

  static VlDockSheetNavBridge? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VlDockSheetNavBridge>();

  @override
  bool updateShouldNotify(VlDockSheetNavBridge oldWidget) =>
      motion != oldWidget.motion;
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
    this.expandedBottomRadius = 0.0,
    this.backProgress,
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
  final double expandedBottomRadius;

  /// Android predictive-back progress (0..1). Seeks the same height track as
  /// the normal detent spring so the sheet follows the finger directly.
  final ValueListenable<double>? backProgress;
  final Widget? navBar;
  final Widget child;

  static const double _dockedHeaderHeight = 46.0;
  static const double _expandedHeaderHeight = 56.0;
  static const double _navFramePad = 6.0;
  static const double _navFallbackPad = 12.0;
  static const double _outerBorderWidth = 1.0;

  /// Upper bound for the docked bottom offset when matching the horizontal
  /// inset on iOS / Android so wider displays never float the dock excessively
  /// high.
  static const double _maxHorizontalMatchedBottomOffset = 22.0;

  static double _dockedInsetXForWidth(double hostW) {
    final targetW = math.min(380.0, math.max(220.0, hostW - 24.0));
    return math.max(12.0, (hostW - targetW) / 2);
  }

  /// Docked floating bottom offset:
  /// - On iOS, matches the horizontal [dockedInsetX] so the embedded bottom
  ///   nav bar has equal clearance to the bottom, left, and right screen edges,
  ///   capped at [_maxHorizontalMatchedBottomOffset] on wider screens.
  /// - On Android, tall opaque 3-button nav bars (`safeBottom > 36`) preserve
  ///   full `dockFloatingInset + safeBottom` clearance; for gesture-bar /
  ///   fullscreen layouts (`safeBottom <= 36`), compares [safeBottom] with
  ///   [dockedInsetX]: when `safeBottom < dockedInsetX`, follows [dockedInsetX]
  ///   capped at [_maxHorizontalMatchedBottomOffset] (never dipping below
  ///   [safeBottom]), otherwise uses [safeBottom].
  /// - On desktop / other platforms, preserves the existing [floatingSafeLift]
  ///   logic.
  static double _dockedBottomOffset({
    required TargetPlatform platform,
    required double dockedInsetX,
    required double dockFloatingInset,
    required double safeBottom,
  }) {
    if (platform == TargetPlatform.iOS) {
      return dockedInsetX.clamp(
        dockFloatingInset,
        _maxHorizontalMatchedBottomOffset,
      );
    }
    if (platform == TargetPlatform.android) {
      if (safeBottom > 36.0) {
        return dockFloatingInset + safeBottom;
      }
      if (safeBottom < dockedInsetX) {
        final cappedInset = dockedInsetX.clamp(
          dockFloatingInset,
          _maxHorizontalMatchedBottomOffset,
        );
        return math.max(safeBottom, cappedInset);
      }
      return safeBottom;
    }
    return dockFloatingInset + floatingSafeLift(safeBottom);
  }

  /// Extra bottom offset added to the floating (docked) capsule to clear bottom
  /// system navigation / gesture indicator bars (`safeBottom`):
  /// - Translucent gesture indicators (`<= 36dp`) lift only to `max(12dp, safeBottom)`
  ///   so we don't double-stack `12dp + safeBottom` into an excessive gap.
  /// - Tall opaque navigation bars (`> 36dp`) get the full `safeBottom` lift.
  static double floatingSafeLift(double safeBottom) {
    if (safeBottom <= 0.0) return 0.0;
    if (safeBottom > 36.0) return safeBottom;
    return math.max(0.0, safeBottom - 12.0);
  }

  /// Total vertical clearance from the viewport bottom required so scrollable
  /// lists behind a docked [VlDockSheet] are never obscured.
  static double dockedClearance(
    BuildContext context, {
    bool hasNav = true,
    double extraGap = 16.0,
  }) {
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final platform = Theme.of(context).platform;
    final safeBottom = math.max(
      media.padding.bottom,
      math.min(
        media.viewPadding.bottom,
        media.padding.bottom + media.viewInsets.bottom,
      ),
    );
    final navH = hasNav ? scale.dockCapsuleHeight : 0.0;
    final dockedH =
        _dockedHeaderHeight +
        (hasNav ? navH + _navFramePad : 0.0) +
        _outerBorderWidth * 2;
    final dockedInsetX = _dockedInsetXForWidth(media.size.width);
    final bottomOffset = _dockedBottomOffset(
      platform: platform,
      dockedInsetX: dockedInsetX,
      dockFloatingInset: scale.dockFloatingInset,
      safeBottom: safeBottom,
    );
    return dockedH + bottomOffset + extraGap;
  }

  @override
  State<VlDockSheet> createState() => _VlDockSheetState();
}

class _VlDockSheetState extends State<VlDockSheet>
    with TickerProviderStateMixin {
  final ValueNotifier<double> _height = ValueNotifier<double>(114.0);
  final ValueNotifier<bool> _handleHover = ValueNotifier<bool>(false);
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

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _navMotion.addListener(_onNavMotionChanged);
    widget.backProgress?.addListener(_onBackProgress);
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
    _navMotion.removeListener(_onNavMotionChanged);
    _ticker.dispose();
    _navScaleSpring.dispose();
    _height.dispose();
    _handleHover.dispose();
    _navMotion.dispose();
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
    if (oldWidget.detent != VlDockDetent.docked &&
        widget.detent == VlDockDetent.docked) {
      _dismissKeyboard();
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
    final imeBottom = media.viewInsets.bottom;
    final platform = Theme.of(context).platform;
    final isIOS = platform == TargetPlatform.iOS;
    final safeBottom = math.max(
      media.padding.bottom,
      math.min(media.viewPadding.bottom, media.padding.bottom + imeBottom),
    );
    // On iOS the expanded sheet must stay below the status bar instead of
    // sliding under the Dynamic Island / notch.
    final safeTop = isIOS
        ? math.max(0.0, math.max(media.padding.top, media.viewPadding.top))
        : 0.0;
    // iOS has a taller home-indicator inset than Android gesture navigation;
    // bring the dock twelve logical pixels closer to the bottom edge.
    final navSafeBottom = isIOS ? math.max(0.0, safeBottom - 12.0) : safeBottom;
    // Gesture navigation is the ~24–36dp translucent indicator. Windows and
    // Android three-button navigation either have no bottom inset or a tall
    // opaque nav bar; those use symmetric fallback padding instead of the
    // gesture-specific "half above, flush below" rhythm.
    final hasGestureBar = safeBottom > 0 && safeBottom <= 36;
    final cachedBody = RepaintBoundary(
      child: Container(color: t.bgBase, child: widget.child),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final hostW = constraints.maxWidth;
        final hostH = constraints.maxHeight;
        final hasNav = widget.navBar != null;
        final navH = hasNav ? scale.dockCapsuleHeight : 0.0;
        const navFramePad = VlDockSheet._navFramePad;
        const dockedHeaderH = VlDockSheet._dockedHeaderHeight;
        const outerBorderW = VlDockSheet._outerBorderWidth;
        final dockedInsetX = VlDockSheet._dockedInsetXForWidth(hostW);
        final dockedBottomOffset = VlDockSheet._dockedBottomOffset(
          platform: platform,
          dockedInsetX: dockedInsetX,
          dockFloatingInset: scale.dockFloatingInset,
          safeBottom: safeBottom,
        );

        final dockedH =
            dockedHeaderH +
            (hasNav ? navH + navFramePad * 2 : 0.0) +
            outerBorderW * 2;
        final maxAllowedH = math.max(dockedH, hostH - safeBottom - safeTop);
        final baseHalfH = math
            .max(dockedH + 120.0, (hostH * widget.halfRatio).roundToDouble())
            .clamp(dockedH, maxAllowedH)
            .toDouble();
        final baseFullH = math
            .max(
              dockedH + 180.0,
              math.max(
                baseHalfH + 80.0,
                (hostH * widget.fullRatio).roundToDouble(),
              ),
            )
            .clamp(baseHalfH, maxAllowedH)
            .toDouble();
        final fullH = imeBottom > 0
            ? math.max(baseFullH, maxAllowedH)
            : baseFullH;
        final halfCap = math.min(
          fullH,
          math.max(baseHalfH, maxAllowedH - 20.0),
        );
        final halfH = imeBottom > 0
            ? (baseHalfH + imeBottom).clamp(baseHalfH, halfCap).toDouble()
            : baseHalfH;

        _dockedH = dockedH;
        _halfH = halfH;
        _fullH = fullH;

        final detentTarget = _targetForDetent(
          widget.detent,
          dockedH,
          halfH,
          fullH,
        );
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

        final dockRadius = hasNav
            ? navH / 2 + navFramePad + outerBorderW
            : 28.0;
        final isExpanded = widget.detent != VlDockDetent.docked;

        final navWidget = hasNav
            ? VlDockSheetNavBridge(motion: _navMotion, child: widget.navBar!)
            : null;

        return AnimatedBuilder(
          animation: Listenable.merge([_height, _handleHover]),
          builder: (context, bodyChild) {
            final rawActiveH = _isDragging ? _dragRawH : _height.value;
            final rubberDownOffset = rawActiveH < dockedH
                ? (dockedH - rawActiveH)
                : 0.0;
            final boxH = math.max(dockedH, rawActiveH);

            final span = math.max(1.0, fullH - dockedH);
            final expandRatio = ((boxH - dockedH) / span).clamp(0.0, 1.0);
            final morphFactor = (expandRatio / 0.35).clamp(0.0, 1.0);
            final showExpandedChrome =
                isExpanded || _isDragging || morphFactor > 0.01;

            final navFade = (1.0 - morphFactor * 1.15).clamp(0.0, 1.0);
            final navShrinkScale = 1.0 - 0.08 * morphFactor;

            final insetX = (1.0 - morphFactor) * dockedInsetX;
            final bottomOffset = (1.0 - morphFactor) * dockedBottomOffset;
            final topRadius = (1.0 - morphFactor) * dockRadius;
            final bottomRadius =
                dockRadius +
                (widget.expandedBottomRadius - dockRadius) * morphFactor;
            // The card's 1px border is drawn inside its bounds; subtract it
            // from the safe padding so the nav capsule lands exactly on the
            // top edge of the gesture safe area, not one pixel above it.
            final safePadBottom = math.max(
              0.0,
              morphFactor * navSafeBottom - outerBorderW * morphFactor,
            );
            final navPadX = hasNav
                ? navFramePad + morphFactor * dockedInsetX
                : 0.0;
            // Gesture navigation: expanded capsule sits directly on the
            // gesture safe area with half of its height above. With no safe
            // area (Windows) or a three-button navigation bar, fall back to
            // the same fixed margin above and below the capsule.
            final fallbackPad =
                navFramePad +
                morphFactor * (VlDockSheet._navFallbackPad - navFramePad);
            final navPadTop = hasNav
                ? (hasGestureBar
                      ? navFramePad +
                            morphFactor * (safeBottom / 2 - navFramePad)
                      : fallbackPad)
                : 0.0;
            final navPadBottom = hasNav
                ? (hasGestureBar
                      ? navFramePad * (1.0 - morphFactor)
                      : fallbackPad)
                : 0.0;
            // The expanded body extends all the way down to `bottomOffset`
            // (the nav bar is an overlaid Stack sibling that fades out when
            // expanded), so the body must clear the full keyboard height above
            // `bottomOffset` rather than subtracting the hidden nav bar height.
            final bodyKeyboardInset = math.max(0.0, imeBottom - bottomOffset);

            final handleActive = _isDragging || _handleHover.value;
            final applyNavFollow = hasNav && !isExpanded && !_isDragging;

            final cardBg =
                Color.lerp(t.bgActivity, t.bgSurface, morphFactor) ??
                t.bgActivity;
            final headerH =
                VlDockSheet._dockedHeaderHeight +
                (VlDockSheet._expandedHeaderHeight -
                        VlDockSheet._dockedHeaderHeight) *
                    morphFactor;
            final headerPadX = 20.0 - 4.0 * morphFactor;
            final headerPadTop = 16.0 - 4.0 * morphFactor;
            final headerPadBottom = 14.0 * morphFactor;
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

            final cardContainer = Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: effectiveBorderRadius,
                    border: isFlushBorder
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
                            color: t.dividerStrong,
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
                            final dy = d.globalPosition.dy - _dragStartGlobalY;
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
                                  top: 8,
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
                                      height: handleActive ? 5 : 4,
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
                                                    widget.actionIcon,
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
                                                  widget.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: _cycleDetent,
                                            child: AnimatedContainer(
                                              key: const ValueKey(
                                                'vl-dock-detent-btn',
                                              ),
                                              duration: VlMotion.normal,
                                              curve: VlMotion.decel,
                                              height: 26,
                                              width: 34,
                                              decoration: ShapeDecoration(
                                                color: isExpanded
                                                    ? t.primary.base
                                                    : t.bgElevated,
                                                shape: const StadiumBorder(),
                                              ),
                                              alignment: Alignment.center,
                                              child: VlIcon(
                                                widget.detent ==
                                                        VlDockDetent.docked
                                                    ? 'chevron-up'
                                                    : (widget.detent ==
                                                              VlDockDetent.half
                                                          ? 'expand'
                                                          : 'chevron-down'),
                                                size: 13,
                                                color: isExpanded
                                                    ? t.primary.ink
                                                    : t.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (showExpandedChrome)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: IgnorePointer(
                                      child: Container(
                                        height: 1,
                                        color: t.dividerHairline.withValues(
                                          alpha: morphFactor,
                                        ),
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
                                    opacity: morphFactor,
                                    child: TickerMode(
                                      enabled: morphFactor > 0.02,
                                      child: ColoredBox(
                                        color: t.bgBase,
                                        child: LayoutBuilder(
                                          builder: (context, bodyConstraints) {
                                            final availH =
                                                bodyConstraints.maxHeight;
                                            final padB = availH < 120.0
                                                ? 0.0
                                                : math.min(
                                                    bodyKeyboardInset,
                                                    math.max(
                                                      0.0,
                                                      availH - 120.0,
                                                    ),
                                                  );
                                            final targetH = math.max(
                                              120.0,
                                              availH - padB,
                                            );
                                            return Padding(
                                              padding: EdgeInsets.only(
                                                bottom: padB,
                                              ),
                                              child: MediaQuery.removeViewInsets(
                                                context: context,
                                                removeBottom: true,
                                                child: OverflowBox(
                                                  alignment: Alignment.topCenter,
                                                  minWidth:
                                                      bodyConstraints.maxWidth,
                                                  maxWidth:
                                                      bodyConstraints.maxWidth,
                                                  minHeight: targetH,
                                                  maxHeight: targetH,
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
                            if (navWidget != null)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: safePadBottom,
                                child: IgnorePointer(
                                  ignoring: morphFactor > 0.05,
                                  child: ExcludeFocus(
                                    excluding: morphFactor > 0.05,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            cardBg.withValues(alpha: 0.0),
                                            cardBg.withValues(
                                              alpha:
                                                  0.88 *
                                                  morphFactor.clamp(0.0, 1.0) *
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
            );

            final sheetCard = VlGestureIgnoreZone(
              child: AnimatedBuilder(
                animation: Listenable.merge([_navMotion, _navScaleSpring]),
                builder: (context, card) {
                  final followOffset = applyNavFollow
                      ? _navMotion.value.follow
                      : Offset.zero;
                  final navScale = applyNavFollow ? _navScaleSpring.value : 1.0;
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

            return Stack(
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
                      child: Opacity(
                        opacity: (expandRatio * 0.36).clamp(0.0, 1.0),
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
            );
          },
          child: cachedBody,
        );
      },
    );
  }
}
