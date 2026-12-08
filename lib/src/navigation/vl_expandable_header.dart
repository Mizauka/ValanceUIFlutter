import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart'
    show
        VlGestureIgnoreRegistry,
        VlGestureIgnoreScope,
        VlHeaderDragIgnoreScope;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

/// Inherited lookup exposing the nearest [VlExpandableHeaderController] so
/// descendant [VlScrollArea] scroll positions can gate mouse-wheel scrolling
/// while the header is expanded or collapsing.
class VlExpandableHeaderScope extends InheritedWidget {
  const VlExpandableHeaderScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final VlExpandableHeaderController controller;

  static VlExpandableHeaderController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<VlExpandableHeaderScope>()
      ?.controller;

  @override
  bool updateShouldNotify(VlExpandableHeaderScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Exposes the translucent overlay height of [VlCollapsibleMobileBar] to
/// descendant scroll containers so page content extends behind the gradient
/// top bar (`top: 0`) while starting cleanly below the bar at scroll offset 0.
class VlExpandableHeaderTopInset extends InheritedWidget {
  const VlExpandableHeaderTopInset({
    super.key,
    required this.topClearance,
    required super.child,
  });

  /// Resets [topClearance] to `0.0` for nested scroll containers inside a page
  /// that has already consumed the top header clearance.
  const VlExpandableHeaderTopInset.consume({
    super.key,
    required super.child,
  }) : topClearance = 0.0;

  final double topClearance;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VlExpandableHeaderTopInset>()
          ?.topClearance ??
      0.0;

  @override
  bool updateShouldNotify(VlExpandableHeaderTopInset oldWidget) =>
      (topClearance - oldWidget.topClearance).abs() > 0.1;
}

enum VlEdgeScrimOrigin { top, bottom }

/// Pure-color edge fade generated directly via a Gaussian blur
/// (`MaskFilter.blur`) over a solid [color] rectangle, producing an
/// infinitely smooth (`erfc`) falloff with zero gradient stop banding or
/// hard clip edges.
class VlBlurredEdgeScrim extends StatelessWidget {
  const VlBlurredEdgeScrim({
    super.key,
    required this.color,
    required this.origin,
    required this.solidExtent,
    required this.blurSigma,
  });

  final Color color;
  final VlEdgeScrimOrigin origin;

  /// Distance from [origin] where the unblurred solid block ends (the 50%
  /// alpha inflection line of the Gaussian blur).
  final double solidExtent;

  /// Gaussian blur standard deviation in logical pixels. Ensure the host box
  /// height is at least `solidExtent + blurSigma * 3.0` so the tail decays
  /// cleanly to `0` before the widget boundary.
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _VlBlurredEdgeScrimPainter(
            color: color,
            origin: origin,
            solidExtent: solidExtent,
            blurSigma: blurSigma,
          ),
        ),
      ),
    );
  }
}

class _VlBlurredEdgeScrimPainter extends CustomPainter {
  const _VlBlurredEdgeScrimPainter({
    required this.color,
    required this.origin,
    required this.solidExtent,
    required this.blurSigma,
  });

  final Color color;
  final VlEdgeScrimOrigin origin;
  final double solidExtent;
  final double blurSigma;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || blurSigma <= 0) return;
    final pad = blurSigma * 4.0;
    final paint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final Rect solidRect = origin == VlEdgeScrimOrigin.top
        ? Rect.fromLTRB(-pad, -pad, size.width + pad, solidExtent)
        : Rect.fromLTRB(
            -pad,
            size.height - solidExtent,
            size.width + pad,
            size.height + pad,
          );
    canvas.drawRect(solidRect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VlBlurredEdgeScrimPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.origin != origin ||
      (oldDelegate.solidExtent - solidExtent).abs() > 0.25 ||
      (oldDelegate.blurSigma - blurSigma).abs() > 0.25;
}

/// Tracks vertical scroll offset, top-overscroll expansion state, collapse
/// scroll-gating, and the frame-locked visual expansion progress (`0.0 .. 1.0`)
/// shared between [VlCollapsibleMobileBar] and [VlExpandableHeaderBodyShift].
///
/// Behavior:
/// - Background never changes color on scroll.
/// - Bottom hairline divider is hidden while at the top (`pixels <= 2.0`) and
///   appears once scrolled down.
/// - Continuing to scroll upward while already at the top (touch/mouse
///   pull-down overscroll or mouse-wheel scroll up) smoothly expands the header
///   into an Android Settings-style two-row layout with a displaced, subtly
///   enlarged title.
/// - While expanded or actively collapsing, downward scrolling (both drag and
///   mouse wheel) is gated so the header collapses cleanly first while keeping
///   the scroll offset at `0.0`; once collapsed, normal scrolling resumes
///   seamlessly from the current pointer/finger position.
class VlExpandableHeaderController extends ChangeNotifier {
  static const double _scrolledThreshold = 2.0;
  static const double _expandPullDistance = 64.0;
  static const double _expandCommitDistance = 22.0;

