import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_scroll_area.dart' show VlScrollArea;
import '../primitives/vl_elastic_press.dart';
import '../primitives/vl_focusable.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

class VlActivityItem {
  const VlActivityItem({
    required this.id,
    required this.icon,
    required this.label,
    this.title,
    this.secondaryTone = false,
    this.badge,
  });

  final String id;
  final String icon;
  final String label;
  final String? title;
  final bool secondaryTone;
  final String? badge;
}

class VlActivityBar extends StatefulWidget {
  const VlActivityBar({
    super.key,
    required this.items,
    this.bottomItems = const [],
    required this.activeId,
    this.activeVisible = true,
    this.mobile = false,
    this.expanded = false,
    required this.onSelect,
  });

  final List<VlActivityItem> items;
  final List<VlActivityItem> bottomItems;
  final String activeId;
  final bool activeVisible;
  final bool mobile;
  final bool expanded;
  final ValueChanged<VlActivityItem> onSelect;

  @override
  State<VlActivityBar> createState() => _VlActivityBarState();
}

typedef _RailDragState = ({
  String? id,
  Offset offset,
  double scale,
  bool pressed,
  Rect rect,
});

class _VlActivityBarState extends State<VlActivityBar>
    with TickerProviderStateMixin {
  static final SpringDescription _desktopRailSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.10,
      );

  static const _RailDragState _idleDrag = (
    id: null,
    offset: Offset.zero,
    scale: 1.0,
    pressed: false,
    rect: Rect.zero,
  );

  final GlobalKey _stackKey = GlobalKey();
  final LayerLink _stackLayerLink = LayerLink();
  final OverlayPortalController _overlayCtrl = OverlayPortalController();
  final ValueNotifier<String?> _overlaidItemId = ValueNotifier<String?>(null);
  final ValueNotifier<_RailDragState> _dragMotion = ValueNotifier(
    _idleDrag,
  );
  final Map<String, GlobalKey> _itemKeys = {};

  late final VlSpring _pillX = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _pillY = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _pillW = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _pillH = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final Listenable _pillMotion = Listenable.merge([
    _pillX,
    _pillY,
    _pillW,
    _pillH,
    _jelly,
    _dragMotion,
    _overlaidItemId,
  ]);

  bool _hasOverlay = false;
  bool _overlaySyncScheduled = false;
  bool _hasMeasured = false;
  bool _measureScheduled = false;
  bool _pendingAnim = false;
  double? _lastHostW;
  double? _lastHostH;

  GlobalKey _keyFor(String id) =>
      _itemKeys.putIfAbsent(id, () => GlobalKey());

  VlActivityItem? _findItem(String? id) {
    if (id == null) return null;
    for (final it in widget.items) {
      if (it.id == id) return it;
    }
    for (final it in widget.bottomItems) {
      if (it.id == id) return it;
    }
    return null;
  }

  VlActivityItem? get _activeItem => _findItem(widget.activeId);

  @override
  void initState() {
    super.initState();
    _pillY.addListener(_onPillMoved);
    _scheduleMeasure(enableAnim: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasOverlay = Overlay.maybeOf(context) != null;
  }

  @override
  void didUpdateWidget(covariant VlActivityBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final layoutChanged =
        oldWidget.expanded != widget.expanded ||
        oldWidget.mobile != widget.mobile ||
        oldWidget.items.length != widget.items.length ||
        oldWidget.bottomItems.length != widget.bottomItems.length;
    if (layoutChanged) {
      _scheduleMeasure(enableAnim: false);
    } else if (oldWidget.activeId != widget.activeId ||
        oldWidget.activeVisible != widget.activeVisible) {
      _scheduleMeasure(enableAnim: _hasMeasured && oldWidget.activeVisible);
    }
  }

  @override
  void dispose() {
    _pillY
      ..removeListener(_onPillMoved)
      ..dispose();
    _pillX.dispose();
    _pillW.dispose();
    _pillH.dispose();
    _jelly.dispose();
    _dragMotion.dispose();
    _overlaidItemId.dispose();
    super.dispose();
  }

  Rect? _measureItemRect(String id) {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null ||
        !stackBox.hasSize ||
        itemBox == null ||
        !itemBox.hasSize) {
      return null;
    }
    final topLeft = stackBox.globalToLocal(itemBox.localToGlobal(Offset.zero));
    return topLeft & itemBox.size;
  }

  void _handleItemMotion(String id, VlElasticMotion motion) {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final active =
        !reduced &&
        (motion.pressed ||
            (motion.scale - 1.0).abs() > 5e-4 ||
            motion.offset.distance > 0.05);
    if (!active) {
      if (_dragMotion.value.id == id) {
        _dragMotion.value = _idleDrag;
        _syncOverlayPortal();
      }
      return;
    }

    Rect rect = _dragMotion.value.id == id ? _dragMotion.value.rect : Rect.zero;
    if (rect.isEmpty) {
      rect = _measureItemRect(id) ?? Rect.zero;
    }
    _dragMotion.value = (
      id: id,
      offset: motion.offset,
      scale: motion.scale,
      pressed: motion.pressed,
      rect: rect,
    );
    _syncOverlayPortal();
  }

  void _syncOverlayPortal() {
    if (!mounted) return;
    final reduced = VlMotion.reducedOf(context);
    final d = _dragMotion.value;
    final wantId =
        (_hasOverlay && !reduced && d.id != null && !d.rect.isEmpty)
        ? d.id
        : null;
    final wantOverlay = wantId != null;
    if (wantOverlay == _overlayCtrl.isShowing &&
        _overlaidItemId.value == wantId) {
      return;
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      if (_overlaySyncScheduled) return;
      _overlaySyncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _overlaySyncScheduled = false;
        _syncOverlayPortal();
      });
      return;
    }
    if (wantOverlay) {
      if (!_overlayCtrl.isShowing) _overlayCtrl.show();
    } else {
      if (_overlayCtrl.isShowing) _overlayCtrl.hide();
    }
    if (_overlaidItemId.value != wantId) {
      _overlaidItemId.value = wantId;
    }
  }

  void _onPillMoved() {
    if (mounted && VlMotion.reducedOf(context)) {
      if (_jelly.value.abs() > 1e-4) _jelly.jumpTo(0.0);
      return;
    }
    final v = _pillY.velocity;
    final braking = math.max(0.0, -_pillY.acceleration * v.sign);
    final target =
        0.14 * vlSaturate(v.abs() / 420.0) -
        0.07 * vlSaturate(braking / 2400.0);
    if ((target - _jelly.target).abs() > 1e-4) {
      _jelly.springTo(target, VlSprings.jelly);
    }
  }

  void _scheduleMeasure({required bool enableAnim}) {
    _pendingAnim = _pendingAnim || enableAnim;
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      final animate = _pendingAnim;
      _pendingAnim = false;
      _measureActive(enableAnim: animate);
    });
  }

  void _measureActive({required bool enableAnim}) {
    if (!mounted) return;
    final rect = _measureItemRect(widget.activeId);
    if (rect == null) {
      if (_hasMeasured && _activeItem == null) {
        setState(() => _hasMeasured = false);
      }
      return;
    }
    final reduced = VlMotion.reducedOf(context);
    if (!_hasMeasured || !enableAnim || reduced) {
      _pillX.jumpTo(rect.left);
      _pillY.jumpTo(rect.top);
      _pillW.jumpTo(rect.width);
      _pillH.jumpTo(rect.height);
      _jelly.jumpTo(0.0);
      if (!_hasMeasured) {
        setState(() => _hasMeasured = true);
      }
    } else {
      _pillX.springTo(rect.left, _desktopRailSpring);
      _pillY.springTo(rect.top, _desktopRailSpring);
      _pillW.springTo(rect.width, _desktopRailSpring);
      _pillH.springTo(rect.height, _desktopRailSpring);
    }
  }

  Widget _buildOverlaidRailButton({
    required VlThemeTokens t,
    required VlScaleMetrics scale,
    required double btnSize,
    required double iconSize,
  }) {
    return ValueListenableBuilder<_RailDragState>(
      valueListenable: _dragMotion,
      builder: (context, drag, _) {
        final item = _findItem(drag.id);
        if (item == null || drag.rect.isEmpty) {
          return const SizedBox.shrink();
        }
        final isActive = widget.activeVisible && item.id == widget.activeId;
        final baseBg = isActive
            ? (item.secondaryTone ? t.secondary.base : t.primary.base)
            : t.bgHover;
        final pressT = drag.pressed
            ? 1.0
            : ((drag.scale - 1.0) / 0.14).clamp(0.0, 1.0);
        final bg = vlPressBrighten(baseBg, tokens: t, amount: pressT);
        final fg = isActive
            ? (item.secondaryTone ? t.secondary.ink : t.primary.ink)
            : t.textPrimary;
        final matrix = Matrix4.identity()
          ..setEntry(0, 3, drag.offset.dx)
          ..setEntry(1, 3, drag.offset.dy)
          ..setEntry(0, 0, drag.scale)
          ..setEntry(1, 1, drag.scale);

        return Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: CompositedTransformFollower(
                link: _stackLayerLink,
                showWhenUnlinked: false,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: drag.rect.left,
                      top: drag.rect.top,
                      width: drag.rect.width,
                      height: drag.rect.height,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: matrix,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: drag.rect.width,
                              height: drag.rect.height,
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(btnSize / 2),
                              ),
                              padding: widget.expanded
                                  ? const EdgeInsets.symmetric(horizontal: 11)
                                  : EdgeInsets.zero,
                              child: Row(
                                mainAxisAlignment: widget.expanded
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.center,
                                children: [
                                  VlIcon(item.icon, size: iconSize, color: fg),
                                  if (widget.expanded) ...[
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: fg,
                                          fontSize: scale.fontMd,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (item.badge != null)
                              Positioned(
                                top: -4,
                                right: -6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: t.secondary.base,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    item.badge!,
                                    style: TextStyle(
                                      color: t.secondary.ink,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final btnSize = scale.activityBtnSize;
    final iconSize = scale.activityIconSize;
    final w = widget.expanded
        ? 156.0
        : math.max(scale.activityBarWidth, btnSize + 18.0);
    final activeItem = _activeItem;
    final activeColor = (activeItem?.secondaryTone ?? false)
        ? t.secondary.base
        : t.primary.base;

    Widget buildRailButton(VlActivityItem item) => _ActivityRailButton(
      buttonKey: _keyFor(item.id),
      item: item,
      isActive: widget.activeVisible && item.id == widget.activeId,
      sharedPillActive: _hasMeasured,
      overlaidItemId: _overlaidItemId,
      hasOverlay: _hasOverlay,
      railWidth: w,
      btnSize: btnSize,
      iconSize: iconSize,
      expanded: widget.expanded,
      onMotionChanged: (motion) => _handleItemMotion(item.id, motion),
      onTap: () => widget.onSelect(item),
    );

    Widget buildTopColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          buildRailButton(widget.items[i]),
        ],
      ],
    );

    Widget buildBottomColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.bottomItems.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          buildRailButton(widget.bottomItems[i]),
        ],
      ],
    );

    final mediaPad = widget.mobile
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;
    final padY = math.max(scale.activityPadY, 12.0);
    final padX = widget.expanded ? 8.0 : 0.0;

    return Container(
      width: w,
      color: t.bgActivity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hostW = constraints.maxWidth;
          final hostH = constraints.maxHeight;
          if (_lastHostW != hostW || _lastHostH != hostH) {
            _lastHostW = hostW;
            _lastHostH = hostH;
            _scheduleMeasure(enableAnim: false);
          }
          final innerW = math.max(0.0, w - padX * 2);
          final minH = math.max(
            0.0,
            hostH - (padY * 2 + mediaPad.top + mediaPad.bottom),
          );

          final Widget railStack = Stack(
            key: _stackKey,
            clipBehavior: Clip.none,
            children: [
              if (_hasMeasured && activeItem != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _pillMotion,
                      builder: (context, _) {
                        final j = reduced ? 0.0 : _jelly.value;
                        final sy = (1.0 + j).clamp(0.88, 1.24);
                        // Compress cross-axis by up to ~15% mid-flight.
                        final sx = (1.0 - j * 1.1).clamp(0.84, 1.08);
                        final pillW = math.max(0.0, _pillW.value);
                        final pillH = math.max(0.0, _pillH.value);
                        final showPill = widget.activeVisible;
                        final drag = _dragMotion.value;
                        final activeDragging =
                            showPill && drag.id == widget.activeId;
                        final activeOverlaid =
                            _overlaidItemId.value == widget.activeId;
                        final inlineDx = activeDragging && !activeOverlaid
                            ? drag.offset.dx
                            : 0.0;
                        final inlineDy = activeDragging && !activeOverlaid
                            ? drag.offset.dy
                            : 0.0;
                        final inlineScale = activeDragging && !activeOverlaid
                            ? drag.scale
                            : 1.0;
                        final resolvedPillColor = activeDragging
                            ? vlPressBrighten(
                                activeColor,
                                tokens: t,
                                amount: drag.pressed
                                    ? 1.0
                                    : ((drag.scale - 1.0) / 0.14).clamp(
                                        0.0,
                                        1.0,
                                      ),
                              )
                            : activeColor;

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: -padX,
                              top:
                                  _pillY.value +
                                  (pillH - 22.0) / 2 +
                                  (activeDragging ? drag.offset.dy * 0.25 : 0.0),
                              child: AnimatedOpacity(
                                duration: reduced
                                    ? VlMotion.reducedFade
                                    : VlMotion.fast,
                                opacity: showPill ? 1.0 : 0.0,
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.diagonal3Values(
                                    1.0,
                                    sy,
                                    1.0,
                                  ),
                                  child: AnimatedContainer(
                                    duration: reduced
                                        ? VlMotion.reducedFade
                                        : VlMotion.normal,
                                    curve: VlMotion.standard,
                                    width: 3.5,
                                    height: 22.0,
                                    color: resolvedPillColor,
                                  ),
                                ),
                              ),
                            ),
                            if (!activeOverlaid)
                              Positioned(
                                left: _pillX.value + inlineDx,
                                top: _pillY.value + inlineDy,
                                width: pillW,
                                height: pillH,
                                child: AnimatedOpacity(
                                  duration: reduced
                                      ? VlMotion.reducedFade
                                      : VlMotion.fast,
                                  opacity: showPill ? 1.0 : 0.0,
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.diagonal3Values(
                                      sx * inlineScale,
                                      sy * inlineScale,
                                      1.0,
                                    ),
                                    child: AnimatedContainer(
                                      duration: reduced
                                          ? VlMotion.reducedFade
                                          : (activeDragging
                                                ? VlMotion.fast
                                                : VlMotion.normal),
                                      curve: VlMotion.standard,
                                      decoration: BoxDecoration(
                                        color: resolvedPillColor,
                                        borderRadius: BorderRadius.circular(
                                          btnSize / 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: innerW,
                  maxWidth: innerW,
                  minHeight: minH,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    buildTopColumn(),
                    if (widget.bottomItems.isNotEmpty) ...[
                      SizedBox(height: scale.activityGap),
                      buildBottomColumn(),
                    ],
                  ],
                ),
              ),
            ],
          );

          final Widget hostContent = _hasOverlay
              ? OverlayPortal(
                  controller: _overlayCtrl,
                  overlayChildBuilder: (_) => _buildOverlaidRailButton(
                    t: t,
                    scale: scale,
                    btnSize: btnSize,
                    iconSize: iconSize,
                  ),
                  child: CompositedTransformTarget(
                    link: _stackLayerLink,
                    child: railStack,
                  ),
                )
              : railStack;

          return NotificationListener<SizeChangedLayoutNotification>(
            onNotification: (_) {
              _scheduleMeasure(enableAnim: false);
              return false;
            },
            child: SizeChangedLayoutNotifier(
              child: VlScrollArea(
                padding: EdgeInsets.fromLTRB(
                  padX,
                  padY + mediaPad.top,
                  padX,
                  padY + mediaPad.bottom,
                ),
                child: hostContent,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActivityRailButton extends StatefulWidget {
  const _ActivityRailButton({
    required this.buttonKey,
    required this.item,
    required this.isActive,
    required this.sharedPillActive,
    required this.overlaidItemId,
    required this.hasOverlay,
    required this.railWidth,
    required this.btnSize,
    required this.iconSize,
    required this.expanded,
    required this.onMotionChanged,
    required this.onTap,
  });

  final GlobalKey buttonKey;
  final VlActivityItem item;
  final bool isActive;
  final bool sharedPillActive;
  final ValueNotifier<String?> overlaidItemId;
  final bool hasOverlay;
  final double railWidth;
  final double btnSize;
  final double iconSize;
  final bool expanded;
  final ValueChanged<VlElasticMotion> onMotionChanged;
  final VoidCallback onTap;

  @override
  State<_ActivityRailButton> createState() => _ActivityRailButtonState();
}

class _ActivityRailButtonState extends State<_ActivityRailButton> {
  bool _hover = false;
  bool _pressing = false;
  bool _elasticPressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final activePress = _pressing || _elasticPressing;
    final paintLocalActive = widget.isActive && !widget.sharedPillActive;

    final Color baseBg;
    if (paintLocalActive) {
      baseBg = widget.item.secondaryTone
          ? (_hover ? t.secondary.hover : t.secondary.base)
          : (_hover ? t.primary.hover : t.primary.base);
    } else if (widget.isActive) {
      baseBg = _hover
          ? (widget.item.secondaryTone
                ? t.secondary.hover.withValues(alpha: 0.35)
                : t.primary.hover.withValues(alpha: 0.35))
          : Colors.transparent;
    } else {
      baseBg = (_hover || activePress)
          ? t.bgHover
          : t.bgHover.withValues(alpha: 0);
    }

    final Color bg;
    if (activePress && !(widget.isActive && widget.sharedPillActive)) {
      bg = vlPressBrighten(baseBg, tokens: t);
    } else {
      bg = baseBg;
    }

    final fg = widget.isActive
        ? (widget.item.secondaryTone ? t.secondary.ink : t.primary.ink)
        : ((_hover || activePress) ? t.textPrimary : t.textSecondary);
    final round = widget.isActive || activePress;

    final stripOffsetX = widget.expanded
        ? -8.0
        : -((widget.railWidth - widget.btnSize) / 2);
    final stripColor = widget.item.secondaryTone
        ? t.secondary.base
        : t.primary.base;
    final radius = BorderRadius.circular(round ? widget.btnSize / 2 : 0);

    return VlFocusable(
      onActivate: widget.onTap,
      builder: (context, focused) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (e) {
          if (e.kind == PointerDeviceKind.touch) return;
          if (!_hover) setState(() => _hover = true);
        },
        onExit: (_) {
          if (_hover || _pressing) {
            setState(() {
              _hover = false;
              _pressing = false;
            });
          }
        },
        child: ValueListenableBuilder<String?>(
          valueListenable: widget.overlaidItemId,
          builder: (context, overlaidId, child) {
            final isOverlaid = widget.hasOverlay && overlaidId == widget.item.id;
            return VlElasticPress(
              applyTransform: !isOverlaid,
              onPressedChanged: (active) {
                if (mounted && _elasticPressing != active) {
                  setState(() => _elasticPressing = active);
                }
              },
              onMotionChanged: widget.onMotionChanged,
              child: Opacity(
                opacity: isOverlaid ? 0.0 : 1.0,
                child: child,
              ),
            );
          },
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              if (!widget.sharedPillActive)
                Positioned(
                  left: stripOffsetX,
                  top: (widget.btnSize - 22.0) / 2,
                  bottom: (widget.btnSize - 22.0) / 2,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedContainer(
                        duration: reduced
                            ? VlMotion.reducedFade
                            : const Duration(milliseconds: 220),
                        curve: VlMotion.decel,
                        width: 3.5,
                        height: widget.isActive ? 22.0 : 0.0,
                        color: stripColor,
                      ),
                    ),
                  ),
                ),
              AnimatedContainer(
                key: widget.buttonKey,
                duration: reduced
                    ? VlMotion.reducedFade
                    : (activePress ? VlMotion.fast : VlMotion.normal),
                curve: VlMotion.decel,
                width: widget.expanded ? double.infinity : widget.btnSize,
                height: widget.btnSize,
                decoration: BoxDecoration(color: bg, borderRadius: radius),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) {
                    if (!_pressing) setState(() => _pressing = true);
                  },
                  onTapCancel: () {
                    if (_pressing) setState(() => _pressing = false);
                  },
                  onTap: () {
                    if (_pressing) setState(() => _pressing = false);
                    widget.onTap();
                  },
                  child: Padding(
                    padding: widget.expanded
                        ? const EdgeInsets.symmetric(horizontal: 11)
                        : EdgeInsets.zero,
                    child: Row(
                      mainAxisAlignment: widget.expanded
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.center,
                      children: [
                        VlIcon(
                          widget.item.icon,
                          size: widget.iconSize,
                          color: fg,
                        ),
                        if (widget.expanded) ...[
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              widget.item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: fg,
                                fontSize: scale.fontMd,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.item.badge != null)
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: ShapeDecoration(
                      color: t.secondary.base,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      widget.item.badge!,
                      style: TextStyle(
                        color: t.secondary.ink,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (focused)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: t.primary.base, width: 2),
                        borderRadius: BorderRadius.circular(
                          widget.expanded
                              ? 0
                              : (round ? widget.btnSize / 2 : 0),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
