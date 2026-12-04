import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import '../navigation/vl_expandable_header.dart'
    show
        VlExpandableHeaderController,
        VlExpandableHeaderScope,
        VlExpandableHeaderTopInset;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_push_drawer.dart' show VlGestureIgnoreZone;
class VlScrollArea extends StatefulWidget {
  const VlScrollArea({
    super.key,
    required Widget this.child,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.axis = Axis.vertical,
    this.keyboardDismissBehavior,
  }) : scrollableBuilder = null;

  const VlScrollArea.scrollable({
    super.key,
    required Widget Function(BuildContext context, ScrollController controller)
    builder,
    this.controller,
    this.axis = Axis.vertical,
    this.keyboardDismissBehavior,
  }) : child = null,
       padding = EdgeInsets.zero,
       scrollableBuilder = builder;

  final Widget? child;
  final Widget Function(BuildContext context, ScrollController controller)?
  scrollableBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;
  final Axis axis;
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  @override
  State<VlScrollArea> createState() => _VlScrollAreaState();
}

class _VlHeaderGatedScrollPosition extends ScrollPositionWithSingleContext {
  _VlHeaderGatedScrollPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
    required this.headerControllerGetter,
  });

  final VlExpandableHeaderController? Function() headerControllerGetter;

  @override
  void pointerScroll(double delta) {
    final hc = headerControllerGetter();
    if (axis == Axis.vertical && hc != null && hc.isBlockingScroll) {
      if (delta > 0.5) {
        hc.requestCollapseFromScroll();
      }
      return;
    }
    super.pointerScroll(delta);
  }
}

class _VlHeaderScrollController extends ScrollController {
  _VlHeaderScrollController({required this.headerControllerGetter});

  final VlExpandableHeaderController? Function() headerControllerGetter;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _VlHeaderGatedScrollPosition(
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
      headerControllerGetter: headerControllerGetter,
    );
  }
}

class _VlScrollAreaState extends State<VlScrollArea> {
  static const double _minThumb = 36.0;
  static const double _minOverscrollThumb = 14.0;

  VlExpandableHeaderController? _headerCtrl;
  late final ScrollController _fallback = _VlHeaderScrollController(
    headerControllerGetter: () => _headerCtrl,
  );
  final ValueNotifier<({bool overflow, double thumbSize, double thumbOffset})>
  _metrics = ValueNotifier((overflow: false, thumbSize: 0.0, thumbOffset: 0.0));

  bool _hoverTrack = false;
  bool _dragging = false;
  double _dragStartCoord = 0.0;
  double _dragStartScroll = 0.0;
  double _viewportExtent = 0.0;
  double _headerTopInset = 0.0;
  double _minScrollExtent = 0.0;
  double _maxScrollExtent = 0.0;

