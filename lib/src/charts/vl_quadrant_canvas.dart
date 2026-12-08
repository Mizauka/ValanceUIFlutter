import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart' show VlGestureIgnoreZone;
import '../theme/valance_theme.dart';
import 'vl_quadrant_math.dart';

/// Maps a `(valence, arousal)` affect coordinate to a harmonious semantic color
/// adapted to the active [VlThemeTokens] palette.
Color vlQuadrantColor(double valence, double arousal, VlThemeTokens t) {
  final zone = classifyVlQuadrantZone(valence, arousal, neutralRadius: 0.12);
  if (zone == VlQuadrantZone.neutral) return t.primary.base;

  final v = valence.clamp(-1.0, 1.0);
  final a = arousal.clamp(-1.0, 1.0);

  // Corner anchors calibrated for precision-instrument legibility in both light & dark modes.
  final topRight = t.success.base; // Energized / Pleasant
  final bottomRight = t.info.base; // Calm / Pleasant
  final topLeft = t.danger.base; // Anxious / Agitated
  final bottomLeft = Color.lerp(t.primary.base, t.textMuted, 0.35)!; // Low / Fatigued

  final tx = (v + 1.0) * 0.5;
  final ty = (a + 1.0) * 0.5;
  final bottom = Color.lerp(bottomLeft, bottomRight, tx)!;
  final top = Color.lerp(topLeft, topRight, tx)!;
  return Color.lerp(bottom, top, ty)!;
}

/// Optional localized axis & corner labels for [VlQuadrantCanvas].
class VlQuadrantLabels {
  const VlQuadrantLabels({
    this.topRight = '',
    this.bottomRight = '',
    this.topLeft = '',
    this.bottomLeft = '',
    this.xPositive = '+V',
    this.xNegative = '-V',
    this.yPositive = '+A',
    this.yNegative = '-A',
    this.emptyHint = '',
  });

  final String topRight;
  final String bottomRight;
  final String topLeft;
  final String bottomLeft;
  final String xPositive;
  final String xNegative;
  final String yPositive;
  final String yNegative;
  final String emptyHint;
}

/// Interactive or read-only 2D Affect Circumplex canvas (Valence × Arousal).
///
/// - **Interactive mode** (`interactive: true`):
///   - Tap anywhere to drop a discrete feeling point.
///   - Drag freely to sketch a curve or circle around mixed feelings.
///   - Uses an eager gesture recognizer (`resolve(GestureDisposition.accepted)`
///     on pointer down) so downward strokes inside a scrollable sheet or
///     [VlDockSheet] NEVER accidentally scroll or dismiss the parent container.
/// - **Trajectory mode** (`trajectoryNodes` non-empty):
///   - Connects ordered phase waypoints with dashed directional arrows,
///     numbered markers, and subtle dispersion halos.
class VlQuadrantCanvas extends StatefulWidget {
  const VlQuadrantCanvas({
    super.key,
    this.points = const [],
    this.strokes = const [],
    this.overrideCentroid,
    this.overrideSpread,
    this.trajectoryNodes = const [],
    this.interactive = true,
    this.labels = const VlQuadrantLabels(),
    this.onPointAdded,
    this.onStrokeAdded,
    this.borderRadius = 0.0,
    this.showBorder = false,
    this.showCentroidReadout = true,
  });

  final List<VlQuadrantPoint> points;
  final List<VlQuadrantStroke> strokes;

  /// Optional manual centroid override (e.g. from fine-tuning sliders in full mode).
  final VlQuadrantPoint? overrideCentroid;

  /// Optional manual spread override in `[0.0, 1.0]`.
  final double? overrideSpread;

  /// Optional ordered waypoints for rendering a time/phase trajectory.
  final List<VlQuadrantTrajectoryNode> trajectoryNodes;

  final bool interactive;
  final VlQuadrantLabels labels;
  final ValueChanged<VlQuadrantPoint>? onPointAdded;
  final ValueChanged<VlQuadrantStroke>? onStrokeAdded;
  final double borderRadius;
  final bool showBorder;
  final bool showCentroidReadout;

  @override
  State<VlQuadrantCanvas> createState() => _VlQuadrantCanvasState();
}

class _VlQuadrantCanvasState extends State<VlQuadrantCanvas> {
  final List<VlQuadrantPoint> _activeStroke = [];
  Offset? _lastLocalPos;
  double _totalPixelTravel = 0.0;
  Size _canvasSize = Size.zero;

  static const double _pad = 14.0;
  static const double _tapThresholdPx = 7.0;

