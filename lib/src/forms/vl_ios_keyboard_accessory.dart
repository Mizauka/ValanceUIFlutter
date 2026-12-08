import 'dart:async' show unawaited;

import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../theme/valance_theme.dart';

/// App-level iOS keyboard accessory bar host.
///
/// On iOS, numeric (`TextInputType.number`, `numberWithOptions(decimal: true)`),
/// phone, and multiline keyboards have no native Done/Confirm key. When one of
/// those fields is focused while the soft keyboard is visible (`viewInsets.bottom > 0`),
/// this host:
/// 1. Docks a themed accessory bar with a localized Done button directly above
///    the keyboard (`bottom: imeBottom`).
/// 2. Expands the subtree's `MediaQuery.viewInsets.bottom` by [barHeight] so
///    sheets, push pages, dialogs, and scrollables automatically reserve space
///    above BOTH the keyboard and the accessory bar.
class VlIosKeyboardAccessoryHost extends StatefulWidget {
  const VlIosKeyboardAccessoryHost({
    super.key,
    required this.child,
    this.doneLabel = 'Done',
    this.barHeight = 40.0,
  });

  final Widget child;
  final String doneLabel;
  final double barHeight;

  @override
  State<VlIosKeyboardAccessoryHost> createState() =>
      _VlIosKeyboardAccessoryHostState();
}

class _VlIosKeyboardAccessoryHostState
    extends State<VlIosKeyboardAccessoryHost> {
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handleFocusChange);
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  EditableText? _findFocusedEditable(FocusNode? node) {
    final ctx = node?.context;
    if (ctx == null || !ctx.mounted) return null;
    final w = ctx.widget;
    if (w is EditableText) return w;
    return ctx.findAncestorWidgetOfExactType<EditableText>();
  }

  EditableTextState? _findFocusedEditableState(FocusNode? node) {
    final ctx = node?.context;
    if (ctx == null || !ctx.mounted) return null;
    if (ctx is StatefulElement && ctx.state is EditableTextState) {
      return ctx.state as EditableTextState;
    }
    return ctx.findAncestorStateOfType<EditableTextState>();
  }

  bool _needsIosDoneBar(EditableText? editable) {
    if (editable == null || editable.readOnly) return false;
    final kb = editable.keyboardType;
    if (kb.index == TextInputType.number.index ||
        kb.index == TextInputType.phone.index ||
        kb.index == TextInputType.multiline.index) {
      return true;
    }
    final maxLines = editable.maxLines;
    return maxLines == null || maxLines > 1;
  }

  void _handleDonePressed() {
    final primary = FocusManager.instance.primaryFocus;
    final editableState = _findFocusedEditableState(primary);
    if (editableState != null && editableState.mounted) {
      editableState.performAction(TextInputAction.done);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    final media = MediaQuery.of(context);
    final imeBottom = media.viewInsets.bottom;
    final primary = FocusManager.instance.primaryFocus;
    final showBar =
        isIOS &&
        imeBottom > 0.0 &&
        primary != null &&
        primary.hasFocus &&
        _needsIosDoneBar(_findFocusedEditable(primary));

    // Always keep the Stack -> MediaQuery -> widget.child topology stable so
    // toggling the iOS keyboard Done bar never reparents/unmounts the subtree
    // or drops the active EditableText focus and keyboard connection.
    final effectiveMedia = showBar
        ? media.copyWith(
            viewInsets: media.viewInsets.copyWith(
              bottom: imeBottom + widget.barHeight,
            ),
          )
        : media;

    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(data: effectiveMedia, child: widget.child),
        if (showBar)
          Positioned(
            left: 0,
            right: 0,
            bottom: imeBottom,
            height: widget.barHeight,
            child: Builder(
              builder: (context) {
                final t = context.vl;
                return Material(
                  color: t.bgSurface,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.bgSurface,
                      border: Border(
                        top: BorderSide(color: t.dividerStrong, width: 1.0),
                        bottom: BorderSide(
                          color: t.dividerHairline,
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            key: const ValueKey('vl-ios-keyboard-done-btn'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _handleDonePressed,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  VlIcon(
                                    'check',
                                    size: 14,
                                    color: t.primary.text,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    widget.doneLabel,
                                    style: TextStyle(
                                      color: t.primary.text,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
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
                );
              },
            ),
          ),
      ],
    );
  }
}
