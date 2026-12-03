import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_flat_components.dart';

/// 2D Skyline Masonry / Waterfall grid supporting heterogeneous item column
/// spans (`1/3`, `1/2`, `2/3`, `full`). Each child is measured at its exact
/// span width and tucked into the lowest available contiguous column slot,
/// eliminating vertical voids between cards of different heights.
class VlMasonryGrid extends MultiChildRenderObjectWidget {
  const VlMasonryGrid({
    super.key,
    required this.totalCols,
    this.mainAxisSpacing = 12.0,
    this.crossAxisSpacing = 12.0,
    required super.children,
  });

  final int totalCols;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderVlMasonryGrid(
    math.max(1, totalCols),
    mainAxisSpacing,
    crossAxisSpacing,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderVlMasonryGrid renderObject,
  ) {
    renderObject
      ..totalCols = totalCols
      ..mainAxisSpacing = mainAxisSpacing
      ..crossAxisSpacing = crossAxisSpacing;
  }
}

class VlMasonryParentData extends ContainerBoxParentData<RenderBox> {
  int colSpan = 1;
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
    if (pd.colSpan != colSpan) {
      pd.colSpan = colSpan;
      final parent = renderObject.parent;
      if (parent is RenderObject) parent.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => VlMasonryGrid;
}

class RenderVlMasonryGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, VlMasonryParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, VlMasonryParentData> {
  RenderVlMasonryGrid(
    this._totalCols,
    this._mainAxisSpacing,
    this._crossAxisSpacing,
  );

  int _totalCols;
  double _mainAxisSpacing;
  double _crossAxisSpacing;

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
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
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

    final dragFeedback = Material(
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
