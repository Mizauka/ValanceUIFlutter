import 'package:material_ui/material_ui.dart'
    show InputBorder, InputDecoration, TextField;
import 'package:flutter/widgets.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../primitives/vl_focusable.dart';
import '../primitives/vl_primitives.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

class VlCheckbox extends StatelessWidget {
  const VlCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: VlMotion.fast,
              curve: VlMotion.decel,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: value ? t.primary.base : t.bgElevated,
                border: Border.all(
                  color: value ? t.primary.base : t.dividerStrong,
                  width: 1.5,
                ),
              ),
              child: value
                  ? Center(
                      child: VlIcon('check', size: 12, color: t.primary.ink),
                    )
                  : null,
            ),
            if (label != null || description != null) ...[
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Text(
                        label!,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (description != null)
                      Text(
                        description!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class VlRadioOption<T> {
  const VlRadioOption({
    required this.value,
    required this.label,
    this.description,
  });

  final T value;
  final String label;
  final String? description;
}

class VlRadioGroup<T> extends StatelessWidget {
  const VlRadioGroup({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.direction = Axis.vertical,
  });

  final T value;
  final List<VlRadioOption<T>> options;
  final ValueChanged<T> onChanged;
  final Axis direction;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final children = [
      for (var i = 0; i < options.length; i++) ...[
        if (i > 0)
          SizedBox(
            width: direction == Axis.horizontal ? 14 : 0,
            height: direction == Axis.vertical ? 8 : 0,
          ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(options[i].value),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: VlMotion.fast,
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.bgElevated,
                  border: Border.all(
                    color: options[i].value == value
                        ? t.primary.base
                        : t.dividerStrong,
                    width: options[i].value == value ? 5 : 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      options[i].label,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: scale.fontMd,
                        fontWeight: options[i].value == value
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (options[i].description != null)
                      Text(
                        options[i].description!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ];

    return direction == Axis.horizontal
        ? Wrap(spacing: 14, runSpacing: 8, children: children)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          );
  }
}

enum VlSwitchSize { sm, md }

class VlSwitch extends StatefulWidget {
  const VlSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.tone = VlTone.primary,
    this.size = VlSwitchSize.md,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final VlTone tone;
  final VlSwitchSize size;
  final bool disabled;

  @override
  State<VlSwitch> createState() => _VlSwitchState();
}

class _VlSwitchState extends State<VlSwitch> {
  double? _dragRatio;

  double get _w => widget.size == VlSwitchSize.sm ? 36.0 : 44.0;
  double get _h => widget.size == VlSwitchSize.sm ? 20.0 : 24.0;
  double get _thumb => widget.size == VlSwitchSize.sm ? 12.0 : 16.0;
  double get _maxTravel => widget.size == VlSwitchSize.sm ? 16.0 : 20.0;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final checked = _dragRatio != null ? _dragRatio! >= 0.5 : widget.value;
    final accent = widget.tone == VlTone.secondary ? t.secondary : t.primary;
    final dx = (_dragRatio ?? (widget.value ? 1.0 : 0.0)) * _maxTravel;

    final track = GestureDetector(
      onHorizontalDragUpdate: widget.disabled
          ? null
          : (d) => setState(() {
              final cur = _dragRatio ?? (widget.value ? 1.0 : 0.0);
              _dragRatio = (cur + d.delta.dx / _maxTravel).clamp(0.0, 1.0);
            }),
      onHorizontalDragEnd: widget.disabled
          ? null
          : (d) {
              final next =
                  d.primaryVelocity != null && d.primaryVelocity!.abs() > 80
                  ? d.primaryVelocity! > 0
                  : (_dragRatio ?? (widget.value ? 1.0 : 0.0)) >= 0.5;
              setState(() => _dragRatio = null);
              if (next != widget.value) widget.onChanged(next);
            },
      onTap: widget.disabled ? null : () => widget.onChanged(!widget.value),
      child: AnimatedContainer(
        duration: _dragRatio != null ? Duration.zero : VlMotion.normal,
        curve: VlMotion.decel,
        width: _w,
        height: _h,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: checked ? accent.base : t.bgChip,
          borderRadius: BorderRadius.circular(_h / 2),
          border: Border.all(
            color: checked ? accent.base : t.dividerStrong,
            width: 1,
          ),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: _dragRatio != null ? Duration.zero : VlMotion.normal,
            curve: VlMotion.standard,
            transform: Matrix4.translationValues(dx, 0, 0),
            width: _thumb,
            height: _thumb,
            decoration: BoxDecoration(
              color: checked ? accent.ink : t.textSecondary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );

    Widget row;
    if (widget.label != null || widget.description != null) {
      final textCol = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null)
            Text(
              widget.label!,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontMd,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (widget.description != null) ...[
            const SizedBox(height: 2),
            Text(
              widget.description!,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                height: 1.4,
              ),
            ),
          ],
        ],
      );
      row = LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedW = constraints.hasBoundedWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.disabled
                ? null
                : () => widget.onChanged(!widget.value),
            child: Row(
              mainAxisSize: hasBoundedW ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: hasBoundedW
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                if (hasBoundedW)
                  Expanded(child: textCol)
                else
                  Flexible(fit: FlexFit.loose, child: textCol),
                const SizedBox(width: 12),
                track,
              ],
            ),
          );
        },
      );
    } else {
      row = track;
    }

    return Opacity(opacity: widget.disabled ? 0.45 : 1.0, child: row);
  }
}