  VlQuadrantPoint _localToCoord(Offset local) {
    final w = math.max(1.0, _canvasSize.width - _pad * 2);
    final h = math.max(1.0, _canvasSize.height - _pad * 2);
    final nx = (((local.dx - _pad) / w) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final ny = (1.0 - ((local.dy - _pad) / h) * 2.0).clamp(-1.0, 1.0);
    return VlQuadrantPoint(nx, ny);
  }

  void _handleDown(Offset localPos) {
    if (!widget.interactive || _canvasSize.isEmpty) return;
    final pt = _localToCoord(localPos);
    setState(() {
      _activeStroke
        ..clear()
        ..add(pt);
      _lastLocalPos = localPos;
      _totalPixelTravel = 0.0;
    });
  }

  void _handleMove(Offset localPos) {
    if (!widget.interactive || _activeStroke.isEmpty) return;
    final prev = _lastLocalPos;
    if (prev != null) {
      final delta = (localPos - prev).distance;
      if (delta < 2.5) return;
      _totalPixelTravel += delta;
    }
    _lastLocalPos = localPos;
    final pt = _localToCoord(localPos);
    setState(() {
      _activeStroke.add(pt);
    });
  }

  void _handleUp(Offset localPos) {
    if (!widget.interactive || _activeStroke.isEmpty) return;
    final captured = List<VlQuadrantPoint>.of(_activeStroke);
    final wasTap = _totalPixelTravel < _tapThresholdPx || captured.length <= 2;
    final endPt = _localToCoord(localPos);
    setState(() {
      _activeStroke.clear();
      _lastLocalPos = null;
      _totalPixelTravel = 0.0;
    });

    if (wasTap) {
      widget.onPointAdded?.call(captured.first);
    } else {
      if (captured.last.distanceTo(endPt) > 0.005) {
        captured.add(endPt);
      }
      widget.onStrokeAdded?.call(VlQuadrantStroke(captured));
    }
  }

  void _handleCancel() {
    if (_activeStroke.isEmpty) return;
    setState(() {
      _activeStroke.clear();
      _lastLocalPos = null;
      _totalPixelTravel = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final allStrokes = _activeStroke.isEmpty
        ? widget.strokes
        : [...widget.strokes, VlQuadrantStroke(List.of(_activeStroke))];
    final computed = computeVlQuadrantMetrics(
      points: widget.points,
      strokes: allStrokes,
    );
    final hasOverride = widget.overrideCentroid != null;
    final hasAnyData = computed.isNotEmpty || hasOverride;
    final effectiveValence = hasOverride
        ? widget.overrideCentroid!.x
        : computed.valence;
    final effectiveArousal = hasOverride
        ? widget.overrideCentroid!.y
        : computed.arousal;
    final effectiveSpread = (widget.overrideSpread ?? computed.spread).clamp(
      0.0,
      1.0,
    );

    final painterWidget = LayoutBuilder(
      builder: (context, constraints) {
        _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
        return CustomPaint(
          size: _canvasSize,
          painter: _VlQuadrantPainter(
            tokens: t,
            points: widget.points,
            strokes: widget.strokes,
            activeStroke: _activeStroke,
            hasCentroid: hasAnyData && widget.trajectoryNodes.isEmpty,
            centroidValence: effectiveValence,
            centroidArousal: effectiveArousal,
            spread: effectiveSpread,
            trajectoryNodes: widget.trajectoryNodes,
            labels: widget.labels,
            pad: _pad,
            showEmptyHint:
                widget.interactive &&
                !hasAnyData &&
                widget.trajectoryNodes.isEmpty &&
                widget.labels.emptyHint.isNotEmpty,
          ),
        );
      },
    );

    final decorated = widget.borderRadius > 0
        ? ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.bgActivity,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: widget.showBorder
                    ? Border.all(color: t.dividerHairline)
                    : null,
              ),
              child: painterWidget,
            ),
          )
        : ClipRect(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.bgActivity,
                border: widget.showBorder
                    ? Border.all(color: t.dividerHairline)
                    : null,
              ),
              child: painterWidget,
            ),
          );

    if (!widget.interactive) return decorated;

    return VlGestureIgnoreZone(
      child: MouseRegion(
        cursor: SystemMouseCursors.precise,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            _EagerQuadrantGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  _EagerQuadrantGestureRecognizer
                >(
                  () => _EagerQuadrantGestureRecognizer(
                    onDown: _handleDown,
                    onMove: _handleMove,
                    onUp: _handleUp,
                    onCancel: _handleCancel,
                  ),
                  (instance) {
                    instance
                      ..onDown = _handleDown
                      ..onMove = _handleMove
                      ..onUp = _handleUp
                      ..onCancel = _handleCancel;
                  },
                ),
          },
          child: decorated,
        ),
      ),
    );
  }
}

