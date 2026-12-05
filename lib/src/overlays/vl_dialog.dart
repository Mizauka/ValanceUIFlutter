import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show PredictiveBackEvent, SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../primitives/vl_icon_button.dart';
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlDialogTone { primary, secondary, danger }

/// Builds a continuity transition for [showVlDialog] and picker dialogs.
///
/// When [sourceRect] is supplied, the dialog expands smoothly from the trigger
/// element's position and scale (`cubic-bezier(.32, .72, 0, 1)`) and shrinks
/// back on dismissal. Under Reduced Motion, displacement and scale are removed
/// in favor of a pure 150ms fade.
RouteTransitionsBuilder vlDialogTransitionBuilderFor({Rect? sourceRect}) {
  return (ctx, anim, secondaryAnim, child) {
    final reduced = VlMotion.reducedOf(ctx);
    if (reduced) {
      return FadeTransition(opacity: anim, child: child);
    }
    final curved = CurvedAnimation(parent: anim, curve: VlMotion.continuity);
    if (sourceRect != null) {
      final viewSize = MediaQuery.sizeOf(ctx);
      final center = Offset(viewSize.width / 2, viewSize.height / 2);
      final delta = sourceRect.center - center;
      return AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, inner) {
          final p = curved.value.clamp(0.0, 1.0);
          final scale = ui.lerpDouble(0.42, 1.0, p)!;
          final offset = delta * (1.0 - p);
          final fade = const Interval(
            0.0,
            0.52,
            curve: Curves.easeOut,
          ).transform(anim.value.clamp(0.0, 1.0));
          return Opacity(
            opacity: fade,
            child: Transform.translate(
              offset: offset,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: inner,
              ),
            ),
          );
        },
      );
    }
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      ),
    );
  };
}

Widget vlDialogTransitionBuilder(
  BuildContext ctx,
  Animation<double> anim,
  Animation<double> secondaryAnim,
  Widget child,
) => vlDialogTransitionBuilderFor()(ctx, anim, secondaryAnim, child);

Future<T?> showVlDialog<T>({
  required BuildContext context,
  required String title,
  String? description,
  VlDialogTone tone = VlDialogTone.primary,
  double maxWidth = 460,
  bool closeOnBackdrop = true,
  bool showCloseButton = true,
  Rect? sourceRect,
  required Widget Function(BuildContext dialogContext) builder,
  Widget Function(BuildContext dialogContext)? footerBuilder,
}) async {
  final focusMemory = VlFocusMemory()..capture();
  final duration = VlMotion.scaledDuration(
    context,
    const Duration(milliseconds: 360),
  );
  final result = await showGeneralDialog<T>(
    context: context,
    barrierDismissible: closeOnBackdrop,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: duration,
    transitionBuilder: vlDialogTransitionBuilderFor(sourceRect: sourceRect),
    pageBuilder: (ctx, _, _) {
      final viewInsets = MediaQuery.viewInsetsOf(ctx);
      return VlPredictiveDialogHost(
        enabled: closeOnBackdrop,
        child: PopScope(
          canPop: closeOnBackdrop && viewInsets.bottom <= 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (MediaQuery.viewInsetsOf(ctx).bottom > 0) {
              FocusManager.instance.primaryFocus?.unfocus();
              unawaited(
                SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
              );
            }
          },
          child: Center(
            child: Padding(
              padding: viewInsets + const EdgeInsets.all(16),
              child: Material(
                color: Colors.transparent,
                child: RepaintBoundary(
                  child: VlDialogCard(
                    title: title,
                    description: description,
                    tone: tone,
                    maxWidth: maxWidth,
                    showCloseButton: showCloseButton,
                    onClose: () => Navigator.of(ctx).pop(),
                    footer: footerBuilder?.call(ctx),
                    child: builder(ctx),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  WidgetsBinding.instance.addPostFrameCallback((_) => focusMemory.restore());
  return result;
}

/// Gives [showVlDialog] the same follow-the-finger predictive-back behavior as
/// the mobile sheets. The dialog card tracks the system gesture directly and
/// the route is only popped after a successful commit.
class VlPredictiveDialogHost extends StatefulWidget {
  const VlPredictiveDialogHost({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<VlPredictiveDialogHost> createState() => VlPredictiveDialogHostState();
}

class VlPredictiveDialogHostState extends State<VlPredictiveDialogHost>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);
  late final AnimationController _cancel;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cancel =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 200),
        )..addListener(() {
          if (!_active) _progress.value = _cancel.value;
        });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (!widget.enabled || backEvent.isButtonEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return false;
    _cancel.stop();
    _active = true;
    _progress.value = backEvent.progress;
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_active) return;
    _progress.value = backEvent.progress;
  }

  @override
  void handleCommitBackGesture() {
    if (!_active) return;
    _active = false;
    _cancel.stop();
    _progress.value = 1.0;
    Navigator.of(context).pop();
  }

  @override
  void handleCancelBackGesture() {
    if (!_active) return;
    _active = false;
    final from = _progress.value;
    if (from <= 0.001) {
      _progress.value = 0.0;
      return;
    }
    _cancel
      ..value = from
      ..animateBack(
        0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      child: widget.child,
      builder: (context, value, child) {
        final p = value.clamp(0.0, 1.0);
        final safeChild =
            Theme.of(context).platform == TargetPlatform.iOS && child != null
            ? SafeArea(child: child)
            : child;
        return Opacity(
          opacity: (1.0 - 0.18 * p).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 18 * p),
            child: Transform.scale(scale: 1.0 - 0.04 * p, child: safeChild),
          ),
        );
      },
    );
  }
}

class VlDialogCard extends StatelessWidget {
  const VlDialogCard({
    super.key,
    required this.title,
    this.description,
    this.tone = VlDialogTone.primary,
    this.maxWidth = 460,
    this.showCloseButton = true,
    required this.onClose,
    this.footer,
    required this.child,
  });
  final String title;
  final String? description;
  final VlDialogTone tone;
  final double maxWidth;
  final bool showCloseButton;
  final VoidCallback onClose;
  final Widget? footer;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final barColor = switch (tone) {
      VlDialogTone.primary => t.primary.base,
      VlDialogTone.secondary => t.secondary.base,
      VlDialogTone.danger => t.danger.base,
    };
    final viewH = MediaQuery.sizeOf(context).height;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final safeInsets = MediaQuery.paddingOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: (viewH - viewInsets.vertical - safeInsets.vertical - 40)
            .clamp(180, 860),
      ),
      child: VlMotionOverlay(
        child: Container(
          decoration: BoxDecoration(
            color: t.bgBase,
            border: Border.all(color: t.dividerStrong, width: 1),
          ),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3, color: barColor),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              decoration: BoxDecoration(
                color: t.bgSurface,
                border: Border(bottom: BorderSide(color: t.dividerHairline)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontLg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (description != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            description!,
                            style: TextStyle(
                              color: t.textSecondary,
                              fontSize: scale.fontSm,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showCloseButton) ...[
                    const SizedBox(width: 8),
                    VlIconButton(
                      icon: 'close',
                      size: VlIconButtonSize.sm,
                      morphOnHover: true,
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        unawaited(
                          SystemChannels.textInput.invokeMethod<void>(
                            'TextInput.hide',
                          ),
                        );
                        onClose();
                      },
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: Padding(padding: const EdgeInsets.all(16), child: child),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.bgSurface,
                  border: Border(top: BorderSide(color: t.dividerHairline)),
                ),
                child: footer,
              ),
          ],
        ),
        ),
      ),
    );
  }
}

