import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'svg_path_parser.dart';

class VlIconNode {
  const VlIconNode._({
    required this.kind,
    this.d,
    this.cx,
    this.cy,
    this.r,
    this.x,
    this.y,
    this.width,
    this.height,
    this.rx,
    this.x1,
    this.y1,
    this.x2,
    this.y2,
    this.points,
    this.stroke = true,
    this.strokeWidth = 1.4,
    this.fill = false,
    this.fillOpacity = 1.0,
    this.dashArray,
  });

  const VlIconNode.path(
    String d, {
    double strokeWidth = 1.4,
    bool stroke = true,
    bool fill = false,
    double fillOpacity = 1.0,
    List<double>? dashArray,
  }) : this._(
         kind: VlIconNodeKind.path,
         d: d,
         strokeWidth: strokeWidth,
         stroke: stroke,
         fill: fill,
         fillOpacity: fillOpacity,
         dashArray: dashArray,
       );

  const VlIconNode.circle(
    double cx,
    double cy,
    double r, {
    double strokeWidth = 1.35,
    bool stroke = true,
    bool fill = false,
    double fillOpacity = 1.0,
    List<double>? dashArray,
  }) : this._(
         kind: VlIconNodeKind.circle,
         cx: cx,
         cy: cy,
         r: r,
         strokeWidth: strokeWidth,
         stroke: stroke,
         fill: fill,
         fillOpacity: fillOpacity,
         dashArray: dashArray,
       );

  const VlIconNode.rect(
    double x,
    double y,
    double width,
    double height, {
    double rx = 0,
    double strokeWidth = 1.35,
    bool stroke = true,
    bool fill = false,
    double fillOpacity = 1.0,
  }) : this._(
         kind: VlIconNodeKind.rect,
         x: x,
         y: y,
         width: width,
         height: height,
         rx: rx,
         strokeWidth: strokeWidth,
         stroke: stroke,
         fill: fill,
         fillOpacity: fillOpacity,
       );

  const VlIconNode.line(
    double x1,
    double y1,
    double x2,
    double y2, {
    double strokeWidth = 1.45,
  }) : this._(
         kind: VlIconNodeKind.line,
         x1: x1,
         y1: y1,
         x2: x2,
         y2: y2,
         strokeWidth: strokeWidth,
       );

  const VlIconNode.polygon(
    List<Offset> points, {
    double strokeWidth = 1.35,
    bool stroke = true,
    bool fill = false,
    double fillOpacity = 1.0,
  }) : this._(
         kind: VlIconNodeKind.polygon,
         points: points,
         strokeWidth: strokeWidth,
         stroke: stroke,
         fill: fill,
         fillOpacity: fillOpacity,
       );

  final VlIconNodeKind kind;
  final String? d;
  final double? cx;
  final double? cy;
  final double? r;
  final double? x;
  final double? y;
  final double? width;
  final double? height;
  final double? rx;
  final double? x1;
  final double? y1;
  final double? x2;
  final double? y2;
  final List<Offset>? points;
  final bool stroke;
  final double strokeWidth;
  final bool fill;
  final double fillOpacity;
  final List<double>? dashArray;

  static final Expando<Path> _basePathCache = Expando<Path>('vlIconBasePath');
  static final Expando<Path> _dashedPathCache = Expando<Path>(
    'vlIconDashedPath',
  );

  Path buildPath() {
    final cached = _basePathCache[this];
    if (cached != null) return cached;
    final Path built;
    switch (kind) {
      case VlIconNodeKind.path:
        built = parseSvgPathData(d ?? '');
      case VlIconNodeKind.circle:
        built = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx!, cy!), radius: r!));
      case VlIconNodeKind.rect:
        final rect = Rect.fromLTWH(x!, y!, width!, height!);
        if ((rx ?? 0) > 0) {
          built = Path()..addRRect(RRect.fromRectXY(rect, rx!, rx!));
        } else {
          built = Path()..addRect(rect);
        }
      case VlIconNodeKind.line:
        built = Path()
          ..moveTo(x1!, y1!)
          ..lineTo(x2!, y2!);
      case VlIconNodeKind.polygon:
        final pts = points ?? const [];
        final path = Path();
        if (pts.isNotEmpty) {
          path.moveTo(pts.first.dx, pts.first.dy);
          for (var i = 1; i < pts.length; i++) {
            path.lineTo(pts[i].dx, pts[i].dy);
          }
          path.close();
        }
        built = path;
    }
    _basePathCache[this] = built;
    return built;
  }

  Path buildStrokePath() {
    final base = buildPath();
    final dashes = dashArray;
    if (dashes == null || dashes.isEmpty) return base;
    final cached = _dashedPathCache[this];
    if (cached != null) return cached;
    final dashed = createDashedPath(base, dashes);
    _dashedPathCache[this] = dashed;
    return dashed;
  }
}

