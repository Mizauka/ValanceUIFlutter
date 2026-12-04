import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_flat_components.dart';

/// 2D Skyline Masonry / Waterfall grid supporting heterogeneous item column
/// spans (`1/3`, `1/2`, `2/3`, `full`) and paint-only FLIP layout continuity.
///
/// Reordering, span changes, insertions, and hiding animate smoothly via
/// paint-time offset interpolation (zero per-frame relayout) with cross-row
/// edge exit/enter (never cutting diagonally across the grid). Window resize
/// and breakpoint column changes are statically exempt and snap immediately.
class VlMasonryGrid extends StatefulWidget {
  const VlMasonryGrid({
    super.key,
    required this.totalCols,
    this.mainAxisSpacing = 12.0,
    this.crossAxisSpacing = 12.0,
    required this.children,
  });

  final int totalCols;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final List<Widget> children;

  @override
  State<VlMasonryGrid> createState() => _VlMasonryGridState();
}

class _VlMasonryGridState extends State<VlMasonryGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipCtrl;
  bool _flipScheduled = false;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  void _triggerFlip() {
    if (_flipScheduled) return;
    _flipScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _flipScheduled = false;
      if (!mounted) return;
      final duration = VlMotion.scaledDuration(
        context,
        const Duration(milliseconds: 360),
      );
      _flipCtrl.duration = duration;
      _flipCtrl.forward(from: 0.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduced = VlMotion.reducedOf(context);
    return _VlMasonryGridRenderWidget(
      totalCols: widget.totalCols,
      mainAxisSpacing: widget.mainAxisSpacing,
      crossAxisSpacing: widget.crossAxisSpacing,
      flipAnimation: _flipCtrl,
      reducedMotion: reduced,
      onStartFlip: _triggerFlip,
      children: widget.children,
    );
  }
}

class _VlMasonryGridRenderWidget extends MultiChildRenderObjectWidget {
  const _VlMasonryGridRenderWidget({
    required this.totalCols,
    required this.mainAxisSpacing,
    required this.crossAxisSpacing,
    required this.flipAnimation,
    required this.reducedMotion,
    required this.onStartFlip,
    required super.children,
  });

  final int totalCols;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final Animation<double> flipAnimation;
  final bool reducedMotion;
  final VoidCallback onStartFlip;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderVlMasonryGrid(
    math.max(1, totalCols),
    mainAxisSpacing,
    crossAxisSpacing,
    flipAnimation: flipAnimation,
    reducedMotion: reducedMotion,
    onStartFlip: onStartFlip,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderVlMasonryGrid renderObject,
  ) {
    renderObject
      ..totalCols = totalCols
      ..mainAxisSpacing = mainAxisSpacing
      ..crossAxisSpacing = crossAxisSpacing
      ..flipAnimation = flipAnimation
      ..reducedMotion = reducedMotion
      ..onStartFlip = onStartFlip;
  }
}

class VlMasonryParentData extends ContainerBoxParentData<RenderBox> {
  int colSpan = 1;
  Key? itemKey;
  Offset? flipStartOffset;
  bool isNewlyInserted = false;
}

class VlMasonryItem extends ParentDataWidget<VlMasonryParentData> {
  const VlMasonryItem({
    super.key,
    required this.colSpan,
    required super.child,
  });

  final int colSpan;

