import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'color_engine.dart';
import 'motion.dart';
import 'valance_theme.dart';

typedef VlRippleCommit = void Function(
  Offset? origin,
  VoidCallback commit,
);

/// Manages light/dark/system theme preference, accent swap, palette preset,
/// Monet dynamic seed & harmony mode, and circular reveal transitions.
class VlThemeController extends ChangeNotifier {
  VlThemeController({
    VlThemePreference defaultTheme = VlThemePreference.system,
    VlAccentScheme defaultAccent = VlAccentScheme.standard,
    String defaultPalette = 'valance',
    String defaultMonetSeed = '#FA871E',
    MonetHarmonyMode defaultMonetHarmony = MonetHarmonyMode.counterpoint,
  })  : _themePreference = defaultTheme,
        _accentScheme = defaultAccent,
        _paletteId = defaultPalette,
        _monetSeed = normalizeHex(defaultMonetSeed),
        _monetHarmony = defaultMonetHarmony;

  VlThemePreference _themePreference;
  VlAccentScheme _accentScheme;
  String _paletteId;
  String _monetSeed;
  MonetHarmonyMode _monetHarmony;
  Brightness _platformBrightness = Brightness.light;
  VlRippleCommit? _rippleHandler;

  VlThemePreference get themePreference => _themePreference;
  VlAccentScheme get accentScheme => _accentScheme;
  String get paletteId => _paletteId;
  String get monetSeed => _monetSeed;
  MonetHarmonyMode get monetHarmony => _monetHarmony;

  VlResolvedTheme get resolvedTheme {
    if (_themePreference == VlThemePreference.dark) return VlResolvedTheme.dark;
    if (_themePreference == VlThemePreference.light) return VlResolvedTheme.light;
    return _platformBrightness == Brightness.dark
        ? VlResolvedTheme.dark
        : VlResolvedTheme.light;
  }

  PaletteDefinition get activePalette => getPaletteById(
        _paletteId,
        monetSeed: _monetSeed,
        monetHarmonyOrShift: _monetHarmony,
      );

  VlThemeTokens get tokens => VlThemeTokens.resolve(
        theme: resolvedTheme,
        accentScheme: _accentScheme,
        paletteId: _paletteId,
        monetSeed: _monetSeed,
        monetHarmony: _monetHarmony,
      );

  ThemeData get materialTheme => buildValanceMaterialTheme(tokens);

  void attachRippleHandler(VlRippleCommit? handler) {
    _rippleHandler = handler;
  }

  void updatePlatformBrightness(Brightness brightness) {
    if (_platformBrightness == brightness) return;
    _platformBrightness = brightness;
    if (_themePreference == VlThemePreference.system) {
      notifyListeners();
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
    final prevResolved = resolvedTheme;
    _themePreference = pref;
    final nextResolved = resolvedTheme;
    if (prevResolved == nextResolved) {
      notifyListeners();
      return;
    }
    _themePreference = prevResolved == VlResolvedTheme.dark
        ? VlThemePreference.dark
        : VlThemePreference.light;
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

  void setMonetSeed(
    String hex, {
    MonetHarmonyMode? harmony,
    Offset? origin,
  }) {
    final clean = normalizeHex(hex);
    final nextHarmony = harmony ?? _monetHarmony;
    _runWithRipple(origin, () {
      _monetSeed = clean;
      _monetHarmony = nextHarmony;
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

  void restore({
    VlThemePreference? themePreference,
    VlAccentScheme? accentScheme,
    String? paletteId,
    String? monetSeed,
    MonetHarmonyMode? monetHarmony,
  }) {
    if (themePreference != null) _themePreference = themePreference;
    if (accentScheme != null) _accentScheme = accentScheme;
    if (paletteId != null) _paletteId = paletteId;
    if (monetSeed != null) _monetSeed = normalizeHex(monetSeed);
    if (monetHarmony != null) _monetHarmony = monetHarmony;
    notifyListeners();
  }
}

/// Hosts an app child and draws a 480ms circular View-Transition-style reveal
/// whenever [controller] performs an origin-aware theme/palette change.
class VlThemeRippleHost extends StatefulWidget {
  const VlThemeRippleHost({
    super.key,
    required this.controller,
    required this.child,
  });

  final VlThemeController controller;
  final Widget child;

  @override
  State<VlThemeRippleHost> createState() => _VlThemeRippleHostState();
}

class _VlThemeRippleHostState extends State<VlThemeRippleHost>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _rippleCtrl;
  ui.Image? _oldSnapshot;
  Offset? _origin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: VlMotion.rippleDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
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
    if (mounted) setState(() {});
  }

  void _handleRippleCommit(Offset? origin, VoidCallback commit) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true || origin == null) {
      commit();
      return;
    }
    try {
      final ro = _boundaryKey.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary && !ro.debugNeedsPaint && ro.hasSize) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final img = ro.toImageSync(pixelRatio: dpr);
        _oldSnapshot?.dispose();
        _oldSnapshot = img;
        _origin = origin;
        commit();
        _rippleCtrl.forward(from: 0);
        setState(() {});
        return;
      }
    } catch (_) {
      // Fallback cleanly without blocking state commit (e.g. during headless widget tests)
    }
    unawaited(Future.microtask(commit));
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
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: widget.child,
        ),
        if (_oldSnapshot != null && _origin != null)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _rippleCtrl,
              builder: (context, _) {
                final t = VlMotion.ripple.transform(_rippleCtrl.value);
                return CustomPaint(
                  painter: _InvertedRipplePainter(
                    image: _oldSnapshot!,
                    origin: _origin!,
                    progress: t,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _InvertedRipplePainter extends CustomPainter {
  const _InvertedRipplePainter({
    required this.image,
    required this.origin,
    required this.progress,
  });

  final ui.Image image;
  final Offset origin;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final maxX = math.max(origin.dx, size.width - origin.dx);
    final maxY = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(maxX * maxX + maxY * maxY) + 24.0;
    final currentRadius = maxRadius * progress;

    final outer = Path()..addRect(Offset.zero & size);
    final inner = Path()
      ..addOval(Rect.fromCircle(center: origin, radius: currentRadius));
    final masked = Path.combine(PathOperation.difference, outer, inner);

    canvas.save();
    canvas.clipPath(masked);
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: image,
      fit: BoxFit.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InvertedRipplePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.image != image;
}