enum VlIconNodeKind { path, circle, rect, line, polygon }

class VlIconCategory {
  const VlIconCategory({
    required this.id,
    required this.label,
    required this.icons,
  });

  final String id;
  final String label;
  final List<String> icons;
}

final Map<String, List<VlIconNode>> vlIconRegistry = {
  'files': const [
    VlIconNode.rect(2, 2, 8, 10, strokeWidth: 1.4),
    VlIconNode.path('M10 5H13.5V14H5.5V12'),
  ],
  'search': const [
    VlIconNode.circle(7, 7, 4.5, strokeWidth: 1.5),
    VlIconNode.line(10.4, 10.4, 14, 14, strokeWidth: 1.6),
  ],
  'folder': const [
    VlIconNode.path('M1.5 3H6.2L7.7 4.8H14.5V13H1.5V3Z', strokeWidth: 1.35),
  ],
  'folder-open': const [
    VlIconNode.path(
      'M1.5 3H6.2L7.7 4.8H13.5V7H3.2L1.5 13V3Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.path('M1.5 13L3.2 7H14.8L13.1 13H1.5Z', strokeWidth: 1.35),
  ],
  'doc': const [
    VlIconNode.path('M3 1.5H10L13 4.5V14.5H3V1.5Z', strokeWidth: 1.35),
    VlIconNode.path('M10 1.5V4.5H13', strokeWidth: 1.35),
    VlIconNode.line(5.2, 7.5, 10.8, 7.5, strokeWidth: 1.2),
    VlIconNode.line(5.2, 10.5, 9.2, 10.5, strokeWidth: 1.2),
  ],
  'book': const [
    VlIconNode.rect(2.2, 2, 11.6, 12),
    VlIconNode.line(5.5, 2, 5.5, 14, strokeWidth: 1.35),
    VlIconNode.line(7.8, 5.5, 11.4, 5.5, strokeWidth: 1.2),
    VlIconNode.line(7.8, 8.5, 11.4, 8.5, strokeWidth: 1.2),
  ],
  'tree': const [
    VlIconNode.line(2, 3.5, 14, 3.5, strokeWidth: 1.4),
    VlIconNode.line(5, 8, 14, 8, strokeWidth: 1.4),
    VlIconNode.line(5, 12.5, 14, 12.5, strokeWidth: 1.4),
    VlIconNode.path('M2.5 5V12.5H4.2', strokeWidth: 1.2),
  ],
  'tiles': const [
    VlIconNode.rect(2, 2, 5, 5),
    VlIconNode.rect(9, 2, 5, 5),
    VlIconNode.rect(2, 9, 5, 5),
    VlIconNode.rect(9, 9, 5, 5),
  ],
  'chevron-right': const [
    VlIconNode.path('M6 3.5L10.5 8L6 12.5', strokeWidth: 1.45),
  ],
  'chevron-left': const [
    VlIconNode.path('M10 3.5L5.5 8L10 12.5', strokeWidth: 1.45),
  ],
  'chevron-down': const [
    VlIconNode.path('M3.5 6L8 10.5L12.5 6', strokeWidth: 1.45),
  ],
  'chevron-up': const [
    VlIconNode.path('M3.5 10L8 5.5L12.5 10', strokeWidth: 1.45),
  ],
  'close': const [
    VlIconNode.line(4, 4, 12, 12, strokeWidth: 1.5),
    VlIconNode.line(12, 4, 4, 12, strokeWidth: 1.5),
  ],
  'panel-left': const [
    VlIconNode.rect(1.5, 2.5, 13, 11),
    VlIconNode.line(5.8, 2.5, 5.8, 13.5, strokeWidth: 1.35),
    VlIconNode.rect(
      2.2,
      3.2,
      3,
      9.6,
      stroke: false,
      fill: true,
      fillOpacity: 0.4,
    ),
  ],
  'panel-right': const [
    VlIconNode.rect(1.5, 2.5, 13, 11),
    VlIconNode.line(10.2, 2.5, 10.2, 13.5, strokeWidth: 1.35),
    VlIconNode.rect(
      10.8,
      3.2,
      3,
      9.6,
      stroke: false,
      fill: true,
      fillOpacity: 0.4,
    ),
  ],
  'sun': const [
    VlIconNode.circle(8, 8, 3, strokeWidth: 1.45),
    VlIconNode.line(8, 1.2, 8, 3),
    VlIconNode.line(8, 13, 8, 14.8),
    VlIconNode.line(1.2, 8, 3, 8),
    VlIconNode.line(13, 8, 14.8, 8),
    VlIconNode.line(3.2, 3.2, 4.5, 4.5),
    VlIconNode.line(11.5, 11.5, 12.8, 12.8),
    VlIconNode.line(12.8, 3.2, 11.5, 4.5),
    VlIconNode.line(4.5, 11.5, 3.2, 12.8),
  ],
  'moon': const [
    VlIconNode.path(
      'M12.6 9.8A5.2 5.2 0 0 1 6.2 3.4A5.5 5.5 0 1 0 12.6 9.8Z',
      strokeWidth: 1.45,
    ),
  ],
  'comment': const [
    VlIconNode.path('M2 2.5H14V11H6.5L3 14V11H2V2.5Z', strokeWidth: 1.35),
    VlIconNode.line(5, 5.8, 11, 5.8, strokeWidth: 1.25),
    VlIconNode.line(5, 8.2, 9, 8.2, strokeWidth: 1.25),
  ],
  'settings': const [
    VlIconNode.circle(8, 8, 2.4),
    VlIconNode.circle(8, 8, 5.1, strokeWidth: 1.35, dashArray: [2.4, 1.6]),
  ],
  'expand': const [
    VlIconNode.path('M4 6L8 2.5L12 6'),
    VlIconNode.path('M4 10L8 13.5L12 10'),
  ],
  'collapse': const [
    VlIconNode.path('M4 3L8 6.5L12 3'),
    VlIconNode.path('M4 13L8 9.5L12 13'),
  ],
  'arrow-left': const [
    VlIconNode.line(13, 8, 3.5, 8),
    VlIconNode.path('M7.5 4L3.5 8L7.5 12', strokeWidth: 1.45),
  ],
  'arrow-right': const [
    VlIconNode.line(3, 8, 12.5, 8),
    VlIconNode.path('M8.5 4L12.5 8L8.5 12', strokeWidth: 1.45),
  ],
  'arrow-up': const [
    VlIconNode.line(8, 13, 8, 3.5),
    VlIconNode.path('M4 7.5L8 3.5L12 7.5', strokeWidth: 1.45),
  ],
  'arrow-down': const [
    VlIconNode.line(8, 3, 8, 12.5),
    VlIconNode.path('M4 8.5L8 12.5L12 8.5', strokeWidth: 1.45),
  ],
  'reset': const [
    VlIconNode.path('M2.5 5.5V2.5H5.5'),
    VlIconNode.path('M10.5 2.5H13.5V5.5'),
    VlIconNode.path('M13.5 10.5V13.5H10.5'),
    VlIconNode.path('M5.5 13.5H2.5V10.5'),
    VlIconNode.circle(8, 8, 1.5),
  ],
  'refresh': const [
    VlIconNode.path('M12.5 8A4.5 4.5 0 1 1 11.2 4.8'),
    VlIconNode.path('M11.5 2V5.2H8.3'),
  ],
  'curve': const [
    VlIconNode.path('M2 13.5H14', strokeWidth: 1.35),
    VlIconNode.path('M2 13.5V2.5', strokeWidth: 1.35),
    VlIconNode.path(
      'M2.5 12C4.2 12 5.2 4 7.2 4C9.2 4 10.6 9.8 14 10.8',
      strokeWidth: 1.5,
    ),
    VlIconNode.circle(7.2, 4, 1.4, stroke: false, fill: true),
  ],
  'clock': const [
    VlIconNode.circle(8, 8, 5.6),
    VlIconNode.path('M8 4.6V8.2L10.6 9.8'),
  ],
  'flask': const [
    VlIconNode.path('M6 2H10M6.8 2V5.8L3 13.2H13L9.2 5.8V2', strokeWidth: 1.35),
    VlIconNode.line(4.8, 10.2, 11.2, 10.2, strokeWidth: 1.25),
  ],
  'calendar': const [
    VlIconNode.rect(2, 3.2, 12, 10.6),
    VlIconNode.line(2, 6.4, 14, 6.4, strokeWidth: 1.35),
    VlIconNode.line(5.2, 1.8, 5.2, 4.4, strokeWidth: 1.4),
    VlIconNode.line(10.8, 1.8, 10.8, 4.4, strokeWidth: 1.4),
    VlIconNode.rect(4.8, 8.6, 2.2, 2.2, stroke: false, fill: true),
    VlIconNode.rect(9, 8.6, 2.2, 2.2, stroke: false, fill: true),
  ],
  'biotech': const [
    VlIconNode.circle(8, 4.2, 2.2, strokeWidth: 1.35),
    VlIconNode.path('M8 6.4V11.2', strokeWidth: 1.35),
    VlIconNode.path('M4.2 13.5H11.8', strokeWidth: 1.45),
    VlIconNode.path('M5.5 9.2H10.5', strokeWidth: 1.35),
  ],
  'sliders': const [
    VlIconNode.line(2, 4.5, 4.2, 4.5, strokeWidth: 1.35),
    VlIconNode.line(7.8, 4.5, 14, 4.5, strokeWidth: 1.35),
    VlIconNode.circle(6, 4.5, 1.7, strokeWidth: 1.35),
    VlIconNode.line(2, 11.5, 8.4, 11.5, strokeWidth: 1.35),
    VlIconNode.line(12, 11.5, 14, 11.5, strokeWidth: 1.35),
    VlIconNode.circle(10.2, 11.5, 1.7, strokeWidth: 1.35),
  ],
  'plus': const [
    VlIconNode.line(8, 3, 8, 13, strokeWidth: 1.6),
    VlIconNode.line(3, 8, 13, 8, strokeWidth: 1.6),
  ],
  'minus': const [VlIconNode.line(3, 8, 13, 8, strokeWidth: 1.6)],
  'window-minimize': const [VlIconNode.line(3, 8, 13, 8, strokeWidth: 1.35)],
  'window-maximize': const [VlIconNode.rect(3, 3, 10, 10, strokeWidth: 1.35)],
  'window-restore': const [
    VlIconNode.rect(5, 3, 8, 8, strokeWidth: 1.35),
    VlIconNode.rect(3, 5, 8, 8, strokeWidth: 1.35),
  ],
  'pill': const [
    VlIconNode.rect(2.2, 5, 11.6, 6, rx: 3),
    VlIconNode.line(8, 5, 8, 11, strokeWidth: 1.35),
  ],
  'edit': const [
    VlIconNode.path(
      'M2.5 13.5H5.5L13 6L10 3L2.5 10.5V13.5Z',
      strokeWidth: 1.35,
    ),
  ],
  'trash': const [
    VlIconNode.line(2.5, 4.2, 13.5, 4.2, strokeWidth: 1.35),
    VlIconNode.path('M5.6 4.2V2.4H10.4V4.2', strokeWidth: 1.35),
    VlIconNode.path('M4.2 4.2L4.8 13.5H11.2L11.8 4.2', strokeWidth: 1.35),
  ],
  'play': const [
    VlIconNode.path(
      'M4.5 3L13 8L4.5 13V3Z',
      strokeWidth: 1.35,
      fill: true,
      fillOpacity: 0.2,
    ),
  ],
  'check': const [VlIconNode.path('M3 8.2L6.5 11.7L13 4.5', strokeWidth: 1.6)],
  'download': const [
    VlIconNode.line(8, 2.5, 8, 10.5),
    VlIconNode.path('M4.8 7.5L8 10.7L11.2 7.5', strokeWidth: 1.45),
    VlIconNode.line(2.5, 13.5, 13.5, 13.5),
  ],
  'upload': const [
    VlIconNode.line(8, 10.5, 8, 2.5),
    VlIconNode.path('M4.8 5.7L8 2.5L11.2 5.7', strokeWidth: 1.45),
    VlIconNode.line(2.5, 13.5, 13.5, 13.5),
  ],
  'bell': const [
    VlIconNode.path(
      'M4.2 10.5V7.2A3.8 3.8 0 0 1 11.8 7.2V10.5L13.2 12H2.8L4.2 10.5Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.path('M6.5 13.5A1.5 1.5 0 0 0 9.5 13.5', strokeWidth: 1.35),
  ],
  'home': const [
    VlIconNode.path(
      'M2.2 7.6L8 2.5L13.8 7.6V13.8H10V9.6H6V13.8H2.2V7.6Z',
      strokeWidth: 1.35,
    ),
  ],
  'menu': const [
    VlIconNode.line(2.2, 4.2, 13.8, 4.2),
    VlIconNode.line(2.2, 8, 13.8, 8),
    VlIconNode.line(2.2, 11.8, 13.8, 11.8),
  ],
  'external-link': const [
    VlIconNode.path('M9.5 2.5H13.5V6.5'),
    VlIconNode.line(13.5, 2.5, 7.5, 8.5),
    VlIconNode.path('M11.5 9V13.5H2.5V4.5H7', strokeWidth: 1.35),
  ],
  'link': const [
    VlIconNode.path('M6.8 9.2L9.2 6.8', strokeWidth: 1.4),
    VlIconNode.path(
      'M5.5 10.5L4.2 11.8A2.4 2.4 0 0 1 4.2 8.4L6.2 6.4A2.4 2.4 0 0 1 9.6 6.4',
    ),
    VlIconNode.path(
      'M10.5 5.5L11.8 4.2A2.4 2.4 0 0 1 11.8 7.6L9.8 9.6A2.4 2.4 0 0 1 6.4 9.6',
    ),
  ],
  'compass': const [
    VlIconNode.circle(8, 8, 6),
    VlIconNode.polygon(
      [
        Offset(10.6, 5.4),
        Offset(6.6, 6.8),
        Offset(5.4, 10.6),
        Offset(9.4, 9.2),
      ],
      strokeWidth: 1.25,
      fill: true,
      fillOpacity: 0.2,
    ),
  ],
  'copy': const [
    VlIconNode.rect(5.2, 5.2, 8.3, 8.3),
    VlIconNode.path('M10.8 5.2V2.5H2.5V10.8H5.2', strokeWidth: 1.35),
  ],
  'share': const [
    VlIconNode.circle(12, 3.4, 1.7),
    VlIconNode.circle(4, 8, 1.7),
    VlIconNode.circle(12, 12.6, 1.7),
    VlIconNode.line(5.5, 7.1, 10.5, 4.3, strokeWidth: 1.3),
    VlIconNode.line(5.5, 8.9, 10.5, 11.7, strokeWidth: 1.3),
  ],
  'filter': const [
    VlIconNode.path(
      'M2 3H14L9.4 8.5V13.2L6.6 11.8V8.5L2 3Z',
      strokeWidth: 1.35,
    ),
  ],
  'sort': const [
    VlIconNode.line(5, 2.8, 5, 13.2),
    VlIconNode.path('M2.6 5.2L5 2.8L7.4 5.2'),
    VlIconNode.line(11, 13.2, 11, 2.8),
    VlIconNode.path('M8.6 10.8L11 13.2L13.4 10.8'),
  ],
  'more-horizontal': const [
    VlIconNode.circle(3.5, 8, 1.2, stroke: false, fill: true),
    VlIconNode.circle(8, 8, 1.2, stroke: false, fill: true),
    VlIconNode.circle(12.5, 8, 1.2, stroke: false, fill: true),
  ],
  'more-vertical': const [
    VlIconNode.circle(8, 3.5, 1.2, stroke: false, fill: true),
    VlIconNode.circle(8, 8, 1.2, stroke: false, fill: true),
    VlIconNode.circle(8, 12.5, 1.2, stroke: false, fill: true),
  ],
  'eye': const [
    VlIconNode.path(
      'M1.6 8C3.1 5 5.4 3.6 8 3.6C10.6 3.6 12.9 5 14.4 8C12.9 11 10.6 12.4 8 12.4C5.4 12.4 3.1 11 1.6 8Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.circle(8, 8, 1.9),
  ],
  'eye-off': const [
    VlIconNode.path(
      'M1.6 8C3.1 5 5.4 3.6 8 3.6C10.6 3.6 12.9 5 14.4 8C12.9 11 10.6 12.4 8 12.4C5.4 12.4 3.1 11 1.6 8Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.line(2.5, 2.5, 13.5, 13.5, strokeWidth: 1.45),
  ],
  'lock': const [
    VlIconNode.rect(3.2, 7, 9.6, 6.8),
    VlIconNode.path('M5.2 7V4.8A2.8 2.8 0 0 1 10.8 4.8V7', strokeWidth: 1.35),
    VlIconNode.circle(8, 10.4, 1.0, stroke: false, fill: true),
  ],
  'unlock': const [
    VlIconNode.rect(3.2, 7, 9.6, 6.8),
    VlIconNode.path('M5.2 7V4.8A2.8 2.8 0 0 1 10.4 3.6', strokeWidth: 1.35),
  ],
  'pin': const [
    VlIconNode.path(
      'M5 2.5H11L10.2 7.2L12.5 9.2H3.5L5.8 7.2L5 2.5Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.line(8, 9.2, 8, 14.2),
  ],
  'bookmark': const [
    VlIconNode.path('M3.8 2.2H12.2V14L8 11.2L3.8 14V2.2Z', strokeWidth: 1.35),
  ],
  'heart': const [
    VlIconNode.path(
      'M8 13.4C8 13.4 2.2 9.6 2.2 5.7A3.1 3.1 0 0 1 8 4.2A3.1 3.1 0 0 1 13.8 5.7C13.8 9.6 8 13.4 8 13.4Z',
      strokeWidth: 1.35,
    ),
  ],
  'star': const [
    VlIconNode.polygon([
      Offset(8, 1.8),
      Offset(9.9, 5.6),
      Offset(14.1, 6.2),
      Offset(11, 9.2),
      Offset(11.8, 13.4),
      Offset(8, 11.4),
      Offset(4.2, 13.4),
      Offset(5, 9.2),
      Offset(1.9, 6.2),
      Offset(6.1, 5.6),
    ], strokeWidth: 1.3),
  ],
  'send': const [
    VlIconNode.path('M2 8L14 2.5L10.5 14L7.8 9.2L2 8Z', strokeWidth: 1.35),
    VlIconNode.line(7.8, 9.2, 14, 2.5, strokeWidth: 1.25),
  ],
  'info': const [
    VlIconNode.circle(8, 8, 5.8),
    VlIconNode.line(8, 7.2, 8, 11.2, strokeWidth: 1.5),
    VlIconNode.circle(8, 4.8, 0.9, stroke: false, fill: true),
  ],
  'warning': const [
    VlIconNode.polygon([
      Offset(8, 2.2),
      Offset(14.2, 13.2),
      Offset(1.8, 13.2),
    ], strokeWidth: 1.35),
    VlIconNode.line(8, 6.2, 8, 9.6, strokeWidth: 1.45),
    VlIconNode.circle(8, 11.4, 0.85, stroke: false, fill: true),
  ],
  'alert-circle': const [
    VlIconNode.circle(8, 8, 5.8),
    VlIconNode.line(8, 4.8, 8, 8.8, strokeWidth: 1.5),
    VlIconNode.circle(8, 11.1, 0.9, stroke: false, fill: true),
  ],
  'check-circle': const [
    VlIconNode.circle(8, 8, 5.8),
    VlIconNode.path('M5.3 8.2L7.2 10.1L10.9 6.1', strokeWidth: 1.45),
  ],
  'help-circle': const [
    VlIconNode.circle(8, 8, 5.8),
    VlIconNode.path(
      'M6.3 6.2A1.8 1.8 0 0 1 9.8 6.8C9.8 8 8 8.3 8 9.5',
      strokeWidth: 1.35,
    ),
    VlIconNode.circle(8, 11.5, 0.85, stroke: false, fill: true),
  ],
  'sparkles': const [
    VlIconNode.path(
      'M8 2L9.2 6.8L14 8L9.2 9.2L8 14L6.8 9.2L2 8L6.8 6.8L8 2Z',
      strokeWidth: 1.25,
    ),
  ],
  'code': const [
    VlIconNode.path('M5.5 4.5L2 8L5.5 11.5'),
    VlIconNode.path('M10.5 4.5L14 8L10.5 11.5'),
    VlIconNode.line(9, 3.2, 7, 12.8, strokeWidth: 1.3),
  ],
  'terminal': const [
    VlIconNode.rect(1.8, 2.5, 12.4, 11),
    VlIconNode.path('M4.5 6L7 8L4.5 10'),
    VlIconNode.line(8.5, 10.5, 11.8, 10.5),
  ],
  'tag': const [
    VlIconNode.path(
      'M2.5 2.5H7.8L13.5 8.2L8.2 13.5L2.5 7.8V2.5Z',
      strokeWidth: 1.35,
    ),
    VlIconNode.circle(5.5, 5.5, 1.0, stroke: false, fill: true),
  ],
  'hash': const [
    VlIconNode.line(5.8, 2.5, 4.4, 13.5),
    VlIconNode.line(11.6, 2.5, 10.2, 13.5),
    VlIconNode.line(2.5, 5.8, 13.8, 5.8),
    VlIconNode.line(2.2, 10.2, 13.5, 10.2),
  ],
  'layers': const [
    VlIconNode.polygon([
      Offset(8, 2.2),
      Offset(14, 5.4),
      Offset(8, 8.6),
      Offset(2, 5.4),
    ], strokeWidth: 1.3),
    VlIconNode.path('M2 8.2L8 11.4L14 8.2', strokeWidth: 1.3),
    VlIconNode.path('M2 10.8L8 14L14 10.8', strokeWidth: 1.3),
  ],
  'palette': const [
    VlIconNode.circle(8, 8, 5.8),
    VlIconNode.circle(6, 6.2, 1.0, stroke: false, fill: true),
    VlIconNode.circle(10, 6.2, 1.0, stroke: false, fill: true),
    VlIconNode.circle(5.6, 9.6, 1.0, stroke: false, fill: true),
    VlIconNode.circle(10, 10.4, 1.3, strokeWidth: 1.2),
  ],
  'type': const [
    VlIconNode.line(3, 3.2, 13, 3.2, strokeWidth: 1.5),
    VlIconNode.line(8, 3.2, 8, 13.2, strokeWidth: 1.5),
    VlIconNode.line(5.8, 13.2, 10.2, 13.2, strokeWidth: 1.4),
  ],
  'layout': const [
    VlIconNode.rect(1.8, 2.2, 12.4, 11.6),
    VlIconNode.line(1.8, 5.6, 14.2, 5.6, strokeWidth: 1.3),
    VlIconNode.line(6, 5.6, 6, 13.8, strokeWidth: 1.3),
  ],
  'smartphone': const [
    VlIconNode.rect(4.2, 1.8, 7.6, 12.4),
    VlIconNode.line(6.6, 12.2, 9.4, 12.2, strokeWidth: 1.4),
  ],
  'tablet': const [
    VlIconNode.rect(2.6, 1.8, 10.8, 12.4),
    VlIconNode.line(6.6, 12.2, 9.4, 12.2, strokeWidth: 1.4),
  ],
  'monitor': const [
    VlIconNode.rect(1.8, 2.5, 12.4, 8.8),
    VlIconNode.line(8, 11.3, 8, 13.6),
    VlIconNode.line(5, 13.6, 11, 13.6),
  ],
  'grid': const [
    VlIconNode.rect(2, 2, 5, 5),
    VlIconNode.rect(9, 2, 5, 5),
    VlIconNode.rect(2, 9, 5, 5),
    VlIconNode.rect(9, 9, 5, 5),
  ],
  'list': const [
    VlIconNode.rect(2.2, 3.1, 1.8, 1.8, stroke: false, fill: true),
    VlIconNode.line(5.8, 4, 13.8, 4),
    VlIconNode.rect(2.2, 7.1, 1.8, 1.8, stroke: false, fill: true),
    VlIconNode.line(5.8, 8, 13.8, 8),
    VlIconNode.rect(2.2, 11.1, 1.8, 1.8, stroke: false, fill: true),
    VlIconNode.line(5.8, 12, 13.8, 12),
  ],
  'user': const [
    VlIconNode.circle(8, 5.2, 2.6),
    VlIconNode.path(
      'M3 13.5C3.4 10.7 5.5 9.2 8 9.2C10.5 9.2 12.6 10.7 13 13.5',
      strokeWidth: 1.4,
    ),
  ],
  'archive': const [
    VlIconNode.rect(2, 2.4, 12, 3.2),
    VlIconNode.path('M3 5.6V13.4H13V5.6', strokeWidth: 1.35),
    VlIconNode.line(6.2, 8.5, 9.8, 8.5, strokeWidth: 1.4),
  ],
  'rss': const [
    VlIconNode.circle(3.8, 12.2, 1.3, stroke: false, fill: true),
    VlIconNode.path('M2.8 7.5A5.7 5.7 0 0 1 8.5 13.2', strokeWidth: 1.4),
    VlIconNode.path('M2.8 3.2A10 10 0 0 1 12.8 13.2', strokeWidth: 1.4),
  ],
  'github': const [
    VlIconNode.path(
      'M6 13.5V11.2C4.2 11.6 3.7 10.4 3.7 10.4C3.3 9.4 2.7 9.1 2.7 9.1C1.9 8.6 2.8 8.6 2.8 8.6C3.7 8.7 4.2 9.5 4.2 9.5C5 10.8 6.2 10.4 6.6 10.2C6.7 9.6 6.9 9.2 7.2 9C5.5 8.8 3.7 8.1 3.7 5.2C3.7 4.4 4 3.7 4.5 3.2C4.4 3 4.1 2.2 4.6 1.2C4.6 1.2 5.3 1 6.7 2C7.3 1.8 8 1.7 8.7 1.7C9.4 1.7 10.1 1.8 10.7 2C12.1 1 12.8 1.2 12.8 1.2C13.3 2.2 13 3 12.9 3.2C13.4 3.7 13.7 4.4 13.7 5.2C13.7 8.1 11.9 8.8 10.2 9C10.5 9.3 10.8 9.9 10.8 10.8V13.5',
      strokeWidth: 1.25,
    ),
  ],
  'mail': const [
    VlIconNode.rect(1.8, 3.2, 12.4, 9.6),
    VlIconNode.path('M2.2 3.8L8 8.6L13.8 3.8', strokeWidth: 1.35),
  ],
  'globe': const [
    VlIconNode.circle(8, 8, 5.8, strokeWidth: 1.35),
    VlIconNode.line(2.2, 8, 13.8, 8, strokeWidth: 1.25),
    VlIconNode.path(
      'M8 2.2C10.1 4.4 10.1 11.6 8 13.8C5.9 11.6 5.9 4.4 8 2.2',
      strokeWidth: 1.25,
    ),
  ],
  'gesture': const [
    VlIconNode.circle(5, 5, 2.2),
    VlIconNode.path('M8.5 5H13.5M11.5 2.8L13.8 5L11.5 7.2'),
    VlIconNode.path('M5 8.8V13.2L8 11.4L11 13.2V8.8', strokeWidth: 1.3),
  ],
  'phone': const [
    VlIconNode.path(
      'M3.2 2.4H6.1L7.3 5.5L5.5 6.8C6.3 8.4 7.6 9.7 9.2 10.5L10.5 8.7L13.6 9.9V12.8C13.6 13.4 13.1 13.9 12.5 13.8C7.1 13.3 2.7 8.9 2.2 3.5C2.1 2.9 2.6 2.4 3.2 2.4Z',
      strokeWidth: 1.35,
    ),
  ],
  'undo': const [
    VlIconNode.path('M5.5 3.2L2.5 6.2L5.5 9.2', strokeWidth: 1.45),
    VlIconNode.path(
      'M2.8 6.2H9.6C11.8 6.2 13.4 7.7 13.4 9.7C13.4 11.7 11.8 13.2 9.6 13.2H6.5',
      strokeWidth: 1.45,
    ),
  ],
  'maximize': const [
    VlIconNode.path('M9.5 2.5H13.5V6.5', strokeWidth: 1.45),
    VlIconNode.line(13.3, 2.7, 9.2, 6.8, strokeWidth: 1.45),
    VlIconNode.path('M6.5 13.5H2.5V9.5', strokeWidth: 1.45),
    VlIconNode.line(2.7, 13.3, 6.8, 9.2, strokeWidth: 1.45),
  ],
};

const List<VlIconCategory> vlIconCategories = [
  VlIconCategory(
    id: 'navigation',
    label: '导航与布局',
    icons: [
      'home',
      'menu',
      'panel-left',
      'panel-right',
      'layout',
      'compass',
      'chevron-right',
      'chevron-left',
      'chevron-down',
      'chevron-up',
      'arrow-right',
      'arrow-left',
      'arrow-up',
      'arrow-down',
      'expand',
      'collapse',
      'maximize',
      'window-minimize',
      'window-maximize',
      'window-restore',
      'external-link',
      'link',
    ],
  ),
  VlIconCategory(
    id: 'files',
    label: '文档与视图',
    icons: [
      'files',
      'folder',
      'folder-open',
      'doc',
      'book',
      'tree',
      'tiles',
      'grid',
      'list',
      'archive',
      'tag',
      'hash',
      'layers',
      'code',
      'terminal',
    ],
  ),
  VlIconCategory(
    id: 'actions',
    label: '操作与交互',
    icons: [
      'search',
      'plus',
      'minus',
      'edit',
      'trash',
      'copy',
      'share',
      'play',
      'check',
      'close',
      'refresh',
      'undo',
      'reset',
      'download',
      'upload',
      'filter',
      'sort',
      'pin',
      'bookmark',
      'send',
      'more-horizontal',
      'more-vertical',
      'gesture',
    ],
  ),
  VlIconCategory(
    id: 'status',
    label: '状态与主题',
    icons: [
      'sun',
      'moon',
      'palette',
      'type',
      'settings',
      'sliders',
      'bell',
      'comment',
      'eye',
      'eye-off',
      'lock',
      'unlock',
      'heart',
      'star',
      'info',
      'warning',
      'alert-circle',
      'check-circle',
      'help-circle',
      'sparkles',
    ],
  ),
  VlIconCategory(
    id: 'domain',
    label: '科学、设备与社交',
    icons: [
      'curve',
      'clock',
      'flask',
      'calendar',
      'biotech',
      'pill',
      'smartphone',
      'tablet',
      'monitor',
      'globe',
      'user',
      'rss',
      'github',
      'mail',
    ],
  ),
];

void registerIcons(Map<String, List<VlIconNode>> custom) {
  vlIconRegistry.addAll(custom);
}

List<String> getAllIconNames() => vlIconRegistry.keys.toList();

class VlIcon extends StatelessWidget {
  const VlIcon(
    this.name, {
    super.key,
    this.size = 16,
    this.color,
    this.spin = false,
  });

  final String name;
  final double size;
  final Color? color;
  final bool spin;

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? const Color(0xFF575049);
    final nodes =
        vlIconRegistry[name] ?? vlIconRegistry['help-circle'] ?? const [];

    Widget icon = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VlIconPainter(nodes: nodes, color: effectiveColor),
      ),
    );

    if (spin) {
      icon = _SpinningIconHost(child: icon);
    }

    return ExcludeSemantics(child: icon);
  }
}

class _SpinningIconHost extends StatefulWidget {
  const _SpinningIconHost({required this.child});

  final Widget child;

  @override
  State<_SpinningIconHost> createState() => _SpinningIconHostState();
}

class _SpinningIconHostState extends State<_SpinningIconHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _spinCtrl,
      builder: (context, child) =>
          Transform.rotate(angle: _spinCtrl.value * 2 * math.pi, child: child),
      child: widget.child,
    );
  }
}

class _VlIconPainter extends CustomPainter {
  const _VlIconPainter({required this.nodes, required this.color});

  final List<VlIconNode> nodes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 16.0;
    final scaleY = size.height / 16.0;
    canvas.save();
    canvas.scale(scaleX, scaleY);

    Paint? fillPaint;
    Paint? strokePaint;
    for (final node in nodes) {
      if (node.fill) {
        fillPaint ??= Paint()..style = PaintingStyle.fill;
        fillPaint.color = color.withValues(alpha: color.a * node.fillOpacity);
        canvas.drawPath(node.buildPath(), fillPaint);
      }
      if (node.stroke) {
        strokePaint ??= Paint()
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        strokePaint.strokeWidth = node.strokeWidth;
        canvas.drawPath(node.buildStrokePath(), strokePaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VlIconPainter oldDelegate) =>
      oldDelegate.color != color || !identical(oldDelegate.nodes, nodes);
}
