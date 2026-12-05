import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/widgets.dart';

/// Scoped topmost-paint host for tactile elevated layers ([VlElasticPress],
/// [VlBottomDock] active pill, [VlSegmentedControl] active pill, [VlSwitch]
/// lifted thumb).
///
/// Placing a [VlMotionOverlay] at the boundary of each visual stacking layer
/// (workbench base surface, [VlPushDrawer] drawer, [VlDockSheet], [VlPushPage],
/// [VlSheet], [VlDialogCard]) keeps dragged or rebounding controls topmost
/// above every sibling within their own layer, while ensuring they NEVER paint
/// above higher-order layers such as an incoming [VlPushPage], a [VlDockSheet]
/// scrim, a [VlDialog], or window chrome.
///
/// Unlike a nested Flutter [Overlay], [VlMotionOverlay] is invisible to
/// [Tooltip], [EditableText] selection toolbars, and [Overlay.of] dropdowns so
/// standard framework overlays remain completely unaffected.
class VlMotionOverlay extends StatefulWidget {
  const VlMotionOverlay({
    super.key,
    this.clipBehavior = Clip.none,
    required this.child,
  });

  final Clip clipBehavior;
  final Widget child;

  static _VlMotionOverlayHost? _maybeHostOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_VlMotionOverlayScope>()
      ?.host;

  @override
  State<VlMotionOverlay> createState() => _VlMotionOverlayState();
}

class _VlMotionOverlayState extends State<VlMotionOverlay> {
  final _VlMotionOverlayHost _host = _VlMotionOverlayHost();

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _VlMotionOverlayScope(
      host: _host,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: widget.clipBehavior,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: _VlMotionOverlayStage(
                  host: _host,
                  clipBehavior: widget.clipBehavior,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VlMotionOverlayScope extends InheritedWidget {
  const _VlMotionOverlayScope({
    required this.host,
    required super.child,
  });

  final _VlMotionOverlayHost host;

  @override
  bool updateShouldNotify(_VlMotionOverlayScope oldWidget) =>
      oldWidget.host != host;
}

class _VlMotionPortalEntry {
  _VlMotionPortalEntry(this.builder);

  final GlobalKey key = GlobalKey();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  WidgetBuilder builder;
  bool detached = true;
  bool _dirtyScheduled = false;
  bool _disposed = false;

  void markNeedsBuild() {
    if (_disposed || detached) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      if (_dirtyScheduled) return;
      _dirtyScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dirtyScheduled = false;
        if (!_disposed && !detached) {
          revision.value++;
        }
      });
      return;
    }
    revision.value++;
  }

  void dispose() {
    _disposed = true;
    detached = true;
    revision.dispose();
  }
}

class _VlMotionOverlayHost extends ChangeNotifier {
  final List<_VlMotionPortalEntry> _entries = [];
  bool _notifyScheduled = false;
  bool _disposed = false;

  List<_VlMotionPortalEntry> get entries => _entries;

  void attach(_VlMotionPortalEntry entry, {bool bringToFront = false}) {
    if (_disposed) return;
    entry.detached = false;
    final idx = _entries.indexOf(entry);
    if (idx < 0) {
      _entries.add(entry);
      _scheduleNotify();
    } else if (bringToFront && idx != _entries.length - 1) {
      _entries
        ..removeAt(idx)
        ..add(entry);
      _scheduleNotify();
    }
  }

  void detach(_VlMotionPortalEntry entry) {
    entry.detached = true;
    if (_disposed) return;
    if (_entries.remove(entry)) {
      _scheduleNotify();
    }
  }

  void _scheduleNotify() {
    if (_disposed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      if (_notifyScheduled) return;
      _notifyScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notifyScheduled = false;
        if (!_disposed) {
          notifyListeners();
        }
      });
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final entry in _entries) {
      entry.detached = true;
    }
    _entries.clear();
    super.dispose();
  }
}

class _VlMotionOverlayStage extends StatelessWidget {
  const _VlMotionOverlayStage({
    required this.host,
    required this.clipBehavior,
  });

  final _VlMotionOverlayHost host;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: host,
      builder: (context, _) {
        final entries = host.entries;
        if (entries.isEmpty) return const SizedBox.shrink();
        return Stack(
          fit: StackFit.expand,
          clipBehavior: clipBehavior,
          children: [
            for (final entry in entries)
              if (!entry.detached)
                _VlMotionStageItem(key: entry.key, entry: entry),
          ],
        );
      },
    );
  }
}

class _VlMotionStageItem extends StatelessWidget {
  const _VlMotionStageItem({super.key, required this.entry});

