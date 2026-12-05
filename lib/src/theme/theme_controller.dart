import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import 'color_engine.dart';
import 'motion.dart';
import 'valance_theme.dart';

typedef VlRippleCommit = void Function(Offset? origin, VoidCallback commit);

/// Manages light/dark/system theme preference, accent swap, palette preset,
/// Monet dynamic seed & harmony mode, and circular reveal transitions.
class VlThemeController extends ChangeNotifier {
  VlThemeController({
    VlThemePreference defaultTheme = VlThemePreference.system,
    VlAccentScheme defaultAccent = VlAccentScheme.standard,
    String defaultPalette = 'valance',
    String defaultMonetSeed = '#FA871E',
    MonetHarmonyMode defaultMonetHarmony = MonetHarmonyMode.counterpoint,
    bool defaultMonetFollowSystem = false,
    VlSurfaceMode defaultSurfaceMode = VlSurfaceMode.monet,
  }) : _themePreference = defaultTheme,
       _accentScheme = defaultAccent,
       _paletteId = defaultPalette,
       _monetSeed = normalizeHex(defaultMonetSeed),
       _monetHarmony = defaultMonetHarmony,
       _monetFollowSystem = defaultMonetFollowSystem,
       _surfaceMode = defaultSurfaceMode;

  VlThemePreference _themePreference;
  VlAccentScheme _accentScheme;
  String _paletteId;
  String _monetSeed;
  MonetHarmonyMode _monetHarmony;
  bool _monetFollowSystem;
  VlSurfaceMode _surfaceMode;
  String? _systemAccentHex;
  Future<String?> Function()? onFetchSystemAccent;
  Brightness _platformBrightness = Brightness.light;
  VlRippleCommit? _rippleHandler;
  PaletteDefinition? _cachedActivePalette;
  VlThemeTokens? _cachedTokens;
  ThemeData? _cachedMaterialTheme;

  void _invalidateCache() {
    _cachedActivePalette = null;
    _cachedTokens = null;
    _cachedMaterialTheme = null;
  }

  @override
  void notifyListeners() {
    _invalidateCache();
    super.notifyListeners();
  }

  VlThemePreference get themePreference => _themePreference;
  VlAccentScheme get accentScheme => _accentScheme;
  String get paletteId => _paletteId;
  String get monetSeed => _monetSeed;
  MonetHarmonyMode get monetHarmony => _monetHarmony;
  bool get monetFollowSystem => _monetFollowSystem;
  VlSurfaceMode get surfaceMode => _surfaceMode;
  String? get systemAccentHex => _systemAccentHex;
  String get effectiveMonetSeed =>
      (_monetFollowSystem && _systemAccentHex != null)
      ? _systemAccentHex!
      : _monetSeed;

  VlResolvedTheme get resolvedTheme {
    if (_themePreference == VlThemePreference.dark) {
      return VlResolvedTheme.dark;
    }
    if (_themePreference == VlThemePreference.light) {
      return VlResolvedTheme.light;
    }
    return _platformBrightness == Brightness.dark
        ? VlResolvedTheme.dark
        : VlResolvedTheme.light;
  }

  PaletteDefinition get activePalette => _cachedActivePalette ??= getPaletteById(
    _paletteId,
    monetSeed: effectiveMonetSeed,
    monetHarmonyOrShift: _monetHarmony,
  );

  VlThemeTokens get tokens => _cachedTokens ??= VlThemeTokens.resolve(
    theme: resolvedTheme,
    accentScheme: _accentScheme,
    paletteId: _paletteId,
    monetSeed: effectiveMonetSeed,
    monetHarmony: _monetHarmony,
    surfaceMode: _surfaceMode,
  );

  ThemeData get materialTheme =>
      _cachedMaterialTheme ??= buildValanceMaterialTheme(tokens);

  void attachRippleHandler(VlRippleCommit? handler) {
    _rippleHandler = handler;
  }

