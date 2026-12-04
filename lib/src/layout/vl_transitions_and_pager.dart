import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/vl_spring.dart';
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


/// Smooth clip-and-fade vertical expand/collapse container.
///
/// Unlike `AnimatedSize(child: expanded ? content : SizedBox.shrink())`, this
/// widget keeps [child] mounted throughout the entire reverse (collapse)
/// animation so content slides and fades away cleanly instead of disappearing
/// on frame 0 while empty vertical whitespace slowly shrinks.
class VlAnimatedCollapse extends StatefulWidget {
  const VlAnimatedCollapse({
    super.key,
    required this.expanded,
    required this.child,
    this.duration = VlMotion.medium,
    this.reverseDuration,
    this.curve = VlMotion.decel,
    this.reverseCurve,
    this.fade = true,
    this.alignment = Alignment.topCenter,
    this.maintainState = false,
  });

  final bool expanded;
  final Widget child;
  final Duration duration;
  final Duration? reverseDuration;
  final Curve curve;
  final Curve? reverseCurve;
  final bool fade;
  final AlignmentGeometry alignment;
  final bool maintainState;

  @override
  State<VlAnimatedCollapse> createState() => _VlAnimatedCollapseState();
}

class _VlAnimatedCollapseState extends State<VlAnimatedCollapse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late CurvedAnimation _sizeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: widget.reverseDuration ?? widget.duration,
      value: widget.expanded ? 1.0 : 0.0,
    )..addStatusListener(_handleStatus);
    _sizeAnim = _buildCurved();
  }

  CurvedAnimation _buildCurved() => CurvedAnimation(
        parent: _ctrl,
        curve: widget.curve,
        reverseCurve: widget.reverseCurve ?? widget.curve,
      );

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !widget.maintainState && mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant VlAnimatedCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _ctrl.duration = widget.duration;
    }
    if (widget.reverseDuration != oldWidget.reverseDuration) {
      _ctrl.reverseDuration = widget.reverseDuration ?? widget.duration;
    }
    if (widget.curve != oldWidget.curve ||
        widget.reverseCurve != oldWidget.reverseCurve) {
      _sizeAnim.dispose();
      _sizeAnim = _buildCurved();
    }
    if (widget.expanded != oldWidget.expanded) {
      if (widget.expanded) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _sizeAnim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.expanded && _ctrl.isDismissed && !widget.maintainState) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _sizeAnim,
      child: widget.child,
      builder: (context, child) {
        final factor = _sizeAnim.value.clamp(0.0, 1.0);
        Widget content = child!;
        if (widget.fade && factor < 1.0) {
          content = Opacity(
            opacity: Curves.easeOut.transform(factor).clamp(0.0, 1.0),
            child: content,
          );
        }
        return ClipRect(
          child: Align(
            alignment: widget.alignment,
            heightFactor: factor,
            child: IgnorePointer(
              ignoring: !widget.expanded,
              child: content,
            ),
          ),
        );
      },
    );
  }
}