  @override
  void applyParentData(RenderObject renderObject) {
    final pd = renderObject.parentData! as VlMasonryParentData;
    var needsLayout = false;
    if (pd.colSpan != colSpan) {
      pd.colSpan = colSpan;
      needsLayout = true;
    }
    final nextKey = key ?? child.key;
    if (pd.itemKey != nextKey) {
      pd.itemKey = nextKey;
    }
    if (needsLayout) {
      final parent = renderObject.parent;
      if (parent is RenderObject) parent.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _VlMasonryGridRenderWidget;
}

class RenderVlMasonryGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, VlMasonryParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, VlMasonryParentData> {
  RenderVlMasonryGrid(
    this._totalCols,
    this._mainAxisSpacing,
    this._crossAxisSpacing, {
    this._flipAnimation,
    this._reducedMotion = false,
    this.onStartFlip,
  });

  int _totalCols;
  double _mainAxisSpacing;
  double _crossAxisSpacing;
  Animation<double>? _flipAnimation;
  bool _reducedMotion;
  VoidCallback? onStartFlip;

  double? _lastMaxWidth;
  int? _lastTotalCols;
  bool _flipActive = false;
  double _flipProgress = 1.0;

  int get totalCols => _totalCols;
  set totalCols(int value) {
    final next = math.max(1, value);
    if (_totalCols == next) return;
    _totalCols = next;
    markNeedsLayout();
  }

  double get mainAxisSpacing => _mainAxisSpacing;
  set mainAxisSpacing(double value) {
    if (_mainAxisSpacing == value) return;
    _mainAxisSpacing = value;
    markNeedsLayout();
  }

  double get crossAxisSpacing => _crossAxisSpacing;
  set crossAxisSpacing(double value) {
    if (_crossAxisSpacing == value) return;
    _crossAxisSpacing = value;
    markNeedsLayout();
  }

  Animation<double>? get flipAnimation => _flipAnimation;
  set flipAnimation(Animation<double>? value) {
    if (_flipAnimation == value) return;
    if (attached) {
      _flipAnimation?.removeListener(_onFlipTick);
    }
    _flipAnimation = value;
    if (attached) {
      _flipAnimation?.addListener(_onFlipTick);
    }
  }

  bool get reducedMotion => _reducedMotion;
  set reducedMotion(bool value) {
    if (_reducedMotion == value) return;
    _reducedMotion = value;
    if (value) _clearFlipState();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _flipAnimation?.addListener(_onFlipTick);
  }

  @override
  void detach() {
    _flipAnimation?.removeListener(_onFlipTick);
    super.detach();
  }

  void _onFlipTick() {
    final anim = _flipAnimation;
    if (anim == null || !_flipActive) return;
    _flipProgress = anim.value.clamp(0.0, 1.0);
    if (_flipProgress >= 0.999) {
      _clearFlipState();
    }
    markNeedsPaint();
  }

  void _clearFlipState() {
    _flipActive = false;
    _flipProgress = 1.0;
    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as VlMasonryParentData;
      pd.flipStartOffset = null;
      pd.isNewlyInserted = false;
      child = pd.nextSibling;
    }
  }

  Offset _currentVisualOffset(VlMasonryParentData pd) {
    if (!_flipActive || pd.flipStartOffset == null || _flipProgress >= 0.999) {
      return pd.offset;
    }
    final start = pd.flipStartOffset!;
    final end = pd.offset;
    final t = Curves.easeInOut.transform(_flipProgress.clamp(0.0, 1.0));
    final isCrossRow =
        _totalCols > 1 &&
        (end.dy - start.dy).abs() > 24.0 &&
        (end.dx - start.dx).abs() > 24.0;
    if (isCrossRow) {
      return t < 0.45 ? start : end;
    }
    return Offset.lerp(start, end, t) ?? end;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! VlMasonryParentData) {
      child.parentData = VlMasonryParentData();
    }
  }

  double _computeSkylineHeight(
    double maxW,
    double Function(RenderBox child, double childW) measureHeight, {
    bool placeChildren = false,
  }) {
    final cols = math.max(1, _totalCols);
    final colW = math.max(
      1.0,
      (maxW - _crossAxisSpacing * (cols - 1)) / cols,
    );
    final colHeights = List<double>.filled(cols, 0.0);

    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as VlMasonryParentData;
      final span = pd.colSpan.clamp(1, cols);
      final childW = span * colW + (span - 1) * _crossAxisSpacing;
      final childH = measureHeight(child, childW);

      var bestCol = 0;
      var bestTop = double.infinity;
      for (var c = 0; c <= cols - span; c++) {
        var slotTop = 0.0;
        for (var k = c; k < c + span; k++) {
          if (colHeights[k] > slotTop) slotTop = colHeights[k];
        }
        if (slotTop < bestTop - 0.5) {
          bestTop = slotTop;
          bestCol = c;
        }
      }

      final x = bestCol * (colW + _crossAxisSpacing);
      final y = bestTop > 0.0 ? bestTop + _mainAxisSpacing : 0.0;
      if (placeChildren) {
        pd.offset = Offset(x, y);
      }
      final nextBottom = y + childH;
      for (var k = bestCol; k < bestCol + span; k++) {
        colHeights[k] = nextBottom;
      }
      child = pd.nextSibling;
    }

