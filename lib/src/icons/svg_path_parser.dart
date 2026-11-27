import 'dart:ui';

/// Pure Dart SVG path (`d`) and dashed stroke utilities for Valance icons & M3 shapes.
final RegExp _svgTokenRegex = RegExp(
  r'[a-zA-Z]|[-+]?(?:\d*\.\d+|\d+)(?:[eE][-+]?\d+)?',
);

final RegExp _cmdRegex = RegExp(r'^[a-zA-Z]$');

List<String> tokenizeSvgPath(String d) {
  return _svgTokenRegex.allMatches(d).map((m) => m.group(0)!).toList();
}

/// Parses an SVG path `d` string into a Flutter [Path].
Path parseSvgPathData(String d) {
  final path = Path();
  final tokens = tokenizeSvgPath(d);
  if (tokens.isEmpty) return path;

  int idx = 0;
  String cmd = '';
  String prevCmd = '';
  double curX = 0;
  double curY = 0;
  double startX = 0;
  double startY = 0;
  double lastCtrlX = 0;
  double lastCtrlY = 0;

  double readNum() {
    if (idx >= tokens.length) return 0;
    return double.tryParse(tokens[idx++]) ?? 0;
  }

  bool isCmdToken(int index) {
    return index < tokens.length && _cmdRegex.hasMatch(tokens[index]);
  }

  while (idx < tokens.length) {
    if (isCmdToken(idx)) {
      cmd = tokens[idx++];
    } else if (cmd.isEmpty) {
      idx++;
      continue;
    }

    switch (cmd) {
      case 'M':
      case 'm':
        {
          final rel = cmd == 'm';
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.moveTo(x, y);
          curX = x;
          curY = y;
          startX = x;
          startY = y;
          prevCmd = cmd;
          cmd = rel ? 'l' : 'L';
          break;
        }
      case 'L':
      case 'l':
        {
          final rel = cmd == 'l';
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.lineTo(x, y);
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'H':
      case 'h':
        {
          final rel = cmd == 'h';
          final x = readNum() + (rel ? curX : 0);
          path.lineTo(x, curY);
          curX = x;
          prevCmd = cmd;
          break;
        }
      case 'V':
      case 'v':
        {
          final rel = cmd == 'v';
          final y = readNum() + (rel ? curY : 0);
          path.lineTo(curX, y);
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'C':
      case 'c':
        {
          final rel = cmd == 'c';
          final x1 = readNum() + (rel ? curX : 0);
          final y1 = readNum() + (rel ? curY : 0);
          final x2 = readNum() + (rel ? curX : 0);
          final y2 = readNum() + (rel ? curY : 0);
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'S':
      case 's':
        {
          final rel = cmd == 's';
          final hadCubic =
              prevCmd == 'C' ||
              prevCmd == 'c' ||
              prevCmd == 'S' ||
              prevCmd == 's';
          final x1 = hadCubic ? 2 * curX - lastCtrlX : curX;
          final y1 = hadCubic ? 2 * curY - lastCtrlY : curY;
          final x2 = readNum() + (rel ? curX : 0);
          final y2 = readNum() + (rel ? curY : 0);
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'Q':
      case 'q':
        {
          final rel = cmd == 'q';
          final cx = readNum() + (rel ? curX : 0);
          final cy = readNum() + (rel ? curY : 0);
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.quadraticBezierTo(cx, cy, x, y);
          lastCtrlX = cx;
          lastCtrlY = cy;
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'T':
      case 't':
        {
          final rel = cmd == 't';
          final hadQuad =
              prevCmd == 'Q' ||
              prevCmd == 'q' ||
              prevCmd == 'T' ||
              prevCmd == 't';
          final cx = hadQuad ? 2 * curX - lastCtrlX : curX;
          final cy = hadQuad ? 2 * curY - lastCtrlY : curY;
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          path.quadraticBezierTo(cx, cy, x, y);
          lastCtrlX = cx;
          lastCtrlY = cy;
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'A':
      case 'a':
        {
          final rel = cmd == 'a';
          final rx = readNum().abs();
          final ry = readNum().abs();
          final rot = readNum();
          final largeArc = readNum() != 0;
          final sweep = readNum() != 0;
          final x = readNum() + (rel ? curX : 0);
          final y = readNum() + (rel ? curY : 0);
          if (rx == 0 || ry == 0) {
            path.lineTo(x, y);
          } else {
            path.arcToPoint(
              Offset(x, y),
              radius: Radius.elliptical(rx, ry),
              rotation: rot,
              largeArc: largeArc,
              clockwise: sweep,
            );
          }
          curX = x;
          curY = y;
          prevCmd = cmd;
          break;
        }
      case 'Z':
      case 'z':
        {
          path.close();
          curX = startX;
          curY = startY;
          prevCmd = cmd;
          cmd = '';
          break;
        }
      default:
        idx++;
        break;
    }
  }
  return path;
}

/// Converts a solid [Path] into a dashed [Path] using [dashArray] (`[dash, gap, ...]`).
Path createDashedPath(Path source, List<double> dashArray) {
  if (dashArray.isEmpty) return source;
  final out = Path();
  for (final metric in source.computeMetrics()) {
    double distance = 0;
    int dashIndex = 0;
    bool draw = true;
    while (distance < metric.length) {
      final len = dashArray[dashIndex % dashArray.length];
      if (len <= 0) {
        dashIndex++;
        continue;
      }
      final next = (distance + len).clamp(0.0, metric.length);
      if (draw) {
        out.addPath(metric.extractPath(distance, next), Offset.zero);
      }
      distance = next;
      draw = !draw;
      dashIndex++;
    }
  }
  return out;
}
