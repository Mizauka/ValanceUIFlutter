import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../navigation/vl_expandable_header.dart'
    show
        VlExpandableHeaderBodyShift,
        VlExpandableHeaderController,
        VlExpandableHeaderScope;
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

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
      card = DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accentColor, width: 4)),
        ),
        child: Padding(padding: const EdgeInsets.only(left: 4), child: card),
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
    this.headerPadding,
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
  final EdgeInsetsGeometry? headerPadding;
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
              padding:
                  widget.headerPadding ??
                  EdgeInsets.symmetric(horizontal: scale.panePad),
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
          VlCollapse(open: _open, child: widget.child),
        ],
      ),
    );
  }
}

/// Smooth Valance UI height + opacity collapse matching Vue's `.tree-collapse`
/// (`320ms` nonlinear height + `220ms` opacity), keeping content alive while
/// collapsing and offstaging only after fully closed.
class VlCollapse extends StatefulWidget {
  const VlCollapse({
    super.key,
    required this.open,
    required this.child,
    this.duration = const Duration(milliseconds: 320),
    this.curve = VlMotion.decel,
    this.maintainState = false,
  });

  final bool open;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final bool maintainState;

  @override
  State<VlCollapse> createState() => _VlCollapseState();
}

class _VlCollapseState extends State<VlCollapse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late CurvedAnimation _sizeAnim;
  late CurvedAnimation _fadeAnim;

  static const Curve _defaultCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  Curve get _resolvedCurve =>
      widget.curve == VlMotion.decel ? _defaultCurve : widget.curve;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.open ? 1.0 : 0.0,
    )..addStatusListener(_onStatus);
    final curve = _resolvedCurve;
    _sizeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: curve,
      reverseCurve: curve.flipped,
    );
    _fadeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.69, curve: Curves.easeOut),
      reverseCurve: const Interval(0.31, 1.0, curve: Curves.easeOut),
    );
  }

  void _onStatus(AnimationStatus status) {
    if (mounted &&
        (status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed)) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant VlCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _ctrl.duration = widget.duration;
    }
    if (oldWidget.curve != widget.curve) {
      _sizeAnim.dispose();
      final curve = _resolvedCurve;
      _sizeAnim = CurvedAnimation(
        parent: _ctrl,
        curve: curve,
        reverseCurve: curve.flipped,
      );
    }
    if (oldWidget.open != widget.open) {
      if (widget.open) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _sizeAnim.dispose();
    _fadeAnim.dispose();
    _ctrl
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dismissed = !widget.open && _ctrl.isDismissed;
    if (dismissed && !widget.maintainState) {
      return const SizedBox(width: double.infinity, height: 0);
    }
    return Offstage(
      offstage: dismissed,
      child: TickerMode(
        enabled: !dismissed,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) => ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: _sizeAnim.value.clamp(0.0, 1.0),
              child: Opacity(
                opacity: _fadeAnim.value.clamp(0.0, 1.0),
                child: child,
              ),
            ),
          ),
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}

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

    final total = viewport + scrollRange;
    final ratio = (viewport / total).clamp(0.0, 1.0);
    final baseSize = math.min(viewport, math.max(_minThumb, viewport * ratio));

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
      final compression = 1.0 + (overscroll / math.max(48.0, viewport * 0.35));
      size = math.max(minFloor, baseSize / compression);
      offset = overTop > 0.0 ? 0.0 : math.max(0.0, viewport - size);
    } else {
      final maxOffset = math.max(0.0, viewport - size);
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
    final maxOffset = math.max(1.0, _viewportExtent - m.thumbSize);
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
    final maxOffset = _viewportExtent - m.thumbSize;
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

    Widget? innerChild = widget.child;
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
                  padding: widget.padding,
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
              top: isVertical ? 0 : null,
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

enum VlTransitionPreset { fadeThrough, panelFade, slideFadeV, slideFadeH }

/// Interruptible FlClash/ValanceUI view transition container with GPU-isolated
/// outgoing and incoming transitions and directional slide/fade presets.
class VlTransitionSwitcher extends StatefulWidget {
  const VlTransitionSwitcher({
    super.key,
    required this.activeKey,
    required this.child,
    this.preset = VlTransitionPreset.panelFade,
    this.direction = 1,
  });

  final String activeKey;
  final Widget child;
  final VlTransitionPreset preset;
  final int direction;

  @override
  State<VlTransitionSwitcher> createState() => _VlTransitionSwitcherState();
}

class _VlTransitionSwitcherState extends State<VlTransitionSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late String _currentKey;
  late Widget _currentChild;
  String? _leavingKey;
  Widget? _leavingChild;
  int _dir = 1;

  Duration get _durationForPreset => switch (widget.preset) {
    VlTransitionPreset.fadeThrough => VlMotion.fadeTabDuration,
    VlTransitionPreset.panelFade => const Duration(milliseconds: 280),
    VlTransitionPreset.slideFadeV => const Duration(milliseconds: 280),
    VlTransitionPreset.slideFadeH => const Duration(milliseconds: 280),
  };

  @override
  void initState() {
    super.initState();
    _currentKey = widget.activeKey;
    _currentChild = widget.child;
    _dir = widget.direction >= 0 ? 1 : -1;
    _ctrl =
        AnimationController(
          vsync: this,
          duration: _durationForPreset,
          value: 1.0,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _leavingChild != null) {
            setState(() {
              _leavingChild = null;
              _leavingKey = null;
            });
          }
        });
  }

  @override
  void didUpdateWidget(covariant VlTransitionSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextDuration = _durationForPreset;
    if (_ctrl.duration != nextDuration) {
      _ctrl.duration = nextDuration;
    }
    if (widget.activeKey != _currentKey) {
      _leavingKey = _currentKey;
      _leavingChild = _currentChild;
      _currentKey = widget.activeKey;
      _currentChild = widget.child;
      _dir = widget.direction >= 0 ? 1 : -1;
      _ctrl.forward(from: 0.0);
    } else {
      _currentChild = widget.child;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _buildIncoming(double t, Widget child) {
    switch (widget.preset) {
      case VlTransitionPreset.fadeThrough:
        final p = const Interval(
          0.25,
          1.0,
          curve: Cubic(0.0, 0.0, 0.2, 1.0),
        ).transform(t);
        final scale = 0.992 + 0.008 * p;
        return Opacity(
          opacity: p,
          child: Transform.scale(scale: scale, child: child),
        );
      case VlTransitionPreset.panelFade:
        final p = const Interval(
          0.34,
          1.0,
          curve: Cubic(0.0, 0.0, 0.2, 1.0),
        ).transform(t);
        final dy = 6.0 * (1.0 - p);
        return Opacity(
          opacity: p,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      case VlTransitionPreset.slideFadeV:
        final p = const Interval(
          0.34,
          1.0,
          curve: Cubic(0.0, 0.0, 0.2, 1.0),
        ).transform(t);
        final dy = 14.0 * _dir * (1.0 - p);
        return Opacity(
          opacity: p,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      case VlTransitionPreset.slideFadeH:
        final p = const Interval(
          0.34,
          1.0,
          curve: Cubic(0.0, 0.0, 0.2, 1.0),
        ).transform(t);
        final dx = 16.0 * _dir * (1.0 - p);
        return Opacity(
          opacity: p,
          child: Transform.translate(offset: Offset(dx, 0), child: child),
        );
    }
  }

  Widget _buildOutgoing(double t, Widget child) {
    switch (widget.preset) {
      case VlTransitionPreset.fadeThrough:
        final p = const Interval(
          0.0,
          0.35,
          curve: Cubic(0.4, 0.0, 1.0, 1.0),
        ).transform(t);
        final scale = 1.0 - 0.004 * p;
        return Opacity(
          opacity: 1.0 - p,
          child: Transform.scale(scale: scale, child: child),
        );
      case VlTransitionPreset.panelFade:
        final p = const Interval(
          0.0,
          0.34,
          curve: Cubic(0.4, 0.0, 1.0, 1.0),
        ).transform(t);
        return Opacity(
          opacity: 1.0 - p,
          child: Transform.translate(offset: Offset(0, -4.0 * p), child: child),
        );
      case VlTransitionPreset.slideFadeV:
        final p = const Interval(
          0.0,
          0.34,
          curve: Cubic(0.4, 0.0, 1.0, 1.0),
        ).transform(t);
        return Opacity(
          opacity: 1.0 - p,
          child: Transform.translate(
            offset: Offset(0, -12.0 * _dir * p),
            child: child,
          ),
        );
      case VlTransitionPreset.slideFadeH:
        final p = const Interval(
          0.0,
          0.34,
          curve: Cubic(0.4, 0.0, 1.0, 1.0),
        ).transform(t);
        return Opacity(
          opacity: 1.0 - p,
          child: Transform.translate(
            offset: Offset(-14.0 * _dir * p, 0),
            child: child,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSequentialOutIn = widget.preset != VlTransitionPreset.fadeThrough;
    final inLayer = RepaintBoundary(
      key: ValueKey('in-$_currentKey'),
      child: _currentChild,
    );
    final outLayer = _leavingChild != null
        ? RepaintBoundary(
            key: ValueKey('out-$_leavingKey'),
            child: _leavingChild!,
          )
        : null;

    return ClipRect(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          if (outLayer == null) {
            return inLayer;
          }

          if (isSequentialOutIn) {
            if (t < 0.34) {
              return IgnorePointer(child: _buildOutgoing(t, outLayer));
            }
            return _buildIncoming(t, inLayer);
          }

          return Stack(
            fit: StackFit.passthrough,
            children: [
              IgnorePointer(child: _buildOutgoing(t, outLayer)),
              _buildIncoming(t, inLayer),
            ],
          );
        },
      ),
    );
  }
}

class VlSnapPage {
  const VlSnapPage({required this.id, required this.child});
  final String id;
  final Widget child;
}

/// Persistent GPU-friendly page switcher using isolated [RepaintBoundary]
/// layers so moving pages composite cleanly at 120fps without raster stalls,
/// with spring horizontal slides and snappy crossfades.
class VlSnapPager extends StatefulWidget {
  const VlSnapPager({
    super.key,
    required this.activeId,
    required this.pages,
    this.fade = false,
    this.preload = true,
  });

  final String activeId;
  final List<VlSnapPage> pages;
  final bool fade;
  final bool preload;

  @override
  State<VlSnapPager> createState() => _VlSnapPagerState();
}

class _VlSnapPagerState extends State<VlSnapPager>
    with TickerProviderStateMixin {
  late final AnimationController _fadeCtrl;
  late final VlSpring _slideSpring = VlSpring(this, 1.0);
  final List<String> _visitedIds = [];
  late String _currentId;
  String? _leavingId;
  int _prevIdx = 0;
  int _currIdx = 0;
  double _inStartDx = 0.0;
  Timer? _preloadTimer;

  @override
  void initState() {
    super.initState();
    _currentId = widget.activeId;
    if (!_visitedIds.contains(_currentId)) _visitedIds.add(_currentId);
    _currIdx = math.max(
      0,
      widget.pages.indexWhere((p) => p.id == widget.activeId),
    );
    _prevIdx = _currIdx;
    _fadeCtrl =
        AnimationController(
          vsync: this,
          duration: VlMotion.fadeTabDuration,
          value: 1.0,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed &&
              widget.fade &&
              _leavingId != null) {
            _clearLeaving();
          }
        });
    _slideSpring.addListener(_onSlideTick);
    if (widget.preload && widget.pages.length > 1) {
      _preloadTimer = Timer(const Duration(milliseconds: 150), _prewarmPages);
    }
  }

  void _clearLeaving() {
    if (!mounted || _leavingId == null) return;
    setState(() {
      _leavingId = null;
      _inStartDx = 0.0;
    });
  }

  void _onSlideTick() {
    if (!widget.fade &&
        _leavingId != null &&
        !_slideSpring.isAnimating &&
        _slideSpring.target == 1.0) {
      _clearLeaving();
    }
  }

  void _prewarmPages() {
    if (!mounted || !widget.preload) return;
    var added = false;
    for (final p in widget.pages) {
      if (!_visitedIds.contains(p.id)) {
        _visitedIds.add(p.id);
        added = true;
      }
    }
    if (added) setState(() {});
  }

  @override
  void didUpdateWidget(covariant VlSnapPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preload && oldWidget.pages.length != widget.pages.length) {
      _prewarmPages();
    }
    if (widget.activeId != _currentId) {
      final nextIdx = widget.pages.indexWhere((p) => p.id == widget.activeId);
      final prevWasAnimating =
          _leavingId != null &&
          (widget.fade ? _fadeCtrl.value < 1.0 : _slideSpring.value < 1.0);
      final prevForward = _currIdx >= _prevIdx;
      final prevInDx = prevWasAnimating
          ? _inStartDx * (1.0 - _slideSpring.value)
          : 0.0;

      _prevIdx = _currIdx;
      if (nextIdx >= 0) _currIdx = nextIdx;
      final nextForward = _currIdx >= _prevIdx;
      _inStartDx =
          prevWasAnimating && !widget.fade && prevForward != nextForward
          ? (nextForward ? 1.0 : -1.0) * (1.0 - prevInDx.abs()).clamp(0.15, 1.0)
          : (nextForward ? 1.0 : -1.0);
      _leavingId = _currentId;
      _currentId = widget.activeId;
      if (!_visitedIds.contains(_currentId)) {
        _visitedIds.add(_currentId);
      }
      if (widget.fade) {
        _fadeCtrl.forward(from: 0.0);
      } else {
        final initialV = prevWasAnimating && prevForward == nextForward
            ? _slideSpring.velocity
            : 0.0;
        _slideSpring.jumpTo(0.0);
        _slideSpring.springTo(
          1.0,
          VlSprings.pagerSlide,
          velocity: initialV,
          endsOnArrival: true,
        );
      }
    }
  }

  @override
  void dispose() {
    _preloadTimer?.cancel();
    _slideSpring
      ..removeListener(_onSlideTick)
      ..dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pageMap = {for (final p in widget.pages) p.id: p.child};
    final forward = _currIdx >= _prevIdx;
    final listenable = widget.fade ? _fadeCtrl : _slideSpring;

    return ClipRect(
      child: AnimatedBuilder(
        animation: listenable,
        builder: (context, _) {
          final v = widget.fade ? _fadeCtrl.value : _slideSpring.value;
          final animating = _leavingId != null && v < 1.0;
          final orderedIds = <String>[
            for (final id in _visitedIds)
              if (id != _currentId &&
                  (!animating || id != _leavingId) &&
                  pageMap.containsKey(id))
                id,
            if (animating &&
                _leavingId != null &&
                _leavingId != _currentId &&
                pageMap.containsKey(_leavingId))
              _leavingId!,
            if (pageMap.containsKey(_currentId)) _currentId,
          ];

          return Stack(
            fit: StackFit.expand,
            children: [
              for (final id in orderedIds)
                _buildLayer(
                  id: id,
                  page: pageMap[id]!,
                  v: v,
                  animating: animating,
                  forward: forward,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLayer({
    required String id,
    required Widget page,
    required double v,
    required bool animating,
    required bool forward,
  }) {
    final isCurrent = id == _currentId;
    final isLeaving = animating && id == _leavingId;
    final isHidden = !isCurrent && !isLeaving;

    var dx = 0.0;
    var opacity = 1.0;
    var scale = 1.0;

    if (animating && !isHidden) {
      if (widget.fade) {
        final t = VlMotion.fadeTabCurve.transform(v.clamp(0.0, 1.0));
        if (isLeaving) {
          opacity = 1.0 - t;
        } else {
          opacity = t;
          scale = 0.996 + 0.004 * t;
        }
      } else if (isLeaving) {
        dx = (forward ? -1.0 : 1.0) * v;
      } else {
        dx = _inStartDx * (1.0 - v);
      }
    }

    // Keep an invariant widget topology keyed on the outermost Stack child so
    // transitioning between active, leaving, and offstage states NEVER unmounts
    // or remounts the page subtree (preserving ScrollControllers, scrollbar
    // progress, and eliminating tab-switch flashes).
    Widget content = RepaintBoundary(child: page);
    if (widget.fade) {
      content = Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.scale(scale: scale, child: content),
      );
    } else {
      content = FractionalTranslation(
        translation: Offset(dx, 0),
        child: content,
      );
    }

    return Offstage(
      key: ValueKey('snap-page-$id'),
      offstage: isHidden,
      child: TickerMode(
        enabled: !isHidden,
        child: IgnorePointer(
          ignoring: isHidden || isLeaving,
          child: content,
        ),
      ),
    );
  }
}

/// Per-pointer registry used by [VlGestureIgnoreZone] to block ancestor [VlPushDrawer] swipes.
class VlGestureIgnoreRegistry {
  final Set<int> _ignoredPointers = <int>{};

  void ignorePointer(int pointer) => _ignoredPointers.add(pointer);

  void releasePointer(int pointer) => _ignoredPointers.remove(pointer);

  bool isIgnored(int pointer) => _ignoredPointers.contains(pointer);

  void clear() => _ignoredPointers.clear();
}

/// Interactive scope signaling inner charts/sliders/controls to block parent drawer swipes.
class VlGestureIgnoreScope extends InheritedWidget {
  const VlGestureIgnoreScope({
    super.key,
    required this.registry,
    required super.child,
  });

  final VlGestureIgnoreRegistry registry;

  static VlGestureIgnoreRegistry? maybeRegistryOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VlGestureIgnoreScope>()
          ?.registry;

  @override
  bool updateShouldNotify(VlGestureIgnoreScope oldWidget) =>
      registry != oldWidget.registry;
}

class VlGestureIgnoreZone extends StatelessWidget {
  const VlGestureIgnoreZone({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final registry = VlGestureIgnoreScope.maybeRegistryOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => registry?.ignorePointer(e.pointer),
      onPointerUp: (e) => registry?.releasePointer(e.pointer),
      onPointerCancel: (e) => registry?.releasePointer(e.pointer),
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
    this.overlayParallaxProgress,
    this.placement = Alignment.centerLeft,
    this.disabled = false,
    this.contentCornerRadius = 0.0,
    this.backProgress,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final Widget drawer;
  final Widget child;
  final Widget? overlay;

  /// Optional secondary push-page visibility progress (`0..1`). Shifts the
  /// underlying page leftward by `0.5x` screen width in lockstep with the
  /// incoming push page.
  final ValueListenable<double>? overlayParallaxProgress;

  final Alignment placement;
  final bool disabled;
  final double contentCornerRadius;

  /// Android predictive-back progress (0..1); slides the drawer closed in
  /// step with the system back gesture.
  final ValueListenable<double>? backProgress;

  @override
  State<VlPushDrawer> createState() => _VlPushDrawerState();
}

class _VlPushDrawerState extends State<VlPushDrawer>
    with SingleTickerProviderStateMixin {
  late final VlSpring _progress = VlSpring(this, widget.open ? 1.0 : 0.0);
  final VlGestureIgnoreRegistry _ignoreRegistry = VlGestureIgnoreRegistry();
  double _dragWidth = 300;
  double? _stableDrawerWidth;
  double? _stableHostWidth;
  bool _dragging = false;
  int? _activePointer;
  Offset _startPos = Offset.zero;
  double _startProgress = 0.0;
  String _lock = 'none';
  VelocityTracker? _velocityTracker;

  @override
  void didUpdateWidget(covariant VlPushDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && _activePointer != null) {
      _resetGesture();
    }
    if (oldWidget.open != widget.open && !_dragging) {
      final target = widget.open ? 1.0 : 0.0;
      if (!widget.open) {
        // Closing right after a predictive-back gesture: continue the spring
        // from the visually previewed position instead of snapping to open.
        final bp = widget.backProgress?.value ?? 0.0;
        if (bp > 0.0) {
          _progress.jumpTo((_progress.value * (1.0 - bp)).clamp(0.0, 1.0));
        }
      }
      if (!_progress.isAnimating || (_progress.target - target).abs() > 1e-4) {
        _progress.springTo(
          target,
          VlSprings.drawerRelease,
          endsOnArrival: true,
        );
      }
    }
  }

  void _resetGesture() {
    _activePointer = null;
    _lock = 'none';
    _velocityTracker = null;
    _dragging = false;
  }

  @override
  void dispose() {
    _ignoreRegistry.clear();
    _progress.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    if (widget.disabled) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_ignoreRegistry.isIgnored(e.pointer)) return;
    if (_activePointer != null) return;

    _activePointer = e.pointer;
    _startPos = e.position;
    _startProgress = _progress.value;
    _lock = 'none';
    _velocityTracker = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
  }

  void _onPointerMove(PointerMoveEvent e, bool isLeft) {
    if (e.pointer != _activePointer) return;
    if (widget.disabled) {
      _resetGesture();
      _progress.springTo(
        widget.open ? 1.0 : 0.0,
        VlSprings.drawerRelease,
        endsOnArrival: true,
      );
      return;
    }

    final dx = e.position.dx - _startPos.dx;
    final dy = e.position.dy - _startPos.dy;

    if (_lock == 'none') {
      if (dx.abs() < 12 && dy.abs() < 12) return;
      if (dx.abs() > dy.abs() * 1.35) {
        final signedDx = isLeft ? dx : -dx;
        final canTrack =
            (_startProgress <= 0.01 && signedDx > 0) ||
            (_startProgress >= 0.99 && signedDx < 0) ||
            (_startProgress > 0.01 && _startProgress < 0.99);
        if (!canTrack) {
          _resetGesture();
          return;
        }
        _lock = 'horizontal';
        _dragging = true;
      } else {
        _lock = 'vertical';
        _activePointer = null;
        _velocityTracker = null;
        return;
      }
    }

    if (_lock == 'horizontal') {
      _velocityTracker?.addPosition(e.timeStamp, e.position);
      final signedDx = isLeft ? dx : -dx;
      final targetP = (_startProgress + signedDx / math.max(1.0, _dragWidth))
          .clamp(0.0, 1.0);
      _progress.jumpTo(targetP);
    }
  }

  void _onPointerUpOrCancel(
    int pointer,
    bool isLeft, {
    required bool canceled,
  }) {
    _ignoreRegistry.releasePointer(pointer);
    if (pointer != _activePointer) return;
    final wasHorizontal = _lock == 'horizontal';
    final vx = canceled
        ? 0.0
        : (_velocityTracker?.getVelocity().pixelsPerSecond.dx ?? 0.0) *
              (isLeft ? 1 : -1);
    _resetGesture();

    if (!wasHorizontal) return;
    final normV = (vx / math.max(1.0, _dragWidth)).clamp(-3.2, 3.2);
    final fingerProgress = _progress.value;
    final projected = fingerProgress + 0.28 * normV;
    final shouldOpen = projected >= 0.38;

    _progress.springTo(
      shouldOpen ? 1.0 : 0.0,
      VlSprings.drawerRelease,
      velocity: normV,
      endsOnArrival: true,
    );
    if (shouldOpen != widget.open) {
      widget.onOpenChanged(shouldOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final cachedDrawer = RepaintBoundary(child: widget.drawer);
    final cachedChild = RepaintBoundary(child: widget.child);

    return VlGestureIgnoreScope(
      registry: _ignoreRegistry,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final predictiveActive =
                  (widget.backProgress?.value ?? 0.0) > 0.0001;
              // Lock geometry for the entire open/drag session, not only
              // after the first predictive-back event arrives. Android can
              // report the transient viewport change one frame before the
              // gesture progress reaches Flutter.
              final geometryLocked =
                  predictiveActive || _dragging || _progress.value > 0.002;
              final hostChanged =
                  _stableHostWidth == null ||
                  (_stableHostWidth! - w).abs() > 0.5;
              if (_stableDrawerWidth == null ||
                  (!geometryLocked && hostChanged)) {
                _stableHostWidth = w;
                _stableDrawerWidth = math.min(
                  400.0,
                  math.max(276.0, (w * 0.86).roundToDouble()),
                );
              }
              // Freeze the drawer content width for the whole predictive-back
              // gesture. A one-pixel viewport change is enough to reflow text
              // and palette cards; the visual translation must never relayout
              // the sidebar.
              final drawerW = _stableDrawerWidth!;
              _dragWidth = drawerW;
              final isLeft = widget.placement == Alignment.centerLeft;

              final drawerHost = Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _onPointerDown,
                onPointerMove: (e) => _onPointerMove(e, isLeft),
                onPointerUp: (e) =>
                    _onPointerUpOrCancel(e.pointer, isLeft, canceled: false),
                onPointerCancel: (e) =>
                    _onPointerUpOrCancel(e.pointer, isLeft, canceled: true),
                child: AnimatedBuilder(
                  animation: widget.backProgress == null
                      ? _progress
                      : Listenable.merge([_progress, widget.backProgress!]),
                  builder: (context, _) {
                    final bp = widget.backProgress?.value ?? 0.0;
                    final p = (_progress.value * (1.0 - bp)).clamp(0.0, 1.0);
                    final shift = drawerW * p * (isLeft ? 1 : -1);
                    // Keep the pushed surface clipped to the constant device
                    // corner radius whenever the drawer is visible.
                    final cornerR = p > 0.002
                        ? widget.contentCornerRadius.clamp(0.0, 200.0)
                        : 0.0;
                    final hasRoundedEdge = cornerR > 0.5;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: p > 0.002
                              ? ColoredBox(color: t.bgSurface)
                              : const SizedBox.shrink(),
                        ),
                        // Main surface pushed aside
                        Transform.translate(
                          offset: Offset(shift, 0),
                          child: ClipRRect(
                            borderRadius: hasRoundedEdge
                                ? BorderRadius.horizontal(
                                    left: isLeft
                                        ? Radius.circular(cornerR)
                                        : Radius.zero,
                                    right: !isLeft
                                        ? Radius.circular(cornerR)
                                        : Radius.zero,
                                  )
                                : BorderRadius.zero,
                            clipBehavior: hasRoundedEdge
                                ? Clip.antiAlias
                                : Clip.none,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                cachedChild,
                                if (p > 0.01)
                                  GestureDetector(
                                    onTap: () => widget.onOpenChanged(false),
                                    child: Container(
                                      color: Colors.black.withValues(
                                        alpha: 0.24 * p,
                                      ),
                                    ),
                                  ),
                                // The drawer deliberately has no border; the
                                // rounded clip alone separates it from content.
                              ],
                            ),
                          ),
                        ),
                        // Sliding drawer anchored off-edge, pre-mounted offstage so opening has zero cold-build jank
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: isLeft ? 0 : null,
                          right: isLeft ? null : 0,
                          width: drawerW,
                          child: SizedBox(
                            width: drawerW,
                            child: Offstage(
                              offstage: p <= 0.002,
                              child: TickerMode(
                                enabled: p > 0.002,
                                child: Transform.translate(
                                  offset: Offset(
                                    (isLeft ? -1.0 : 1.0) * drawerW * (1.0 - p),
                                    0,
                                  ),
                                  child: Container(
                                    color: t.bgSurface,
                                    child: cachedDrawer,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
              final overlayParallax = widget.overlayParallaxProgress;
              if (overlayParallax == null) return drawerHost;
              return AnimatedBuilder(
                animation: overlayParallax,
                builder: (context, child) {
                  final ox = -w * 0.5 * overlayParallax.value.clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(ox, 0),
                    child: child,
                  );
                },
                child: drawerHost,
              );
            },
          ),
          if (widget.overlay != null) widget.overlay!,
        ],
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
    final enteredDual = widget.dualMode && !oldWidget.dualMode;
    final nextLeft = _targetLeftVisible(widget);
    if (nextLeft != _wantLeft) {
      _wantLeft = nextLeft;
      if (enteredDual && !nextLeft) {
        _leftSpring.jumpTo(0.0);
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
      if (enteredDual && !nextRight) {
        _rightSpring.jumpTo(0.0);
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
          ]),
          builder: (context, centerChild) {
            final lt = _leftSpring.value.clamp(0.0, 1.0);
            final rt = _rightSpring.value.clamp(0.0, 1.0);

            if (widget.dualMode) {
              final avail = math.max(360.0, totalW - actW - _sashWidth);
              final activeRatio = (_liveDualRatio.value ?? widget.dualSideRatio)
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
                ? (_liveLeftW.value ?? widget.leftWidth)
                      .clamp(widget.minLeftWidth, baseMaxL)
                      .toDouble()
                : 0.0;
            final double baseMaxR = math.min(
              widget.maxRightWidth,
              math.max(widget.minRightWidth, totalW - actW - leftW * lt - 300),
            );
            final double rightW = cachedRight != null
                ? (_liveRightW.value ?? widget.rightWidth)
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
  final ValueListenable<double>? mobileOverlayProgress;
  final VlExpandableHeaderController? mobileHeaderController;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;

    if (isMobile) {
      final scale = context.vlScale;
      final safeTop = MediaQuery.paddingOf(context).top;
      final collapsedBarH = scale.rowHeight + scale.panePad * 2 + safeTop;
      return VlPushDrawer(
        open: mobileDrawerOpen,
        disabled: mobileDrawerDisabled,
        contentCornerRadius: mobileDrawerCornerRadius,
        backProgress: mobileBackProgress,
        onOpenChanged: onMobileDrawerChanged ?? (_) {},
        drawer: mobileDrawer ?? const SizedBox.shrink(),
        overlay: mobileOverlay,
        overlayParallaxProgress: mobileOverlayProgress,
        child: Container(
          color: t.bgBase,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (mobileHeaderController != null && titlebar != null) ...[
                Positioned.fill(
                  top: collapsedBarH,
                  child: ClipRect(
                    child: VlExpandableHeaderBodyShift(
                      controller: mobileHeaderController!,
                      child: center,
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
              ?mobileDock,
            ],
          ),
        ),
      );
    }

    final safePadding = MediaQuery.paddingOf(context);
    return Container(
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
                dualMode: dualMode,
                dualSideRatio: dualSideRatio,
                onLeftWidthChanged: onLeftWidthChanged,
                onRightWidthChanged: onRightWidthChanged,
                onDualSideRatioChanged: onDualSideRatioChanged,
              ),
            ),
          ),
          ?statusbar,
        ],
      ),
    );
  }
}
