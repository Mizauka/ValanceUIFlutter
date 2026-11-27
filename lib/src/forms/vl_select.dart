import 'package:material_ui/material_ui.dart';
import '../icons/vl_icon.dart';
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

class _VlSelectState<T> extends State<VlSelect<T>> {
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  final TextEditingController _searchCtrl = TextEditingController();
  bool _open = false;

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
    _searchCtrl.clear();
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    final width = renderBox?.size.width ?? 220;

    _entry = OverlayEntry(
      builder: (ctx) {
        final t = context.vl;
        final scale = context.vlScale;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.topLeft,
              offset: const Offset(0, 2),
              child: Material(
                color: Colors.transparent,
                child: StatefulBuilder(
                  builder: (ctx, setOverlayState) {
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

                    return Container(
                      width: width.clamp(180.0, 520.0),
                      constraints: const BoxConstraints(maxHeight: 300),
                      decoration: BoxDecoration(
                        color: t.bgElevated,
                        border: Border.all(color: t.dividerStrong, width: 1),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.searchable)
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: VlInput(
                                controller: _searchCtrl,
                                shape: VlInputShape.pill,
                                prefixIcon: 'search',
                                autofocus: true,
                                placeholder: widget.searchPlaceholder,
                                onChanged: (_) => setOverlayState(() {}),
                              ),
                            ),
                          if (filtered.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                widget.emptyText,
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: scale.fontSm,
                                ),
                              ),
                            )
                          else
                            Flexible(
                              child: ListView.builder(
                                padding: const EdgeInsets.all(4),
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final opt = filtered[i];
                                  final selected = opt.value == widget.value;
                                  return GestureDetector(
                                    onTap: opt.disabled
                                        ? null
                                        : () {
                                            widget.onChanged(opt.value);
                                            _close();
                                          },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      color: selected
                                          ? t.primary.soft
                                          : Colors.transparent,
                                      child: Row(
                                        children: [
                                          if (opt.icon != null) ...[
                                            VlIcon(
                                              opt.icon!,
                                              size: 13,
                                              color: selected
                                                  ? t.primary.text
                                                  : t.textSecondary,
                                            ),
                                            const SizedBox(width: 7),
                                          ],
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  opt.label,
                                                  style: TextStyle(
                                                    color: selected
                                                        ? t.primary.text
                                                        : t.textPrimary,
                                                    fontSize: scale.fontMd,
                                                    fontWeight: selected
                                                        ? FontWeight.w800
                                                        : FontWeight.w600,
                                                  ),
                                                ),
                                                if (opt.description != null)
                                                  Text(
                                                    opt.description!,
                                                    style: TextStyle(
                                                      color: t.textMuted,
                                                      fontSize: scale.fontXs,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (selected)
                                            VlIcon(
                                              'check',
                                              size: 13,
                                              color: t.primary.text,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_entry!);
    setState(() => _open = true);
  }

  void _close() {
    _entry?.remove();
    _entry = null;
    if (mounted) setState(() => _open = false);
  }

  @override
  void dispose() {
    _entry?.remove();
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
        CompositedTransformTarget(
          link: _link,
          child: Opacity(
            opacity: widget.disabled ? 0.5 : 1.0,
            child: GestureDetector(
              onTap: _toggle,
              child: Container(
                height: h,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _open ? t.bgBase : t.bgElevated,
                  borderRadius: BorderRadius.circular(
                    widget.shape == VlInputShape.pill ? h / 2 : 0,
                  ),
                  border: Border.all(
                    color: hasError
                        ? t.danger.base
                        : (_open ? t.primary.base : t.dividerHairline),
                    width: _open || hasError ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    if (sel?.icon != null) ...[
                      VlIcon(sel!.icon!, size: 14, color: t.primary.text),
                      const SizedBox(width: 7),
                    ],
                    Expanded(
                      child: Text(
                        sel?.label ?? widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: sel != null ? t.textPrimary : t.textMuted,
                          fontSize: scale.fontMd,
                          fontWeight:
                              sel != null ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    VlIcon(
                      _open ? 'chevron-up' : 'chevron-down',
                      size: 13,
                      color: t.textSecondary,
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
