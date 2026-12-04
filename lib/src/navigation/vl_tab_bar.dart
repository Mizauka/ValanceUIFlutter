import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_scroll_area.dart' show VlScrollArea;
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

class VlTabItem {
  const VlTabItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
    this.secondaryTone = false,
    this.pinned = false,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? icon;
  final bool secondaryTone;
  final bool pinned;
}

class VlTabBar extends StatefulWidget {
  const VlTabBar({
    super.key,
    required this.tabs,
    required this.activeId,
    required this.onSelect,
    this.onClose,
    this.actions,
    this.actionsRightPadding = 6.0,
    this.emptyText = '暂无打开的标签页',
  });

  final List<VlTabItem> tabs;
  final String activeId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onClose;
  final Widget? actions;
  final double actionsRightPadding;
  final String emptyText;

  @override
  State<VlTabBar> createState() => _VlTabBarState();
}

class _VlTabBarState extends State<VlTabBar> with TickerProviderStateMixin {
  static final SpringDescription _desktopTabSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.08,
      );

  final GlobalKey _trackKey = GlobalKey();
  final Map<String, GlobalKey> _tabKeys = {};
  late final VlSpring _barX = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _barW = VlSpring(this, 0.0, rest: 0.4);
  late final VlSpring _jelly = VlSpring(this, 0.0, rest: 3e-3);
  late final Listenable _barMotion = Listenable.merge([_barX, _barW, _jelly]);

  bool _hasMeasured = false;
  bool _measureScheduled = false;
  bool _pendingAnim = false;

  GlobalKey _keyFor(String id) =>
      _tabKeys.putIfAbsent(id, () => GlobalKey());

  VlTabItem? get _activeTab {
    for (final tab in widget.tabs) {
      if (tab.id == widget.activeId) return tab;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _barX.addListener(_onBarMoved);
    _scheduleMeasure(enableAnim: false);
  }

  @override
  void didUpdateWidget(covariant VlTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = widget.tabs.map((e) => e.id).toSet();
    _tabKeys.removeWhere((k, _) => !ids.contains(k));
    if (widget.tabs.isEmpty) {
      if (_hasMeasured) _hasMeasured = false;
      return;
    }
    if (oldWidget.activeId != widget.activeId) {
      _scheduleMeasure(enableAnim: _hasMeasured);
    } else if (oldWidget.tabs.length != widget.tabs.length ||
        _tabsLayoutChanged(oldWidget.tabs, widget.tabs)) {
      _scheduleMeasure(enableAnim: false);
    }
  }

  bool _tabsLayoutChanged(List<VlTabItem> a, List<VlTabItem> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].title != b[i].title ||
          a[i].subtitle != b[i].subtitle ||
          a[i].pinned != b[i].pinned) {
        return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _barX
      ..removeListener(_onBarMoved)
      ..dispose();
    _barW.dispose();
    _jelly.dispose();
    super.dispose();
  }

  void _onBarMoved() {
    if (mounted && VlMotion.reducedOf(context)) {
      if (_jelly.value.abs() > 1e-4) _jelly.jumpTo(0.0);
      return;
    }
    final v = _barX.velocity;
    final braking = math.max(0.0, -_barX.acceleration * v.sign);
    final target =
        0.12 * vlSaturate(v.abs() / 460.0) -
        0.07 * vlSaturate(braking / 2600.0);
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
      _measureActiveTab(enableAnim: animate);
    });
  }

  void _measureActiveTab({required bool enableAnim}) {
    if (!mounted) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    final tabBox =
        _tabKeys[widget.activeId]?.currentContext?.findRenderObject()
            as RenderBox?;
    if (trackBox == null ||
        !trackBox.hasSize ||
        tabBox == null ||
        !tabBox.hasSize) {
      if (_hasMeasured && _activeTab == null) {
        setState(() => _hasMeasured = false);
      }
      return;
    }
    final origin = trackBox.globalToLocal(tabBox.localToGlobal(Offset.zero));
    final width = tabBox.size.width;
    final reduced = VlMotion.reducedOf(context);
    if (!_hasMeasured || !enableAnim || reduced) {
      _barX.jumpTo(origin.dx);
      _barW.jumpTo(width);
      _jelly.jumpTo(0.0);
      if (!_hasMeasured) {
        setState(() => _hasMeasured = width > 0);
      }
    } else {
      _barX.springTo(origin.dx, _desktopTabSpring);
      _barW.springTo(width, _desktopTabSpring);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final activeTab = _activeTab;
    final activeAccent = (activeTab?.secondaryTone ?? false)
        ? t.secondary.base
        : t.primary.base;

    return Container(
      height: 44,
      color: t.bgSurface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: widget.tabs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.emptyText,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontSm,
                        ),
                      ),
                    ),
                  )
                : NotificationListener<SizeChangedLayoutNotification>(
                    onNotification: (_) {
                      _scheduleMeasure(enableAnim: false);
                      return false;
                    },
                    child: SizeChangedLayoutNotifier(
                      child: VlScrollArea.scrollable(
                        axis: Axis.horizontal,
                        builder: (context, controller) =>
                            SingleChildScrollView(
                              controller: controller,
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(bottom: 4),
                              child: SizedBox(
                                height: 40,
                                child: Stack(
                                  key: _trackKey,
                                  clipBehavior: Clip.none,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < widget.tabs.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const SizedBox(width: 2),
                                          _VlTabTile(
                                            key: ValueKey(
                                              'vl-tab-${widget.tabs[i].id}',
                                            ),
                                            measureKey: _keyFor(
                                              widget.tabs[i].id,
                                            ),
                                            tab: widget.tabs[i],
                                            active:
                                                widget.tabs[i].id ==
                                                widget.activeId,
                                            sharedIndicatorActive: _hasMeasured,
                                            onSelect: () => widget.onSelect(
                                              widget.tabs[i].id,
                                            ),
                                            onClose:
                                                (!widget.tabs[i].pinned &&
                                                    widget.onClose != null)
                                                ? () => widget.onClose!(
                                                    widget.tabs[i].id,
                                                  )
                                                : null,
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (_hasMeasured && activeTab != null)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: AnimatedBuilder(
                                            animation: _barMotion,
                                            builder: (context, _) {
                                              final j = reduced
                                                  ? 0.0
                                                  : _jelly.value;
                                              final sx = (1.0 + j).clamp(
                                                0.9,
                                                1.2,
                                              );
                                              final sy = (1.0 - j * 1.25).clamp(
                                                0.84,
                                                1.05,
                                              );
                                              return Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  Positioned(
                                                    top: 0,
                                                    left: _barX.value,
                                                    width: math.max(
                                                      0.0,
                                                      _barW.value,
                                                    ),
                                                    height: 3,
                                                    child: Transform(
                                                      alignment:
                                                          Alignment.topCenter,
                                                      transform:
                                                          Matrix4.diagonal3Values(
                                                            sx,
                                                            sy,
                                                            1.0,
                                                          ),
                                                      child: AnimatedContainer(
                                                        duration: reduced
                                                            ? VlMotion
                                                                  .reducedFade
                                                            : VlMotion.normal,
                                                        curve:
                                                            VlMotion.standard,
                                                        color: activeAccent,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                      ),
                    ),
                  ),
          ),
          if (widget.actions != null)
            Container(
              padding: EdgeInsets.fromLTRB(6, 0, widget.actionsRightPadding, 4),
              color: t.bgSurface,
              alignment: Alignment.center,
              child: widget.actions!,
            ),
        ],
      ),
    );
  }
}

class _VlTabTile extends StatefulWidget {
  const _VlTabTile({
    super.key,
    required this.measureKey,
    required this.tab,
    required this.active,
    required this.sharedIndicatorActive,
    required this.onSelect,
    this.onClose,
  });

  final GlobalKey measureKey;
  final VlTabItem tab;
  final bool active;
  final bool sharedIndicatorActive;
  final VoidCallback onSelect;
  final VoidCallback? onClose;

  @override
  State<_VlTabTile> createState() => _VlTabTileState();
}

class _VlTabTileState extends State<_VlTabTile> {
  bool _hover = false;
  bool _closeHover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final reduced = VlMotion.reducedOf(context);
    final accentColor = widget.tab.secondaryTone
        ? t.secondary.base
        : t.primary.base;
    final accentSoft = widget.tab.secondaryTone
        ? t.secondary.soft
        : t.primary.soft;
    final accentText = widget.tab.secondaryTone
        ? t.secondary.text
        : t.primary.text;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) {
          if (widget.onClose != null && e.buttons == kMiddleMouseButton) {
            widget.onClose!();
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSelect,
          child: ConstrainedBox(
            key: widget.measureKey,
            constraints: const BoxConstraints(minWidth: 120, maxWidth: 240),
            child: AnimatedContainer(
              duration: reduced
                  ? VlMotion.reducedFade
                  : const Duration(milliseconds: 180),
              curve: VlMotion.standard,
              color: widget.active
                  ? t.bgBase
                  : (_hover ? t.bgHover : t.bgActivity),
              child: Stack(
                fit: StackFit.passthrough,
                alignment: Alignment.centerLeft,
                children: [
                  if (!widget.sharedIndicatorActive)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 3,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: reduced
                              ? VlMotion.reducedFade
                              : VlMotion.normal,
                          opacity: widget.active ? 1.0 : 0.0,
                          child: Container(color: accentColor),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.tab.icon != null) ...[
                          AnimatedContainer(
                            duration: reduced
                                ? VlMotion.reducedFade
                                : const Duration(milliseconds: 200),
                            curve: VlMotion.decel,
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: widget.active
                                  ? accentSoft
                                  : accentSoft.withValues(alpha: 0),
                              borderRadius: BorderRadius.circular(
                                widget.active ? 10.0 : 0.0,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: VlIcon(
                              widget.tab.icon!,
                              size: 12,
                              color: accentText,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (widget.tab.subtitle != null &&
                            widget.tab.subtitle!.isNotEmpty) ...[
                          Text(
                            widget.tab.subtitle!,
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            widget.tab.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: (widget.active || _hover)
                                  ? t.textPrimary
                                  : t.textMuted,
                              fontSize: scale.fontMd,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (widget.onClose != null) ...[
                          const SizedBox(width: 6),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) => setState(() => _closeHover = true),
                            onExit: (_) => setState(() => _closeHover = false),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: widget.onClose,
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 140),
                                opacity: (widget.active || _hover) ? 1.0 : 0.65,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  curve: VlMotion.standard,
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: _closeHover
                                        ? t.primary.base
                                        : t.primary.base.withValues(alpha: 0),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: VlIcon(
                                    'close',
                                    size: 10,
                                    color: _closeHover
                                        ? t.primary.ink
                                        : t.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

