import 'dart:math' as math;
import 'dart:ui' show FlutterView;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// UIKit's fast deceleration projection window (`0.99 / (1 - 0.99) / 1000 = 0.099s`).
const double vlSheetProjectionTime = 0.099;

const double _sheetStiffness = 1000 / 3;
final double _sheetOmega = math.sqrt(_sheetStiffness);
const double _sheetThrownRatio = 0.8;
const double _sheetFullThrow = 0.3;
const double _sheetHardestThrow = 0.75;

const Tolerance vlSheetSettleTolerance = Tolerance(distance: 0.5, velocity: 10);

/// Standard Valance / FlClash spring presets tuned for responsive physics.
abstract final class VlSprings {
  static final SpringDescription follow = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 1024,
    ratio: 0.9,
  );

  static final SpringDescription travel =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
        bounce: 0.14,
      );

  static final SpringDescription pagerSlide =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 320),
        bounce: 0.0,
      );

  static final SpringDescription press = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 340,
    ratio: 0.86,
  );

  static final SpringDescription edgeReturn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 280),
        bounce: 0.0,
      );

  static final SpringDescription lift = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 220),
    bounce: 0.0,
  );

  static final SpringDescription jelly = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 160,
    ratio: 0.72,
  );

  static final SpringDescription track =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 110),
        bounce: 0.0,
      );

  static final SpringDescription drawerFollow =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 55),
        bounce: 0.0,
      );

  static final SpringDescription drawerRelease =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
        bounce: 0.0,
      );

  static final SpringDescription pane = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 300),
    bounce: 0.0,
  );
}

/// UIKit asymptotic rubber-band clamping past an edge [limit].
double vlRubberBand(
  double overshoot,
  double limit, {
  double coefficient = 0.55,
}) {
  if (limit <= 0 || overshoot == 0) return 0;
  final pull = 1 - 1 / (overshoot.abs() * coefficient / limit + 1);
  return limit * pull * overshoot.sign;
}

/// Inverse of [vlRubberBand] used when seizing an overshot sheet back into drag.
double vlOvershootOf(
  double stretch,
  double extent, {
  double coefficient = 0.55,
}) {
  if (stretch <= 0 || extent <= 0) return 0;
  final reach = math.min(stretch, extent * 0.99);
  return extent / coefficient * reach / (extent - reach);
}

/// Smooth saturation curve `tanh(v)` in `(-1, 1)` for velocity-coupled stretch.
double vlSaturate(double value) => 1 - 2 / (math.exp(2 * value) + 1);

/// Display frame interval from [context]'s [FlutterView], falling back cleanly.
Duration vlFrameIntervalOf(BuildContext context) {
  final rate = _refreshRateOf(View.maybeOf(context));
  return rate > 0
      ? Duration(microseconds: Duration.microsecondsPerSecond ~/ rate)
      : const Duration(microseconds: 16667);
}

double _refreshRateOf(FlutterView? view) {
  try {
    return view?.display.refreshRate ?? 0;
  } on Error {
    return 0;
  }
}

/// Ends [simulation] when it reaches or crosses [end], preventing boundary bounce.
class VlArrivingSimulation extends Simulation {
  VlArrivingSimulation(this.simulation, {required this.end})
    : _start = simulation.x(0),
      super(tolerance: simulation.tolerance);

  final Simulation simulation;
  final double end;
  final double _start;

  @override
  double x(double time) {
    final pos = simulation.x(time);
    if (_start != end && (pos - end) * (_start - end) <= 0) {
      return end;
    }
    return pos;
  }

  @override
  double dx(double time) => simulation.dx(time);

  @override
  bool isDone(double time) =>
      simulation.isDone(time) ||
      (_start != end && (simulation.x(time) - end) * (_start - end) <= 0);
}

/// Plays [spring] over [seconds] with residual ease-out so it ends cleanly at `1.0`.
class VlSpringCurve extends Curve {
  VlSpringCurve(SpringDescription spring, {required this.seconds})
    : _simulation = SpringSimulation(spring, 0, 1, 0);

  final double seconds;
  final SpringSimulation _simulation;

  late final double _residual = 1 - _simulation.x(seconds);

  @override
  double transformInternal(double t) =>
      _simulation.x(t * seconds) + _residual * t;
}

/// Launches a sheet spring with velocity aligned to the target direction and
/// gentle bounce only on fast throws (`overshoots: true`).
({double velocity, double ratio}) vlLaunchSheetSpring(
  double distance,
  double velocity, {
  required bool overshoots,
}) {
  if (distance == 0 || velocity == 0 || velocity.sign != distance.sign) {
    return (velocity: 0, ratio: 1);
  }
  final reach = _sheetOmega * distance.abs();
  final strength = velocity.abs() / reach;
  if (!overshoots) {
    return (
      velocity: velocity.sign * math.min(strength, 1.0) * reach,
      ratio: 1,
    );
  }
  return (
    velocity: velocity.sign * math.min(strength, _sheetHardestThrow) * reach,
    ratio:
        1 - (1 - _sheetThrownRatio) * math.min(strength / _sheetFullThrow, 1),
  );
}

