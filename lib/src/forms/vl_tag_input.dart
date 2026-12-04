import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show InputBorder, InputDecoration, TextField;

import '../primitives/vl_primitives.dart';
import '../theme/valance_theme.dart';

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