    var totalH = 0.0;
    for (final h in colHeights) {
      if (h > totalH) totalH = h;
    }
    return totalH;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0;
    final totalH = _computeSkylineHeight(
      maxW,
      (child, childW) =>
          child.getDryLayout(BoxConstraints.tightFor(width: childW)).height,
    );
    return constraints.constrain(Size(maxW, totalH));
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    if (!width.isFinite) return 0.0;
    return _computeSkylineHeight(
      width,
      (child, childW) => child.getMinIntrinsicHeight(childW),
    );
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    if (!width.isFinite) return 0.0;
    return _computeSkylineHeight(
      width,
      (child, childW) => child.getMaxIntrinsicHeight(childW),
    );
  }

  @override
  void performLayout() {
    final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0;
    final isResizeOrBreakpoint =
        _lastMaxWidth == null ||
        (maxW - _lastMaxWidth!).abs() > 0.5 ||
        _lastTotalCols != _totalCols;

    // Snapshot previous visual positions of keyed children before relayout so
    // FLIP can animate from the exact live frame (supports mid-flight takeover).
    final prevOffsets = <Key, Offset>{};
    if (!isResizeOrBreakpoint) {
      var child = firstChild;
      while (child != null) {
        final pd = child.parentData! as VlMasonryParentData;
        if (pd.itemKey != null && child.hasSize) {
          prevOffsets[pd.itemKey!] = _currentVisualOffset(pd);
        }
        child = pd.nextSibling;
      }
    }

    final totalH = _computeSkylineHeight(
      maxW,
      (child, childW) {
        child.layout(
          BoxConstraints.tightFor(width: childW),
          parentUsesSize: true,
        );
        return child.size.height;
      },
      placeChildren: true,
    );
    size = constraints.constrain(Size(maxW, totalH));

    final hadPriorLayout = _lastMaxWidth != null;
    _lastMaxWidth = maxW;
    _lastTotalCols = _totalCols;

    if (isResizeOrBreakpoint || !hadPriorLayout) {
      _clearFlipState();
      return;
    }

    var anyAnimated = false;
    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as VlMasonryParentData;
      final k = pd.itemKey;
      if (k != null) {
        final prev = prevOffsets[k];
        if (prev != null) {
          pd.isNewlyInserted = false;
          if (!_reducedMotion && (prev - pd.offset).distance > 1.0) {
            pd.flipStartOffset = prev;
            anyAnimated = true;
          } else {
            pd.flipStartOffset = null;
          }
        } else {
          pd.flipStartOffset = null;
          pd.isNewlyInserted = true;
          anyAnimated = true;
        }
      } else {
        pd.flipStartOffset = null;
        pd.isNewlyInserted = false;
      }
      child = pd.nextSibling;
    }

    if (anyAnimated && onStartFlip != null) {
      _flipActive = true;
      _flipProgress = 0.0;
      onStartFlip!.call();
    } else if (!anyAnimated && _flipActive) {
      _clearFlipState();
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_flipActive || _flipProgress >= 0.999) {
      defaultPaint(context, offset);
      return;
    }

    final t = Curves.easeInOut.transform(_flipProgress.clamp(0.0, 1.0));
    final stationary = <RenderBox>[];
    final moving = <RenderBox>[];

    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as VlMasonryParentData;
      if (pd.flipStartOffset != null || pd.isNewlyInserted) {
        moving.add(child);
      } else {
        stationary.add(child);
      }
      child = pd.nextSibling;
    }

    for (final c in stationary) {
      final pd = c.parentData! as VlMasonryParentData;
      context.paintChild(c, offset + pd.offset);
    }

    // Paint moving tiles above stationary siblings during transit; z-order
    // naturally returns to document order once settled.
    for (final c in moving) {
      final pd = c.parentData! as VlMasonryParentData;
      if (pd.isNewlyInserted) {
        final alpha = _reducedMotion
            ? t
            : ((t - 0.18) / 0.82).clamp(0.0, 1.0);
        final aByte = (alpha * 255).round().clamp(0, 255);
        if (aByte >= 254) {
          context.paintChild(c, offset + pd.offset);
        } else if (aByte > 0) {
          context.pushOpacity(
            offset + pd.offset,
            aByte,
            (ctx, off) => ctx.paintChild(c, off),
          );
        }
        continue;
      }

      final start = pd.flipStartOffset!;
      final end = pd.offset;
      final dx = end.dx - start.dx;
      final dy = end.dy - start.dy;
      final isCrossRow =
          _totalCols > 1 && dy.abs() > 24.0 && dx.abs() > 24.0;

      if (isCrossRow) {
        final edgeShift = math.min(64.0, size.width * 0.14);
        if (t < 0.45) {
          final p1 = (t / 0.45).clamp(0.0, 1.0);
          final exitDx =
              (dy > 0 ? edgeShift : -edgeShift) * Curves.easeIn.transform(p1);
          final aByte = ((1.0 - p1) * 255).round().clamp(0, 255);
          if (aByte > 0) {
            context.pushOpacity(
              offset + start + Offset(exitDx, 0),
              aByte,
              (ctx, off) => ctx.paintChild(c, off),
            );
          }
        } else {
          final p2 = ((t - 0.45) / 0.55).clamp(0.0, 1.0);
          final enterDx =
              (dy > 0 ? -edgeShift : edgeShift) *
              (1.0 - Curves.easeOut.transform(p2));
          final aByte = (p2 * 255).round().clamp(0, 255);
          if (aByte >= 254) {
            context.paintChild(c, offset + end + Offset(enterDx, 0));
          } else if (aByte > 0) {
            context.pushOpacity(
              offset + end + Offset(enterDx, 0),
              aByte,
              (ctx, off) => ctx.paintChild(c, off),
            );
          }
        }
      } else {
        final cur = Offset.lerp(start, end, t) ?? end;
        context.paintChild(c, offset + cur);
      }
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Optional section header frame skipped when layout-editing chrome is active.
class VlDashboardCardFrame extends StatelessWidget {
  const VlDashboardCardFrame({
    super.key,
    required this.editing,
    required this.title,
    this.meta,
    required this.child,
  });

  final bool editing;
  final String title;
  final String? meta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (editing) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        VlSectionHeader(title: title, meta: meta),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Placeholder card shown in layout-edit mode when a card currently has no data.
class VlEmptyCardPlaceholder extends StatelessWidget {
  const VlEmptyCardPlaceholder({
    super.key,
    required this.title,
    required this.hint,
    this.icon = 'layout',
  });

  final String title;
  final String hint;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
      color: t.bgSurface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VlIcon(icon, size: 18, color: t.textMuted),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(color: t.textMuted, fontSize: scale.fontXs),
          ),
        ],
      ),
    );
  }
}

