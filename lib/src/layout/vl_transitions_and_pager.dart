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
      final reduced = mounted && VlMotion.reducedOf(context);
      _ctrl.duration = reduced ? VlMotion.reducedFade : nextDuration;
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
    final reduced = VlMotion.reducedOf(context);
    final isSequentialOutIn =
        !reduced && widget.preset != VlTransitionPreset.fadeThrough;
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

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final Widget body;
        if (outLayer == null) {
          body = inLayer;
        } else if (reduced) {
          body = Stack(
            fit: StackFit.passthrough,
            children: [
              IgnorePointer(
                child: Opacity(
                  opacity: (1.0 - t).clamp(0.0, 1.0),
                  child: outLayer,
                ),
              ),
              Opacity(opacity: t.clamp(0.0, 1.0), child: inLayer),
            ],
          );
        } else if (isSequentialOutIn) {
          body = t < 0.34
              ? IgnorePointer(child: _buildOutgoing(t, outLayer))
              : _buildIncoming(t, inLayer);
        } else {
          body = Stack(
            fit: StackFit.passthrough,
            children: [
              IgnorePointer(child: _buildOutgoing(t, outLayer)),
              _buildIncoming(t, inLayer),
            ],
          );
        }
        return ClipRect(
          clipBehavior: outLayer != null ? Clip.hardEdge : Clip.none,
          child: body,
        );
      },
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
          if (status == AnimationStatus.completed && _leavingId != null) {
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
      if (widget.fade || (mounted && VlMotion.reducedOf(context))) {
        final reduced = mounted && VlMotion.reducedOf(context);
        _fadeCtrl.duration = reduced
            ? VlMotion.reducedFade
            : VlMotion.fadeTabDuration;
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
    final reduced = VlMotion.reducedOf(context);
    final useFade = widget.fade || reduced;
    final pageMap = {for (final p in widget.pages) p.id: p.child};
    final forward = _currIdx >= _prevIdx;
    final listenable = useFade ? _fadeCtrl : _slideSpring;

    return AnimatedBuilder(
      animation: listenable,
      builder: (context, _) {
        final v = useFade ? _fadeCtrl.value : _slideSpring.value;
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

        return ClipRect(
          clipBehavior: animating ? Clip.hardEdge : Clip.none,
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final id in orderedIds)
                _buildLayer(
                  id: id,
                  page: pageMap[id]!,
                  v: v,
                  animating: animating,
                  forward: forward,
                  useFade: useFade,
                  reduced: reduced,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLayer({
    required String id,
    required Widget page,
    required double v,
    required bool animating,
    required bool forward,
    required bool useFade,
    required bool reduced,
  }) {
    final isCurrent = id == _currentId;
    final isLeaving = animating && id == _leavingId;
    final isHidden = !isCurrent && !isLeaving;

    var dx = 0.0;
    var opacity = 1.0;
    var scale = 1.0;

    if (animating && !isHidden) {
      if (useFade) {
        final t = VlMotion.fadeTabCurve.transform(v.clamp(0.0, 1.0));
        if (isLeaving) {
          opacity = 1.0 - t;
        } else {
          opacity = t;
          scale = reduced ? 1.0 : 0.996 + 0.004 * t;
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
    if (useFade) {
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

/// Coordinates vertical FLIP transitions for visible [VlFlipListTile]
/// descendants strictly across explicit [filterKey] changes (live search,
/// severity/category filter switches, or sorts).
///
/// Normal scrolling, accordion expand/collapse, and viewport resizes NEVER
/// trigger FLIP animations, preventing cards from fighting [VlCollapse] or
/// overlapping neighbors during scroll.
class VlFlipListScope extends StatefulWidget {
  const VlFlipListScope({super.key, this.filterKey, required this.child});

  /// Opaque key representing the current filter/sort criteria (for example
  /// `'$_search|$_severity'`). FLIP runs ONLY when this value changes.
  final Object? filterKey;
  final Widget child;

  @override
  State<VlFlipListScope> createState() => _VlFlipListScopeState();
}

class _VlFlipListCoordinator {
  final GlobalKey scopeKey = GlobalKey();
  final Map<Object, _VlFlipListTileState> _mountedTiles = {};
  final Map<Object, double> _pendingSnapshot = {};
  double? _snapshotWidth;
  int _epoch = 0;

  void register(Object itemKey, _VlFlipListTileState tile) {
    _mountedTiles[itemKey] = tile;
  }

  void unregister(Object itemKey, _VlFlipListTileState tile) {
    if (_mountedTiles[itemKey] == tile) {
      _mountedTiles.remove(itemKey);
    }
  }

  void captureAndScheduleFlip(BuildContext scopeContext) {
    final scopeBox =
        scopeKey.currentContext?.findRenderObject() as RenderBox?;
    _pendingSnapshot.clear();
    if (scopeBox == null || !scopeBox.hasSize) return;
    _snapshotWidth = scopeBox.size.width;
    for (final entry in _mountedTiles.entries) {
      final y = entry.value._readVisualLocalY(scopeBox);
      if (y != null) {
        _pendingSnapshot[entry.key] = y;
      }
    }
    if (_pendingSnapshot.isEmpty) return;

    final targetEpoch = ++_epoch;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (targetEpoch != _epoch) return;
      final box = scopeKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) {
        _pendingSnapshot.clear();
        return;
      }
      final widthChanged =
          _snapshotWidth != null && (box.size.width - _snapshotWidth!).abs() > 1.0;
      if (!widthChanged) {
        for (final entry in _mountedTiles.entries) {
          final prevY = _pendingSnapshot[entry.key];
          if (prevY == null) continue;
          final nextY = entry.value._readLayoutLocalY(box);
          if (nextY == null) continue;
          final delta = prevY - nextY;
          if (delta.abs() >= 1.5 && delta.abs() <= 640.0) {
            entry.value._playFlipFrom(delta);
          }
        }
      }
      _pendingSnapshot.clear();
    });
  }
}

class _VlFlipListInherited extends InheritedWidget {
  const _VlFlipListInherited({
    required this.coordinator,
    required super.child,
  });

  final _VlFlipListCoordinator coordinator;

  static _VlFlipListCoordinator? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_VlFlipListInherited>()
      ?.coordinator;

  @override
  bool updateShouldNotify(_VlFlipListInherited oldWidget) =>
      coordinator != oldWidget.coordinator;
}

class _VlFlipListScopeState extends State<VlFlipListScope> {
  final _VlFlipListCoordinator _coordinator = _VlFlipListCoordinator();

  @override
  void didUpdateWidget(covariant VlFlipListScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey &&
        !VlMotion.reducedOf(context)) {
      _coordinator.captureAndScheduleFlip(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _VlFlipListInherited(
      coordinator: _coordinator,
      child: KeyedSubtree(key: _coordinator.scopeKey, child: widget.child),
    );
  }
}

/// Wraps a visible list row inside a [VlFlipListScope] so when the enclosing
/// scope's `filterKey` changes, matching visible items glide smoothly from
/// their previous vertical position using GPU-only `Transform.translate`.
class VlFlipListTile extends StatefulWidget {
  const VlFlipListTile({
    super.key,
    required this.itemKey,
    required this.child,
  });

  final Object itemKey;
  final Widget child;

  @override
  State<VlFlipListTile> createState() => _VlFlipListTileState();
}

class _VlFlipListTileState extends State<VlFlipListTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  _VlFlipListCoordinator? _coord;
  double _startDeltaY = 0.0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextCoord = _VlFlipListInherited.maybeOf(context);
    if (_coord != nextCoord) {
      _coord?.unregister(widget.itemKey, this);
      _coord = nextCoord;
      _coord?.register(widget.itemKey, this);
    }
  }

  @override
  void didUpdateWidget(covariant VlFlipListTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemKey != widget.itemKey) {
      _coord?.unregister(oldWidget.itemKey, this);
      _coord?.register(widget.itemKey, this);
    }
  }

  @override
  void dispose() {
    _coord?.unregister(widget.itemKey, this);
    _ctrl.dispose();
    super.dispose();
  }

  double? _readLayoutLocalY(RenderBox scopeBox) {
    if (!mounted) return null;
    final tileBox = context.findRenderObject() as RenderBox?;
    if (tileBox == null || !tileBox.hasSize) return null;
    return scopeBox.globalToLocal(tileBox.localToGlobal(Offset.zero)).dy;
  }

  double? _readVisualLocalY(RenderBox scopeBox) {
    final layoutY = _readLayoutLocalY(scopeBox);
    if (layoutY == null) return null;
    final currentVisualDelta =
        _startDeltaY * (1.0 - Curves.easeInOut.transform(_ctrl.value));
    return layoutY + currentVisualDelta;
  }

  void _playFlipFrom(double deltaY) {
    if (!mounted || VlMotion.reducedOf(context)) return;
    _startDeltaY = deltaY;
    _ctrl.duration = VlMotion.scaledDuration(
      context,
      const Duration(milliseconds: 260),
    );
    _ctrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_ctrl.value.clamp(0.0, 1.0));
        final dy = _startDeltaY * (1.0 - t);
        return Transform.translate(
          offset: dy.abs() < 0.25 ? Offset.zero : Offset(0, dy),
          child: child,
        );
      },
    );
  }
}

