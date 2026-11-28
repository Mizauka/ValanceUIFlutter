import 'package:flutter/animation.dart';

/// Valance UI balanced Material motion curves and durations.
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

  /// Horizontal page transition slide: cubic-bezier(0.32, 0.72, 0, 1)
  static const Curve slideH = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Circular theme / palette ripple curve: cubic-bezier(0.64, 0, 0.78, 0)
  static const Curve ripple = Cubic(0.64, 0.0, 0.78, 0.0);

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

  /// Fast FlClash-matched crossfade tab duration & curve.
  static const Duration fadeTabDuration = Duration(milliseconds: 220);
  static const Curve fadeTabCurve = Curves.easeInOut;
}