  void updateSystemAccentColor(String? hex) {
    final clean = (hex != null && hex.trim().isNotEmpty)
        ? normalizeHex(hex)
        : null;
    if (_systemAccentHex == clean) return;
    _systemAccentHex = clean;
    if (_paletteId == 'monet' && _monetFollowSystem) {
      notifyListeners();
    }
  }

  void updatePlatformBrightness(Brightness brightness) {
    if (_platformBrightness == brightness) return;
    _platformBrightness = brightness;
    if (_themePreference == VlThemePreference.system) {
      notifyListeners();
    }
  }

  /// Runs an arbitrary UI mutation behind the same circular reveal used by
  /// theme switches. Used by language selection.
  void runRipple(Offset? origin, VoidCallback mutate) {
    final handler = _rippleHandler;
    if (handler != null && origin != null) {
      handler(origin, mutate);
    } else {
      mutate();
    }
  }

  void _runWithRipple(Offset? origin, VoidCallback mutate) {
    final handler = _rippleHandler;
    if (handler != null && origin != null) {
      handler(origin, () {
        mutate();
        notifyListeners();
      });
    } else {
      mutate();
      notifyListeners();
    }
  }

  void setThemePreference(VlThemePreference pref, {Offset? origin}) {
    if (_themePreference == pref) return;
    final prevPref = _themePreference;
    final prevResolved = resolvedTheme;
    _themePreference = pref;
    final nextResolved = resolvedTheme;
    if (prevResolved == nextResolved) {
      notifyListeners();
      return;
    }
    _themePreference = prevPref;
    _runWithRipple(origin, () {
      _themePreference = pref;
    });
  }

  void toggleTheme({Offset? origin}) {
    final next = resolvedTheme == VlResolvedTheme.dark
        ? VlThemePreference.light
        : VlThemePreference.dark;
    setThemePreference(next, origin: origin);
  }

  void setAccentScheme(VlAccentScheme scheme, {Offset? origin}) {
    if (_accentScheme == scheme) return;
    _runWithRipple(origin, () {
      _accentScheme = scheme;
    });
  }

  void toggleAccent({Offset? origin}) {
    setAccentScheme(
      _accentScheme == VlAccentScheme.standard
          ? VlAccentScheme.swapped
          : VlAccentScheme.standard,
      origin: origin,
    );
  }

  void setPalette(String id, {Offset? origin}) {
    if (_paletteId == id) return;
    _runWithRipple(origin, () {
      _paletteId = id;
    });
  }

  void setMonetSeed(String hex, {MonetHarmonyMode? harmony, Offset? origin}) {
    final clean = normalizeHex(hex);
    final nextHarmony = harmony ?? _monetHarmony;
    _runWithRipple(origin, () {
      _monetSeed = clean;
      _monetHarmony = nextHarmony;
      _monetFollowSystem = false;
      _paletteId = 'monet';
    });
  }

  Future<void> setMonetFollowSystem(bool follow, {Offset? origin}) async {
    if (follow && onFetchSystemAccent != null) {
      try {
        final fetched = await onFetchSystemAccent!();
        if (fetched != null && fetched.trim().isNotEmpty) {
          _systemAccentHex = normalizeHex(fetched);
        }
      } catch (_) {}
    }
    if (_monetFollowSystem == follow && _paletteId == 'monet') {
      notifyListeners();
      return;
    }
    _runWithRipple(origin, () {
      _monetFollowSystem = follow;
      _paletteId = 'monet';
    });
  }

  void setMonetHarmony(MonetHarmonyMode mode, {Offset? origin}) {
    if (_monetHarmony == mode && _paletteId == 'monet') return;
    _runWithRipple(origin, () {
      _monetHarmony = mode;
      _paletteId = 'monet';
    });
  }

