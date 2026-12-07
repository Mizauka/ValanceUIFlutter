import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_input_and_textarea.dart';

class VlSelectOption<T> {
  const VlSelectOption({
    required this.value,
    required this.label,
    this.description,
    this.icon,
    this.badge,
    this.disabled = false,
  });

  final T value;
  final String label;
  final String? description;
  final String? icon;
  final String? badge;
  final bool disabled;
}

class _BidirectionalFlyoutClipper extends CustomClipper<Rect> {
  const _BidirectionalFlyoutClipper({
    required this.progress,
    required this.originFraction,
  });

  final double progress;
  final double originFraction;

  @override
  Rect getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    final topInset = size.height * originFraction * (1.0 - p);
    final bottomInset = size.height * (1.0 - originFraction) * (1.0 - p);
    return Rect.fromLTRB(
      0.0,
      topInset,
      size.width,
      math.max(topInset, size.height - bottomInset),
    );
  }

  @override
  bool shouldReclip(covariant _BidirectionalFlyoutClipper oldClipper) =>
      oldClipper.progress != progress ||
      oldClipper.originFraction != originFraction;
}

class VlSelect<T> extends StatefulWidget {
  const VlSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.shape = VlInputShape.rect,
    this.label,
    this.hint,
    this.error,
    this.placeholder = '请选择…',
    this.searchable = false,
    this.searchPlaceholder = '搜索选项…',
    this.emptyText = '无匹配选项',
    this.disabled = false,
  });

  final T? value;
  final List<VlSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final VlInputShape shape;
  final String? label;
  final String? hint;
  final String? error;
  final String placeholder;
  final bool searchable;
  final String searchPlaceholder;
  final String emptyText;
  final bool disabled;

  @override
  State<VlSelect<T>> createState() => _VlSelectState<T>();
}

