import 'dart:math' as math;
import 'dart:ui';
import '../icons/svg_path_parser.dart';

/// Material 3 Expressive 35 Geometric Shapes (+ Canonical Rect).
/// All paths use a normalized `0 0 100 100` coordinate box.
enum M3ShapeName {
  circle('circle', 'Circle', '正圆', M3ShapeCategory.basic),
  square('square', 'Square', 'M3 方圆', M3ShapeCategory.basic),
  slanted('slanted', 'Slanted', '斜切方', M3ShapeCategory.basic),
  arch('arch', 'Arch', '拱门', M3ShapeCategory.basic),
  semicircle('semicircle', 'Semicircle', '半圆', M3ShapeCategory.basic),
  oval('oval', 'Oval', '斜椭圆', M3ShapeCategory.basic),
  pill('pill', 'Pill', '斜胶囊', M3ShapeCategory.basic),
  triangle('triangle', 'Triangle', '三角', M3ShapeCategory.polygon),
  arrow('arrow', 'Arrow', '箭头三角', M3ShapeCategory.polygon),
  fan('fan', 'Fan', '折扇', M3ShapeCategory.basic),
  diamond('diamond', 'Diamond', '菱形', M3ShapeCategory.polygon),
  clamshell('clamshell', 'Clamshell', '贝壳', M3ShapeCategory.polygon),
  pentagon('pentagon', 'Pentagon', '五边形', M3ShapeCategory.polygon),
  gem('gem', 'Gem', '宝石', M3ShapeCategory.polygon),
  verySunny('very-sunny', 'Very sunny', '八芒晴日', M3ShapeCategory.scalloped),
  sunny('sunny', 'Sunny', '柔芒太阳', M3ShapeCategory.scalloped),
  cookie4('cookie-4', '4-sided cookie', '四瓣曲奇', M3ShapeCategory.scalloped),
  cookie6('cookie-6', '6-sided cookie', '六瓣曲奇', M3ShapeCategory.scalloped),
  cookie7('cookie-7', '7-sided cookie', '七瓣曲奇', M3ShapeCategory.scalloped),
  cookie9('cookie-9', '9-sided cookie', '九瓣曲奇', M3ShapeCategory.scalloped),
  cookie12('cookie-12', '12-sided cookie', '十二瓣曲奇', M3ShapeCategory.scalloped),
  clover4('clover-4', '4-leaf clover', '四叶草', M3ShapeCategory.organic),
  clover8('clover-8', '8-leaf clover', '八叶草', M3ShapeCategory.organic),
  burst('burst', 'Burst', '星芒爆发', M3ShapeCategory.expressive),
  softBurst('soft-burst', 'Soft burst', '柔角星爆', M3ShapeCategory.expressive),
  boom('boom', 'Boom', '尖峰辐射', M3ShapeCategory.expressive),
  softBoom('soft-boom', 'Soft boom', '绒花辐射', M3ShapeCategory.expressive),
  flower('flower', 'Flower', '繁花', M3ShapeCategory.organic),
  puffy('puffy', 'Puffy', '蓬松云朵', M3ShapeCategory.organic),
  puffyDiamond('puffy-diamond', 'Puffy diamond', '蓬松菱花', M3ShapeCategory.organic),
  ghost('ghost', 'Ghost-ish', '波浪幽灵', M3ShapeCategory.expressive),
  pixelCircle('pixel-circle', 'Pixel circle', '像素圆', M3ShapeCategory.expressive),
  pixelTriangle('pixel-triangle', 'Pixel triangle', '像素三角', M3ShapeCategory.expressive),
  bun('bun', 'Bun', '双层软包', M3ShapeCategory.expressive),
  heart('heart', 'Heart', '爱心', M3ShapeCategory.expressive),
  rect('rect', 'Canonical Rect', '标准直角', M3ShapeCategory.basic);

  const M3ShapeName(this.id, this.label, this.zhLabel, this.category);
  final String id;
  final String label;
  final String zhLabel;
  final M3ShapeCategory category;

  static M3ShapeName fromId(String id) {
    return M3ShapeName.values.firstWhere(
      (s) => s.id == id,
      orElse: () => M3ShapeName.rect,
    );
  }
}