/// Standardized dashboard layout customization toolbar supporting reset, done,
/// breakpoint badge, and re-adding hidden cards.
class VlDashboardEditBar<T> extends StatelessWidget {
  const VlDashboardEditBar({
    super.key,
    required this.title,
    required this.breakpointLabel,
    required this.resetLabel,
    required this.doneLabel,
    required this.addCardsLabel,
    required this.hiddenItems,
    required this.itemTitle,
    required this.onAddItem,
    required this.onReset,
    required this.onDone,
    this.barKey,
    this.resetButtonKey,
    this.doneButtonKey,
    this.addChipKeyBuilder,
  });

  final String title;
  final String breakpointLabel;
  final String resetLabel;
  final String doneLabel;
  final String addCardsLabel;
  final List<T> hiddenItems;
  final String Function(T item) itemTitle;
  final ValueChanged<T> onAddItem;
  final VoidCallback onReset;
  final VoidCallback onDone;
  final Key? barKey;
  final Key? resetButtonKey;
  final Key? doneButtonKey;
  final Key Function(T item)? addChipKeyBuilder;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      key: barKey,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: t.bgSurface,
        border: Border(
          left: BorderSide(color: t.primary.base, width: 3),
          top: BorderSide(color: t.dividerHairline),
          right: BorderSide(color: t.dividerHairline),
          bottom: BorderSide(color: t.dividerHairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VlIcon('layout', size: 14, color: t.primary.text),
                  const SizedBox(width: 7),
                  Text(
                    title,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 7),
                  VlPillBadge(
                    label: breakpointLabel,
                    tone: VlTone.primary,
                    fontSize: scale.fontXs,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1.5,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VlButton(
                    key: resetButtonKey,
                    size: VlButtonSize.sm,
                    variant: VlButtonVariant.ghost,
                    icon: 'reset',
                    onPressed: onReset,
                    child: Text(resetLabel),
                  ),
                  const SizedBox(width: 6),
                  VlButton(
                    key: doneButtonKey,
                    size: VlButtonSize.sm,
                    variant: VlButtonVariant.primary,
                    shape: VlButtonShape.pill,
                    icon: 'check',
                    onPressed: onDone,
                    child: Text(doneLabel),
                  ),
                ],
              ),
            ],
          ),
          if (hiddenItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(height: 1, thickness: 1, color: t.dividerHairline),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  addCardsLabel,
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontXs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final item in hiddenItems)
                  InkWell(
                    key: addChipKeyBuilder?.call(item),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onAddItem(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: t.secondary.soft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          VlIcon('plus', size: 11, color: t.secondary.text),
                          const SizedBox(width: 4),
                          Text(
                            itemTitle(item),
                            style: TextStyle(
                              color: t.secondary.text,
                              fontSize: scale.fontXs,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Standardized draggable / reorderable / span-resizable masonry tile wrapper.
class VlEditableDashboardTile<T extends Object> extends StatelessWidget {
  const VlEditableDashboardTile({
    super.key,
    required this.id,
    required this.title,
    this.subtitle,
    required this.editing,
    required this.isDesktopDrag,
    required this.isMultiCol,
    required this.canMovePrev,
    required this.canMoveNext,
    required this.canResize,
    required this.canHide,
    required this.spanLabel,
    required this.onMovePrev,
    required this.onMoveNext,
    required this.onCycleSpan,
    required this.onHide,
    required this.onDropReorder,
    required this.child,
    this.prevButtonKey,
    this.nextButtonKey,
    this.spanButtonKey,
    this.hideButtonKey,
  });

  final T id;
  final String title;
  final String? subtitle;
  final bool editing;
  final bool isDesktopDrag;
  final bool isMultiCol;
  final bool canMovePrev;
  final bool canMoveNext;
  final bool canResize;
  final bool canHide;
  final String spanLabel;
  final VoidCallback onMovePrev;
  final VoidCallback onMoveNext;
  final VoidCallback onCycleSpan;
  final VoidCallback onHide;
  final ValueChanged<T> onDropReorder;
  final Widget child;
  final Key? prevButtonKey;
  final Key? nextButtonKey;
  final Key? spanButtonKey;
  final Key? hideButtonKey;

  @override
  Widget build(BuildContext context) {
    if (!editing) return child;
    final t = context.vl;
    final scale = context.vlScale;

    Widget buildHeader() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: t.primary.soft.withValues(alpha: 0.72),
        border: Border(
          bottom: BorderSide(color: t.primary.base.withValues(alpha: 0.28)),
        ),
      ),
      child: Row(
        children: [
          VlIcon('tiles', size: 13, color: t.primary.text),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              subtitle != null ? '$title · $subtitle' : title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.primary.text,
                fontSize: scale.fontXs,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          VlIconButton(
            key: prevButtonKey,
            icon: isMultiCol ? 'arrow-left' : 'arrow-up',
            size: VlIconButtonSize.sm,
            tone: VlIconButtonTone.neutral,
            disabled: !canMovePrev,
            onPressed: onMovePrev,
          ),
          const SizedBox(width: 2),
          VlIconButton(
            key: nextButtonKey,
            icon: isMultiCol ? 'arrow-right' : 'arrow-down',
            size: VlIconButtonSize.sm,
            tone: VlIconButtonTone.neutral,
            disabled: !canMoveNext,
            onPressed: onMoveNext,
          ),
          if (canResize) ...[
            const SizedBox(width: 4),
            InkWell(
              key: spanButtonKey,
              borderRadius: BorderRadius.circular(10),
              onTap: onCycleSpan,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: t.bgSurface,
                  border: Border.all(
                    color: t.primary.base.withValues(alpha: 0.45),
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  spanLabel,
                  style: TextStyle(
                    color: t.primary.text,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
          if (canHide) ...[
            const SizedBox(width: 4),
            VlIconButton(
              key: hideButtonKey,
              icon: 'close',
              size: VlIconButtonSize.sm,
              tone: VlIconButtonTone.neutral,
              onPressed: onHide,
            ),
          ],
        ],
      ),
    );

    final reduced = VlMotion.reducedOf(context);
    final dragFeedback = Transform.scale(
      scale: reduced ? 1.0 : 0.82,
      alignment: Alignment.center,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 220,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: t.bgSurface.withValues(alpha: 0.94),
            border: Border.all(color: t.primary.base, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VlIcon('tiles', size: 14, color: t.primary.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return DragTarget<T>(
      onWillAcceptWithDetails: (details) => details.data != id,
      onAcceptWithDetails: (details) => onDropReorder(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        final framed = AnimatedContainer(
          duration: VlMotion.fast,
          curve: VlMotion.standard,
          decoration: BoxDecoration(
            border: Border.all(
              color: isHovered
                  ? t.primary.base
                  : t.primary.base.withValues(alpha: 0.42),
              width: isHovered ? 2.0 : 1.25,
            ),
            color: isHovered
                ? t.primary.soft.withValues(alpha: 0.22)
                : Colors.transparent,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              buildHeader(),
              IgnorePointer(
                ignoring: true,
                child: Opacity(opacity: 0.9, child: child),
              ),
            ],
          ),
        );

        if (isDesktopDrag) {
          return Draggable<T>(
            data: id,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: dragFeedback,
            childWhenDragging: Opacity(opacity: 0.35, child: framed),
            child: framed,
          );
        }
        return LongPressDraggable<T>(
          data: id,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: dragFeedback,
          childWhenDragging: Opacity(opacity: 0.35, child: framed),
          child: framed,
        );
      },
    );
  }
}