class _VlSelectState<T> extends State<VlSelect<T>>
    with SingleTickerProviderStateMixin {
  final GlobalKey _triggerKey = GlobalKey();
  OverlayEntry? _entry;
  final TextEditingController _searchCtrl = TextEditingController();
  final VlFocusMemory _focusMemory = VlFocusMemory();
  late final AnimationController _flyoutAnim;
  bool _open = false;
  bool _triggerHover = false;

  @override
  void initState() {
    super.initState();
    _flyoutAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
          reverseDuration: const Duration(milliseconds: 150),
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && !_open && _entry != null) {
            _entry?.remove();
            _entry = null;
          }
        });
  }

  VlSelectOption<T>? get _selected {
    for (final o in widget.options) {
      if (o.value == widget.value) return o;
    }
    return null;
  }

  void _toggle() {
    if (widget.disabled) return;
    if (_open) {
      _close();
    } else {
      _show();
    }
  }

  void _show() {
    _entry?.remove();
    _entry = null;
    _searchCtrl.clear();
    _focusMemory.capture();

    final overlay = Overlay.of(context, rootOverlay: true);
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox? ??
        context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final reduced = VlMotion.reducedOf(context);
    _flyoutAnim.duration = VlMotion.scaledDuration(
      context,
      const Duration(milliseconds: 360),
    );
    _flyoutAnim.reverseDuration = VlMotion.scaledDuration(
      context,
      const Duration(milliseconds: 220),
    );

    final origin = renderBox.localToGlobal(Offset.zero);
    final triggerSize = renderBox.size;
    final mq = MediaQuery.of(context);
    final vw = mq.size.width;
    final vh = mq.size.height;
    final t = context.vl;
    final scale = context.vlScale;

    final menuW = math.min(vw - 16.0, math.max(triggerSize.width, 180.0));
    final left = origin.dx
        .clamp(8.0, math.max(8.0, vw - menuW - 8.0))
        .toDouble();
    final maxMenuH = math.max(140.0, math.min(320.0, vh - 24.0));
    final selIdx = math.max(
      0,
      widget.options.indexWhere((o) => o.value == widget.value),
    );
    final estItemH = math.max(34.0, triggerSize.height) + 2.0;
    final searchHeaderH = widget.searchable ? estItemH + 14.0 : 0.0;
    final estMenuH = math.max(
      54.0,
      math.min(
        maxMenuH,
        searchHeaderH + math.max(1, widget.options.length) * estItemH + 10.0,
      ),
    );
    final desiredTop = origin.dy - (searchHeaderH + selIdx * estItemH + 5.0);
    final top = desiredTop
        .clamp(8.0, math.max(8.0, vh - estMenuH - 8.0))
        .toDouble();
    final triggerCenterY = origin.dy + triggerSize.height / 2.0;
    final originFrac = ((triggerCenterY - top) / estMenuH)
        .clamp(0.24, 0.76)
        .toDouble();
    final maxListH = math.max(80.0, maxMenuH - searchHeaderH);

    final originAlign = Alignment(0.0, (originFrac * 2.0 - 1.0).clamp(-1.0, 1.0));
    final listStackKey = GlobalKey();
    final optionKeys = <int, GlobalKey>{};
    int? hoveredIdx;
    double hlTop = 0.0;
    double hlHeight = scale.rowHeight;
    bool hasHl = false;

    _entry = OverlayEntry(
      builder: (_) => VlScaleScope(
        scale: scale,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: menuW,
              child: Material(
                color: Colors.transparent,
                child: StatefulBuilder(
                  builder: (_, setOverlayState) {
                    final q = _searchCtrl.text.trim().toLowerCase();
                    final filtered = q.isEmpty
                        ? widget.options
                        : widget.options
                              .where(
                                (o) =>
                                    o.label.toLowerCase().contains(q) ||
                                    (o.description?.toLowerCase().contains(q) ??
                                        false),
                              )
                              .toList();

                    return AnimatedBuilder(
                      animation: _flyoutAnim,
                      builder: (_, _) {
                        final raw = _flyoutAnim.value.clamp(0.0, 1.0);
                        final isClosing =
                            _flyoutAnim.status == AnimationStatus.reverse;
                        final curved = VlMotion.continuity.transform(raw);
                        final fadeV = reduced
                            ? raw
                            : isClosing
                            ? VlMotion.exit.transform(raw)
                            : const Interval(
                                0.0,
                                0.55,
                                curve: Curves.easeOut,
                              ).transform(raw);

                        double staggerAlphaFor(int idx) {
                          if (reduced || isClosing || idx >= 8) return 1.0;
                          final start = (0.45 + idx * 0.06).clamp(0.0, 0.86);
                          final end = (start + 0.14).clamp(start + 0.04, 1.0);
                          return Interval(
                            start,
                            end,
                            curve: Curves.easeOut,
                          ).transform(raw);
                        }

                        Widget listBody;
                        if (filtered.isEmpty) {
                          listBody = Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                widget.emptyText,
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: scale.fontSm,
                                ),
                              ),
                            ),
                          );
                        } else if (filtered.length > 40) {
                          listBody = SizedBox(
                            height: maxListH,
                            child: VlScrollArea.scrollable(
                              builder: (_, controller) => ListView.builder(
                                controller: controller,
                                primary: false,
                                padding: const EdgeInsets.all(5),
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final opt = filtered[i];
                                  return Opacity(
                                    opacity: staggerAlphaFor(i),
                                    child: _SelectOptionTile(
                                      label: opt.label,
                                      description: opt.description,
                                      icon: opt.icon,
                                      badge: opt.badge,
                                      selected: opt.value == widget.value,
                                      disabled: opt.disabled,
                                      onTap: () {
                                        widget.onChanged(opt.value);
                                        _close();
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        } else {
                          listBody = ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: maxListH),
                            child: VlScrollArea(
                              padding: const EdgeInsets.all(5),
                              child: Stack(
                                key: listStackKey,
                                clipBehavior: Clip.none,
                                children: [
                                  if (hasHl)
                                    AnimatedPositioned(
                                      duration: reduced
                                          ? Duration.zero
                                          : const Duration(milliseconds: 160),
                                      curve: VlMotion.continuity,
                                      left: 0,
                                      right: 0,
                                      top: hlTop,
                                      height: hlHeight,
                                      child: IgnorePointer(
                                        child: AnimatedOpacity(
                                          duration: reduced
                                              ? VlMotion.reducedFade
                                              : VlMotion.fast,
                                          opacity: hoveredIdx != null ? 1.0 : 0.0,
                                          child: ColoredBox(
                                            color:
                                                (hoveredIdx != null &&
                                                    hoveredIdx! <
                                                        filtered.length &&
                                                    filtered[hoveredIdx!].value ==
                                                        widget.value)
                                                ? t.primary.soft
                                                : t.bgHover,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (var i = 0; i < filtered.length; i++) ...[
                                        if (i > 0) const SizedBox(height: 2),
                                        Opacity(
                                          key: optionKeys.putIfAbsent(
                                            i,
                                            () => GlobalKey(),
                                          ),
                                          opacity: staggerAlphaFor(i),
                                          child: _SelectOptionTile(
                                            label: filtered[i].label,
                                            description: filtered[i].description,
                                            icon: filtered[i].icon,
                                            badge: filtered[i].badge,
                                            selected:
                                                filtered[i].value == widget.value,
                                            disabled: filtered[i].disabled,
                                            paintOwnHoverBg: !hasHl,
                                            onHoverChanged: (hovering) {
                                              if (hovering &&
                                                  !filtered[i].disabled) {
                                                final sBox =
                                                    listStackKey.currentContext
                                                            ?.findRenderObject()
                                                        as RenderBox?;
                                                final rBox =
                                                    optionKeys[i]
                                                            ?.currentContext
                                                            ?.findRenderObject()
                                                        as RenderBox?;
                                                if (sBox != null &&
                                                    sBox.hasSize &&
                                                    rBox != null &&
                                                    rBox.hasSize) {
                                                  final pos = sBox.globalToLocal(
                                                    rBox.localToGlobal(
                                                      Offset.zero,
                                                    ),
                                                  );
                                                  setOverlayState(() {
                                                    hoveredIdx = i;
                                                    hlTop = pos.dy;
                                                    hlHeight = rBox.size.height;
                                                    hasHl = true;
                                                  });
                                                  return;
                                                }
                                                setOverlayState(
                                                  () => hoveredIdx = i,
                                                );
                                              } else if (!hovering &&
                                                  hoveredIdx == i) {
                                                setOverlayState(
                                                  () => hoveredIdx = null,
                                                );
                                              }
                                            },
                                            onTap: () {
                                              widget.onChanged(filtered[i].value);
                                              _close();
                                            },
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final panel = Container(
                          decoration: BoxDecoration(
                            color: t.bgElevated,
                            border: Border.all(
                              color: t.dividerStrong,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (widget.searchable)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: t.bgSurface,
                                    border: Border(
                                      bottom: BorderSide(
                                        color: t.dividerHairline,
                                      ),
                                    ),
                                  ),
                                  child: VlInput(
                                    controller: _searchCtrl,
                                    shape: VlInputShape.pill,
                                    prefixIcon: 'search',
                                    autofocus: true,
                                    placeholder: widget.searchPlaceholder,
                                    onChanged: (_) => setOverlayState(() {
                                      hoveredIdx = null;
                                      hasHl = false;
                                    }),
                                  ),
                                ),
                              listBody,
                            ],
                          ),
                        );

                        if (reduced) {
                          return Opacity(
                            opacity: fadeV.clamp(0.0, 1.0),
                            child: panel,
                          );
                        }

                        final scaleV = ui.lerpDouble(0.92, 1.0, curved)!;
                        return Opacity(
                          opacity: fadeV.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: scaleV,
                            alignment: originAlign,
                            child: ClipRect(
                              clipper: _BidirectionalFlyoutClipper(
                                progress: curved,
                                originFraction: originFrac,
                              ),
                              child: panel,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
    overlay.insert(_entry!);
    setState(() => _open = true);
    _flyoutAnim.forward(from: 0.0);
  }

  void _close() {
    if (!_open && _entry == null) return;
    if (mounted) {
      setState(() => _open = false);
      _flyoutAnim.reverse();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_open) _focusMemory.restore();
      });
    } else {
      _entry?.remove();
      _entry = null;
    }
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    _flyoutAnim.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.rowHeight;
    final sel = _selected;
    final hasError = widget.error != null && widget.error!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
        ],
        Opacity(
          opacity: widget.disabled ? 0.5 : 1.0,
          child: MouseRegion(
            cursor: widget.disabled
                ? SystemMouseCursors.forbidden
                : SystemMouseCursors.click,
            onEnter: (_) {
              if (!widget.disabled) setState(() => _triggerHover = true);
            },
            onExit: (_) => setState(() => _triggerHover = false),
            child: GestureDetector(
              key: _triggerKey,
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: VlMotion.decel,
                height: h,
                padding: EdgeInsets.fromLTRB(
                  13.0,
                  1.0,
                  13.0,
                  widget.shape == VlInputShape.pill ? 1.0 : 2.0,
                ),
                decoration: BoxDecoration(
                  color: _open
                      ? t.bgBase
                      : (_triggerHover ? t.bgHover : t.bgElevated),
                  borderRadius: widget.shape == VlInputShape.pill
                      ? BorderRadius.circular(h / 2)
                      : null,
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: widget.shape == VlInputShape.pill
                      ? BorderRadius.circular(h / 2)
                      : null,
                  border: widget.shape == VlInputShape.pill
                      ? Border.all(
                          color: hasError
                              ? t.danger.base
                              : (_open
                                    ? t.primary.base
                                    : (_triggerHover
                                          ? t.dividerStrong
                                          : t.dividerHairline)),
                          width: _open || hasError ? 1.5 : 1.0,
                        )
                      : Border(
                          top: BorderSide(
                            color: hasError
                                ? t.danger.base
                                : (_open
                                      ? t.primary.base
                                      : (_triggerHover
                                            ? t.dividerStrong
                                            : t.dividerHairline)),
                          ),
                          left: BorderSide(
                            color: hasError
                                ? t.danger.base
                                : (_open
                                      ? t.primary.base
                                      : (_triggerHover
                                            ? t.dividerStrong
                                            : t.dividerHairline)),
                          ),
                          right: BorderSide(
                            color: hasError
                                ? t.danger.base
                                : (_open
                                      ? t.primary.base
                                      : (_triggerHover
                                            ? t.dividerStrong
                                            : t.dividerHairline)),
                          ),
                          bottom: BorderSide(
                            color: hasError
                                ? t.danger.base
                                : (_open ? t.primary.base : t.dividerStrong),
                            width: 2,
                          ),
                        ),
                ),
                child: Row(
                  children: [
                    if (sel?.icon != null) ...[
                      VlIcon(sel!.icon!, size: 14, color: t.primary.text),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        sel?.label ?? widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: sel != null ? t.textPrimary : t.textMuted,
                          fontSize: scale.isPhone ? scale.fontMd : 13,
                          fontWeight: sel != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (sel?.badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: ShapeDecoration(
                          color: t.secondary.soft,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          sel!.badge!,
                          style: TextStyle(
                            color: t.secondary.text,
                            fontSize: scale.fontXs,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: VlMotion.decel,
                      child: VlIcon(
                        'chevron-down',
                        size: 13,
                        color: _open ? t.primary.text : t.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            widget.error!,
            style: TextStyle(
              color: t.danger.text,
              fontSize: scale.fontXs,
              fontWeight: FontWeight.w700,
            ),
          ),
        ] else if (widget.hint != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.hint!,
            style: TextStyle(color: t.textMuted, fontSize: scale.fontXs),
          ),
        ],
      ],
    );
  }
}

class _SelectOptionTile extends StatefulWidget {
  const _SelectOptionTile({
    required this.label,
    this.description,
    this.icon,
    this.badge,
    required this.selected,
    required this.disabled,
    this.paintOwnHoverBg = true,
    this.onHoverChanged,
    required this.onTap,
  });

  final String label;
  final String? description;
  final String? icon;
  final String? badge;
  final bool selected;
  final bool disabled;
  final bool paintOwnHoverBg;
  final ValueChanged<bool>? onHoverChanged;
  final VoidCallback onTap;

  @override
  State<_SelectOptionTile> createState() => _SelectOptionTileState();
}

class _SelectOptionTileState extends State<_SelectOptionTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final Color bg;
    final Color fg;
    if (widget.selected && _hover) {
      bg = widget.paintOwnHoverBg ? t.primary.soft : Colors.transparent;
      fg = t.primary.text;
    } else if (widget.selected) {
      bg = t.bgChip;
      fg = t.textPrimary;
    } else if (_hover) {
      bg = widget.paintOwnHoverBg ? t.bgHover : Colors.transparent;
      fg = t.textPrimary;
    } else {
      bg = t.bgHover.withValues(alpha: 0);
      fg = t.textPrimary;
    }

    return Opacity(
      opacity: widget.disabled ? 0.42 : 1.0,
      child: MouseRegion(
        cursor: widget.disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        onEnter: (_) {
          if (!widget.disabled) {
            setState(() => _hover = true);
            widget.onHoverChanged?.call(true);
          }
        },
        onExit: (_) {
          setState(() => _hover = false);
          widget.onHoverChanged?.call(false);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.disabled ? null : widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: VlMotion.decel,
            constraints: BoxConstraints(minHeight: scale.rowHeight),
            padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
            color: bg,
            child: Row(
              children: [
                AnimatedOpacity(
                  opacity: widget.selected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 140),
                  curve: VlMotion.decel,
                  child: Container(width: 3, height: 16, color: t.primary.base),
                ),
                const SizedBox(width: 9),
                if (widget.icon != null) ...[
                  VlIcon(
                    widget.icon!,
                    size: 14,
                    color: widget.selected ? t.primary.text : t.textSecondary,
                  ),
                  const SizedBox(width: 9),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: scale.isPhone ? scale.fontMd : 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.description != null)
                        Text(
                          widget.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontXs,
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.badge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: ShapeDecoration(
                      color: t.bgChip,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      widget.badge!,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: scale.fontXs,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (widget.selected) ...[
                  const SizedBox(width: 6),
                  VlIcon('check', size: 13, color: t.primary.text),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