enum M3ShapeCategory { basic, polygon, scalloped, organic, expressive }

class MorphPoint {
  const MorphPoint(this.x, this.y);
  final double x;
  final double y;
}

String _fmt(double n) => n.toStringAsFixed(2);

String _closedSmoothPath(List<MorphPoint> pts, [double tension = 1 / 6]) {
  final n = pts.length;
  if (n < 3) return '';
  final sb = StringBuffer('M ${_fmt(pts[0].x)},${_fmt(pts[0].y)}');
  for (var i = 0; i < n; i++) {
    final p0 = pts[(i - 1 + n) % n];
    final p1 = pts[i];
    final p2 = pts[(i + 1) % n];
    final p3 = pts[(i + 2) % n];
    final c1x = p1.x + (p2.x - p0.x) * tension;
    final c1y = p1.y + (p2.y - p0.y) * tension;
    final c2x = p2.x - (p3.x - p1.x) * tension;
    final c2y = p2.y - (p3.y - p1.y) * tension;
    sb.write(
      ' C ${_fmt(c1x)},${_fmt(c1y)} ${_fmt(c2x)},${_fmt(c2y)} ${_fmt(p2.x)},${_fmt(p2.y)}',
    );
  }
  sb.write(' Z');
  return sb.toString();
}

String _roundedPolyPath(List<MorphPoint> vertices, [double radiusRatio = 0.2]) {
  final n = vertices.length;
  if (n < 3) return '';
  final parts = <String>[];
  for (var i = 0; i < n; i++) {
    final prev = vertices[(i - 1 + n) % n];
    final curr = vertices[i];
    final next = vertices[(i + 1) % n];

    final dx1 = prev.x - curr.x;
    final dy1 = prev.y - curr.y;
    final dx2 = next.x - curr.x;
    final dy2 = next.y - curr.y;

    final len1 = math.sqrt(dx1 * dx1 + dy1 * dy1);
    final len2 = math.sqrt(dx2 * dx2 + dy2 * dy2);
    final l1 = len1 == 0 ? 1.0 : len1;
    final l2 = len2 == 0 ? 1.0 : len2;
    final r = math.min(l1, l2) * radiusRatio;

    final pIn = MorphPoint(curr.x + (dx1 / l1) * r, curr.y + (dy1 / l1) * r);
    final pOut = MorphPoint(curr.x + (dx2 / l2) * r, curr.y + (dy2 / l2) * r);

    parts.add(i == 0 ? 'M ${_fmt(pIn.x)},${_fmt(pIn.y)}' : 'L ${_fmt(pIn.x)},${_fmt(pIn.y)}');
    parts.add('Q ${_fmt(curr.x)},${_fmt(curr.y)} ${_fmt(pOut.x)},${_fmt(pOut.y)}');
  }
  parts.add('Z');
  return parts.join(' ');
}

List<MorphPoint> _regularPolyPoints(int sides, double r, [double rotateDeg = -90]) {
  final rad0 = (rotateDeg * math.pi) / 180;
  return List.generate(sides, (i) {
    final a = rad0 + (i * 2 * math.pi) / sides;
    return MorphPoint(50 + math.cos(a) * r, 50 + math.sin(a) * r);
  });
}

List<MorphPoint> _starPoints(int pointsCount, double rOuter, double rInner, [double rotateDeg = -90]) {
  final total = pointsCount * 2;
  final rad0 = (rotateDeg * math.pi) / 180;
  return List.generate(total, (i) {
    final a = rad0 + (i * math.pi) / pointsCount;
    final r = i.isEven ? rOuter : rInner;
    return MorphPoint(50 + math.cos(a) * r, 50 + math.sin(a) * r);
  });
}

String _radialWavePath(
  int lobes,
  double rOuter,
  double rInner, [
  double rotateDeg = -90,
  double tension = 0.19,
  double rxScale = 1,
  double ryScale = 1,
]) {
  final total = lobes * 2;
  final rad0 = (rotateDeg * math.pi) / 180;
  final pts = List.generate(total, (i) {
    final a = rad0 + (i * math.pi) / lobes;
    final r = i.isEven ? rOuter : rInner;
    return MorphPoint(50 + math.cos(a) * r * rxScale, 50 + math.sin(a) * r * ryScale);
  });
  return _closedSmoothPath(pts, tension);
}

