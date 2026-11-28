import 'dart:math' as math;
import 'package:flutter/widgets.dart';

class VlScrubItemMetric {
  const VlScrubItemMetric({
    required this.index,
    required this.start,
    required this.size,
    this.disabled = false,
  });

  final int index;
  final double start;
  final double size;
  final bool disabled;

  double get center => start + size / 2.0;
}

double _tanh(double x) {
  final c = x.clamp(-10.0, 10.0);
  final e = math.exp(2.0 * c);
  return (e - 1.0) / (e + 1.0);
}

/// Horizontal continuous pointer scrub / glide state controller matching Vue `useNavScrubGesture.ts`.
class VlNavScrubState {
  bool pressed = false;
  bool dragging = false;
  int? hoverIndex;
  int? coveredIndex;
  double? dragStartPos;
  double? dragSize;
  double? pressTargetPos;
  double? pressTargetSize;
  double followX = 0.0;
  double followY = 0.0;

  int? activePointerId;
  double _startClientX = 0.0;
  double _startClientY = 0.0;
  double _grabOffsetInItem = 0.0;
  double _containerStartClient = 0.0;
  List<VlScrubItemMetric> _metrics = const [];
  bool _movedPrimary = false;
  bool _suppressNextTap = false;

  bool consumeSuppressedTap() {
    if (!_suppressNextTap) return false;
    _suppressNextTap = false;
    return true;
  }

  List<VlScrubItemMetric> get _activePool {
    final pool = _metrics.where((m) => !m.disabled).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return pool;
  }

  static VlScrubItemMetric? _findNearest(
    double center,
    List<VlScrubItemMetric> pool,
  ) {
    VlScrubItemMetric? best;
    var bestDist = double.infinity;
    for (final m in pool) {
      final d = (m.center - center).abs();
      if (d < bestDist) {
        bestDist = d;
        best = m;
      }
    }
    return best;
  }

  static int? _findCovered(
    double indStart,
    double indSize,
    List<VlScrubItemMetric> pool,
  ) {
    final indEnd = indStart + indSize;
    int? bestIdx;
    var bestRatio = 0.0;
    for (final item in pool) {
      final itemEnd = item.start + item.size;
      final overlap = math.max(
        0.0,
        math.min(indEnd, itemEnd) - math.max(indStart, item.start),
      );
      final ratio = overlap / math.max(1.0, item.size);
      if (ratio >= 0.45 && ratio > bestRatio) {
        bestRatio = ratio;
        bestIdx = item.index;
      }
    }
    return bestIdx;
  }

  static double _interpolateSize(double center, List<VlScrubItemMetric> pool) {
    if (pool.isEmpty) return 40.0;
    if (center <= pool.first.center) return pool.first.size;
    if (center >= pool.last.center) return pool.last.size;
    for (var i = 0; i < pool.length - 1; i++) {
      final a = pool[i];
      final b = pool[i + 1];
      if (center >= a.center && center <= b.center) {
        final span = math.max(1.0, b.center - a.center);
        final t = (center - a.center) / span;
        return a.size + (b.size - a.size) * t;
      }
    }
    return pool.first.size;
  }

  bool handlePointerDown({
    required int pointerId,
    required Offset globalPosition,
    required double containerGlobalStart,
    required List<VlScrubItemMetric> metrics,
    required int activeIndex,
    int? touchedIndex,
  }) {
    if (metrics.isEmpty) return false;
    _metrics = metrics;
    _containerStartClient = containerGlobalStart;
    final ptrRel = globalPosition.dx - containerGlobalStart;
    final pool = _activePool;
    if (pool.isEmpty) return false;

    VlScrubItemMetric? touched;
    if (touchedIndex != null) {
      for (final m in pool) {
        if (m.index == touchedIndex) {
          touched = m;
          break;
        }
      }
    } else {
      touched = _findNearest(ptrRel, pool);
    }
    if (touched == null || touched.disabled) {
      reset();
      return false;
    }

    activePointerId = pointerId;
    _startClientX = globalPosition.dx;
    _startClientY = globalPosition.dy;
    _movedPrimary = false;
    pressed = true;
    dragging = false;
    dragStartPos = null;
    dragSize = null;
    followX = 0.0;
    followY = 0.0;

    VlScrubItemMetric? activeMetric;
    for (final m in pool) {
      if (m.index == activeIndex) {
        activeMetric = m;
        break;
      }
    }

    if (activeMetric != null && activeMetric.index == touched.index) {
      _grabOffsetInItem =
          (ptrRel - activeMetric.start).clamp(4.0, math.max(4.0, activeMetric.size - 4.0));
      pressTargetPos = null;
      pressTargetSize = null;
      coveredIndex = activeMetric.index;
    } else {
      _grabOffsetInItem = touched.size / 2.0;
      pressTargetPos = touched.start;
      pressTargetSize = touched.size;
      coveredIndex = touched.index;
    }

    hoverIndex = touched.index;
    return true;
  }

