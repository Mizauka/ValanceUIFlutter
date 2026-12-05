import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../layout/vl_push_drawer.dart' show VlGestureIgnoreZone;
import '../primitives/vl_motion_overlay.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';
class VlSheet extends StatefulWidget {
  const VlSheet({
    super.key,
    required this.open,
    required this.onClose,
    this.onClosed,
    this.title = '',
    this.halfRatio = 0.56,
    this.fullRatio = 0.9,
    this.expandable = false,
    this.full = false,
    this.onToggleDetent,
    this.backProgress,
    required this.child,
  });

  final bool open;
  final VoidCallback onClose;
  final VoidCallback? onClosed;
  final String title;
  final double halfRatio;
  final double fullRatio;
  final bool expandable;
  final bool full;
  final VoidCallback? onToggleDetent;

  /// Android predictive-back gesture progress (0..1). Seeks the normal sheet
  /// close track so the sheet follows the finger directly.
  final ValueListenable<double>? backProgress;
  final Widget child;

  @override
  State<VlSheet> createState() => _VlSheetState();
}

enum _SheetPosTarget { closed, half, full, customY }

class _VlSheetState extends State<VlSheet> with TickerProviderStateMixin {
  final ValueNotifier<double> _y = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _handleHover = ValueNotifier<bool>(false);
  late final Ticker _ticker;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _mountedSheet = false;
  late String _cachedTitle;
  late Widget _cachedChild;

  double _lastFullH = 600;
  double _lastHalfH = 340;
  bool _hasYInit = false;

  bool _closing = false;
  bool _dragging = false;
  double _dragStartGlobalY = 0;
  double _dragStartY = 0;
  double _dragY = 0;

  // Predictive back seeks the exact same _y track used by the normal
  // open/close spring, instead of layering an unrelated transform on top.
  bool _backDriving = false;
  double? _backBaseY;

  _SheetPosTarget _restingTarget(bool full) =>
      full ? _SheetPosTarget.full : _SheetPosTarget.half;

  double _resolveTargetY(
    _SheetPosTarget target,
    double fullH,
    double halfH,
    double customY,
  ) => switch (target) {
    _SheetPosTarget.closed => fullH,
    _SheetPosTarget.half => math.max(0.0, fullH - halfH),
    _SheetPosTarget.full => 0.0,
    _SheetPosTarget.customY => customY,
  };

  @override
  void initState() {
    super.initState();
    _mountedSheet = widget.open;
    _cachedTitle = widget.title;
    _cachedChild = widget.child;
    _ticker = createTicker(_onTick);
    widget.backProgress?.addListener(_onBackProgress);
  }

  void _onBackProgress() {
    final progress = (widget.backProgress?.value ?? 0.0).clamp(0.0, 1.0);
    if (!widget.open) {
      _backDriving = false;
      _backBaseY = null;
      return;
    }
    if (progress <= 0.0001) {
      if (_backDriving) {
        final base = _backBaseY;
        if (base != null) _y.value = base;
        _backDriving = false;
        _backBaseY = null;
      }
      return;
    }
    if (_dragging) return;
    if (!_backDriving) {
      _backDriving = true;
      _backBaseY = _y.value;
      _stopSpring();
    }
    final base = _backBaseY ?? _y.value;
    final target = _lastFullH;
    _y.value = (base + (target - base) * progress).clamp(0.0, target);
  }