  /// Frame-locked animation progress (`0.0` = collapsed, `1.0` = expanded)
  /// driven by [VlCollapsibleMobileBar] and consumed by
  /// [VlExpandableHeaderBodyShift].
  final ValueNotifier<double> visualProgress = ValueNotifier<double>(0.0);

  bool _scrolled = false;
  bool _expanded = false;
  bool _collapsing = false;
  bool _expandedDuringCurrentDrag = false;
  bool _dragStartedAtTop = true;
  double _livePull = 0.0;
  double _accumOverscroll = 0.0;
  double _accumCollapseDrag = 0.0;
  double _lastPixels = 0.0;
  bool _sawScrollNotifThisDrag = false;

  int? _activePointer;
  Offset _pointerStart = Offset.zero;
  bool _fallbackDragging = false;
  double _fallbackDragDy = 0.0;

  /// Whether the scrollable content has moved away from the top (`pixels > 2`).
  bool get scrolled => _scrolled;

  /// Whether the header is latched in its expanded two-row state.
  bool get expanded => _expanded;

  /// Whether the header is currently playing its collapse animation.
  bool get collapsing => _collapsing;

  /// While `true`, vertical scroll physics and wheel scrolling consume downward
  /// offsets so the scroll view stays pinned at `0.0` until the header finishes
  /// collapsing.
  bool get isBlockingScroll => _expanded || _collapsing;

  /// Live drag preview progress in `[0.0, 1.0]` while pulling down at top.
  double get livePull => _livePull;

  /// Most recently observed vertical scroll offset.
  double get lastPixels => _lastPixels;

  void _emit({
    bool? scrolled,
    bool? expanded,
    bool? collapsing,
    double? livePull,
  }) {
    final nextScrolled = scrolled ?? _scrolled;
    final nextExpanded = expanded ?? _expanded;
    final nextCollapsing = collapsing ?? _collapsing;
    final nextPull = (livePull ?? _livePull).clamp(0.0, 1.0);
    if (nextScrolled == _scrolled &&
        nextExpanded == _expanded &&
        nextCollapsing == _collapsing &&
        (nextPull - _livePull).abs() < 1e-4) {
      return;
    }
    _scrolled = nextScrolled;
    _expanded = nextExpanded;
    _collapsing = nextCollapsing;
    _livePull = nextPull;
    notifyListeners();
  }

  void expand({bool fromDrag = false}) {
    _accumOverscroll = 0.0;
    _accumCollapseDrag = 0.0;
    _expandedDuringCurrentDrag = fromDrag;
    _emit(scrolled: false, expanded: true, collapsing: false, livePull: 0.0);
  }

  void collapse() {
    _accumOverscroll = 0.0;
    _accumCollapseDrag = 0.0;
    _expandedDuringCurrentDrag = false;
    final willAnimate = _expanded || visualProgress.value > 0.001;
    _emit(expanded: false, collapsing: willAnimate, livePull: 0.0);
  }

