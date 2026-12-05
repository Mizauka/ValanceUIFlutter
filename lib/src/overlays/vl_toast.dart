import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/valance_theme.dart';
enum VlToastTone { info, success, warning, error }

class VlToastMessage {
  const VlToastMessage({
    required this.text,
    this.tone = VlToastTone.info,
    this.actionLabel,
    this.onAction,
  });
  final String text;
  final VlToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class VlToastController extends ChangeNotifier {
  VlToastMessage? _current;
  Timer? _timer;
  VlToastMessage? get current => _current;
  void show(
    String text, {
    VlToastTone tone = VlToastTone.info,
    Duration duration = const Duration(milliseconds: 2400),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _timer?.cancel();
    _current = VlToastMessage(
      text: text,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    notifyListeners();
    _timer = Timer(duration, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (_current != null) {
      _current = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class VlToastOverlay extends StatefulWidget {
  const VlToastOverlay({
    super.key,
    required this.controller,
    this.bottomOffset = 38,
  });

  final VlToastController controller;
  final double bottomOffset;

  @override
  State<VlToastOverlay> createState() => _VlToastOverlayState();
}

class _VlToastOverlayState extends State<VlToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  VlToastMessage? _displayed;

  @override
  void initState() {
    super.initState();
    _displayed = widget.controller.current;
    _anim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
          reverseDuration: const Duration(milliseconds: 180),
          value: _displayed != null ? 1.0 : 0.0,
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && _displayed != null) {
            setState(() => _displayed = null);
          }
        });
    widget.controller.addListener(_onToastChanged);
  }

  @override
  void didUpdateWidget(covariant VlToastOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onToastChanged);
      widget.controller.addListener(_onToastChanged);
      _onToastChanged();
    }
  }

  void _onToastChanged() {
    final next = widget.controller.current;
    if (next != null) {
      if (!identical(next, _displayed)) {
        setState(() => _displayed = next);
      }
      _anim.forward();
    } else if (_displayed != null) {
      _anim.reverse();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onToastChanged);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final msg = _displayed;
    if (msg == null) return const SizedBox.shrink();

    final colors = switch (msg.tone) {
      VlToastTone.info => (bg: t.primary.base, fg: t.primary.ink),
      VlToastTone.success => (bg: t.secondary.base, fg: t.secondary.ink),
      VlToastTone.warning => (bg: t.warning.base, fg: t.warning.ink),
      VlToastTone.error => (bg: t.danger.base, fg: t.danger.ink),
    };

    return Positioned(
      left: 16,
      right: 16,
      bottom: widget.bottomOffset,
      child: IgnorePointer(
        ignoring: widget.controller.current == null,
        child: Center(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, child) {
              final curved = VlMotion.decel.transform(_anim.value);
              return Opacity(
                opacity: curved.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, (1.0 - curved) * 8.0),
                  child: child,
                ),
              );
            },
            child: GestureDetector(
              onTap: widget.controller.dismiss,
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: ShapeDecoration(
                  color: colors.bg,
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: colors.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        msg.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.fg,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (msg.actionLabel != null && msg.onAction != null) ...[
                      const SizedBox(width: 10),
                      Semantics(
                        button: true,
                        label: msg.actionLabel,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final cb = msg.onAction;
                            widget.controller.dismiss();
                            cb?.call();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: ShapeDecoration(
                              color: colors.fg.withValues(alpha: 0.18),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              msg.actionLabel!,
                              maxLines: 1,
                              style: TextStyle(
                                color: colors.fg,
                                fontSize: scale.fontSm,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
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
      ),
    );
  }
}

class VlTooltip extends StatelessWidget {
  const VlTooltip({super.key, required this.message, required this.child});
  final String message;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Tooltip(
      message: message,
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerStrong),
      ),
      textStyle: TextStyle(color: t.textPrimary, fontSize: 12),
      child: child,
    );
  }
}