/// Analytical mass=3, stiffness=1000 presentation spring landing cleanly on [to].
class VlSheetSpring extends Simulation {
  VlSheetSpring({
    required double from,
    required this.to,
    required double velocity,
    required this.ratio,
    super.tolerance = vlSheetSettleTolerance,
  }) : _start = from - to,
       _initVelocity = velocity;

  final double to;
  final double ratio;
  final double _start;
  final double _initVelocity;

  late final double _damped =
      _sheetOmega * math.sqrt(math.max(0.0, 1 - ratio * ratio));

  double _offset(double time) {
    if (ratio >= 1) {
      return (_start + (_initVelocity + _sheetOmega * _start) * time) *
          math.exp(-_sheetOmega * time);
    }
    final sine = (_initVelocity + ratio * _sheetOmega * _start) / _damped;
    return math.exp(-ratio * _sheetOmega * time) *
        (_start * math.cos(_damped * time) + sine * math.sin(_damped * time));
  }

  @override
  double x(double time) => isDone(time) ? to : to + _offset(time);

  @override
  double dx(double time) {
    if (ratio >= 1) {
      return (_initVelocity -
              _sheetOmega * (_initVelocity + _sheetOmega * _start) * time) *
          math.exp(-_sheetOmega * time);
    }
    final sine = (_initVelocity + ratio * _sheetOmega * _start) / _damped;
    final decay = ratio * _sheetOmega;
    return math.exp(-decay * time) *
        ((sine * _damped - decay * _start) * math.cos(_damped * time) -
            (_start * _damped + decay * sine) * math.sin(_damped * time));
  }

  @override
  bool isDone(double time) =>
      (_offset(time).abs() < tolerance.distance) &&
      (dx(time).abs() < tolerance.velocity);
}

/// Continuous velocity-preserving spring driver that can be retargeted on every
/// pointer move frame without restarting the ticker or dropping momentum.
class VlSpring extends ChangeNotifier implements ValueListenable<double> {
  VlSpring(
    TickerProvider vsync,
    this._value, {
    this.rest = 1e-3,
    this.frameStepSeconds = 1 / 60,
  }) : _target = _value {
    _ticker = vsync.createTicker(_tick);
  }

  final double rest;
  final double frameStepSeconds;

  late final Ticker _ticker;
  double _value;
  double _target;
  Simulation? _simulation;
  SpringDescription? _spring;
  double _now = 0;
  double _start = 0;
  bool _firstTick = false;

  @override
  double get value => _value;

  double get target => _simulation == null ? _value : _target;

  bool get isAnimating => _ticker.isActive;

  double get velocity => _simulation?.dx(_now - _start) ?? 0;

  double get acceleration {
    final spring = _spring;
    if (_simulation == null || spring == null) return 0;
    return (spring.stiffness * (_target - _value) - spring.damping * velocity) /
        spring.mass;
  }

  void springTo(
    double target,
    SpringDescription spring, {
    double? velocity,
    bool endsOnArrival = false,
  }) {
    final initialVelocity = velocity ?? this.velocity;
    if ((target - _value).abs() <= rest && initialVelocity.abs() <= rest) {
      jumpTo(target);
      return;
    }
    final tol = Tolerance(
      distance: rest,
      velocity: rest * math.sqrt(spring.stiffness / spring.mass),
    );
    final raw = SpringSimulation(
      spring,
      _value,
      target,
      initialVelocity,
      tolerance: tol,
    );
    _simulation = endsOnArrival ? VlArrivingSimulation(raw, end: target) : raw;
    _spring = spring;
    _target = target;
    if (_ticker.isActive) {
      _start = _now;
      return;
    }
    _now = 0;
    _start = 0;
    _firstTick = true;
    _ticker.start();
  }

  void jumpTo(double value) {
    _simulation = null;
    _spring = null;
    _ticker.stop();
    _value = value;
    _target = value;
    notifyListeners();
  }

  void stop() {
    _simulation = null;
    _spring = null;
    _ticker.stop();
  }

  void _tick(Duration elapsed) {
    final simulation = _simulation;
    if (simulation == null) {
      _ticker.stop();
      return;
    }
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_firstTick) {
      _firstTick = false;
      _start = _now <= 0 ? -frameStepSeconds : _now - frameStepSeconds;
    }
    final time = _now - _start;
    if (simulation.isDone(time)) {
      _value = _target;
      _simulation = null;
      _spring = null;
      _ticker.stop();
    } else {
      _value = simulation.x(time);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