  void _stopSpring() {
    _spring = null;
    if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  void _settleY(
    double targetY, {
    required _SheetPosTarget targetState,
    double? velocity,
    required bool closing,
    required bool overshoots,
  }) {
    _closing = closing;
    final fromY = _y.value;
    final currentVel = (_spring != null && _ticker.isActive)
        ? _spring!.dx(_now - _start)
        : 0.0;
    final initVel = velocity ?? currentVel;
    final distance = targetY - fromY;
    if (distance.abs() < vlSheetSettleTolerance.distance &&
        initVel.abs() < vlSheetSettleTolerance.velocity) {
      _stopSpring();
      _y.value = targetY;
      _onSettled();
      return;
    }
    final launch = vlLaunchSheetSpring(
      distance,
      initVel,
      overshoots: overshoots,
    );
    _spring = VlSheetSpring(
      from: fromY,
      to: targetY,
      velocity: launch.velocity,
      ratio: launch.ratio,
    );
    if (_ticker.isActive) {
      _start = _now;
      _firstTick = false;
      return;
    }
    _now = 0.0;
    _start = 0.0;
    _firstTick = true;
    _ticker.start();
  }

  void _onSettled() {
    if (_closing && !widget.open) {
      _closing = false;
      _hasYInit = false;
      if (mounted) {
        setState(() => _mountedSheet = false);
      }
      widget.onClosed?.call();
    }
  }

  void _onTick(Duration elapsed) {
    final spring = _spring;
    if (spring == null) {
      _ticker.stop();
      return;
    }
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_firstTick) {
      _firstTick = false;
      _start = _now <= 0 ? -1 / 60 : _now - 1 / 60;
    }
    final t = _now - _start;
    if (spring.isDone(t)) {
      _y.value = spring.to;
      _stopSpring();
      _onSettled();
    } else {
      _y.value = spring.x(t);
    }
  }

