import 'dart:math' as math;

/// A normalized point inside the 2D Affect Circumplex:
/// - [x] = Valence in `[-1.0, 1.0]` (`-1` unpleasant/negative, `+1` pleasant/positive)
/// - [y] = Arousal in `[-1.0, 1.0]` (`-1` calm/low-energy, `+1` energized/high-arousal)
class VlQuadrantPoint {
  const VlQuadrantPoint(this.x, this.y);

  final double x;
  final double y;

  VlQuadrantPoint clamped() =>
      VlQuadrantPoint(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0));

  double distanceTo(VlQuadrantPoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  Map<String, dynamic> toJson() => {'x': _round4(x), 'y': _round4(y)};

  factory VlQuadrantPoint.fromJson(Map<String, dynamic> json) =>
      VlQuadrantPoint(
        ((json['x'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
        ((json['y'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VlQuadrantPoint &&
          (x - other.x).abs() < 1e-9 &&
          (y - other.y).abs() < 1e-9;

  @override
  int get hashCode => Object.hash(x.toStringAsFixed(6), y.toStringAsFixed(6));
}

/// A continuous freehand stroke or lasso drawn inside the quadrant canvas.
class VlQuadrantStroke {
  const VlQuadrantStroke(this.points);

  final List<VlQuadrantPoint> points;

  bool get isEmpty => points.isEmpty;
  bool get isNotEmpty => points.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'points': [for (final p in points) p.toJson()],
  };

  factory VlQuadrantStroke.fromJson(Map<String, dynamic> json) {
    final raw = json['points'];
    if (raw is! List) return const VlQuadrantStroke([]);
    return VlQuadrantStroke([
      for (final item in raw)
        if (item is Map)
          VlQuadrantPoint.fromJson(Map<String, dynamic>.from(item)),
    ]);
  }
}

/// Canonical affect quadrant classification derived from `(valence, arousal)`.
enum VlQuadrantZone {
  /// Top-right: positive valence, high arousal (energized / elated / excited)
  highPositive,

  /// Bottom-right: positive valence, low arousal (calm / peaceful / grounded)
  lowPositive,

  /// Top-left: negative valence, high arousal (anxious / agitated / tense)
  highNegative,

  /// Bottom-left: negative valence, low arousal (low / fatigued / flat)
  lowNegative,

  /// Center: low magnitude around neutral baseline
  neutral,
}

/// Geometric summary extracted from discrete tap points and freehand strokes.
class VlQuadrantMetrics {
  const VlQuadrantMetrics({
    required this.valence,
    required this.arousal,
    required this.spread,
    required this.sampleCount,
  });

  static const VlQuadrantMetrics zero = VlQuadrantMetrics(
    valence: 0.0,
    arousal: 0.0,
    spread: 0.0,
    sampleCount: 0,
  );

  final double valence;
  final double arousal;

  /// Radial RMS dispersion in `[0.0, 1.0]`.
  ///
  /// `0.0` indicates a single focused point; higher values quantify emotional
  /// mixedness / internal tension across regions of the affect space.
  final double spread;

  /// Number of resampled geometric samples contributing to the centroid.
  final int sampleCount;

  bool get isEmpty => sampleCount == 0;
  bool get isNotEmpty => sampleCount > 0;

  double get intensity =>
      math.min(1.0, math.sqrt(valence * valence + arousal * arousal));

  VlQuadrantZone get zone => classifyVlQuadrantZone(valence, arousal);
}

/// Classifies a `(valence, arousal)` coordinate into one of the four affect
/// quadrants or [VlQuadrantZone.neutral] when close to the origin.
VlQuadrantZone classifyVlQuadrantZone(
  double valence,
  double arousal, {
  double neutralRadius = 0.16,
}) {
  if (math.sqrt(valence * valence + arousal * arousal) < neutralRadius) {
    return VlQuadrantZone.neutral;
  }
  if (valence >= 0 && arousal >= 0) return VlQuadrantZone.highPositive;
  if (valence >= 0 && arousal < 0) return VlQuadrantZone.lowPositive;
  if (valence < 0 && arousal >= 0) return VlQuadrantZone.highNegative;
  return VlQuadrantZone.lowNegative;
}

/// Resamples a freehand stroke at uniform arc-length intervals so slow drawing
/// segments do not disproportionately bias the centroid or spread.
List<VlQuadrantPoint> resampleQuadrantStroke(
  VlQuadrantStroke stroke, {
  double step = 0.06,
  int maxSamples = 96,
}) {
  if (stroke.points.isEmpty) return const [];
  if (stroke.points.length == 1) return [stroke.points.first.clamped()];

  final pts = [for (final p in stroke.points) p.clamped()];
  var totalLength = 0.0;
  for (var i = 1; i < pts.length; i++) {
    totalLength += pts[i - 1].distanceTo(pts[i]);
  }
  if (totalLength < 1e-6) {
    return [pts.first];
  }

  final effectiveStep = math.max(step, totalLength / math.max(1, maxSamples - 1));
  final out = <VlQuadrantPoint>[pts.first];
  var accum = 0.0;

  for (var i = 1; i < pts.length; i++) {
    var prev = pts[i - 1];
    final curr = pts[i];
    var segLen = prev.distanceTo(curr);
    if (segLen < 1e-9) continue;

    while (accum + segLen >= effectiveStep && out.length < maxSamples) {
      final remain = effectiveStep - accum;
      final t = (remain / segLen).clamp(0.0, 1.0);
      final nx = prev.x + (curr.x - prev.x) * t;
      final ny = prev.y + (curr.y - prev.y) * t;
      final sample = VlQuadrantPoint(nx, ny);
      out.add(sample);
      prev = sample;
      segLen = prev.distanceTo(curr);
      accum = 0.0;
    }
    accum += segLen;
  }

  if (out.length < maxSamples && out.last.distanceTo(pts.last) > 1e-4) {
    out.add(pts.last);
  }
  return out;
}

/// Computes the affect centroid `(valence, arousal)` and normalized dispersion
/// (`spread`) from any combination of discrete tap points and freehand strokes.
///
/// Each discrete tap point contributes weight `1.0`, while each freehand stroke
/// is arc-length resampled so its perimeter/area weights smoothly without
/// velocity bias.
VlQuadrantMetrics computeVlQuadrantMetrics({
  List<VlQuadrantPoint> points = const [],
  List<VlQuadrantStroke> strokes = const [],
}) {
  final samples = <VlQuadrantPoint>[
    for (final p in points) p.clamped(),
    for (final s in strokes) ...resampleQuadrantStroke(s),
  ];
  if (samples.isEmpty) return VlQuadrantMetrics.zero;

  var sumX = 0.0;
  var sumY = 0.0;
  for (final s in samples) {
    sumX += s.x;
    sumY += s.y;
  }
  final cx = (sumX / samples.length).clamp(-1.0, 1.0);
  final cy = (sumY / samples.length).clamp(-1.0, 1.0);

  if (samples.length == 1) {
    return VlQuadrantMetrics(
      valence: cx,
      arousal: cy,
      spread: 0.0,
      sampleCount: 1,
    );
  }

  var sumSqDist = 0.0;
  for (final s in samples) {
    final dx = s.x - cx;
    final dy = s.y - cy;
    sumSqDist += dx * dx + dy * dy;
  }
  final rmsRadius = math.sqrt(sumSqDist / samples.length);
  // Normalize RMS dispersion against unit half-axis radius (1.0) so spread stays in [0, 1]
  final spread = rmsRadius.clamp(0.0, 1.0);

  return VlQuadrantMetrics(
    valence: cx,
    arousal: cy,
    spread: spread,
    sampleCount: samples.length,
  );
}

/// Waypoint rendered in trajectory overlay mode (e.g., baseline -> rising ->
/// peak -> comedown arrows).
class VlQuadrantTrajectoryNode {
  const VlQuadrantTrajectoryNode({
    required this.valence,
    required this.arousal,
    this.spread = 0.0,
    required this.label,
    this.subtitle,
    this.colorArgb,
  });

  final double valence;
  final double arousal;
  final double spread;
  final String label;
  final String? subtitle;
  final int? colorArgb;
}

double _round4(double v) => (v * 10000).roundToDouble() / 10000;