  final _VlMotionPortalEntry entry;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: entry.revision,
      builder: (context, _, _) {
        if (entry.detached) return const SizedBox.shrink();
        return entry.builder(context);
      },
    );
  }
}

/// Controller for [VlMotionPortal], supporting dynamic z-order promotion via
/// `show(bringToFront: true)`.
class VlMotionPortalController {
  bool _isShowing = false;
  _VlMotionPortalState? _state;

  bool get isShowing => _isShowing;

  void show({bool bringToFront = false}) {
    _isShowing = true;
    _state?._syncShowing(bringToFront: bringToFront);
  }

  void hide() {
    _isShowing = false;
    _state?._syncShowing();
  }

  void _attachState(_VlMotionPortalState state) {
    _state = state;
  }

  void _detachState(_VlMotionPortalState state) {
    if (_state == state) {
      _state = null;
    }
  }
}

/// Projects [overlayChildBuilder] into the nearest enclosing [VlMotionOverlay]
/// when present, falling back to Flutter's [OverlayPortal] only for standalone
/// widgets mounted outside a [VlMotionOverlay].
class VlMotionPortal extends StatefulWidget {
  const VlMotionPortal({
    super.key,
    required this.controller,
    required this.overlayChildBuilder,
    required this.child,
  });

  final VlMotionPortalController controller;
  final WidgetBuilder overlayChildBuilder;
  final Widget child;

  /// Returns whether an enclosing [VlMotionOverlay] or fallback [Overlay]
  /// exists in [context].
  static bool hasHostOf(BuildContext context) =>
      VlMotionOverlay._maybeHostOf(context) != null ||
      Overlay.maybeOf(context) != null;

  @override
  State<VlMotionPortal> createState() => _VlMotionPortalState();
}

class _VlMotionPortalState extends State<VlMotionPortal> {
  final OverlayPortalController _fallbackCtrl = OverlayPortalController();
  late final _VlMotionPortalEntry _entry = _VlMotionPortalEntry(
    widget.overlayChildBuilder,
  );

  _VlMotionOverlayHost? _scopedHost;
  bool _hasFallbackOverlay = false;

  @override
  void initState() {
    super.initState();
    widget.controller._attachState(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextHost = VlMotionOverlay._maybeHostOf(context);
    final nextFallback = nextHost == null && Overlay.maybeOf(context) != null;
    if (nextHost != _scopedHost) {
      _scopedHost?.detach(_entry);
      _scopedHost = nextHost;
      if (_scopedHost != null && _fallbackCtrl.isShowing) {
        _hideFallbackSafe();
      }
    }
    _hasFallbackOverlay = nextFallback;
    if (widget.controller.isShowing) {
      _syncShowing();
    }
  }

  @override
  void didUpdateWidget(covariant VlMotionPortal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.builder = widget.overlayChildBuilder;
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._detachState(this);
      widget.controller._attachState(this);
      _syncShowing();
    } else if (_scopedHost != null && widget.controller.isShowing) {
      _entry.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    widget.controller._detachState(this);
    _scopedHost?.detach(_entry);
    _scopedHost = null;
    _entry.dispose();
    super.dispose();
  }

  void _hideFallbackSafe() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scopedHost != null && _fallbackCtrl.isShowing) {
          _fallbackCtrl.hide();
        }
      });
      return;
    }
    _fallbackCtrl.hide();
  }

  void _syncShowing({bool bringToFront = false}) {
    if (!mounted) return;
    final host = _scopedHost;
    if (host != null) {
      if (_fallbackCtrl.isShowing) {
        _hideFallbackSafe();
      }
      if (widget.controller.isShowing) {
        host.attach(_entry, bringToFront: bringToFront);
      } else {
        host.detach(_entry);
      }
      return;
    }
    if (_hasFallbackOverlay) {
      final phase = SchedulerBinding.instance.schedulerPhase;
      if (phase == SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncShowing(bringToFront: bringToFront);
        });
        return;
      }
      if (widget.controller.isShowing) {
        if (bringToFront || !_fallbackCtrl.isShowing) {
          _fallbackCtrl.show();
        }
      } else {
        if (_fallbackCtrl.isShowing) {
          _fallbackCtrl.hide();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _entry.builder = widget.overlayChildBuilder;
    if (_scopedHost != null) {
      return widget.child;
    }
    if (_hasFallbackOverlay) {
      return OverlayPortal(
        controller: _fallbackCtrl,
        overlayChildBuilder: widget.overlayChildBuilder,
        child: widget.child,
      );
    }
    return widget.child;
  }
}