  @override
  void didUpdateWidget(covariant VlSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backProgress != widget.backProgress) {
      oldWidget.backProgress?.removeListener(_onBackProgress);
      widget.backProgress?.addListener(_onBackProgress);
    }
    if (widget.open) {
      _cachedTitle = widget.title;
      _cachedChild = widget.child;
      final rest = _restingTarget(widget.expandable && widget.full);
      final targetY = _resolveTargetY(rest, _lastFullH, _lastHalfH, 0.0);
      if (!oldWidget.open) {
        final wasHidden = !_mountedSheet;
        _mountedSheet = true;
        _hasYInit = true;
        if (wasHidden) {
          _y.value = _lastFullH;
        }
        _settleY(targetY, targetState: rest, closing: false, overshoots: false);
      } else if (oldWidget.full != widget.full && !_dragging) {
        _settleY(targetY, targetState: rest, closing: false, overshoots: true);
      }
    } else if (oldWidget.open && !widget.open) {
      _dragging = false;
      _backDriving = false;
      _backBaseY = null;
      _dismissKeyboard();
      _settleY(
        _lastFullH,
        targetState: _SheetPosTarget.closed,
        closing: true,
        overshoots: false,
      );
    }
  }

  @override
  void dispose() {
    widget.backProgress?.removeListener(_onBackProgress);
    _ticker.dispose();
    _y.dispose();
    _handleHover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedSheet && !widget.open) {
      return const SizedBox.shrink();
    }
    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final imeBottom = media.viewInsets.bottom;
    final safeTop = media.viewPadding.top;
    final safeBottom = math.max(
      media.padding.bottom,
      math.min(media.viewPadding.bottom, media.padding.bottom + imeBottom),
    );

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          final maxSheetH = math.max(240.0, h - safeTop - 12.0);
          final baseHalfH = (h * widget.halfRatio).roundToDouble();
          final baseFullH = math
              .max(baseHalfH + 80.0, (h * widget.fullRatio).roundToDouble())
              .clamp(baseHalfH, maxSheetH)
              .toDouble();
          final fullH = imeBottom > 0
              ? math.max(baseFullH, maxSheetH)
              : baseFullH;
          final halfCap = math.min(
            fullH,
            math.max(baseHalfH, maxSheetH - 36.0),
          );
          final halfH = imeBottom > 0
              ? (baseHalfH + imeBottom).clamp(baseHalfH, halfCap).toDouble()
              : baseHalfH;
          final halfOffY = math.max(0.0, fullH - halfH);
          _lastFullH = fullH;
          _lastHalfH = halfH;

          if (!_hasYInit) {
            _hasYInit = true;
            if (widget.open) {
              _y.value = fullH;
              final rest = _restingTarget(widget.expandable && widget.full);
              final targetY = _resolveTargetY(rest, fullH, halfH, 0.0);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && widget.open && !_dragging) {
                  _settleY(
                    targetY,
                    targetState: rest,
                    closing: false,
                    overshoots: false,
                  );
                }
              });
            } else {
              _y.value = fullH;
            }
          } else if (widget.open && !_closing && !_dragging) {
            final rest = _restingTarget(widget.expandable && widget.full);
            final targetY = _resolveTargetY(rest, fullH, halfH, _y.value);
            if (_spring == null) {
              if ((_y.value - targetY).abs() > 0.5) {
                _y.value = targetY;
              }
            } else if ((_spring!.to - targetY).abs() > 0.5) {
              _settleY(
                targetY,
                targetState: rest,
                closing: false,
                overshoots: false,
              );
            }
          }

          final sheetContent = RepaintBoundary(
            child: VlMotionOverlay(
              child: Container(
                height: fullH,
                decoration: BoxDecoration(
                  color: t.bgBase,
                  border: Border(
                    top: BorderSide(color: t.primary.base, width: 2),
                  ),
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MouseRegion(
                    cursor: _dragging
                        ? SystemMouseCursors.grabbing
                        : SystemMouseCursors.grab,
                    onEnter: (_) => _handleHover.value = true,
                    onExit: (_) => _handleHover.value = false,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (d) {
                        _stopSpring();
                        _dragging = true;
                        _dragStartGlobalY = d.globalPosition.dy;
                        _dragStartY = _y.value;
                        _dragY = _y.value;
                        setState(() {});
                      },
                      onVerticalDragUpdate: (d) {
                        final rawY =
                            _dragStartY +
                            (d.globalPosition.dy - _dragStartGlobalY);
                        final nextY = rawY < 0
                            ? -vlRubberBand(-rawY, 32.0)
                            : rawY.clamp(0.0, fullH);
                        _dragY = nextY;
                        _y.value = nextY;
                      },
                      onVerticalDragEnd: (d) {
                        final curY = _dragY;
                        final vy = d.primaryVelocity ?? 0.0;
                        final projectedY = curY + vy * vlSheetProjectionTime;
                        final pastHalf = math.max(0.0, projectedY - halfOffY);
                        _dragging = false;

                        if (widget.expandable) {
                          if (pastHalf > math.min(130.0, halfH * 0.24) ||
                              (vy > 480 && curY > halfOffY - 12)) {
                            _settleY(
                              fullH,
                              targetState: _SheetPosTarget.closed,
                              velocity: vy,
                              closing: true,
                              overshoots: false,
                            );
                            _dismissKeyboard();
                            widget.onClose();
                            return;
                          }
                          final bool wantFull;
                          if (vy < -320) {
                            wantFull = true;
                          } else if (vy > 320) {
                            wantFull = false;
                          } else {
                            wantFull = projectedY <= halfOffY / 2.0;
                          }
                          final target = _restingTarget(wantFull);
                          _settleY(
                            _resolveTargetY(target, fullH, halfH, curY),
                            targetState: target,
                            velocity: vy,
                            closing: false,
                            overshoots: true,
                          );
                          if (wantFull != widget.full &&
                              widget.onToggleDetent != null) {
                            widget.onToggleDetent!();
                          } else {
                            setState(() {});
                          }
                        } else {
                          if (vy > 420 ||
                              projectedY > math.min(160.0, fullH * 0.26)) {
                            _settleY(
                              fullH,
                              targetState: _SheetPosTarget.closed,
                              velocity: vy,
                              closing: true,
                              overshoots: false,
                            );
                            _dismissKeyboard();
                            widget.onClose();
                          } else {
                            _settleY(
                              0.0,
                              targetState: _SheetPosTarget.full,
                              velocity: vy,
                              closing: false,
                              overshoots: true,
                            );
                            setState(() {});
                          }
                        }
                      },
                      onVerticalDragCancel: () {
                        _dragging = false;
                        final rest = _restingTarget(
                          widget.expandable && widget.full,
                        );
                        _settleY(
                          _resolveTargetY(rest, fullH, halfH, _dragY),
                          targetState: rest,
                          closing: false,
                          overshoots: false,
                        );
                        setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                        decoration: BoxDecoration(
                          color: t.bgSurface,
                          border: Border(
                            bottom: BorderSide(color: t.dividerHairline),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _handleHover,
                                  builder: (context, hovered, _) =>
                                      AnimatedContainer(
                                        duration: VlMotion.normal,
                                        curve: VlMotion.decel,
                                        width: (_dragging || hovered) ? 72 : 48,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: (_dragging || hovered)
                                              ? t.primary.base
                                              : t.sashHandle,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 5,
                                  height: 16,
                                  color: t.primary.base,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _cachedTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: t.textPrimary,
                                      fontSize: scale.fontLg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Builder(
                                  builder: (context) {
                                    final canExpand =
                                        widget.expandable &&
                                        widget.onToggleDetent != null;
                                    final isFull = canExpand && widget.full;
                                    final pillIcon = canExpand
                                        ? (isFull ? 'chevron-down' : 'expand')
                                        : 'close';
                                    return MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          if (canExpand && !isFull) {
                                            widget.onToggleDetent!();
                                          } else {
                                            _dismissKeyboard();
                                            widget.onClose();
                                          }
                                        },
                                        child: AnimatedContainer(
                                          key: const ValueKey(
                                            'vl-sheet-detent-btn',
                                          ),
                                          duration: VlMotion.normal,
                                          curve: VlMotion.decel,
                                          height: 26,
                                          width: 34,
                                          decoration: ShapeDecoration(
                                            color: isFull
                                                ? t.primary.base
                                                : t.bgElevated,
                                            shape: const StadiumBorder(),
                                          ),
                                          alignment: Alignment.center,
                                          child: VlIcon(
                                            pillIcon,
                                            size: 13,
                                            color: isFull
                                                ? t.primary.ink
                                                : t.textPrimary,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ExcludeFocus(
                      excluding: !widget.open,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: math.min(
                            math.max(safeBottom, imeBottom),
                            math.max(0.0, fullH - 120.0),
                          ),
                        ),
                        child: MediaQuery.removeViewInsets(
                          context: context,
                          removeBottom: true,
                          child: _cachedChild,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
          );

          return VlGestureIgnoreZone(
            child: IgnorePointer(
              ignoring: !widget.open,
              child: AnimatedBuilder(
                animation: _y,
                builder: (context, child) {
                  final curY = _dragging ? _dragY : _y.value;
                  final progress = (1.0 - (curY / math.max(1.0, fullH))).clamp(
                    0.0,
                    1.0,
                  );
                  final downPastHalf = math.max(0.0, curY - halfOffY);
                  final dragFade = _dragging && downPastHalf > 0
                      ? (1.0 - downPastHalf / math.max(1.0, halfH)).clamp(
                          0.05,
                          1.0,
                        )
                      : 1.0;
                  final backdropAlpha = (0.36 * progress * dragFade).clamp(
                    0.0,
                    0.36,
                  );

                  final double boxH;
                  final double translateY;
                  if (widget.expandable) {
                    if (curY <= halfOffY) {
                      boxH = (fullH - curY).clamp(0.0, fullH + 40.0);
                      translateY = 0.0;
                    } else {
                      boxH = halfH;
                      translateY = curY - halfOffY;
                    }
                  } else {
                    boxH = fullH;
                    translateY = curY;
                  }

                  return Stack(
                    children: [
                      GestureDetector(
                        onTap: () {
                          _dismissKeyboard();
                          widget.onClose();
                        },
                        child: Container(
                          color: Colors.black.withValues(alpha: backdropAlpha),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: boxH,
                        child: Transform.translate(
                          offset: Offset(0, translateY),
                          child: child,
                        ),
                      ),
                    ],
                  );
                },
                child: sheetContent,
              ),
            ),
          );
        },
      ),
    );
  }
}

