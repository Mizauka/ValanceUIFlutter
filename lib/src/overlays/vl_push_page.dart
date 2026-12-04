import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart'
    show SchedulerBinding, SchedulerPhase, Ticker;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:material_ui/material_ui.dart';

import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../navigation/vl_expandable_header.dart'
    show
        VlCollapsibleMobileBar,
        VlExpandableHeaderBodyShift,
        VlExpandableHeaderController,
        VlExpandableHeaderScrollObserver,
        VlExpandableHeaderTopInset;
import '../navigation/vl_navigation_widgets.dart' show VlTitleToggleButton;
import '../theme/valance_theme.dart';
import '../theme/vl_spring.dart';

/// Full-screen iOS-style secondary push page that slides in horizontally from
/// the right with device-matched rounded corners, slides back out on dismiss,
/// supports Android predictive-back progress, and supports interactive
/// left-edge swipe-back gestures.
class VlPushPage extends StatefulWidget {
  const VlPushPage({
    super.key,
    required this.open,
    required this.title,
    required this.onClose,
    this.onClosed,
    this.cornerRadius = 0.0,
    this.backProgress,
    this.progressNotifier,
    this.parallaxProgress,
    this.trailing,
    required this.child,
  });

  final bool open;
  final String title;
  final VoidCallback onClose;
  final VoidCallback? onClosed;

  /// Device screen corner radius in logical pixels. Applied to the sliding
  /// page so it enters and exits with corners matching the physical display.
  final double cornerRadius;

  /// Android predictive-back progress (`0..1`). Seeks the same horizontal
  /// translation track as the open/close spring so commit and cancel are
  /// seamless.
  final ValueListenable<double>? backProgress;

  /// Optional live visibility progress (`0.0` = closed, `1.0` = fully open)
  /// driven synchronously by the page's horizontal track so an underlying
  /// primary page can apply parallax displacement (e.g. `0.5x`) with zero
  /// widget rebuilds.
  final ValueNotifier<double>? progressNotifier;

  /// Optional visibility progress (`0..1`) of a higher-level [VlPushPage]
  /// stacked above this page. Shifts this page leftward by `0.5x` width in
  /// lockstep with the incoming tertiary page.
  final ValueListenable<double>? parallaxProgress;

  final Widget? trailing;
  final Widget child;

  @override
  State<VlPushPage> createState() => _VlPushPageState();
}

