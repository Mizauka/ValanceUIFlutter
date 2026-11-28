import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/m3_shapes.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlTone { primary, secondary, neutral, success, warning, danger, info }

enum VlShapeVariant { solid, soft, outline }

/// Material 3 Expressive SVG shape with smooth 72-segment topological morphing
/// on hover, active state, manual progress, or periodic auto-morph sequence.
class VlShape extends StatefulWidget {
  const VlShape({
    super.key,
    this.shape = M3ShapeName.clover4,
    this.hoverShape,
    this.activeShape,
    this.morphTo,
    this.morphProgress = 0,
    this.autoMorph,
    this.cycleInterval = const Duration(milliseconds: 1100),
    this.morphDuration = VlMotion.shapeMorph,
    this.spinDeg = 0,
    this.size = 56,
    this.tone = VlTone.primary,
    this.variant = VlShapeVariant.solid,
    this.interactive = false,
    this.active = false,
    this.onPressed,
    this.child,
  });

  final M3ShapeName shape;
  final M3ShapeName? hoverShape;
  final M3ShapeName? activeShape;
  final M3ShapeName? morphTo;
  final double morphProgress;
  final List<M3ShapeName>? autoMorph;
  final Duration cycleInterval;
  final Duration morphDuration;
  final double spinDeg;
  final double size;
  final VlTone tone;
  final VlShapeVariant variant;
  final bool interactive;
  final bool active;
  final VoidCallback? onPressed;
  final Widget? child;

  @override
  State<VlShape> createState() => _VlShapeState();
}

class _VlShapeState extends State<VlShape> with SingleTickerProviderStateMixin {
  late final AnimationController _morphCtrl;
  late M3ShapeName _fromShape;
  late M3ShapeName _toShape;
  bool _hovering = false;
  int _cycleIndex = 0;
  Timer? _cycleTimer;

  bool get _isAutoMorph =>
      widget.autoMorph != null && widget.autoMorph!.length >= 2;
  bool get _isManualMorph => widget.morphTo != null && !_isAutoMorph;

  M3ShapeName get _targetShape {
    if (_isAutoMorph) {
      final list = widget.autoMorph!;
      return list[_cycleIndex % list.length];
    }
    if (widget.active && widget.activeShape != null) return widget.activeShape!;
    if (_hovering && widget.hoverShape != null) return widget.hoverShape!;
    return widget.shape;
  }

  @override
  void initState() {
    super.initState();
    _fromShape = _targetShape;
    _toShape = _targetShape;
    _morphCtrl = AnimationController(
      vsync: this,
      duration: widget.morphDuration,
      value: 1,
    );
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant VlShape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.morphDuration != widget.morphDuration) {
      _morphCtrl.duration = widget.morphDuration;
    }
    if (oldWidget.autoMorph != widget.autoMorph ||
        oldWidget.cycleInterval != widget.cycleInterval) {
      _syncTimer();
    }
    _checkTargetChange();
  }

  void _syncTimer() {
    _cycleTimer?.cancel();
    _cycleTimer = null;
    if (_isAutoMorph) {
      final intervalMs = math.max(260, widget.cycleInterval.inMilliseconds);
      _cycleTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
        if (!mounted) return;
        setState(() {
          _cycleIndex = (_cycleIndex + 1) % widget.autoMorph!.length;
        });
        _checkTargetChange();
      });
    }
  }

  void _checkTargetChange() {
    if (_isManualMorph) return;
    final next = _targetShape;
    if (next != _toShape) {
      _fromShape = _toShape;
      _toShape = next;
      _morphCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _morphCtrl.dispose();
    super.dispose();
  }

  ({Color fill, Color? stroke, Color ink}) _colors(VlThemeTokens t) {
    VlAccentColors? accent(VlTone tone) => switch (tone) {
      VlTone.primary => t.primary,
      VlTone.secondary => t.secondary,
      VlTone.success => t.success,
      VlTone.warning => t.warning,
      VlTone.danger => t.danger,
      VlTone.info => t.info,
      VlTone.neutral => null,
    };
    final a = accent(widget.tone);
    switch (widget.variant) {
      case VlShapeVariant.solid:
        if (a == null) {
          return (fill: t.textPrimary, stroke: null, ink: t.bgBase);
        }
        return (fill: a.base, stroke: null, ink: a.ink);
      case VlShapeVariant.soft:
        if (a == null) {
          return (fill: t.bgChip, stroke: null, ink: t.textPrimary);
        }
        return (fill: a.soft, stroke: null, ink: a.text);
      case VlShapeVariant.outline:
        if (a == null) {
          return (
            fill: t.bgElevated,
            stroke: t.dividerStrong,
            ink: t.textSecondary,
          );
        }
        return (fill: t.bgElevated, stroke: a.base, ink: a.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final palette = _colors(t);

    Widget content = SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _morphCtrl,
          builder: (context, child) {
            final path = _isManualMorph
                ? morphM3ShapePath(
                    widget.shape,
                    widget.morphTo!,
                    widget.morphProgress,
                  )
                : morphM3ShapePath(
                    _fromShape,
                    _toShape,
                    VlMotion.standard.transform(_morphCtrl.value),
                  );
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: (widget.spinDeg * math.pi) / 180,
                  child: CustomPaint(
                    size: Size.square(widget.size),
                    painter: _VlShapePainter(
                      normalizedPath: path,
                      fill: palette.fill,
                      stroke: palette.stroke,
                    ),
                  ),
                ),
                if (widget.child != null)
                  IconTheme.merge(
                    data: IconThemeData(color: palette.ink),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: palette.ink),
                      child: widget.child!,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );

    if (widget.interactive ||
        widget.onPressed != null ||
        widget.hoverShape != null) {
      content = MouseRegion(
        cursor: (widget.interactive || widget.onPressed != null)
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onEnter: (_) {
          if (_hovering) return;
          setState(() => _hovering = true);
          _checkTargetChange();
        },
        onExit: (_) {
          if (!_hovering) return;
          setState(() => _hovering = false);
          _checkTargetChange();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: content,
        ),
      );
    }

    return content;
  }
}

class _VlShapePainter extends CustomPainter {
  const _VlShapePainter({
    required this.normalizedPath,
    required this.fill,
    this.stroke,
  });

  final Path normalizedPath;
  final Color fill;
  final Color? stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 100.0);
    canvas.drawPath(
      normalizedPath,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    if (stroke != null) {
      canvas.drawPath(
        normalizedPath,
        Paint()
          ..color = stroke!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (100.0 / math.max(1.0, size.width)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VlShapePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.stroke != stroke ||
      oldDelegate.normalizedPath != normalizedPath;
}