class VlSegmentOption<T> {
  const VlSegmentOption({
    required this.value,
    required this.label,
    this.icon,
    this.tooltip,
  });

  final T value;
  final String label;
  final String? icon;
  final String? tooltip;
}

enum VlSegmentSize { sm, md }

enum VlSegmentSurface { activity, surface, base }

enum VlSegmentVariant { sliding, morphGrid }

class VlSegmentedControl<T> extends StatefulWidget {
  const VlSegmentedControl({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.onSelectWithOrigin,
    this.size = VlSegmentSize.md,
    this.surface = VlSegmentSurface.activity,
    this.fullWidth = false,
    this.variant = VlSegmentVariant.sliding,
    this.columns,
  });

  final T value;
  final List<VlSegmentOption<T>> options;
  final ValueChanged<T> onChanged;
  final void Function(T value, Offset origin)? onSelectWithOrigin;
  final VlSegmentSize size;
  final VlSegmentSurface surface;
  final bool fullWidth;
  final VlSegmentVariant variant;
  final int? columns;

  @override
  State<VlSegmentedControl<T>> createState() => _VlSegmentedControlState<T>();
}

class _VlSegmentedControlState<T> extends State<VlSegmentedControl<T>> {
  int? _scrubIdx;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    if (widget.variant == VlSegmentVariant.morphGrid) {
      final cols = widget.columns ?? widget.options.length.clamp(1, 6);
      return LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final opt in widget.options)
              SizedBox(
                width: constraints.hasBoundedWidth
                    ? (constraints.maxWidth - (cols - 1) * 6) / cols
                    : null,
                child: VlButton(
                  size: widget.size == VlSegmentSize.sm
                      ? VlButtonSize.sm
                      : VlButtonSize.md,
                  variant: opt.value == widget.value
                      ? VlButtonVariant.primary
                      : VlButtonVariant.neutral,
                  shape: VlButtonShape.morph,
                  active: opt.value == widget.value,
                  icon: opt.icon,
                  onPressed: () => widget.onChanged(opt.value),
                  onPressedWithOrigin: widget.onSelectWithOrigin == null
                      ? null
                      : (pos) => widget.onSelectWithOrigin!(opt.value, pos),
                  child: Text(opt.label),
                ),
              ),
          ],
        ),
      );
    }

    final h = widget.size == VlSegmentSize.sm ? 26.0 : scale.rowHeight;
    final bg = switch (widget.surface) {
      VlSegmentSurface.activity => t.bgActivity,
      VlSegmentSurface.surface => t.bgSurface,
      VlSegmentSurface.base => t.bgBase,
    };
    final activeIdx =
        _scrubIdx ?? widget.options.indexWhere((o) => o.value == widget.value);
    final count = widget.options.length.clamp(1, 100);

    Widget buildTrack(double? totalWidth) {
      final innerH = h - 4;
      final itemW = totalWidth != null
          ? (totalWidth - 4 - (count - 1) * 2) / count
          : null;

      void handleDrag(Offset localPos, double width) {
        final idx = ((localPos.dx / width) * count).floor().clamp(0, count - 1);
        if (idx != _scrubIdx) {
          setState(() => _scrubIdx = idx);
        }
      }

      return GestureDetector(
        onHorizontalDragUpdate: (d) {
          final w = totalWidth ?? context.size?.width ?? 200;
          handleDrag(d.localPosition, w);
        },
        onHorizontalDragEnd: (_) {
          if (_scrubIdx != null) {
            final idx = _scrubIdx!;
            setState(() => _scrubIdx = null);
            final chosen = widget.options[idx].value;
            if (chosen != widget.value) widget.onChanged(chosen);
          }
        },
        child: Container(
          height: h,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(h / 2),
          ),
          child: Stack(
            children: [
              if (activeIdx >= 0 && itemW != null)
                AnimatedPositioned(
                  duration: _scrubIdx != null ? Duration.zero : VlMotion.medium,
                  curve: VlMotion.standard,
                  left: activeIdx * (itemW + 2),
                  top: 0,
                  bottom: 0,
                  width: itemW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.primary.base,
                      borderRadius: BorderRadius.circular(innerH / 2),
                    ),
                  ),
                ),
              Row(
                mainAxisSize: widget.fullWidth
                    ? MainAxisSize.max
                    : MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.options.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: widget.fullWidth ? 1 : 0,
                      child: VlFocusable(
                        onActivate: () {
                          if (widget.options[i].value != widget.value) {
                            widget.onChanged(widget.options[i].value);
                          }
                        },
                        builder: (context, focused) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) {
                            widget.onSelectWithOrigin?.call(
                              widget.options[i].value,
                              d.globalPosition,
                            );
                            if (widget.options[i].value != widget.value) {
                              widget.onChanged(widget.options[i].value);
                            }
                          },
                          child: AnimatedContainer(
                            foregroundDecoration: focused
                                ? BoxDecoration(
                                    border: Border.all(
                                      color: t.primary.ink,
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      innerH / 2,
                                    ),
                                  )
                                : null,
                            duration: VlMotion.medium,
                            curve: VlMotion.standard,
                            height: innerH,
                            padding: EdgeInsets.symmetric(
                              horizontal: widget.size == VlSegmentSize.sm
                                  ? 10
                                  : 12,
                            ),
                            decoration: itemW == null
                                ? BoxDecoration(
                                    color: i == activeIdx
                                        ? t.primary.base
                                        : const Color(0x00000000),
                                    borderRadius: BorderRadius.circular(
                                      innerH / 2,
                                    ),
                                  )
                                : null,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (widget.options[i].icon != null) ...[
                                  VlIcon(
                                    widget.options[i].icon!,
                                    size: widget.size == VlSegmentSize.sm
                                        ? 11
                                        : 12,
                                    color: i == activeIdx
                                        ? t.primary.ink
                                        : t.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    widget.options[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: i == activeIdx
                                          ? t.primary.ink
                                          : t.textSecondary,
                                      fontSize: widget.size == VlSegmentSize.sm
                                          ? scale.fontSm
                                          : scale.fontMd,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

    if (widget.fullWidth) {
      return LayoutBuilder(
        builder: (context, constraints) => buildTrack(
          constraints.hasBoundedWidth ? constraints.maxWidth : null,
        ),
      );
    }
    return IntrinsicWidth(child: buildTrack(null));
  }
}

class VlTagInput extends StatefulWidget {
  const VlTagInput({
    super.key,
    required this.tags,
    required this.onChanged,
    this.placeholder = '输入标签后按 Enter 添加…',
    this.maxItems = 12,
  });

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;
  final String placeholder;
  final int maxItems;

  @override
  State<VlTagInput> createState() => _VlTagInputState();
}

class _VlTagInputState extends State<VlTagInput> {
  final TextEditingController _ctrl = TextEditingController();

  void _add(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty ||
        widget.tags.contains(clean) ||
        widget.tags.length >= widget.maxItems) {
      _ctrl.clear();
      return;
    }
    widget.onChanged([...widget.tags, clean]);
    _ctrl.clear();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tag in widget.tags)
            VlTag(
              shape: VlTagShape.pill,
              size: VlTagSize.sm,
              closable: true,
              onClose: () =>
                  widget.onChanged(widget.tags.where((e) => e != tag).toList()),
              child: Text(tag),
            ),
          if (widget.tags.length < widget.maxItems)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 110, maxWidth: 220),
              child: TextField(
                controller: _ctrl,
                onSubmitted: _add,
                style: TextStyle(color: t.textPrimary, fontSize: scale.fontSm),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: widget.placeholder,
                  hintStyle: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontSm,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