/// Immediately claims pointers inside the quadrant pad so vertical strokes
/// cannot be stolen by an enclosing [Scrollable] or bottom sheet drag target.
class _EagerQuadrantGestureRecognizer extends OneSequenceGestureRecognizer {
  _EagerQuadrantGestureRecognizer({
    required this.onDown,
    required this.onMove,
    required this.onUp,
    required this.onCancel,
  });

  ValueChanged<Offset> onDown;
  ValueChanged<Offset> onMove;
  ValueChanged<Offset> onUp;
  VoidCallback onCancel;

  int? _activePointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    onDown(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      onMove(event.localPosition);
    } else if (event is PointerUpEvent) {
      _activePointer = null;
      onUp(event.localPosition);
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      _activePointer = null;
      onCancel();
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _activePointer = null;
  }

  @override
  String get debugDescription => 'vlEagerQuadrantCanvas';
}

class _VlQuadrantPainter extends CustomPainter {
  const _VlQuadrantPainter({
    required this.tokens,
    required this.points,
    required this.strokes,
    required this.activeStroke,
    required this.hasCentroid,
    required this.centroidValence,
    required this.centroidArousal,
    required this.spread,
    required this.trajectoryNodes,
    required this.labels,
    required this.pad,
    required this.showEmptyHint,
  });

  final VlThemeTokens tokens;
  final List<VlQuadrantPoint> points;
  final List<VlQuadrantStroke> strokes;
  final List<VlQuadrantPoint> activeStroke;
  final bool hasCentroid;
  final double centroidValence;
  final double centroidArousal;
  final double spread;
  final List<VlQuadrantTrajectoryNode> trajectoryNodes;
  final VlQuadrantLabels labels;
  final double pad;
  final bool showEmptyHint;

  Offset _toOffset(double valence, double arousal, Size size) {
    final w = math.max(1.0, size.width - pad * 2);
    final h = math.max(1.0, size.height - pad * 2);
    final x = pad + ((valence.clamp(-1.0, 1.0) + 1.0) * 0.5) * w;
    final y = pad + ((1.0 - arousal.clamp(-1.0, 1.0)) * 0.5) * h;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plotRect = Rect.fromLTWH(
      pad,
      pad,
      math.max(1.0, size.width - pad * 2),
      math.max(1.0, size.height - pad * 2),
    );
    final cx = plotRect.center.dx;
    final cy = plotRect.center.dy;
    final halfW = plotRect.width * 0.5;
    final halfH = plotRect.height * 0.5;

    // 1. Soft overlapping radial corner washes (smooth continuous affect field, no hard seams)
    final washAlpha = tokens.isDark ? 0.17 : 0.13;
    final fullRect = Offset.zero & size;
    void drawCornerWash(Alignment center, Color c) {
      canvas.drawRect(
        fullRect,
        Paint()
          ..shader = RadialGradient(
            center: center,
            radius: 1.05,
            colors: [
              c.withValues(alpha: washAlpha),
              c.withValues(alpha: washAlpha * 0.32),
              c.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.48, 1.0],
          ).createShader(fullRect),
      );
    }

    drawCornerWash(Alignment.topRight, tokens.success.base);
    drawCornerWash(Alignment.bottomRight, tokens.info.base);
    drawCornerWash(Alignment.topLeft, tokens.danger.base);
    drawCornerWash(Alignment.bottomLeft, tokens.primary.base);

    // 2. Delicate concentric guide rings (0.5 and 1.0) + soft hairline axes
    final gridPaint = Paint()
      ..color = tokens.dividerHairline.withValues(
        alpha: tokens.isDark ? 0.35 : 0.50,
      )
      ..strokeWidth = 0.75
      ..style = PaintingStyle.stroke;

    for (final frac in const [0.5, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: plotRect.width * frac,
          height: plotRect.height * frac,
        ),
        gridPaint,
      );
    }

    // Soft hairline axes (recessed so the color field stays organic)
    final axisPaint = Paint()
      ..color = tokens.dividerStrong.withValues(
        alpha: tokens.isDark ? 0.45 : 0.42,
      )
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(plotRect.left, cy),
      Offset(plotRect.right, cy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(cx, plotRect.top),
      Offset(cx, plotRect.bottom),
      axisPaint,
    );

