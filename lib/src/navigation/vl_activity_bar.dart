import 'dart:math' as math;

import 'package:flutter/gestures.dart';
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

  /// Canonical rail width matching the rendered [VlActivityBar] container so
  /// full-bleed drawer backdrops align to the exact pixel seam.
  static double resolvedWidth(
    VlScaleMetrics scale, {
    bool expanded = false,
  }) => expanded
      ? 156.0
      : math.max(scale.activityBarWidth, scale.activityBtnSize + 18.0);

  @override
  State<VlActivityBar> createState() => _VlActivityBarState();
}

typedef _ActiveDragState = ({
  String? id,
  Offset offset,
  double scale,
  bool pressed,
});

class _VlActivityBarState extends State<VlActivityBar>
    with TickerProviderStateMixin {
  static final SpringDescription _desktopRailSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.10,
      );

  static const _ActiveDragState _idleActiveDrag = (
    id: null,
    offset: Offset.zero,
    scale: 1.0,
    pressed: false,
  );

  final GlobalKey _stackKey = GlobalKey();
  final Map<String, GlobalKey> _itemKeys = {};
  final ValueNotifier<_ActiveDragState> _activeDrag = ValueNotifier(
    _idleActiveDrag,
  );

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
    _activeDrag,
  ]);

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
  void didUpdateWidget(covariant VlActivityBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeId != widget.activeId ||
        oldWidget.activeVisible != widget.activeVisible) {
      // Clear any stationary-active drag override immediately so the shared
      // active pill always glides smoothly from the previous tab to the new tab.
      if (_activeDrag.value.id != null) {
        _activeDrag.value = _idleActiveDrag;
      }
    }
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
    _activeDrag.dispose();
    super.dispose();
  }

  bool get _canTakeOverActivePill =>
      _hasMeasured &&
      widget.activeVisible &&
      !_pillX.isAnimating &&
      !_pillY.isAnimating;

  void _handleActiveDragMotion(
    String id,
    VlElasticMotion motion, {
    required bool ownsActivePill,
  }) {
    if (!mounted) return;
    if (!ownsActivePill || id != widget.activeId || !widget.activeVisible) {
      if (_activeDrag.value.id == id) {
        _activeDrag.value = _idleActiveDrag;
      }
      return;
    }
    final reduced = VlMotion.reducedOf(context);
    final active =
        !reduced &&
        (motion.pressed ||
            (motion.scale - 1.0).abs() > 5e-4 ||
            motion.offset.distance > 0.05);
    if (!active) {
      if (_activeDrag.value.id == id) {
        _activeDrag.value = _idleActiveDrag;
      }
      return;
    }
    _activeDrag.value = (
      id: id,
      offset: motion.offset,
      scale: motion.scale,
      pressed: motion.pressed,
    );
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
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[widget.activeId]?.currentContext?.findRenderObject()
            as RenderBox?;
    if (stackBox == null ||
        !stackBox.hasSize ||
        itemBox == null ||
        !itemBox.hasSize) {
      if (_hasMeasured && _activeItem == null) {
        setState(() => _hasMeasured = false);
      }
      return;
    }
    final topLeft = stackBox.globalToLocal(itemBox.localToGlobal(Offset.zero));
    final sz = itemBox.size;
    final reduced = VlMotion.reducedOf(context);
    if (!_hasMeasured || !enableAnim || reduced) {
      _pillX.jumpTo(topLeft.dx);
      _pillY.jumpTo(topLeft.dy);
      _pillW.jumpTo(sz.width);
      _pillH.jumpTo(sz.height);
      _jelly.jumpTo(0.0);
      if (!_hasMeasured) {
        setState(() => _hasMeasured = true);
      }
    } else {
      _pillX.springTo(topLeft.dx, _desktopRailSpring);
      _pillY.springTo(topLeft.dy, _desktopRailSpring);
      _pillW.springTo(sz.width, _desktopRailSpring);
      _pillH.springTo(sz.height, _desktopRailSpring);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final btnSize = scale.activityBtnSize;
    final iconSize = scale.activityIconSize;
    final w = VlActivityBar.resolvedWidth(scale, expanded: widget.expanded);
    final activeItem = _activeItem;
    final activeColor = (activeItem?.secondaryTone ?? false)
        ? t.secondary.base
        : t.primary.base;

    Widget buildRailButton(VlActivityItem item) => _ActivityRailButton(
      buttonKey: _keyFor(item.id),
      item: item,
      isActive: widget.activeVisible && item.id == widget.activeId,
      sharedPillActive: _hasMeasured,
      canTakeOverActivePill: () => _canTakeOverActivePill,
      railWidth: w,
      btnSize: btnSize,
      iconSize: iconSize,
      expanded: widget.expanded,
      onActiveDragMotion: (motion, ownsActivePill) => _handleActiveDragMotion(
        item.id,
        motion,
        ownsActivePill: ownsActivePill,
      ),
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
                child: Stack(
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
                              final drag = _activeDrag.value;
                              final activeTakenOver =
                                  showPill &&
                                  drag.id == widget.activeId &&
                                  !_pillX.isAnimating &&
                                  !_pillY.isAnimating;
                              final stripColor = activeTakenOver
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
                                        (activeTakenOver
                                            ? drag.offset.dy * 0.25
                                            : 0.0),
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
                                          color: stripColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Only hide the stationary inline pill while
                                  // the already-active button is actively being
                                  // dragged inside VlElasticPress's top overlay.
                                  // Switching to another tab ALWAYS keeps this
                                  // shared pill visible so it glides smoothly.
                                  if (!activeTakenOver)
                                    Positioned(
                                      left: _pillX.value,
                                      top: _pillY.value,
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
                                            sx,
                                            sy,
                                            1.0,
                                          ),
                                          child: AnimatedContainer(
                                            duration: reduced
                                                ? VlMotion.reducedFade
                                                : VlMotion.normal,
                                            curve: VlMotion.standard,
                                            decoration: BoxDecoration(
                                              color: activeColor,
                                              borderRadius:
                                                  BorderRadius.circular(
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
                ),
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
    required this.canTakeOverActivePill,
    required this.railWidth,
    required this.btnSize,
    required this.iconSize,
    required this.expanded,
    required this.onActiveDragMotion,
    required this.onTap,
  });

  final GlobalKey buttonKey;
  final VlActivityItem item;
  final bool isActive;
  final bool sharedPillActive;
  final bool Function() canTakeOverActivePill;
  final double railWidth;
  final double btnSize;
  final double iconSize;
  final bool expanded;
  final void Function(VlElasticMotion motion, bool ownsActivePill)
  onActiveDragMotion;
  final VoidCallback onTap;

  @override
  State<_ActivityRailButton> createState() => _ActivityRailButtonState();
}

class _ActivityRailButtonState extends State<_ActivityRailButton> {
  bool _hover = false;
  bool _pressing = false;
  bool _elasticPressing = false;

  // True only when a press gesture started while this button was ALREADY the
  // settled active tab, so dragging it carries its active orange circle cleanly
  // into VlElasticPress's topmost overlay without interfering with tab-switch
  // pill glides.
  bool _ownsActivePill = false;
  double _activePressAmount = 0.0;

  @override
  void didUpdateWidget(covariant _ActivityRailButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive && _ownsActivePill) {
      _ownsActivePill = false;
      _activePressAmount = 0.0;
    }
  }

  void _handleElasticPressed(bool active) {
    if (!mounted) return;
    if (active) {
      _ownsActivePill = widget.isActive && widget.canTakeOverActivePill();
      _activePressAmount = _ownsActivePill ? 1.0 : 0.0;
    }
    if (_elasticPressing != active) {
      setState(() => _elasticPressing = active);
    }
  }

  void _handleElasticMotion(VlElasticMotion motion) {
    final activeMotion =
        motion.pressed ||
        (motion.scale - 1.0).abs() > 5e-4 ||
        motion.offset.distance > 0.05;
    if (!activeMotion && _ownsActivePill) {
      _ownsActivePill = false;
      _activePressAmount = 0.0;
      if (mounted) setState(() {});
    } else if (_ownsActivePill) {
      final nextAmount = motion.pressed
          ? 1.0
          : ((motion.scale - 1.0) / 0.14).clamp(0.0, 1.0);
      if ((nextAmount - _activePressAmount).abs() > 0.02) {
        _activePressAmount = nextAmount;
        if (mounted) setState(() {});
      }
    }
    widget.onActiveDragMotion(motion, _ownsActivePill && widget.isActive);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final activePress = _pressing || _elasticPressing;
    final carryingActivePill = _ownsActivePill && widget.isActive;
    final paintLocalActive = widget.isActive && !widget.sharedPillActive;

    final Color baseBg;
    if (paintLocalActive) {
      baseBg = widget.item.secondaryTone
          ? (_hover ? t.secondary.hover : t.secondary.base)
          : (_hover ? t.primary.hover : t.primary.base);
    } else if (widget.isActive) {
      baseBg = Colors.transparent;
    } else {
      baseBg = (_hover || activePress)
          ? t.bgHover
          : t.bgHover.withValues(alpha: 0);
    }

    final Color bg;
    if (activePress && !widget.isActive) {
      bg = vlPressBrighten(baseBg, tokens: t);
    } else if (activePress && paintLocalActive) {
      bg = vlPressBrighten(baseBg, tokens: t);
    } else {
      bg = baseBg;
    }

    final Color? carriedPillColor = carryingActivePill
        ? vlPressBrighten(
            widget.item.secondaryTone ? t.secondary.base : t.primary.base,
            tokens: t,
            amount: _activePressAmount,
          )
        : null;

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
        child: VlElasticPress(
          onPressedChanged: _handleElasticPressed,
          onMotionChanged: _handleElasticMotion,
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
              if (carriedPillColor != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: carriedPillColor,
                        borderRadius: BorderRadius.circular(widget.btnSize / 2),
                      ),
                    ),
                  ),
                ),
              AnimatedContainer(
                key: widget.buttonKey,
                duration: reduced
                    ? VlMotion.reducedFade
                    : (widget.isActive && !carryingActivePill
                          ? VlMotion.fast
                          : VlMotion.morph),
                curve: VlMotion.standard,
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