String _superellipseSquirclePath([double r = 44, double exp = 4.6, double skewX = 0]) {
  const samples = 24;
  final pts = List.generate(samples, (i) {
    final t = (i * 2 * math.pi) / samples;
    final ct = math.cos(t);
    final st = math.sin(t);
    final xRaw = ct.sign * math.pow(ct.abs(), 2 / exp) * r;
    final yRaw = st.sign * math.pow(st.abs(), 2 / exp) * r;
    return MorphPoint(50 + xRaw + (-yRaw / r) * skewX, 50 + yRaw);
  });
  return _closedSmoothPath(pts, 0.16);
}

String _tiltedEllipsePath(double rx, double ry, [double angleDeg = -45]) {
  final rad = (angleDeg * math.pi) / 180;
  final cos = math.cos(rad);
  final sin = math.sin(rad);
  const count = 16;
  final pts = List.generate(count, (i) {
    final t = (i * 2 * math.pi) / count;
    final px = rx * math.cos(t);
    final py = ry * math.sin(t);
    return MorphPoint(50 + px * cos - py * sin, 50 + px * sin + py * cos);
  });
  return _closedSmoothPath(pts, 0.167);
}

String _tiltedCapsulePath(double halfSpan, double radius, [double angleDeg = -45]) {
  final rad = (angleDeg * math.pi) / 180;
  final ux = math.cos(rad);
  final uy = math.sin(rad);
  final nx = -uy;
  final ny = ux;
  final c1x = 50 - ux * halfSpan;
  final c1y = 50 - uy * halfSpan;
  final c2x = 50 + ux * halfSpan;
  final c2y = 50 + uy * halfSpan;
  final p1 = MorphPoint(c1x + nx * radius, c1y + ny * radius);
  final p2 = MorphPoint(c2x + nx * radius, c2y + ny * radius);
  final p3 = MorphPoint(c2x - nx * radius, c2y - ny * radius);
  final p4 = MorphPoint(c1x - nx * radius, c1y - ny * radius);
  return [
    'M ${_fmt(p1.x)},${_fmt(p1.y)}',
    'L ${_fmt(p2.x)},${_fmt(p2.y)}',
    'A ${_fmt(radius)},${_fmt(radius)} 0 1,0 ${_fmt(p3.x)},${_fmt(p3.y)}',
    'L ${_fmt(p4.x)},${_fmt(p4.y)}',
    'A ${_fmt(radius)},${_fmt(radius)} 0 1,0 ${_fmt(p1.x)},${_fmt(p1.y)}',
    'Z',
  ].join(' ');
}