  /// Changes the secondary pairing strategy without forcing the Monet palette,
  /// so standard and Pride presets can use the same three rules.
  void setSecondaryStrategy(MonetHarmonyMode mode, {Offset? origin}) {
    if (_monetHarmony == mode) return;
    _runWithRipple(origin, () {
      _monetHarmony = mode;
    });
  }

  void setSurfaceMode(VlSurfaceMode mode, {Offset? origin}) {
    if (_surfaceMode == mode) return;
    _runWithRipple(origin, () {
      _surfaceMode = mode;
    });
  }

  void restore({
    VlThemePreference? themePreference,
    VlAccentScheme? accentScheme,
    String? paletteId,
    String? monetSeed,
    MonetHarmonyMode? monetHarmony,
    bool? monetFollowSystem,
    VlSurfaceMode? surfaceMode,
  }) {
    if (themePreference != null) _themePreference = themePreference;
    if (accentScheme != null) _accentScheme = accentScheme;
    if (paletteId != null) _paletteId = paletteId;
    if (monetSeed != null) _monetSeed = normalizeHex(monetSeed);
    if (monetHarmony != null) _monetHarmony = monetHarmony;
    if (monetFollowSystem != null) _monetFollowSystem = monetFollowSystem;
    if (surfaceMode != null) _surfaceMode = surfaceMode;
    notifyListeners();
  }
}

/// Hosts an app child and draws a 480ms circular View-Transition-style reveal
/// using FlClash's synchronous GPU [OffsetLayer.toImageSync] capture pattern so
/// theme switches commit in a single frame with zero async flash.
class VlThemeRippleHost extends StatefulWidget {
  const VlThemeRippleHost({
    super.key,
    required this.controller,
    required this.child,
  });

  final VlThemeController controller;
  final Widget child;

  @override
  State<VlThemeRippleHost> createState() => VlThemeRippleHostState();
}

class VlThemeRippleHostState extends State<VlThemeRippleHost>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey _layerKey = GlobalKey();
  late final AnimationController _rippleCtrl;
  ui.Image? _oldSnapshot;
  Size? _snapshotSize;
  Offset? _origin;
  int _rippleSeq = 0;

  bool get isRippling => _oldSnapshot != null && _origin != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rippleCtrl =
        AnimationController(vsync: this, duration: VlMotion.rippleDuration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _clearSnapshot();
            }
          });
    widget.controller.attachRippleHandler(_handleRippleCommit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.updatePlatformBrightness(
        View.of(context).platformDispatcher.platformBrightness,
      );
    });
  }

  @override
  void didUpdateWidget(covariant VlThemeRippleHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.attachRippleHandler(null);
      widget.controller.attachRippleHandler(_handleRippleCommit);
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (!mounted) return;
    widget.controller.updatePlatformBrightness(
      View.of(context).platformDispatcher.platformBrightness,
    );
  }

  void _clearSnapshot() {
    _oldSnapshot?.dispose();
    _oldSnapshot = null;
    _snapshotSize = null;
    if (mounted) setState(() {});
  }

  void _startRippleWithImage(
    ui.Image img,
    Size capturedSize,
    Offset localOrigin,
    VoidCallback commit,
  ) {
    _rippleCtrl.stop();
    _rippleCtrl.reset();
    _oldSnapshot?.dispose();
    _oldSnapshot = img;
    _snapshotSize = capturedSize;
    _origin = localOrigin;
    commit();
    setState(() {});
    _rippleCtrl.forward(from: 0);
  }

  void _handleRippleCommit(Offset? origin, VoidCallback commit) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true ||
        origin == null) {
      commit();
      return;
    }
    final ro = _layerKey.currentContext?.findRenderObject();
    if (ro is! _RenderVlThemeRipple || !ro.hasSize) {
      commit();
      return;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    try {
      final img = ro.capture(dpr);
      if (img != null) {
        _rippleSeq++;
        _startRippleWithImage(img, ro.size, ro.globalToLocal(origin), commit);
        return;
      }
    } catch (_) {}

    final seq = ++_rippleSeq;
    WidgetsBinding.instance.scheduleFrame();
    unawaited(() async {
      try {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || seq != _rippleSeq) return;
        final curRo = _layerKey.currentContext?.findRenderObject();
        if (curRo is _RenderVlThemeRipple && curRo.hasSize) {
          final img = curRo.capture(dpr);
          if (img != null) {
            _startRippleWithImage(
              img,
              curRo.size,
              curRo.globalToLocal(origin),
              commit,
            );
            return;
          }
        }
      } catch (_) {}
      if (mounted && seq == _rippleSeq) {
        commit();
      }
    }());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.attachRippleHandler(null);
    _oldSnapshot?.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _VlThemeRippleLayer(
      key: _layerKey,
      snapshot: _oldSnapshot,
      snapshotSize: _snapshotSize,
      origin: _origin,
      progress: _rippleCtrl,
      child: RepaintBoundary(child: widget.child),
    );
  }
}