  /// Called by scroll physics / mouse-wheel gating when downward scrolling
  /// occurs while expanded. Locks [_collapsing] immediately and triggers
  /// [collapse] safely outside persistent build/layout callbacks.
  void requestCollapseFromScroll({double dragDelta = 0.0}) {
    if (!_expanded) return;
    if (dragDelta > 0.0) {
      _accumCollapseDrag += dragDelta;
      // Ignore tiny hand jitter right after expanding in the same drag;
      // require a deliberate upward drag to reverse-collapse mid-gesture.
      final threshold = _expandedDuringCurrentDrag ? 16.0 : 3.0;
      if (_accumCollapseDrag < threshold) return;
    }
    _accumOverscroll = 0.0;
    _accumCollapseDrag = 0.0;
    _expandedDuringCurrentDrag = false;
    _collapsing = true;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => collapse());
    } else {
      collapse();
    }
  }

  /// Invoked by [VlCollapsibleMobileBar] once the collapse animation reaches
  /// `0.0` so normal scrolling can resume seamlessly from the current pointer.
  void markCollapseFinished() {
    if (!_collapsing) return;
    _collapsing = false;
    _accumCollapseDrag = 0.0;
    notifyListeners();
  }

  void reset() {
    syncExternalOffset(0.0);
  }

  /// Synchronizes header divider/expansion state when switching between
  /// independently scrolled tabs whose scroll positions are preserved.
  void syncExternalOffset(double pixels) {
    _accumOverscroll = 0.0;
    _accumCollapseDrag = 0.0;
    _expandedDuringCurrentDrag = false;
    _dragStartedAtTop = pixels <= _scrolledThreshold;
    _lastPixels = pixels;
    _activePointer = null;
    _sawScrollNotifThisDrag = false;
    _fallbackDragging = false;
    _fallbackDragDy = 0.0;
    if (visualProgress.value != 0.0) {
      final phase = SchedulerBinding.instance.schedulerPhase;
      if (phase == SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (visualProgress.value != 0.0 && !_expanded) {
            visualProgress.value = 0.0;
          }
        });
      } else {
        visualProgress.value = 0.0;
      }
    }
    _emit(
      scrolled: pixels > _scrolledThreshold,
      expanded: false,
      collapsing: false,
      livePull: 0.0,
    );
  }

  void handleScrollNotification(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return;
    _sawScrollNotifThisDrag = true;
    _fallbackDragging = false;
    _fallbackDragDy = 0.0;
    final pixels = n.metrics.pixels;
    _lastPixels = pixels;

    final nextScrolled = pixels > _scrolledThreshold;

    if (n is ScrollStartNotification) {
      _accumOverscroll = 0.0;
      _accumCollapseDrag = 0.0;
      _expandedDuringCurrentDrag = false;
      _dragStartedAtTop = pixels <= _scrolledThreshold;
      if (_livePull > 0) _emit(livePull: 0.0);
      return;
    }

    if (n is ScrollUpdateNotification) {
      if (isBlockingScroll) {
        _emit(scrolled: false);
        return;
      }
      if (nextScrolled) {
        _accumOverscroll = 0.0;
        _emit(scrolled: true, expanded: false, livePull: 0.0);
        return;
      }
      // iOS BouncingScrollPhysics overscroll at top (negative pixels):
      // only react when the drag began at the top and the user is actively
      // pulling further into negative pixels (never during ballistic bounce-
      // back, scroll-to-top from below, or upward drag back toward 0).
      if (pixels < -0.5 && !_expanded && !_collapsing) {
        final delta = n.scrollDelta ?? 0.0;
        final isUserPullingDown =
            _dragStartedAtTop && n.dragDetails != null && delta < -0.05;
        if (isUserPullingDown) {
          final pullDist = -pixels;
          if (pullDist >= _expandCommitDistance) {
            _accumOverscroll = 0.0;
            expand(fromDrag: true);
          } else {
            _emit(
              scrolled: false,
              livePull: (pullDist / _expandPullDistance).clamp(0.0, 1.0),
            );
          }
        } else if (_livePull > 0.0 && delta > 0.05) {
          final pullDist = math.max(0.0, -pixels);
          _emit(
            scrolled: false,
            livePull: (pullDist / _expandPullDistance).clamp(0.0, 1.0),
          );
        }
        return;
      }
      _emit(scrolled: false);
      return;
    }

    if (n is OverscrollNotification) {
      if (isBlockingScroll) {
        if (n.overscroll > 1.5 && _expanded) {
          requestCollapseFromScroll(dragDelta: n.overscroll);
        }
        return;
      }
      // Negative overscroll = pulling downward / scrolling further up at top
      if (_dragStartedAtTop &&
          n.overscroll < -0.1 &&
          pixels <= _scrolledThreshold) {
        _accumOverscroll += -n.overscroll;
        if (_accumOverscroll >= _expandCommitDistance) {
          _accumOverscroll = 0.0;
          expand(fromDrag: true);
        } else {
          _emit(
            scrolled: false,
            livePull: (_accumOverscroll / _expandPullDistance).clamp(0.0, 1.0),
          );
        }
      }
      return;
    }

    if (n is ScrollEndNotification) {
      final shouldCommit = !_expanded && !_collapsing && _livePull >= 0.36;
      _accumOverscroll = 0.0;
      _accumCollapseDrag = 0.0;
      _expandedDuringCurrentDrag = false;
      if (shouldCommit) {
        expand();
      } else {
        _emit(scrolled: isBlockingScroll ? false : nextScrolled, livePull: 0.0);
      }
    }
  }

  /// Handles desktop mouse wheel / trackpad scroll events at the top edge.
  void handlePointerScroll(PointerScrollEvent event) {
    final dy = event.scrollDelta.dy;
    if (dy.abs() < 2.0) return;
    if (dy < -4.0 &&
        !_scrolled &&
        !_collapsing &&
        _lastPixels <= _scrolledThreshold) {
      if (!_expanded) expand();
    } else if (dy > 4.0 && _expanded) {
      requestCollapseFromScroll();
    }
  }

  /// Pointer fallback for short pages where `maxScrollExtent == 0` so no
  /// ScrollNotification is dispatched on touch or mouse drag.
  void handlePointerDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryMouseButton) == 0) {
      return;
    }
    _activePointer = event.pointer;
    _pointerStart = event.position;
    _sawScrollNotifThisDrag = false;
    _expandedDuringCurrentDrag = false;
    _accumCollapseDrag = 0.0;
  }

  void handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    if (_sawScrollNotifThisDrag) return;
    final delta = event.position - _pointerStart;
    if (delta.dy.abs() < 8.0 || delta.dy.abs() < delta.dx.abs() * 1.25) {
      return;
    }
    if (delta.dy > 0 && !_scrolled && !_expanded && !_collapsing) {
      if (delta.dy >= _expandCommitDistance + 6.0) {
        _activePointer = null;
        expand(fromDrag: true);
      } else {
        _emit(livePull: (delta.dy / _expandPullDistance).clamp(0.0, 1.0));
      }
    } else if (delta.dy < -12.0 && _expanded) {
      _activePointer = null;
      collapse();
    }
  }

  void handlePointerUpOrCancel(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _activePointer = null;
    _expandedDuringCurrentDrag = false;
    _accumCollapseDrag = 0.0;
    if (!_sawScrollNotifThisDrag &&
        !_expanded &&
        !_collapsing &&
        _livePull > 0) {
      if (_livePull >= 0.36) {
        expand();
      } else {
        _emit(livePull: 0.0);
      }
    }
  }

  /// Arena-participating vertical drag fallback invoked by
  /// [VlExpandableHeaderScrollObserver] ONLY when neither a child [Scrollable]
  /// nor any interactive drag/pan/drawing widget claimed the pointer.
  void handleFallbackDragStart() {
    _sawScrollNotifThisDrag = false;
    _fallbackDragging = true;
    _fallbackDragDy = 0.0;
    _expandedDuringCurrentDrag = false;
    _accumCollapseDrag = 0.0;
  }

  void handleFallbackDragUpdate(double deltaDy) {
    if (!_fallbackDragging || _sawScrollNotifThisDrag) return;
    _fallbackDragDy += deltaDy;
    if (_fallbackDragDy > 0 && !_scrolled && !_expanded && !_collapsing) {
      if (_fallbackDragDy >= _expandCommitDistance + 6.0) {
        _fallbackDragging = false;
        expand(fromDrag: true);
      } else {
        _emit(
          livePull: (_fallbackDragDy / _expandPullDistance).clamp(0.0, 1.0),
        );
      }
    } else if (_fallbackDragDy < -12.0 && _expanded) {
      _fallbackDragging = false;
      collapse();
    }
  }

  void handleFallbackDragEnd() {
    if (!_fallbackDragging) return;
    _fallbackDragging = false;
    _fallbackDragDy = 0.0;
    _expandedDuringCurrentDrag = false;
    _accumCollapseDrag = 0.0;
    if (!_sawScrollNotifThisDrag &&
        !_expanded &&
        !_collapsing &&
        _livePull > 0) {
      if (_livePull >= 0.36) {
        expand();
      } else {
        _emit(livePull: 0.0);
      }
    }
  }

  void handleFallbackDragCancel() {
    if (!_fallbackDragging) return;
    _fallbackDragging = false;
    _fallbackDragDy = 0.0;
    _expandedDuringCurrentDrag = false;
    _accumCollapseDrag = 0.0;
    if (_livePull > 0 && !_expanded && !_collapsing) {
      _emit(livePull: 0.0);
    }
  }

  @override
  void dispose() {
    visualProgress.dispose();
    super.dispose();
  }
}