final Map<M3ShapeName, String> _shapePathStrings = {
  M3ShapeName.circle: 'M 50,4 A 46,46 0 1,1 49.99,4 Z',
  M3ShapeName.square: _superellipseSquirclePath(44, 4.8, 0),
  M3ShapeName.slanted: _superellipseSquirclePath(41, 4.8, 8.5),
  M3ShapeName.arch:
      'M 10,50 A 40,42 0 0,1 90,50 V 74 Q 90,90 74,90 H 26 Q 10,90 10,74 Z',
  M3ShapeName.semicircle:
      'M 6,62 A 44,42 0 0,1 94,62 V 70 Q 94,82 82,82 H 18 Q 6,82 6,70 Z',
  M3ShapeName.oval: _tiltedEllipsePath(47, 29, -45),
  M3ShapeName.pill: _tiltedCapsulePath(15, 29, -45),
  M3ShapeName.triangle: _roundedPolyPath(
    const [MorphPoint(50, 8), MorphPoint(92, 82), MorphPoint(8, 82)],
    0.16,
  ),
  M3ShapeName.arrow: _closedSmoothPath(
    const [
      MorphPoint(50, 10),
      MorphPoint(70, 40),
      MorphPoint(92, 74),
      MorphPoint(76, 84),
      MorphPoint(50, 74),
      MorphPoint(24, 84),
      MorphPoint(8, 74),
      MorphPoint(30, 40),
    ],
    0.16,
  ),
  M3ShapeName.fan:
      'M 10,20 Q 10,8 22,8 H 24 A 68,68 0 0,1 92,76 V 78 Q 92,90 80,90 H 24 Q 10,90 10,76 Z',
  M3ShapeName.diamond: _roundedPolyPath(
    const [
      MorphPoint(50, 5),
      MorphPoint(86, 50),
      MorphPoint(50, 95),
      MorphPoint(14, 50),
    ],
    0.22,
  ),
  M3ShapeName.clamshell: _roundedPolyPath(
    const [
      MorphPoint(28, 18),
      MorphPoint(72, 18),
      MorphPoint(95, 50),
      MorphPoint(72, 82),
      MorphPoint(28, 82),
      MorphPoint(5, 50),
    ],
    0.24,
  ),
  M3ShapeName.pentagon: _roundedPolyPath(_regularPolyPoints(5, 46, -90), 0.16),
  M3ShapeName.gem: _roundedPolyPath(
    const [
      MorphPoint(50, 6),
      MorphPoint(88, 26),
      MorphPoint(84, 74),
      MorphPoint(50, 94),
      MorphPoint(16, 74),
      MorphPoint(12, 26),
    ],
    0.22,
  ),
  M3ShapeName.verySunny: _radialWavePath(8, 46, 33, -90, 0.2),
  M3ShapeName.sunny: _radialWavePath(8, 46, 38, -67.5, 0.16),
  M3ShapeName.cookie4: _radialWavePath(4, 46, 34.5, -45, 0.22),
  M3ShapeName.cookie6: _radialWavePath(6, 46, 38.5, -90, 0.2),
  M3ShapeName.cookie7: _radialWavePath(7, 46, 39.5, -90, 0.2),
  M3ShapeName.cookie9: _radialWavePath(9, 46, 40.5, -90, 0.2),
  M3ShapeName.cookie12: _radialWavePath(12, 46, 41.5, -90, 0.2),
  M3ShapeName.clover4:
      'M 50,15.36 A 24.5,24.5 0 1,1 84.64,50 A 24.5,24.5 0 1,1 50,84.64 A 24.5,24.5 0 1,1 15.36,50 A 24.5,24.5 0 1,1 50,15.36 Z',
  M3ShapeName.clover8: _radialWavePath(8, 45.5, 36.5, -90, 0.22),
  M3ShapeName.burst: _closedSmoothPath(_starPoints(12, 47, 29, -90), 0.04),
  M3ShapeName.softBurst: _radialWavePath(10, 46, 34, -90, 0.14),
  M3ShapeName.boom: _closedSmoothPath(_starPoints(15, 48, 21, -90), 0.03),
  M3ShapeName.softBoom: _radialWavePath(16, 46, 26.5, -90, 0.15),
  M3ShapeName.flower: _radialWavePath(8, 46, 28, -90, 0.21),
  M3ShapeName.puffy: _radialWavePath(10, 45.5, 37.5, -90, 0.22, 1.06, 0.88),
  M3ShapeName.puffyDiamond:
      'M 64.14,35.86 A 20,20 0 1,0 35.86,35.86 A 20,20 0 1,0 35.86,64.14 A 20,20 0 1,0 64.14,64.14 A 20,20 0 1,0 64.14,35.86 Z',
  M3ShapeName.ghost:
      'M 10,50 A 40,42 0 0,1 90,50 V 72 C 90,90 74,94 63,86 C 55,80 45,80 37,86 C 26,94 10,90 10,72 Z',
  M3ShapeName.pixelCircle:
      'M 36,8 H 64 V 16 H 76 V 24 H 84 V 36 H 92 V 64 H 84 V 76 H 76 V 84 H 64 V 92 H 36 V 84 H 24 V 76 H 16 V 64 H 8 V 36 H 16 V 24 H 24 V 16 H 36 Z',
  M3ShapeName.pixelTriangle:
      'M 14,8 H 28 V 18 H 42 V 28 H 58 V 38 H 74 V 44 H 88 V 56 H 74 V 62 H 58 V 72 H 42 V 82 H 28 V 92 H 14 Z',
  M3ShapeName.bun:
      'M 20.1,50 A 18,18 0 0,1 26,15 H 74 A 18,18 0 0,1 79.9,50 A 18,18 0 0,1 74,85 H 26 A 18,18 0 0,1 20.1,50 Z',
  M3ShapeName.heart:
      'M 50,90 C 46,87 9,59 9,33 C 9,17 21,8 34,8 C 42,8 47,12 50,18 C 53,12 58,8 66,8 C 79,8 91,17 91,33 C 91,59 54,87 50,90 Z',
  M3ShapeName.rect: 'M 4,4 H 96 V 96 H 4 Z',
};