class _VlThemeRippleLayer extends SingleChildRenderObjectWidget {
  const _VlThemeRippleLayer({
    super.key,
    required this.snapshot,
    required this.snapshotSize,
    required this.origin,
    required this.progress,
    super.child,
  });

  final ui.Image? snapshot;
  final Size? snapshotSize;
  final Offset? origin;
  final Animation<double> progress;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderVlThemeRipple(
    snapshot: snapshot,
    snapshotSize: snapshotSize,
    origin: origin,
    progress: progress,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderVlThemeRipple renderObject,
  ) {
    renderObject
      ..snapshot = snapshot
      ..snapshotSize = snapshotSize
      ..origin = origin
      ..progress = progress;
  }
}

class _RenderVlThemeRipple extends RenderProxyBox {
  _RenderVlThemeRipple({
    ui.Image? snapshot,
    Size? snapshotSize,
    Offset? origin,
    required Animation<double> progress,
  }) : _currentSnapshot = snapshot,
       _capturedSize = snapshotSize,
       _rippleOrigin = origin,
       _anim = progress;

  @override
  bool get isRepaintBoundary => true;

  ui.Image? _currentSnapshot;
  set snapshot(ui.Image? value) {
    if (identical(value, _currentSnapshot)) return;
    _currentSnapshot = value;
    markNeedsPaint();
  }

  Size? _capturedSize;
  set snapshotSize(Size? value) {
    _capturedSize = value;
  }

  Offset? _rippleOrigin;
  set origin(Offset? value) {
    if (value == _rippleOrigin) return;
    _rippleOrigin = value;
    markNeedsPaint();
  }

  Animation<double> _anim;
  set progress(Animation<double> value) {
    if (identical(value, _anim)) return;
    if (attached) {
      _anim.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _anim = value;
    markNeedsPaint();
  }

  /// Captures the composited layer synchronously like FlClash [ThemeCrossFade]
  /// even if the child subtree is dirty.
  ui.Image? capture(double pixelRatio) {
    final currentLayer = layer;
    if (!attached || !hasSize || currentLayer is! OffsetLayer) return null;
    return currentLayer.toImageSync(Offset.zero & size, pixelRatio: pixelRatio);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _anim.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _anim.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final image = _currentSnapshot;
    final origin = _rippleOrigin;
    if (image == null || origin == null || _capturedSize != size) {
      return;
    }
    final progress = VlMotion.ripple.transform(_anim.value);
    final maxX = math.max(origin.dx, size.width - origin.dx);
    final maxY = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(maxX * maxX + maxY * maxY) + 24.0;
    final currentRadius = maxRadius * progress;
    if (currentRadius >= maxRadius) {
      return;
    }

    final rect = offset & size;
    final masked = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect)
      ..addOval(
        Rect.fromCircle(center: offset + origin, radius: currentRadius),
      );

    context.canvas
      ..save()
      ..clipPath(masked)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        rect,
        Paint()..filterQuality = FilterQuality.low,
      )
      ..restore();
  }
}
