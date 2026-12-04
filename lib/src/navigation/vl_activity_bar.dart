import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_scroll_area.dart' show VlScrollArea;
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

class _VlActivityBarState extends State<VlActivityBar>
    with TickerProviderStateMixin {
  static final SpringDescription _desktopRailSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.10,
      );

  final GlobalKey _stackKey = GlobalKey();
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
  ]);

  bool _hasMeasured = false;
  bool _measureScheduled = false;
  bool _pendingAnim = false;
  double? _lastHostW;
  double? _lastHostH;

  GlobalKey _keyFor(String id) =>
      _itemKeys.putIfAbsent(id, () => GlobalKey());

  VlActivityItem? get _activeItem {
    for (final it in widget.items) {
      if (it.id == widget.activeId) return it;
    }
    for (final it in widget.bottomItems) {
      if (it.id == widget.activeId) return it;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _pillY.addListener(_onPillMoved);
    _scheduleMeasure(enableAnim: false);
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
    super.dispose();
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
    final w = widget.expanded
        ? 156.0
        : math.max(scale.activityBarWidth, btnSize + 18.0);
    final activeItem = _activeItem;
    final activeColor = (activeItem?.secondaryTone ?? false)
        ? t.secondary.base
        : t.primary.base;

    Widget buildTopColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          _ActivityRailButton(
            buttonKey: _keyFor(widget.items[i].id),
            item: widget.items[i],
            isActive: widget.activeVisible && widget.items[i].id == widget.activeId,
            sharedPillActive: _hasMeasured,
            railWidth: w,
            btnSize: btnSize,
            iconSize: iconSize,
            expanded: widget.expanded,
            onTap: () => widget.onSelect(widget.items[i]),
          ),
        ],
      ],
    );

    Widget buildBottomColumn() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.bottomItems.length; i++) ...[
          if (i > 0) SizedBox(height: scale.activityGap),
          _ActivityRailButton(
            buttonKey: _keyFor(widget.bottomItems[i].id),
            item: widget.bottomItems[i],
            isActive:
                widget.activeVisible &&
                widget.bottomItems[i].id == widget.activeId,
            sharedPillActive: _hasMeasured,
            railWidth: w,
            btnSize: btnSize,
            iconSize: iconSize,
            expanded: widget.expanded,
            onTap: () => widget.onSelect(widget.bottomItems[i]),
          ),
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
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    left: -padX,
                                    top: _pillY.value + (pillH - 22.0) / 2,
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
                                          color: activeColor,
                                        ),
                                      ),
                                    ),
                                  ),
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
    required this.railWidth,
    required this.btnSize,
    required this.iconSize,
    required this.expanded,
    required this.onTap,
  });

  final GlobalKey buttonKey;
  final VlActivityItem item;
  final bool isActive;
  final bool sharedPillActive;
  final double railWidth;
  final double btnSize;
  final double iconSize;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_ActivityRailButton> createState() => _ActivityRailButtonState();
}

class _ActivityRailButtonState extends State<_ActivityRailButton> {
  bool _hover = false;
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final paintLocalActive = widget.isActive && !widget.sharedPillActive;
    final bg = paintLocalActive
        ? (widget.item.secondaryTone
              ? (_hover ? t.secondary.hover : t.secondary.base)
              : (_hover ? t.primary.hover : t.primary.base))
        : widget.isActive
        ? (_hover
              ? (widget.item.secondaryTone
                    ? t.secondary.hover.withValues(alpha: 0.35)
                    : t.primary.hover.withValues(alpha: 0.35))
              : Colors.transparent)
        : ((_hover || _pressing) ? t.bgHover : t.bgHover.withValues(alpha: 0));
    final fg = widget.isActive
        ? (widget.item.secondaryTone ? t.secondary.ink : t.primary.ink)
        : ((_hover || _pressing) ? t.textPrimary : t.textSecondary);
    final round = widget.isActive || _pressing;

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
                  : const Duration(milliseconds: 200),
              curve: VlMotion.decel,
              width: widget.expanded ? double.infinity : widget.btnSize,
              height: widget.btnSize,
              decoration: BoxDecoration(color: bg, borderRadius: radius),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: (v) {
                    if (_pressing != v) setState(() => _pressing = v);
                  },
                  borderRadius: BorderRadius.circular(widget.btnSize / 2),
                  splashFactory: InkRipple.splashFactory,
                  splashColor: widget.isActive
                      ? fg.withValues(alpha: 0.22)
                      : stripColor.withValues(alpha: 0.20),
                  highlightColor: widget.isActive
                      ? fg.withValues(alpha: 0.10)
                      : stripColor.withValues(alpha: 0.08),
                  hoverColor: Colors.transparent,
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
                        widget.expanded ? 0 : (round ? widget.btnSize / 2 : 0),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