  /// Returns `true` if visual state changed and `setState` is needed.
  bool handlePointerMove({
    required int pointerId,
    required Offset globalPosition,
    required double maxOvershoot,
    double maxFollowX = 0.0,
    double maxFollowY = 0.0,
  }) {
    if (activePointerId == null || pointerId != activePointerId) return false;
    final dx = globalPosition.dx - _startClientX;
    final dy = globalPosition.dy - _startClientY;

    if (!dragging) {
      if (dy.abs() > dx.abs() * 1.4 && dy.abs() > 9.0) {
        reset();
        return true;
      }
      if (dx.abs() < 6.0) return false;
      dragging = true;
      _movedPrimary = true;
    }

    _applyPosition(
      globalPosition.dx,
      globalPosition.dy,
      maxOvershoot: maxOvershoot,
      maxFollowX: maxFollowX,
      maxFollowY: maxFollowY,
    );
    return true;
  }

  void _applyPosition(
    double clientX,
    double clientY, {
    required double maxOvershoot,
    required double maxFollowX,
    required double maxFollowY,
  }) {
    final pool = _activePool;
    if (pool.isEmpty) return;

    final first = pool.first;
    final last = pool.last;
    final ptrRel = clientX - _containerStartClient;
    final approxSize = _interpolateSize(ptrRel, pool);
    final rawStart = ptrRel - _grabOffsetInItem;
    final minStart = first.start;
    final maxStart = math.max(minStart, last.start + last.size - approxSize);
    final maxOver = math.max(0.0, maxOvershoot);

    double clampWithOvershoot(double val, double minVal, double maxVal) {
      if (val < minVal) {
        if (maxOver <= 0) return minVal;
        return minVal - maxOver * _tanh((minVal - val) / (maxOver * 3.5));
      }
      if (val > maxVal) {
        if (maxOver <= 0) return maxVal;
        return maxVal + maxOver * _tanh((val - maxVal) / (maxOver * 3.5));
      }
      return val;
    }

    final clampedCore = rawStart.clamp(minStart, maxStart);
    final center = clampedCore + approxSize / 2.0;
    final nextSize = _interpolateSize(center, pool);
    final finalMax = math.max(minStart, last.start + last.size - nextSize);
    final finalStart =
        (clampWithOvershoot(rawStart, minStart, finalMax) * 100.0).roundToDouble() /
        100.0;

    dragStartPos = finalStart;
    dragSize = nextSize;

    if (maxFollowX > 0.0 || maxFollowY > 0.0) {
      final dx = clientX - _startClientX;
      final dy = clientY - _startClientY;
      final uP = dx / math.max(1.0, maxFollowX);
      final uC = dy / math.max(1.0, maxFollowY);
      final radial = math.sqrt(uP * uP + uC * uC);
      if (radial > 0.0001) {
        final sat = _tanh(radial / 14.0);
        followX = (maxFollowX * sat * (uP / radial) * 100.0).roundToDouble() / 100.0;
        followY = (maxFollowY * sat * (uC / radial) * 100.0).roundToDouble() / 100.0;
      } else {
        followX = 0.0;
        followY = 0.0;
      }
    }

    final nearest = _findNearest(finalStart + nextSize / 2.0, pool);
    hoverIndex = nearest?.index;
    coveredIndex = _findCovered(finalStart, nextSize, pool);
  }

  void handlePointerUp({
    required int pointerId,
    required Offset globalPosition,
    required Rect? containerGlobalRect,
    required void Function(int idx) onCommit,
  }) {
    if (activePointerId == null || pointerId != activePointerId) return;
    final wasDragging = dragging && _movedPrimary;
    final finalIdx = hoverIndex;

    var shouldCommitTap = false;
    if (!wasDragging && finalIdx != null && containerGlobalRect != null) {
      shouldCommitTap = containerGlobalRect.inflate(20.0).contains(globalPosition);
    }

    if ((wasDragging || shouldCommitTap) && finalIdx != null) {
      _suppressNextTap = true;
      onCommit(finalIdx);
    }
    reset();
  }

  void handlePointerCancel(int pointerId) {
    if (activePointerId == null || pointerId != activePointerId) return;
    reset();
  }

  void reset() {
    activePointerId = null;
    pressed = false;
    dragging = false;
    _movedPrimary = false;
    hoverIndex = null;
    coveredIndex = null;
    dragStartPos = null;
    dragSize = null;
    pressTargetPos = null;
    pressTargetSize = null;
    followX = 0.0;
    followY = 0.0;
  }
}
