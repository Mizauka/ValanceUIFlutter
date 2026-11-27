import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Adds keyboard activation and a focus-highlight flag to custom-drawn
/// controls that would otherwise only react to pointers.
class VlFocusable extends StatefulWidget {
  const VlFocusable({
    super.key,
    required this.onActivate,
    required this.builder,
    this.enabled = true,
  });

  final VoidCallback onActivate;
  final bool enabled;
  final Widget Function(BuildContext context, bool focused) builder;

  @override
  State<VlFocusable> createState() => _VlFocusableState();
}

class _VlFocusableState extends State<VlFocusable> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (widget.enabled) widget.onActivate();
            return null;
          },
        ),
      },
      child: Builder(builder: (context) => widget.builder(context, _focused)),
    );
  }
}