String getM3ShapePathString(M3ShapeName shape) =>
    _shapePathStrings[shape] ?? _shapePathStrings[M3ShapeName.rect]!;

final Map<M3ShapeName, Path> _parsedShapeCache = {};

Path getM3ShapePath(M3ShapeName shape) => _parsedShapeCache.putIfAbsent(
      shape,
      () => parseSvgPathData(getM3ShapePathString(shape)),
    );

const int _morphSampleCount = 72;
final Map<M3ShapeName, List<Offset>> _sampledLoopCache = {};

/// Equidistant clockwise closed loop resampling on `0..100` canvas, aligned at top `-pi/2`.
List<Offset> getSampledM3Loop(M3ShapeName shape) {
  return _sampledLoopCache.putIfAbsent(shape, () {
    final path = getM3ShapePath(shape);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) {
      return List.filled(_morphSampleCount, const Offset(50, 50));
    }
    final primaryMetric = metrics.reduce((a, b) => a.length >= b.length ? a : b);
    final len = primaryMetric.length;
    if (len < 1e-3) {
      return List.filled(_morphSampleCount, const Offset(50, 50));
    }
    var raw = List<Offset>.generate(_morphSampleCount, (i) {
      final pos = primaryMetric.getTangentForOffset((i * len) / _morphSampleCount);
      return pos?.position ?? const Offset(50, 50);
    });

    // Ensure clockwise winding in screen space (+area in y-down coords)
    double signedArea = 0;
    for (var i = 0; i < raw.length; i++) {
      final a = raw[i];
      final b = raw[(i + 1) % raw.length];
      signedArea += a.dx * b.dy - b.dx * a.dy;
    }
    if (signedArea < 0) {
      raw = raw.reversed.toList();
    }

    // Align index 0 closest to top (-pi/2 from (50, 50))
    int bestIdx = 0;
    double bestDiff = double.infinity;
    for (var i = 0; i < raw.length; i++) {
      final p = raw[i];
      var diff = (math.atan2(p.dy - 50, p.dx - 50) - (-math.pi / 2)).abs();
      if (diff > math.pi) diff = 2 * math.pi - diff;
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    if (bestIdx == 0) return raw;
    return [...raw.sublist(bestIdx), ...raw.sublist(0, bestIdx)];
  });
}

Path buildLoopPath(List<Offset> pts) {
  final n = pts.length;
  final path = Path();
  if (n < 3) return path;
  path.moveTo(pts[0].dx, pts[0].dy);
  for (var i = 0; i < n; i++) {
    final p0 = pts[(i - 1 + n) % n];
    final p1 = pts[i];
    final p2 = pts[(i + 1) % n];
    final p3 = pts[(i + 2) % n];
    final c1x = p1.dx + (p2.dx - p0.dx) / 6;
    final c1y = p1.dy + (p2.dy - p0.dy) / 6;
    final c2x = p2.dx - (p3.dx - p1.dx) / 6;
    final c2y = p2.dy - (p3.dy - p1.dy) / 6;
    path.cubicTo(c1x, c1y, c2x, c2y, p2.dx, p2.dy);
  }
  path.close();
  return path;
}

/// Morphs smoothly between [from] and [to] at [t] in `0..1` inside `0..100` coordinate space.
Path morphM3ShapePath(M3ShapeName from, M3ShapeName to, double t) {
  final clamped = t.clamp(0.0, 1.0);
  if (clamped <= 0.002) return getM3ShapePath(from);
  if (clamped >= 0.998) return getM3ShapePath(to);
  final a = getSampledM3Loop(from);
  final b = getSampledM3Loop(to);
  final interp = List<Offset>.generate(
    math.min(a.length, b.length),
    (i) => Offset.lerp(a[i], b[i], clamped)!,
  );
  return buildLoopPath(interp);
}