/// Custom [ScrollPhysics] injected by [VlExpandableHeaderScrollObserver] that
/// gates downward drag scroll while the header is expanded or collapsing. Once
/// the collapse animation completes, incremental drag deltas pass through
/// cleanly so scrolling resumes from the finger/mouse's exact current position.
class _VlExpandableHeaderPhysics extends ScrollPhysics {
  const _VlExpandableHeaderPhysics({required this.controller, super.parent});

  final VlExpandableHeaderController controller;

  @override
  _VlExpandableHeaderPhysics applyTo(ScrollPhysics? ancestor) {
    return _VlExpandableHeaderPhysics(
      controller: controller,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.axis == Axis.vertical && controller.isBlockingScroll) {
      if (offset < -0.25) {
        controller.requestCollapseFromScroll(dragDelta: -offset);
        // On iOS BouncingScrollPhysics, if negative overscroll pixels remain
        // from the expand pull, let upward drag absorb them back to 0.0
        // (never past minScrollExtent) so pixels is cleanly 0.0 after collapse.
        if (position.pixels < position.minScrollExtent) {
          final gap = position.minScrollExtent - position.pixels;
          return -math.min(-offset, gap);
        }
      }
      return 0.0;
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (position.axis == Axis.vertical && controller.isBlockingScroll) {
      // Allow iOS negative-pixel bounce-back to settle cleanly to 0.0 without
      // blocking or accidentally triggering collapse, while preventing further
      // negative pull or any positive scroll past minScrollExtent.
      if (value <= position.minScrollExtent) {
        return value < position.pixels ? value - position.pixels : 0.0;
      }
      final floor = math.max(position.pixels, position.minScrollExtent);
      if (value > floor + 0.5 && position.pixels >= position.minScrollExtent) {
        controller.requestCollapseFromScroll(dragDelta: value - floor);
      }
      return value - floor;
    }
    return super.applyBoundaryConditions(position, value);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.axis == Axis.vertical && controller.isBlockingScroll) {
      // On iOS BouncingScrollPhysics, still allow negative overscroll pixels
      // from pulling down to expand to spring cleanly back to 0.0 on release.
      if (position.pixels < position.minScrollExtent) {
        return super.createBallisticSimulation(position, 0.0);
      }
      return null;
    }
    return super.createBallisticSimulation(position, velocity);
  }
}