    // 3. Corner & axis labels
    _drawLabel(
      canvas,
      labels.topRight,
      Offset(plotRect.right - 4, plotRect.top + 3),
      TextAlign.right,
      tokens.success.text.withValues(alpha: 0.72),
      anchorRight: true,
    );
    _drawLabel(
      canvas,
      labels.bottomRight,
      Offset(plotRect.right - 4, plotRect.bottom - 16),
      TextAlign.right,
      tokens.info.text.withValues(alpha: 0.72),
      anchorRight: true,
    );
    _drawLabel(
      canvas,
      labels.topLeft,
      Offset(plotRect.left + 4, plotRect.top + 3),
      TextAlign.left,
      tokens.danger.text.withValues(alpha: 0.72),
    );
    _drawLabel(
      canvas,
      labels.bottomLeft,
      Offset(plotRect.left + 4, plotRect.bottom - 16),
      TextAlign.left,
      tokens.textMuted.withValues(alpha: 0.82),
    );

    if (showEmptyHint) {
      _drawCenteredHint(canvas, labels.emptyHint, Offset(cx, cy + 20), size.width - 40);
    }

    // 4. Drawn freehand strokes
    void drawStroke(List<VlQuadrantPoint> pts, {bool isActive = false}) {
      if (pts.length < 2) return;
      final path = Path();
      final first = _toOffset(pts.first.x, pts.first.y, size);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < pts.length; i++) {
        final o = _toOffset(pts[i].x, pts[i].y, size);
        path.lineTo(o.dx, o.dy);
      }
      final mid = pts[pts.length ~/ 2];
      final strokeColor = vlQuadrantColor(mid.x, mid.y, tokens);

