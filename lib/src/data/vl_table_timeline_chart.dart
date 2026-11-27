import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../theme/m3_shapes.dart';
import '../theme/valance_theme.dart';
import '../primitives/vl_shape.dart';

class VlTableColumn {
  const VlTableColumn({
    required this.key,
    required this.label,
    this.align = TextAlign.left,
    this.width,
  });

  final String key;
  final String label;
  final TextAlign align;
  final double? width;
}

class VlTable extends StatelessWidget {
  const VlTable({
    super.key,
    required this.columns,
    required this.rows,
    this.compact = false,
    this.striped = false,
    this.cellBuilder,
  });

  final List<VlTableColumn> columns;
  final List<Map<String, dynamic>> rows;
  final bool compact;
  final bool striped;
  final Widget Function(BuildContext context, VlTableColumn col, Map<String, dynamic> row, int index)? cellBuilder;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final pad = compact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 9);

    return Container(
      decoration: BoxDecoration(
        color: t.bgBase,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: {
          for (var i = 0; i < columns.length; i++)
            if (columns[i].width != null) i: FixedColumnWidth(columns[i].width!),
        },
        children: [
          TableRow(
            decoration: BoxDecoration(
              color: t.bgActivity,
              border: Border(bottom: BorderSide(color: t.dividerStrong, width: 2)),
            ),
            children: [
              for (final col in columns)
                Padding(
                  padding: pad,
                  child: Text(
                    col.label,
                    textAlign: col.align,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            TableRow(
              decoration: BoxDecoration(
                color: (striped && i.isOdd) ? t.bgSurface : t.bgBase,
                border: i < rows.length - 1
                    ? Border(bottom: BorderSide(color: t.dividerHairline))
                    : null,
              ),
              children: [
                for (final col in columns)
                  Padding(
                    padding: pad,
                    child: cellBuilder != null
                        ? cellBuilder!(context, col, rows[i], i)
                        : Text(
                            '${rows[i][col.key] ?? ''}',
                            textAlign: col.align,
                            style: TextStyle(
                              color: t.textSecondary,
                              fontSize: scale.fontMd,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class VlTimelineItem {
  const VlTimelineItem({
    required this.title,
    this.time,
    this.subtitle,
    this.group,
    this.tone = VlTone.primary,
    this.m3Shape,
    this.content,
  });

  final String title;
  final String? time;
  final String? subtitle;
  final String? group;
  final VlTone tone;
  final M3ShapeName? m3Shape;
  final Widget? content;
}

class VlTimeline extends StatelessWidget {
  const VlTimeline({
    super.key,
    required this.items,
    this.emptyText = '暂无记录',
  });

  final List<VlTimelineItem> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            emptyText,
            style: TextStyle(color: t.textMuted, fontSize: scale.fontMd),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          _VlTimelineRow(item: items[i], isLast: i == items.length - 1),
      ],
    );
  }
}

class _VlTimelineRow extends StatelessWidget {
  const _VlTimelineRow({required this.item, required this.isLast});
  final VlTimelineItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final dotColor = switch (item.tone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      VlTone.success => t.success.base,
      VlTone.warning => t.warning.base,
      VlTone.danger => t.danger.base,
      VlTone.info => t.info.base,
      VlTone.neutral => t.dividerStrong,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 4),
                if (item.m3Shape != null)
                  VlShape(
                    shape: item.m3Shape!,
                    tone: item.tone,
                    variant: VlShapeVariant.solid,
                    size: 16,
                  )
                else
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: t.dividerHairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (item.time != null)
                        Text(
                          item.time!,
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontXs,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                  if (item.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle!,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: scale.fontSm,
                      ),
                    ),
                  ],
                  if (item.content != null) ...[
                    const SizedBox(height: 6),
                    item.content!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VlLineSeries {
  const VlLineSeries({
    required this.name,
    required this.points,
    this.color,
    this.unit = '',
  });

  final String name;
  final List<Offset> points;
  final Color? color;
  final String unit;
}

class VlLineChart extends StatefulWidget {
  const VlLineChart({
    super.key,
    required this.series,
    this.height = 220,
    this.emptyText = '暂无可视化时序数据',
  });

  final List<VlLineSeries> series;
  final double height;
  final String emptyText;

  @override
  State<VlLineChart> createState() => _VlLineChartState();
}

class _VlLineChartState extends State<VlLineChart> {
  double? _hoverNormX;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final allPts = widget.series.expand((s) => s.points).toList();
    if (allPts.isEmpty) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: t.bgSurface,
          border: Border.all(color: t.dividerHairline),
        ),
        alignment: Alignment.center,
        child: Text(
          widget.emptyText,
          style: TextStyle(color: t.textMuted, fontSize: scale.fontMd),
        ),
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: t.bgBase,
        border: Border.all(color: t.dividerHairline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => MouseRegion(
          onHover: (ev) => setState(() {
            _hoverNormX = (ev.localPosition.dx / math.max(1, constraints.maxWidth))
                .clamp(0.0, 1.0);
          }),
          onExit: (_) => setState(() => _hoverNormX = null),
          child: GestureDetector(
            onHorizontalDragUpdate: (d) => setState(() {
              _hoverNormX =
                  (d.localPosition.dx / math.max(1, constraints.maxWidth))
                      .clamp(0.0, 1.0);
            }),
            onHorizontalDragEnd: (_) => setState(() => _hoverNormX = null),
            child: CustomPaint(
              size: Size(constraints.maxWidth, widget.height),
              painter: _VlLineChartPainter(
                series: widget.series,
                tokens: t,
                hoverNormX: _hoverNormX,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VlLineChartPainter extends CustomPainter {
  const _VlLineChartPainter({
    required this.series,
    required this.tokens,
    this.hoverNormX,
  });

  final List<VlLineSeries> series;
  final VlThemeTokens tokens;
  final double? hoverNormX;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = series.expand((s) => s.points).toList();
    if (pts.isEmpty) return;

    var minX = pts.first.dx;
    var maxX = pts.first.dx;
    var maxY = 0.0;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }
    if ((maxX - minX).abs() < 1e-6) maxX = minX + 1;
    if (maxY <= 0) maxY = 1;
    maxY *= 1.12;

    const pad = EdgeInsets.fromLTRB(36, 14, 14, 22);
    final plot = Rect.fromLTWH(
      pad.left,
      pad.top,
      math.max(10, size.width - pad.horizontal),
      math.max(10, size.height - pad.vertical),
    );

    final gridPaint = Paint()
      ..color = tokens.dividerHairline
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = plot.top + (plot.height * i) / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }

    for (var sIdx = 0; sIdx < series.length; sIdx++) {
      final s = series[sIdx];
      if (s.points.isEmpty) continue;
      final color = s.color ??
          tokens.chartSeries[sIdx % tokens.chartSeries.length];
      final stroke = Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final linePath = Path();
      final fillPath = Path();
      for (var i = 0; i < s.points.length; i++) {
        final p = s.points[i];
        final px = plot.left + ((p.dx - minX) / (maxX - minX)) * plot.width;
        final py = plot.bottom - (p.dy / maxY) * plot.height;
        if (i == 0) {
          linePath.moveTo(px, py);
          fillPath.moveTo(px, plot.bottom);
          fillPath.lineTo(px, py);
        } else {
          linePath.lineTo(px, py);
          fillPath.lineTo(px, py);
        }
      }
      final last = s.points.last;
      final lastX = plot.left + ((last.dx - minX) / (maxX - minX)) * plot.width;
      fillPath.lineTo(lastX, plot.bottom);
      fillPath.close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..color = color.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(linePath, stroke);
    }

    if (hoverNormX != null) {
      final hx = (hoverNormX! * size.width).clamp(plot.left, plot.right);
      canvas.drawLine(
        Offset(hx, plot.top),
        Offset(hx, plot.bottom),
        Paint()
          ..color = tokens.primary.base
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VlLineChartPainter oldDelegate) =>
      oldDelegate.hoverNormX != hoverNormX ||
      oldDelegate.series != series ||
      oldDelegate.tokens != tokens;
}