class _VlExpandableHeaderScrollBehavior extends ScrollBehavior {
  const _VlExpandableHeaderScrollBehavior({
    required this.delegate,
    required this.controller,
  });

  final ScrollBehavior delegate;
  final VlExpandableHeaderController controller;

  @override
  Set<PointerDeviceKind> get dragDevices => delegate.dragDevices;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => delegate.buildOverscrollIndicator(context, child, details);

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => delegate.buildScrollbar(context, child, details);

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return _VlExpandableHeaderPhysics(
      controller: controller,
      parent: delegate.getScrollPhysics(context),
    );
  }
}

class _VlHeaderFallbackVerticalDragRecognizer
    extends VerticalDragGestureRecognizer {
  _VlHeaderFallbackVerticalDragRecognizer({
    required this.ignoreRegistry,
    super.supportedDevices,
  });

  VlGestureIgnoreRegistry ignoreRegistry;

  @override
  bool isPointerAllowed(PointerEvent event) {
    if (ignoreRegistry.isIgnored(event.pointer)) return false;
    return super.isPointerAllowed(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    // Wait past kPanSlop so any descendant GestureDetector(onPanUpdate/
    // onVerticalDragUpdate/onHorizontalDragUpdate) or Scrollable always wins
    // the gesture arena before this short-page fallback ever accepts.
    return globalDistanceMoved.abs() >
        computePanSlop(pointerDeviceKind, gestureSettings) + 2.0;
  }
}

/// Observes scroll notifications, mouse-wheel overscroll, and arena-safe
/// vertical fallback pulls on short non-scrollable pages while suppressing
/// header expand/collapse during any non-scroll drag interaction (4-quadrant
/// canvas drawing, sliders, charts, switches, custom pan/drag widgets).
class VlExpandableHeaderScrollObserver extends StatefulWidget {
  const VlExpandableHeaderScrollObserver({
    super.key,
    required this.controller,
    required this.child,
  });

  final VlExpandableHeaderController controller;
  final Widget child;

  @override
  State<VlExpandableHeaderScrollObserver> createState() =>
      _VlExpandableHeaderScrollObserverState();
}

class _VlExpandableHeaderScrollObserverState
    extends State<VlExpandableHeaderScrollObserver> {
  final VlGestureIgnoreRegistry _headerIgnoreRegistry =
      VlGestureIgnoreRegistry();

  @override
  void dispose() {
    _headerIgnoreRegistry.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parentBehavior = ScrollConfiguration.of(context);
    return VlExpandableHeaderScope(
      controller: widget.controller,
      child: VlHeaderDragIgnoreScope(
        registry: _headerIgnoreRegistry,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) {
              GestureBinding.instance.pointerSignalResolver.register(event, (_) {
                widget.controller.handlePointerScroll(event);
              });
            }
          },
          child: RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: {
              _VlHeaderFallbackVerticalDragRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    _VlHeaderFallbackVerticalDragRecognizer
                  >(
                    () => _VlHeaderFallbackVerticalDragRecognizer(
                      ignoreRegistry: _headerIgnoreRegistry,
                      supportedDevices: parentBehavior.dragDevices,
                    ),
                    (instance) {
                      instance.ignoreRegistry = _headerIgnoreRegistry;
                      instance.onStart = (_) {
                        widget.controller.handleFallbackDragStart();
                      };
                      instance.onUpdate = (d) {
                        widget.controller.handleFallbackDragUpdate(d.delta.dy);
                      };
                      instance.onEnd = (_) {
                        widget.controller.handleFallbackDragEnd();
                      };
                      instance.onCancel =
                          widget.controller.handleFallbackDragCancel;
                    },
                  ),
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                widget.controller.handleScrollNotification(n);
                return false;
              },
              child: ScrollConfiguration(
                behavior: _VlExpandableHeaderScrollBehavior(
                  delegate: parentBehavior,
                  controller: widget.controller,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// GPU-translates the scrollable page body downward in exact lockstep with
/// [VlCollapsibleMobileBar]'s expansion height, keeping the widget tree
/// topology and scroll viewport height strictly constant (never unmounting or
/// relayouting [child]).
class VlExpandableHeaderBodyShift extends StatelessWidget {
  const VlExpandableHeaderBodyShift({
    super.key,
    required this.controller,
    required this.child,
    this.expandedExtraHeight =
        VlCollapsibleMobileBar.defaultExpandedExtraHeight,
  });

  final VlExpandableHeaderController controller;
  final Widget child;
  final double expandedExtraHeight;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller.visualProgress,
      builder: (context, inner) {
        final dy = expandedExtraHeight * controller.visualProgress.value;
        return Transform.translate(offset: Offset(0, dy), child: inner);
      },
      child: child,
    );
  }
}

enum _HeaderSlot { leading, title, trailing }

class _CollapsibleHeaderLayoutDelegate extends MultiChildLayoutDelegate {
  _CollapsibleHeaderLayoutDelegate({
    required this.collapsedHeight,
    required this.expandedExtraHeight,
    required this.progress,
    required this.titleScale,
    required this.hasTrailing,
  });

  final double collapsedHeight;
  final double expandedExtraHeight;
  final double progress;
  final double titleScale;
  final bool hasTrailing;

  @override
  void performLayout(Size size) {
    Size leadingSize = Size.zero;
    final hasLeading = hasChild(_HeaderSlot.leading);
    if (hasLeading) {
      leadingSize = layoutChild(
        _HeaderSlot.leading,
        BoxConstraints.loose(Size(size.width, collapsedHeight)),
      );
      positionChild(
        _HeaderSlot.leading,
        Offset(0, (collapsedHeight - leadingSize.height) / 2),
      );
    }

    Size trailingSize = Size.zero;
    if (hasTrailing && hasChild(_HeaderSlot.trailing)) {
      trailingSize = layoutChild(
        _HeaderSlot.trailing,
        BoxConstraints.loose(
          Size(
            math.max(
              0.0,
              size.width - leadingSize.width - (hasLeading ? 16.0 : 0.0),
            ),
            collapsedHeight,
          ),
        ),
      );
      positionChild(
        _HeaderSlot.trailing,
        Offset(
          size.width - trailingSize.width,
          (collapsedHeight - trailingSize.height) / 2,
        ),
      );
    }

    if (hasChild(_HeaderSlot.title)) {
      final collapsedLeft = leadingSize.width > 0.5
          ? leadingSize.width + 12.0
          : 0.0;
      final expandedLeft = leadingSize.width > 0.5 ? 4.0 : 0.0;
      final collapsedRight = trailingSize.width > 0
          ? trailingSize.width + 10.0
          : 0.0;
      const expandedRight = 4.0;

      final titleLeft = ui.lerpDouble(collapsedLeft, expandedLeft, progress)!;
      final titleRight = ui.lerpDouble(
        collapsedRight,
        expandedRight,
        progress,
      )!;
      final maxUnscaledW = math.max(
        24.0,
        (size.width - titleLeft - titleRight) / titleScale,
      );

      final titleSize = layoutChild(
        _HeaderSlot.title,
        BoxConstraints(maxWidth: maxUnscaledW, maxHeight: collapsedHeight),
      );

      final collapsedTop = (collapsedHeight - titleSize.height) / 2;
      final scaledH = titleSize.height * titleScale;
      final expandedTop =
          collapsedHeight +
          math.max(16.0, (expandedExtraHeight - scaledH) * 0.46);
      final titleTop = ui.lerpDouble(collapsedTop, expandedTop, progress)!;

      positionChild(_HeaderSlot.title, Offset(titleLeft, titleTop));
    }
  }

  @override
  bool shouldRelayout(covariant _CollapsibleHeaderLayoutDelegate old) =>
      old.collapsedHeight != collapsedHeight ||
      old.expandedExtraHeight != expandedExtraHeight ||
      old.progress != progress ||
      old.titleScale != titleScale ||
      old.hasTrailing != hasTrailing;
}

/// Unified mobile page header shared by primary mobile screens and [VlPushPage]:
/// - Constant [VlThemeTokens.bgBase] surface with a borderless bottom gradient
///   fade scrim when scrolled away from top (no hard hairline divider)
/// - Android Settings-style top-overscroll expansion that displaces the title
///   smoothly onto a spacious second row with a gentle font scale increase
class VlCollapsibleMobileBar extends StatefulWidget {
  const VlCollapsibleMobileBar({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.controller,
    this.safeTop,
    this.leftPadding,
    this.rightPadding,
    this.backgroundColor,
    this.showScrollDivider = true,
    this.expandedExtraHeight = defaultExpandedExtraHeight,
    this.expandedTitleScale = 1.30,
    this.titleKey,
    this.titleOpacity = 1.0,
  });

  static const double defaultExpandedExtraHeight = 78.0;

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final VlExpandableHeaderController? controller;
  final double? safeTop;
  final double? leftPadding;
  final double? rightPadding;
  final Color? backgroundColor;

  /// Whether to reveal the `1px` bottom hairline divider when content scrolls.
  /// Set to `false` when a fixed element (such as a pinned search input or
  /// mode bar) sits directly beneath this top bar so the divider never collides
  /// with that element's top border.
  final bool showScrollDivider;
  final double expandedExtraHeight;
  final double expandedTitleScale;
  final GlobalKey? titleKey;
  final double titleOpacity;

  @override
  State<VlCollapsibleMobileBar> createState() => _VlCollapsibleMobileBarState();
}

class _VlCollapsibleMobileBarState extends State<VlCollapsibleMobileBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _lastExpanded = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _lastExpanded = c?.expanded ?? false;
    final initialVal =
        c?.visualProgress.value.clamp(0.0, 1.0) ?? (_lastExpanded ? 1.0 : 0.0);
    _anim =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 260),
            reverseDuration: const Duration(milliseconds: 210),
            value: initialVal,
          )
          ..addListener(_syncVisualProgress)
          ..addStatusListener(_onAnimStatus);
    c?.addListener(_onControllerChanged);
    // Resume any in-flight target if remounted mid-transition without mutating
    // ValueNotifiers synchronously inside initState (build phase).
    if (_lastExpanded && initialVal < 0.999) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (widget.controller?.expanded ?? false)) {
          _anim.animateTo(1.0, curve: Curves.easeOutCubic);
        }
      });
    } else if (!_lastExpanded && initialVal > 0.001) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !(widget.controller?.expanded ?? false)) {
          _anim.animateBack(0.0, curve: Curves.easeOutCubic);
        }
      });
    }
  }

  void _syncVisualProgress() {
    final c = widget.controller;
    if (c == null) return;
    final next = _anim.value.clamp(0.0, 1.0);
    if ((c.visualProgress.value - next).abs() <= 1e-4) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final v = _anim.value.clamp(0.0, 1.0);
        if ((c.visualProgress.value - v).abs() > 1e-4) {
          c.visualProgress.value = v;
        }
      });
    } else {
      c.visualProgress.value = next;
    }
  }

  void _onAnimStatus(AnimationStatus status) {
    if ((status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed) &&
        _anim.value <= 0.001) {
      widget.controller?.markCollapseFinished();
    }
  }

  @override
  void didUpdateWidget(covariant VlCollapsibleMobileBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      final c = widget.controller;
      c?.addListener(_onControllerChanged);
      _lastExpanded = c?.expanded ?? false;
      final nextVal =
          c?.visualProgress.value.clamp(0.0, 1.0) ??
          (_lastExpanded ? 1.0 : 0.0);
      _anim.value = nextVal;
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    _anim
      ..removeListener(_syncVisualProgress)
      ..removeStatusListener(_onAnimStatus)
      ..dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final c = widget.controller;
    if (c == null) return;
    final reduced = mounted && VlMotion.reducedOf(context);
    if (c.expanded != _lastExpanded) {
      _lastExpanded = c.expanded;
      if (c.expanded) {
        if (reduced) {
          _anim.value = 1.0;
        } else {
          _anim.animateTo(1.0, curve: Curves.easeOutCubic);
        }
      } else {
        if (reduced || _anim.value <= 0.001) {
          _anim.stop();
          _anim.value = 0.0;
          c.markCollapseFinished();
        } else {
          _anim.animateBack(0.0, curve: Curves.easeOutCubic);
        }
      }
    } else if (!c.expanded && !c.collapsing && c.livePull > 0.001) {
      // Live elastic preview while pulling down at top before latch threshold
      _anim.stop();
      _anim.value = (c.livePull * 0.48).clamp(0.0, 0.48);
    } else if (!c.expanded &&
        !c.collapsing &&
        c.livePull <= 0.001 &&
        _anim.value > 0.001 &&
        !_anim.isAnimating) {
      if (reduced) {
        _anim.value = 0.0;
      } else {
        _anim.animateBack(0.0, curve: Curves.easeOutCubic);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final topInset = widget.safeTop ?? media.padding.top;
    final leftPad = (widget.leftPadding ?? scale.panePad) + media.padding.left;
    final rightPad =
        (widget.rightPadding ?? scale.panePad) + media.padding.right;
    final collapsedH = scale.rowHeight + scale.panePad * 2;

    final listenable = widget.controller != null
        ? Listenable.merge([_anim, widget.controller!])
        : _anim;

    Widget bar = AnimatedBuilder(
      animation: listenable,
      builder: (context, _) {
        final p = _anim.value.clamp(0.0, 1.0);
        final scrolled = widget.controller?.scrolled ?? false;
        final titleScale = ui.lerpDouble(1.0, widget.expandedTitleScale, p)!;
        final contentH = collapsedH + widget.expandedExtraHeight * p;
        final totalH = topInset + contentH;

        return Container(
          height: totalH,
          color: widget.backgroundColor ?? t.bgBase,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: topInset,
                  left: leftPad,
                  right: rightPad,
                ),
                child: CustomMultiChildLayout(
                  delegate: _CollapsibleHeaderLayoutDelegate(
                    collapsedHeight: collapsedH,
                    expandedExtraHeight: widget.expandedExtraHeight,
                    progress: p,
                    titleScale: titleScale,
                    hasTrailing: widget.trailing != null,
                  ),
                  children: [
                    if (widget.leading != null)
                      LayoutId(id: _HeaderSlot.leading, child: widget.leading!),
                    LayoutId(
                      id: _HeaderSlot.title,
                      child: Opacity(
                        opacity: widget.titleOpacity.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: titleScale,
                          alignment: Alignment.topLeft,
                          child: Text(
                            widget.title,
                            key: widget.titleKey,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: scale.fontLg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.trailing != null)
                      LayoutId(
                        id: _HeaderSlot.trailing,
                        child: widget.trailing!,
                      ),
                  ],
                ),
              ),
              if (widget.showScrollDivider)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      key: const ValueKey('vl-mobile-bar-scroll-divider'),
                      opacity: scrolled ? 1.0 : 0.0,
                      duration: VlMotion.fast,
                      curve: VlMotion.standard,
                      child: Container(height: 1, color: t.dividerHairline),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );

    if (widget.controller != null) {
      final ignoreRegistry = VlGestureIgnoreScope.maybeRegistryOf(context);
      bar = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            widget.controller!.handlePointerScroll(event);
          }
        },
        onPointerDown: (e) {
          if (ignoreRegistry?.isIgnored(e.pointer) == true) return;
          widget.controller!.handlePointerDown(e);
        },
        onPointerMove: (e) {
          if (ignoreRegistry?.isIgnored(e.pointer) == true) return;
          widget.controller!.handlePointerMove(e);
        },
        onPointerUp: widget.controller!.handlePointerUpOrCancel,
        onPointerCancel: widget.controller!.handlePointerUpOrCancel,
        child: bar,
      );
    }

    return bar;
  }
}
