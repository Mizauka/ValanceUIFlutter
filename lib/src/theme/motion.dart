import 'package:material_ui/material_ui.dart';

/// Valance UI balanced Material motion curves, durations, and reduced-motion helpers.
abstract final class VlMotion {
  /// Balanced gentle start without frame-1 snap: cubic-bezier(0.4, 0, 0.2, 1)
  static const Curve standard = Cubic(0.4, 0.0, 0.2, 1.0);

  /// Balanced decelerate curve: cubic-bezier(0.2, 0.6, 0.3, 1)
  static const Curve decel = Cubic(0.2, 0.6, 0.3, 1.0);
  static const Curve emphasizedDecel = decel;
  static const Curve nonlinear = decel;
  static const Curve expressive = standard;

  /// Balanced exit curve: cubic-bezier(0.4, 0, 1, 1)
  static const Curve emphasizedAccel = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Curve exit = emphasizedAccel;

  /// Horizontal page & expand/collapse continuity curve: cubic-bezier(0.32, 0.72, 0, 1)
  static const Curve slideH = Cubic(0.32, 0.72, 0.0, 1.0);
  static const Curve continuity = slideH;

  /// Circular theme / palette ripple curve: cubic-bezier(0.4, 0, 0.2, 1)
  static const Curve ripple = Cubic(0.4, 0.0, 0.2, 1.0);

  /// Drawer / width settle curve: cubic-bezier(0.22, 1, 0.36, 1)
  static const Curve settle = Cubic(0.22, 1.0, 0.36, 1.0);

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration morph = Duration(milliseconds: 280);
  static const Duration settleDuration = Duration(milliseconds: 340);
  static const Duration shapeMorph = Duration(milliseconds: 380);
  static const Duration slideDuration = Duration(milliseconds: 420);
  static const Duration rippleDuration = Duration(milliseconds: 480);

  /// Reduced-motion pure fade fallback duration (~150ms).
  static const Duration reducedFade = Duration(milliseconds: 150);

  /// Stagger step for menu / flyout items entering after panel expansion.
  static const Duration staggerStep = Duration(milliseconds: 25);

  /// Fast FlClash-matched crossfade tab duration & curve.
  static const Duration fadeTabDuration = Duration(milliseconds: 220);
  static const Curve fadeTabCurve = Curves.easeInOut;

  /// Whether the user has enabled system Reduced Motion (`disableAnimations`).
  static bool reducedOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Whether [context] targets a desktop platform (Windows / macOS / Linux).
  static bool isDesktopOf(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux;
  }

  /// Resolves a platform-adapted duration:
  /// - Reduced Motion -> [reducedFade] (`150ms`)
  /// - Desktop -> `2/3` of mobile duration
  /// - Keyboard-triggered -> additionally shortened (`0.75x`)
  static Duration scaledDuration(
    BuildContext context,
    Duration mobile, {
    bool isKeyboard = false,
  }) {
    if (reducedOf(context)) return reducedFade;
    var ms = mobile.inMilliseconds.toDouble();
    if (isDesktopOf(context)) {
      ms *= 2.0 / 3.0;
    }
    if (isKeyboard) {
      ms *= 0.75;
    }
    return Duration(milliseconds: ms.round().clamp(80, 1200));
  }
}

/// Captures the currently focused [FocusNode] before opening a transient layer
/// (sheet, drawer, push page, flyout) and restores focus safely on close.
class VlFocusMemory {
  FocusNode? _saved;

  void capture() {
    final current = FocusManager.instance.primaryFocus;
    if (current != null && current.canRequestFocus) {
      _saved = current;
    }
  }

  void restore() {
    final node = _saved;
    _saved = null;
    if (node != null && node.context != null && node.canRequestFocus) {
      node.requestFocus();
    }
  }

  void clear() => _saved = null;
}
