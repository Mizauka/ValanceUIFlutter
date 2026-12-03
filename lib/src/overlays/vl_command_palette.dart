import 'package:material_ui/material_ui.dart';

import '../forms/vl_input_and_textarea.dart';
import '../icons/vl_icon.dart';
import '../primitives/vl_button.dart';
import '../theme/valance_theme.dart';
import 'vl_dialog.dart';
class VlCommandItem {
  const VlCommandItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon = 'compass',
    required this.onTrigger,
  });
  final String id;
  final String title;
  final String? subtitle;
  final String icon;
  final VoidCallback onTrigger;
}

Future<void> showVlCommandPalette({
  required BuildContext context,
  required List<VlCommandItem> items,
  String placeholder = '搜索页面、组件、章节或正则模式…',
}) {
  return showVlDialog<void>(
    context: context,
    title: '快捷命令',
    maxWidth: 520,
    builder: (ctx) => _CommandPaletteBody(
      items: items,
      placeholder: placeholder,
      onDone: () => Navigator.of(ctx).pop(),
    ),
  );
}

class _CommandPaletteBody extends StatefulWidget {
  const _CommandPaletteBody({
    required this.items,
    required this.placeholder,
    required this.onDone,
  });
  final List<VlCommandItem> items;
  final String placeholder;
  final VoidCallback onDone;
  @override
  State<_CommandPaletteBody> createState() => _CommandPaletteBodyState();
}

class _CommandPaletteBodyState extends State<_CommandPaletteBody> {
  String _query = '';
  bool _useRegex = false;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    List<VlCommandItem> matches = widget.items;
    String? regexErr;
    if (_query.trim().isNotEmpty) {
      if (_useRegex) {
        try {
          final rx = RegExp(_query.trim(), caseSensitive: false);
          matches = widget.items
              .where(
                (i) =>
                    rx.hasMatch(i.title) ||
                    (i.subtitle != null && rx.hasMatch(i.subtitle!)),
              )
              .toList();
        } catch (e) {
          regexErr = '$e';
          matches = const [];
        }
      } else {
        final q = _query.trim().toLowerCase();
        matches = widget.items
            .where(
              (i) =>
                  i.title.toLowerCase().contains(q) ||
                  (i.subtitle?.toLowerCase().contains(q) ?? false),
            )
            .toList();
      }
    }
    return SizedBox(
      height: 320,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: VlInput(
                  prefixIcon: 'search',
                  placeholder: widget.placeholder,
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 8),
              VlButton(
                size: VlButtonSize.sm,
                variant: _useRegex
                    ? VlButtonVariant.primary
                    : VlButtonVariant.neutral,
                onPressed: () => setState(() => _useRegex = !_useRegex),
                child: const Text('.*'),
              ),
            ],
          ),
          if (regexErr != null) ...[
            const SizedBox(height: 6),
            Text(
              regexErr,
              style: TextStyle(color: t.danger.text, fontSize: scale.fontXs),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: matches.isEmpty
                ? Center(
                    child: Text(
                      '未找到匹配的命令或页面结果',
                      style: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.fontSm,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: matches.length,
                    separatorBuilder: (_, _) =>
                        Container(height: 1, color: t.dividerHairline),
                    itemBuilder: (_, idx) {
                      final it = matches[idx];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          widget.onDone();
                          it.onTrigger();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              VlIcon(it.icon, size: 14, color: t.primary.text),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  it.title,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: scale.fontMd,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (it.subtitle != null)
                                Text(
                                  it.subtitle!,
                                  style: TextStyle(
                                    color: t.textMuted,
                                    fontSize: scale.fontXs,
                                  ),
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
  }
}