class _VlPushPageState extends State<VlPushPage>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _x = ValueNotifier<double>(1000.0);
  final VlExpandableHeaderController _headerCtrl =
      VlExpandableHeaderController();
  late final Ticker _ticker;
  VlSheetSpring? _spring;
  double _now = 0.0;
  double _start = 0.0;
  bool _firstTick = false;

  bool _mountedPage = false;
  bool _closing = false;
  bool _hasXInit = false;
  bool _dragging = false;
  double _dragStartGlobalX = 0.0;
  double _dragStartX = 0.0;
  double _lastW = 420.0;

  bool _backDriving = false;
  double? _backBaseX;

  late String _cachedTitle;
  late Widget _cachedChild;
  Widget? _cachedTrailing;

  @override
  void initState() {
    super.initState();
    _cachedTitle = widget.title;
    _cachedChild = widget.child;
    _cachedTrailing = widget.trailing;
    _mountedPage = widget.open;
    _ticker = createTicker(_onTick);
    _x.addListener(_syncProgress);
    widget.backProgress?.addListener(_onBackProgress);
  }

  void _writeProgress(ValueNotifier<double>? notifier, double value) {
    if (notifier == null) return;
    if ((notifier.value - value).abs() <= 1e-4) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if ((notifier.value - value).abs() > 1e-4) {
          notifier.value = value;
        }
      });
    } else {
      notifier.value = value;
    }
  }

  void _syncProgress() {
    final next = (!_mountedPage && !widget.open) || _lastW <= 0
        ? 0.0
        : (1.0 - (_x.value / _lastW).clamp(0.0, 1.0));
    _writeProgress(widget.progressNotifier, next);
  }

  void _onBackProgress() {
    final progress = (widget.backProgress?.value ?? 0.0).clamp(0.0, 1.0);
    if (!widget.open || _closing) {
      _backDriving = false;
      _backBaseX = null;
      return;
    }
    if (progress <= 0.0001) {
      final wasDriving = _backDriving;
      _backDriving = false;
      _backBaseX = null;
      if ((wasDriving || _x.value.abs() > 0.5) && !_dragging) {
        _settleX(0.0, closing: false);
      }
      return;
    }
    if (_dragging) {
      _dragging = false;
    }
    if (!_backDriving) {
      _backDriving = true;
      _backBaseX = _x.value;
      _stopSpring();
    }
    final base = _backBaseX ?? 0.0;
    final target = _lastW;
    _x.value = (base + (target - base) * progress).clamp(0.0, target);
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

  void _settleX(
    double targetX, {
    double? velocity,
    required bool closing,
  }) {
    _closing = closing;
    final fromX = _x.value;
    final currentVel = (_spring != null && _ticker.isActive)
        ? _spring!.dx(_now - _start)
        : 0.0;
    final initVel = velocity ?? currentVel;
    final distance = targetX - fromX;
    if (distance.abs() < vlSheetSettleTolerance.distance &&
        initVel.abs() < vlSheetSettleTolerance.velocity) {
      _stopSpring();
      _x.value = targetX;
      _onSettled();
      return;
    }
    final launch = vlLaunchSheetSpring(
      distance,
      initVel,
      overshoots: false,
    );
    _spring = VlSheetSpring(
      from: fromX,
      to: targetX,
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
      _hasXInit = false;
      _writeProgress(widget.progressNotifier, 0.0);
      if (mounted) {
        setState(() => _mountedPage = false);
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
      _x.value = spring.to;
      _stopSpring();
      _onSettled();
    } else {
      _x.value = spring.x(t);
    }
  }

  @override
  void didUpdateWidget(covariant VlPushPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backProgress != widget.backProgress) {
      oldWidget.backProgress?.removeListener(_onBackProgress);
      widget.backProgress?.addListener(_onBackProgress);
    }
    if (oldWidget.progressNotifier != widget.progressNotifier) {
      _writeProgress(oldWidget.progressNotifier, 0.0);
      _syncProgress();
    }
    if (widget.open) {
      _cachedTitle = widget.title;
      _cachedChild = widget.child;
      _cachedTrailing = widget.trailing;
      if (!oldWidget.open) {
        final wasHidden = !_mountedPage;
        _mountedPage = true;
        _hasXInit = true;
        _headerCtrl.reset();
        if (wasHidden) {
          _x.value = _lastW;
        }
        _settleX(0.0, closing: false);
      }
    } else if (oldWidget.open && !widget.open) {
      _dragging = false;
      _backDriving = false;
      _backBaseX = null;
      _dismissKeyboard();
      if (!(_closing &&
          _spring != null &&
          (_spring!.to - _lastW).abs() < 0.5)) {
        _settleX(_lastW, closing: true);
      }
    }
  }

  @override
  void dispose() {
    widget.backProgress?.removeListener(_onBackProgress);
    _x.removeListener(_syncProgress);
    _ticker.dispose();
    _headerCtrl.dispose();
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedPage && !widget.open) {
      return const SizedBox.shrink();
    }

    final t = context.vl;
    final scale = context.vlScale;
    final media = MediaQuery.of(context);
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    final enableEdgeSwipe =
        widget.open && !_closing && (!isAndroid || widget.backProgress == null);
    final imeBottom = media.viewInsets.bottom;
    final safeTop = math.max(media.padding.top, media.viewPadding.top);
    final safeBottom = math.max(media.padding.bottom, media.viewPadding.bottom);
    final btnSize = scale.rowHeight;
    final collapsedBarH = scale.rowHeight + scale.panePad * 2 + safeTop;
    final cornerR = widget.cornerRadius.clamp(0.0, 200.0);

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = math.max(1.0, constraints.maxWidth);
          _lastW = w;

          if (!_hasXInit) {
            _hasXInit = true;
            if (widget.open) {
              _x.value = w;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && widget.open && !_dragging && !_backDriving) {
                  _settleX(0.0, closing: false);
                }
              });
            } else {
              _x.value = w;
            }
          } else if (widget.open &&
              !_closing &&
              !_dragging &&
              !_backDriving &&
              _spring == null &&
              _x.value.abs() > 0.5) {
            _x.value = 0.0;
          }

          final pageBody = RepaintBoundary(
            child: ColoredBox(
              color: t.bgBase,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    top: 0,
                    child: VlExpandableHeaderTopInset(
                      topClearance: collapsedBarH,
                      child: ClipRect(
                        child: VlExpandableHeaderBodyShift(
                          controller: _headerCtrl,
                          child: VlExpandableHeaderScrollObserver(
                            controller: _headerCtrl,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: imeBottom),
                              child: MediaQuery.removeViewInsets(
                                context: context,
                                removeBottom: true,
                                child: _cachedChild,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: VlCollapsibleMobileBar(
                      title: _cachedTitle,
                      controller: _headerCtrl,
                      safeTop: safeTop,
                      leading: VlTitleToggleButton(
                        key: const ValueKey('vl-push-page-back-btn'),
                        icon: 'chevron-left',
                        size: btnSize,
                        iconSize: 18.0,
                        onTap: () {
                          _dismissKeyboard();
                          widget.onClose();
                        },
                      ),
                      trailing: _cachedTrailing,
                    ),
                  ),
                  if (imeBottom <= 0.0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: safeBottom + 44.0,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                t.bgBase,
                                t.bgBase.withValues(alpha: 0.96),
                                t.bgBase.withValues(alpha: 0.80),
                                t.bgBase.withValues(alpha: 0.38),
                                t.bgBase.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.30, 0.60, 0.84, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );

          final animation = widget.parallaxProgress == null
              ? _x
              : Listenable.merge([_x, widget.parallaxProgress!]);

          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final curX = _x.value.clamp(0.0, w);
              final visibility = (1.0 - curX / w).clamp(0.0, 1.0);
              final nextP =
                  widget.parallaxProgress?.value.clamp(0.0, 1.0) ?? 0.0;
              final parallaxOffset = -w * 0.5 * nextP;
              final isSliding = curX > 0.5;
              final hasRadius = cornerR > 0.5;

              Widget surface = child!;
              if (hasRadius) {
                surface = ClipRRect(
                  borderRadius: BorderRadius.circular(cornerR),
                  clipBehavior: Clip.antiAlias,
                  child: surface,
                );
              }

              // Always keep DecoratedBox in the tree so toggling isSliding
              // never unmounts/remounts the page subtree mid-animation.
              surface = DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: hasRadius
                      ? BorderRadius.circular(cornerR)
                      : null,
                  boxShadow: isSliding
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: 0.12 * visibility,
                            ),
                            blurRadius: 16,
                            offset: const Offset(-3, 0),
                          ),
                        ]
                      : null,
                ),
                child: surface,
              );

              return ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        ignoring: !widget.open || _closing,
                        child: ColoredBox(
                          color: Colors.black.withValues(
                            alpha: 0.14 * visibility,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(curX + parallaxOffset, 0),
                      child: VlGestureIgnoreZone(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            surface,
                            if (enableEdgeSwipe)
                              Positioned(
                                top: 0,
                                bottom: 0,
                                left: 0,
                                width: 28,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onHorizontalDragStart: (d) {
                                    if (_backDriving) return;
                                    _stopSpring();
                                    _dragging = true;
                                    _dragStartGlobalX = d.globalPosition.dx;
                                    _dragStartX = _x.value;
                                  },
                                  onHorizontalDragUpdate: (d) {
                                    if (!_dragging || _backDriving) return;
                                    final dx =
                                        d.globalPosition.dx - _dragStartGlobalX;
                                    _x.value = (_dragStartX + dx).clamp(0.0, w);
                                  },
                                  onHorizontalDragEnd: (d) {
                                    if (!_dragging) return;
                                    _dragging = false;
                                    if (_backDriving) return;
                                    final vx = d.primaryVelocity ?? 0.0;
                                    final projected =
                                        _x.value + vx * vlSheetProjectionTime;
                                    if (projected > w * 0.36 || vx > 450.0) {
                                      _dismissKeyboard();
                                      _settleX(w, velocity: vx, closing: true);
                                      widget.onClose();
                                    } else {
                                      _settleX(
                                        0.0,
                                        velocity: vx,
                                        closing: false,
                                      );
                                    }
                                  },
                                  onHorizontalDragCancel: () {
                                    if (!_dragging) return;
                                    _dragging = false;
                                    if (_backDriving) return;
                                    if (_x.value > w * 0.5) {
                                      _dismissKeyboard();
                                      _settleX(w, closing: true);
                                      widget.onClose();
                                    } else {
                                      _settleX(0.0, closing: false);
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            child: pageBody,
          );
        },
      ),
    );
  }
}