      // Soft translucent ribbon behind crisp stroke
      canvas.drawPath(
        path,
        Paint()
          ..color = strokeColor.withValues(alpha: isActive ? 0.24 : 0.16)
          ..strokeWidth = 9.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = strokeColor.withValues(alpha: isActive ? 0.95 : 0.82)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    for (final stroke in strokes) {
      drawStroke(stroke.points);
    }
    if (activeStroke.length >= 2) {
      drawStroke(activeStroke, isActive: true);
    } else if (activeStroke.length == 1) {
      final o = _toOffset(activeStroke.first.x, activeStroke.first.y, size);
      final c = vlQuadrantColor(activeStroke.first.x, activeStroke.first.y, tokens);
      canvas.drawCircle(o, 7.0, Paint()..color = c.withValues(alpha: 0.25));
      canvas.drawCircle(o, 3.6, Paint()..color = c);
    }

    // 5. Discrete tap points
    for (final pt in points) {
      final o = _toOffset(pt.x, pt.y, size);
      final c = vlQuadrantColor(pt.x, pt.y, tokens);
      canvas.drawCircle(o, 7.5, Paint()..color = c.withValues(alpha: 0.18));
      canvas.drawCircle(o, 4.0, Paint()..color = c);
      canvas.drawCircle(
        o,
        4.0,
        Paint()
          ..color = tokens.bgSurface
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
    }

    // 6. Centroid reticle + spread dispersion halo
    if (hasCentroid) {
      final center = _toOffset(centroidValence, centroidArousal, size);
      final accent = vlQuadrantColor(centroidValence, centroidArousal, tokens);

      if (spread > 0.02) {
        final rx = math.max(12.0, spread * halfW);
        final ry = math.max(12.0, spread * halfH);
        final haloRect = Rect.fromCenter(
          center: center,
          width: rx * 2,
          height: ry * 2,
        );
        canvas.drawOval(
          haloRect,
          Paint()..color = accent.withValues(alpha: 0.11),
        );
        _drawDashedOval(
          canvas,
          haloRect,
          Paint()
            ..color = accent.withValues(alpha: 0.65)
            ..strokeWidth = 1.3
            ..style = PaintingStyle.stroke,
        );
      }

      // Precision crosshair reticle
      const arm = 8.0;
      final reticlePaint = Paint()
        ..color = accent
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx - arm, center.dy),
        Offset(center.dx - 3.5, center.dy),
        reticlePaint,
      );
      canvas.drawLine(
        Offset(center.dx + 3.5, center.dy),
        Offset(center.dx + arm, center.dy),
        reticlePaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy - arm),
        Offset(center.dx, center.dy - 3.5),
        reticlePaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy + 3.5),
        Offset(center.dx, center.dy + arm),
        reticlePaint,
      );
      canvas.drawCircle(center, 4.5, Paint()..color = accent);
      canvas.drawCircle(
        center,
        4.5,
        Paint()
          ..color = tokens.bgSurface
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }

    // 7. Trajectory overlay (phase-ordered arrows)
    if (trajectoryNodes.isNotEmpty) {
      _paintTrajectory(canvas, size, halfW, halfH);
    }
  }

  void _paintTrajectory(
    Canvas canvas,
    Size size,
    double halfW,
    double halfH,
  ) {
    final offsets = [
      for (final n in trajectoryNodes) _toOffset(n.valence, n.arousal, size),
    ];

    // Dashed connecting arrows between consecutive waypoints
    for (var i = 0; i < offsets.length - 1; i++) {
      final a = offsets[i];
      final b = offsets[i + 1];
      final nodeB = trajectoryNodes[i + 1];
      final color = nodeB.colorArgb != null
          ? Color(nodeB.colorArgb!)
          : vlQuadrantColor(nodeB.valence, nodeB.arousal, tokens);
      _drawDashedArrow(canvas, a, b, color);
    }

    // Draw nodes and numbered labels on top
    for (var i = 0; i < trajectoryNodes.length; i++) {
      final node = trajectoryNodes[i];
      final o = offsets[i];
      final c = node.colorArgb != null
          ? Color(node.colorArgb!)
          : vlQuadrantColor(node.valence, node.arousal, tokens);

      if (node.spread > 0.03) {
        final r = math.max(9.0, node.spread * math.min(halfW, halfH) * 0.55);
        canvas.drawCircle(o, r, Paint()..color = c.withValues(alpha: 0.14));
      }

      canvas.drawCircle(o, 7.0, Paint()..color = c);
      canvas.drawCircle(
        o,
        7.0,
        Paint()
          ..color = tokens.bgSurface
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );

      final numTp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: tokens.bgSurface,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numTp.paint(
        canvas,
        Offset(o.dx - numTp.width / 2, o.dy - numTp.height / 2),
      );

      if (node.label.isNotEmpty) {
        final labelTp = TextPainter(
          text: TextSpan(
            text: node.label,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final lx = (o.dx - labelTp.width / 2).clamp(
          pad + 2,
          size.width - pad - labelTp.width - 2,
        );
        final ly = (o.dy - 19).clamp(pad + 2, size.height - pad - 14);
        final bgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(lx - 4, ly - 1, labelTp.width + 8, labelTp.height + 2),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          bgRect,
          Paint()..color = tokens.bgElevated.withValues(alpha: 0.88),
        );
        labelTp.paint(canvas, Offset(lx, ly));
      }
    }
  }

  void _drawDashedArrow(Canvas canvas, Offset a, Offset b, Color color) {
    final vec = b - a;
    final dist = vec.distance;
    if (dist < 14) return;
    final dir = vec / dist;
    final start = a + dir * 8.0;
    final end = b - dir * 9.0;
    final segDist = (end - start).distance;
    if (segDist <= 2) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.78)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const dash = 5.0;
    const gap = 4.0;
    var cursor = 0.0;
    while (cursor < segDist) {
      final next = math.min(cursor + dash, segDist);
      canvas.drawLine(start + dir * cursor, start + dir * next, paint);
      cursor += dash + gap;
    }

    // Arrowhead at end
    final perp = Offset(-dir.dy, dir.dx);
    final tip = end;
    final leftWing = tip - dir * 6.5 + perp * 3.8;
    final rightWing = tip - dir * 6.5 - perp * 3.8;
    final arrowPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(leftWing.dx, leftWing.dy)
      ..lineTo(rightWing.dx, rightWing.dy)
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = color.withValues(alpha: 0.9));
  }

  void _drawDashedOval(Canvas canvas, Rect rect, Paint paint) {
    const segments = 32;
    const sweep = (math.pi * 2) / segments;
    for (var i = 0; i < segments; i += 2) {
      canvas.drawArc(rect, i * sweep, sweep * 0.62, false, paint);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    TextAlign align,
    Color color, {
    bool anchorRight = false,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = anchorRight ? pos.dx - tp.width : pos.dx;
    tp.paint(canvas, Offset(dx, pos.dy));
  }

  void _drawCenteredHint(
    Canvas canvas,
    String text,
    Offset center,
    double maxWidth,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: tokens.textMuted.withValues(alpha: 0.85),
          fontSize: 11.5,
          height: 1.35,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(60.0, maxWidth));
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _VlQuadrantPainter oldDelegate) =>
      oldDelegate.tokens != tokens ||
      oldDelegate.points != points ||
      oldDelegate.strokes != strokes ||
      oldDelegate.activeStroke.length != activeStroke.length ||
      oldDelegate.hasCentroid != hasCentroid ||
      oldDelegate.centroidValence != centroidValence ||
      oldDelegate.centroidArousal != centroidArousal ||
      oldDelegate.spread != spread ||
      oldDelegate.trajectoryNodes != trajectoryNodes ||
      oldDelegate.labels != labels;
}