  ScrollController get _controller => widget.controller ?? _fallback;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncFromController);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncFromController());
  }

  @override
  void didUpdateWidget(covariant VlScrollArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _fallback).removeListener(_syncFromController);
      _controller.addListener(_syncFromController);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _syncFromController(),
      );
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_syncFromController);
    _fallback.dispose();
    _metrics.dispose();
    super.dispose();
  }

  void _syncFromController() {
    if (!mounted || !_controller.hasClients) return;
    _syncFromPosition(_controller.position);
  }

  ({bool overflow, double thumbSize, double thumbOffset})? _pendingMetrics;
  bool _metricsFrameScheduled = false;

  void _setMetrics(
    ({bool overflow, double thumbSize, double thumbOffset}) next,
  ) {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      _pendingMetrics = next;
      if (!_metricsFrameScheduled) {
        _metricsFrameScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _metricsFrameScheduled = false;
          final pending = _pendingMetrics;
          _pendingMetrics = null;
          if (!mounted || pending == null) return;
          _metrics.value = pending;
        });
      }
    } else {
      _pendingMetrics = null;
      _metrics.value = next;
    }
  }

  void _syncFromPosition(ScrollMetrics pos) {
    final viewport = pos.viewportDimension;
    final minScroll = pos.minScrollExtent;
    final maxScroll = pos.maxScrollExtent;
    final scrollRange = maxScroll - minScroll;
    final pixels = pos.pixels;
    _viewportExtent = viewport;
    _minScrollExtent = minScroll;
    _maxScrollExtent = maxScroll;

    if (!viewport.isFinite ||
        !scrollRange.isFinite ||
        viewport <= 0 ||
        scrollRange <= 1.0) {
      final prev = _pendingMetrics ?? _metrics.value;
      if (prev.overflow) {
        _setMetrics((overflow: false, thumbSize: 0.0, thumbOffset: 0.0));
      }
      return;
    }

    final trackExtent = math.max(1.0, viewport - _headerTopInset);
    final total = viewport + scrollRange;
    final ratio = (viewport / total).clamp(0.0, 1.0);
    final baseSize = math.min(
      trackExtent,
      math.max(_minThumb, trackExtent * ratio),
    );

    // Elastic iOS-style thumb compression during overscroll bounce:
    // as pixels extend past minScroll or maxScroll, the thumb rubber-bands
    // against the overscrolled boundary and smoothly springs back with the
    // scroll physics.
    final overTop = pixels < minScroll ? (minScroll - pixels) : 0.0;
    final overBottom = pixels > maxScroll ? (pixels - maxScroll) : 0.0;
    final overscroll = overTop + overBottom;

    double size = baseSize;
    double offset;
    if (overscroll > 0.0) {
      final minFloor = math.min(baseSize, _minOverscrollThumb);
      final compression =
          1.0 + (overscroll / math.max(48.0, trackExtent * 0.35));
      size = math.max(minFloor, baseSize / compression);
      offset = overTop > 0.0 ? 0.0 : math.max(0.0, trackExtent - size);
    } else {
      final maxOffset = math.max(0.0, trackExtent - size);
      final frac = ((pixels - minScroll) / scrollRange).clamp(0.0, 1.0);
      offset = frac * maxOffset;
    }

    final prev = _pendingMetrics ?? _metrics.value;
    if (!prev.overflow ||
        (prev.thumbSize - size).abs() > 0.25 ||
        (prev.thumbOffset - offset).abs() > 0.25) {
      _setMetrics((overflow: true, thumbSize: size, thumbOffset: offset));
    }
  }

  void _onTrackTapDown(TapDownDetails details) {
    if (!_controller.hasClients) return;
    if (widget.axis == Axis.vertical && (_headerCtrl?.expanded ?? false)) {
      _headerCtrl!.collapse();
    }
    final m = _metrics.value;
    final scrollRange = _maxScrollExtent - _minScrollExtent;
    if (!m.overflow || scrollRange <= 0) return;
    final coord = widget.axis == Axis.vertical
        ? details.localPosition.dy
        : details.localPosition.dx;
    final trackExtent = math.max(1.0, _viewportExtent - _headerTopInset);
    final maxOffset = math.max(1.0, trackExtent - m.thumbSize);
    final ratio = ((coord - m.thumbSize / 2) / maxOffset).clamp(0.0, 1.0);
    _controller.animateTo(
      _minScrollExtent + ratio * scrollRange,
      duration: const Duration(milliseconds: 220),
      curve: VlMotion.decel,
    );
  }

  void _onThumbDragStart(DragStartDetails details) {
    if (!_controller.hasClients) return;
    if (widget.axis == Axis.vertical && (_headerCtrl?.expanded ?? false)) {
      _headerCtrl!.collapse();
    }
    setState(() => _dragging = true);
    _dragStartCoord = widget.axis == Axis.vertical
        ? details.globalPosition.dy
        : details.globalPosition.dx;
    _dragStartScroll = _controller.position.pixels;
  }

  void _onThumbDragUpdate(DragUpdateDetails details) {
    if (!_dragging || !_controller.hasClients) return;
    final m = _metrics.value;
    final trackExtent = math.max(1.0, _viewportExtent - _headerTopInset);
    final maxOffset = trackExtent - m.thumbSize;
    final scrollRange = _maxScrollExtent - _minScrollExtent;
    if (maxOffset <= 0 || scrollRange <= 0) return;
    final coord = widget.axis == Axis.vertical
        ? details.globalPosition.dy
        : details.globalPosition.dx;
    final delta = coord - _dragStartCoord;
    final next = (_dragStartScroll + (delta / maxOffset) * scrollRange).clamp(
      _minScrollExtent,
      _maxScrollExtent,
    );
    _controller.jumpTo(next);
  }

  void _onThumbDragEnd() {
    if (_dragging) {
      setState(() => _dragging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final isVertical = widget.axis == Axis.vertical;
    final active = _hoverTrack || _dragging;
    _headerCtrl = isVertical ? VlExpandableHeaderScope.maybeOf(context) : null;
    final headerTop = isVertical ? VlExpandableHeaderTopInset.of(context) : 0.0;
    _headerTopInset = headerTop;

    Widget? innerChild = widget.child;
    if (innerChild != null && headerTop > 0.0) {
      innerChild = VlExpandableHeaderTopInset.consume(child: innerChild);
    }
    if (innerChild != null && isVertical && _headerCtrl != null) {
      innerChild = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerSignal: (event) {
          final hc = _headerCtrl;
          if (event is PointerScrollEvent &&
              hc != null &&
              hc.isBlockingScroll) {
            GestureBinding.instance.pointerSignalResolver.register(event, (_) {
              hc.handlePointerScroll(event);
            });
          }
        },
        child: innerChild,
      );
    }

    final platform = Theme.of(context).platform;
    final defaultDismiss =
        (platform == TargetPlatform.iOS || platform == TargetPlatform.android)
        ? ScrollViewKeyboardDismissBehavior.onDrag
        : ScrollViewKeyboardDismissBehavior.manual;
    final effectiveDismiss = widget.keyboardDismissBehavior ?? defaultDismiss;

    final scrollView = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          _syncFromPosition(n.metrics);
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.depth == 0) {
              _syncFromPosition(n.metrics);
            }
            return false;
          },
          child: widget.scrollableBuilder != null
              ? widget.scrollableBuilder!(context, _controller)
              : SingleChildScrollView(
                  controller: _controller,
                  scrollDirection: widget.axis,
                  padding: headerTop > 0.0
                      ? widget.padding.add(EdgeInsets.only(top: headerTop))
                      : widget.padding,
                  keyboardDismissBehavior: effectiveDismiss,
                  child: innerChild,
                ),
        ),
      ),
    );

    final effectiveScrollView = isVertical
        ? scrollView
        : Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent && _controller.hasClients) {
                final pos = _controller.position;
                if (pos.maxScrollExtent <= 0) return;
                final delta = event.scrollDelta.dy != 0
                    ? event.scrollDelta.dy
                    : event.scrollDelta.dx;
                if (delta == 0) return;
                GestureBinding.instance.pointerSignalResolver.register(event, (
                  _,
                ) {
                  if (!mounted || !_controller.hasClients) return;
                  final current = _controller.position;
                  final next = (current.pixels + delta).clamp(
                    current.minScrollExtent,
                    current.maxScrollExtent,
                  );
                  if (next != current.pixels) {
                    _controller.jumpTo(next);
                  }
                });
              }
            },
            child: scrollView,
          );

    final scrollbarOverlay =
        ValueListenableBuilder<
          ({bool overflow, double thumbSize, double thumbOffset})
        >(
          valueListenable: _metrics,
          builder: (context, m, _) {
            if (!m.overflow) return const SizedBox.shrink();

            final thumbBar = AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: VlMotion.decel,
              margin: isVertical
                  ? EdgeInsets.only(
                      top: active ? 0 : 4,
                      bottom: active ? 0 : 4,
                      right: active ? 0 : 3,
                    )
                  : EdgeInsets.only(
                      left: active ? 0 : 4,
                      right: active ? 0 : 4,
                      bottom: active ? 0 : 2,
                    ),
              width: isVertical ? (active ? 10 : 4) : double.infinity,
              height: isVertical ? double.infinity : (active ? 7 : 3),
              decoration: BoxDecoration(
                color: active ? t.primary.base : t.scrollbarThumb,
                borderRadius: BorderRadius.circular(
                  active ? 0.0 : (isVertical ? 2.0 : 1.5),
                ),
              ),
            );

            final thumbHit = GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: isVertical ? _onThumbDragStart : null,
              onVerticalDragUpdate: isVertical ? _onThumbDragUpdate : null,
              onVerticalDragEnd: isVertical ? (_) => _onThumbDragEnd() : null,
              onVerticalDragCancel: isVertical ? _onThumbDragEnd : null,
              onHorizontalDragStart: !isVertical ? _onThumbDragStart : null,
              onHorizontalDragUpdate: !isVertical ? _onThumbDragUpdate : null,
              onHorizontalDragEnd: !isVertical
                  ? (_) => _onThumbDragEnd()
                  : null,
              onHorizontalDragCancel: !isVertical ? _onThumbDragEnd : null,
              child: Align(
                alignment: isVertical
                    ? Alignment.centerRight
                    : Alignment.bottomCenter,
                child: thumbBar,
              ),
            );

            return Positioned(
              top: isVertical ? headerTop : null,
              bottom: 0,
              left: isVertical ? null : 0,
              right: 0,
              width: isVertical ? 12 : null,
              height: isVertical ? null : 10,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (e) {
                  if (e.kind == PointerDeviceKind.touch) return;
                  if (!_hoverTrack) setState(() => _hoverTrack = true);
                },
                onExit: (_) {
                  if (_hoverTrack) setState(() => _hoverTrack = false);
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapDown: _onTrackTapDown,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: isVertical ? m.thumbOffset : null,
                        left: isVertical ? null : m.thumbOffset,
                        right: isVertical ? 0 : null,
                        bottom: isVertical ? null : 0,
                        width: isVertical ? 12 : m.thumbSize,
                        height: isVertical ? m.thumbSize : 10,
                        child: thumbHit,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );

    final content = Stack(
      fit: StackFit.passthrough,
      children: [effectiveScrollView, scrollbarOverlay],
    );
    if (!isVertical) {
      return VlGestureIgnoreZone(child: content);
    }
    return content;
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

