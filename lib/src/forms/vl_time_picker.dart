import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/vl_push_drawer.dart' show VlGestureIgnoreZone;
import '../layout/vl_transitions_and_pager.dart'
    show VlTransitionPreset, VlTransitionSwitcher;
import '../overlays/vl_dialog.dart'
    show VlPredictiveDialogHost, vlDialogTransitionBuilder;
import '../primitives/vl_button.dart';
import '../primitives/vl_icon_button.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import 'vl_calendar.dart' show kVlPickerStageHeight;
class VlTimePicker extends StatefulWidget {
  const VlTimePicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.embedded = false,
    this.nowText = '此刻',
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final bool embedded;
  final String nowText;

  @override
  State<VlTimePicker> createState() => _VlTimePickerState();
}

class _VlTimePickerState extends State<VlTimePicker>
    with SingleTickerProviderStateMixin {
  static const double _dialSize = 276.0;
  static const double _center = 138.0;
  static const double _outerR = 106.0;
  static const double _innerR = 68.0;

  final GlobalKey _dialKey = GlobalKey();
  bool _pickingHour = true;
  bool _manualInput = false;
  bool _dragging = false;

  late final TextEditingController _hourCtrl;
  late final TextEditingController _minCtrl;

  late final AnimationController _handAnim;
  late double _handAngle;
  late double _handAngleFrom;
  late double _handAngleTo;
  late double _handRadius;
  late double _handRadiusFrom;
  late double _handRadiusTo;

  double _targetAngleFor(int h, int m, bool hourMode) =>
      hourMode ? ((h % 12) * 30.0) : (m * 6.0);

  double _targetRadiusFor(int h, bool hourMode) {
    if (!hourMode) return _outerR;
    return (h == 0 || h >= 13) ? _innerR : _outerR;
  }

  @override
  void initState() {
    super.initState();
    _hourCtrl = TextEditingController(
      text: widget.hour.toString().padLeft(2, '0'),
    );
    _minCtrl = TextEditingController(
      text: widget.minute.toString().padLeft(2, '0'),
    );
    _handAngle = _targetAngleFor(widget.hour, widget.minute, _pickingHour);
    _handAngleFrom = _handAngle;
    _handAngleTo = _handAngle;
    _handRadius = _targetRadiusFor(widget.hour, _pickingHour);
    _handRadiusFrom = _handRadius;
    _handRadiusTo = _handRadius;
    _handAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    )..addListener(_onHandTick);
  }

  void _onHandTick() {
    final p = VlMotion.decel.transform(_handAnim.value);
    setState(() {
      _handAngle = _handAngleFrom + (_handAngleTo - _handAngleFrom) * p;
      _handRadius = _handRadiusFrom + (_handRadiusTo - _handRadiusFrom) * p;
    });
  }

  void _animateHandTo({required bool immediate}) {
    final targetAngle = _targetAngleFor(
      widget.hour,
      widget.minute,
      _pickingHour,
    );
    final targetRadius = _targetRadiusFor(widget.hour, _pickingHour);
    final normCurr = ((_handAngle % 360.0) + 360.0) % 360.0;
    var delta = (((targetAngle - normCurr) % 360.0) + 360.0) % 360.0;
    if (delta > 180.0) delta -= 360.0;
    final nextAngle = _handAngle + delta;

    if (immediate) {
      _handAnim.stop();
      _handAngle = nextAngle;
      _handAngleFrom = nextAngle;
      _handAngleTo = nextAngle;
      _handRadius = targetRadius;
      _handRadiusFrom = targetRadius;
      _handRadiusTo = targetRadius;
      return;
    }

    _handAngleFrom = _handAngle;
    _handAngleTo = nextAngle;
    _handRadiusFrom = _handRadius;
    _handRadiusTo = targetRadius;
    _handAnim.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant VlTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hour != widget.hour) {
      final s = widget.hour.toString().padLeft(2, '0');
      if (_hourCtrl.text != s) _hourCtrl.text = s;
    }
    if (oldWidget.minute != widget.minute) {
      final s = widget.minute.toString().padLeft(2, '0');
      if (_minCtrl.text != s) _minCtrl.text = s;
    }
    if (oldWidget.hour != widget.hour || oldWidget.minute != widget.minute) {
      _animateHandTo(immediate: _dragging);
    }
  }

  @override
  void dispose() {
    _handAnim
      ..removeListener(_onHandTick)
      ..dispose();
    _hourCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  void _setMode(bool pickingHour) {
    if (_pickingHour == pickingHour) return;
    setState(() => _pickingHour = pickingHour);
    _animateHandTo(immediate: false);
  }

  void _updateFromGlobalPointer(Offset globalPos) {
    final box = _dialKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(globalPos);
    final dx = local.dx * (_dialSize / math.max(1.0, box.size.width)) - _center;
    final dy =
        local.dy * (_dialSize / math.max(1.0, box.size.height)) - _center;

    var deg = (math.atan2(dy, dx) * 180.0) / math.pi + 90.0;
    if (deg < 0) deg += 360.0;

    if (_pickingHour) {
      final sector = (deg / 30.0).round() % 12;
      final dist = math.sqrt(dx * dx + dy * dy);
      final isInner = dist < (_innerR + _outerR) / 2.0;
      final nextHour = isInner
          ? (sector == 0 ? 0 : sector + 12)
          : (sector == 0 ? 12 : sector);
      if (nextHour == widget.hour && _handAnim.isAnimating) {
        setState(() => _animateHandTo(immediate: true));
      }
      widget.onChanged(nextHour, widget.minute);
    } else {
      final nextMin = (deg / 6.0).round() % 60;
      if (nextMin == widget.minute && _handAnim.isAnimating) {
        setState(() => _animateHandTo(immediate: true));
      }
      widget.onChanged(widget.hour, nextMin);
    }
  }

  void _applyManual() {
    final h = (int.tryParse(_hourCtrl.text.trim()) ?? widget.hour).clamp(0, 23);
    final m = (int.tryParse(_minCtrl.text.trim()) ?? widget.minute).clamp(
      0,
      59,
    );
    _hourCtrl.text = h.toString().padLeft(2, '0');
    _minCtrl.text = m.toString().padLeft(2, '0');
    widget.onChanged(h, m);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      width: widget.embedded ? double.infinity : 420,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: widget.embedded ? null : Border.all(color: t.dividerStrong),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TimeDigitBox(
                    text: widget.hour.toString().padLeft(2, '0'),
                    active: _pickingHour,
                    onTap: () => _setMode(true),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      ':',
                      style: TextStyle(
                        color: t.textMuted,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  _TimeDigitBox(
                    text: widget.minute.toString().padLeft(2, '0'),
                    active: !_pickingHour,
                    onTap: () => _setMode(false),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: ShapeDecoration(
                  color: t.bgSurface,
                  shape: StadiumBorder(
                    side: BorderSide(color: t.dividerHairline),
                  ),
                ),
                child: Text(
                  '24H',
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            height: kVlPickerStageHeight - 48.0,
            child: Center(
              child: VlTransitionSwitcher(
                activeKey: _manualInput ? 'manual' : 'dial',
                preset: VlTransitionPreset.panelFade,
                child: _manualInput
                    ? Center(
                        key: const ValueKey('manual'),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _ManualNumBox(
                              controller: _hourCtrl,
                              label: '时',
                              onSubmitted: _applyManual,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 10,
                                right: 10,
                                top: 18,
                              ),
                              child: Text(
                                ':',
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _ManualNumBox(
                              controller: _minCtrl,
                              label: '分',
                              onSubmitted: _applyManual,
                            ),
                          ],
                        ),
                      )
                    : Center(
                        key: const ValueKey('dial'),
                        child: VlGestureIgnoreZone(
                          child: RawGestureDetector(
                            behavior: HitTestBehavior.opaque,
                            gestures: {
                              _EagerDialGestureRecognizer:
                                  GestureRecognizerFactoryWithHandlers<
                                    _EagerDialGestureRecognizer
                                  >(
                                    () => _EagerDialGestureRecognizer(),
                                    (instance) {
                                      instance
                                        ..onStart = (globalPos) {
                                          _dragging = true;
                                          _updateFromGlobalPointer(globalPos);
                                        }
                                        ..onUpdate = (globalPos) {
                                          _updateFromGlobalPointer(globalPos);
                                        }
                                        ..onEnd = () {
                                          _dragging = false;
                                          if (_pickingHour) {
                                            _setMode(false);
                                          }
                                        }
                                        ..onCancel = () {
                                          _dragging = false;
                                        };
                                    },
                                  ),
                            },
                            child: SizedBox(
                              key: _dialKey,
                              width: _dialSize,
                              height: _dialSize,
                              child: CustomPaint(
                                painter: _ClockDialPainter(
                                  tokens: t,
                                  pickingHour: _pickingHour,
                                  hour: widget.hour,
                                  minute: widget.minute,
                                  handAngleDeg: _handAngle,
                                  handRadius: _handRadius,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                VlIconButton(
                  icon: _manualInput ? 'clock' : 'type',
                  size: VlIconButtonSize.md,
                  tone: VlIconButtonTone.neutral,
                  morphOnHover: true,
                  onPressed: () => setState(() => _manualInput = !_manualInput),
                ),
                VlButton(
                  size: VlButtonSize.md,
                  variant: VlButtonVariant.neutral,
                  shape: VlButtonShape.morph,
                  onPressed: () {
                    final now = DateTime.now();
                    widget.onChanged(now.hour, now.minute);
                  },
                  child: Text(widget.nowText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeDigitBox extends StatelessWidget {
  const _TimeDigitBox({
    required this.text,
    required this.active,
    required this.onTap,
  });

  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: VlMotion.fast,
        curve: VlMotion.decel,
        width: 64,
        height: 48,
        decoration: BoxDecoration(
          color: active ? t.primary.soft : t.bgChip,
          border: Border.all(
            color: active ? t.primary.base : t.dividerHairline,
            width: active ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            color: active ? t.primary.text : t.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            fontFamily: 'Consolas',
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _ManualNumBox extends StatelessWidget {
  const _ManualNumBox({
    required this.controller,
    required this.label,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: t.textMuted,
            fontSize: scale.fontSm,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 80,
          height: 48,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (_) => onSubmitted(),
            onSubmitted: (_) => onSubmitted(),
            style: TextStyle(
              color: t.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFamily: 'Consolas',
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: t.bgSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.dividerHairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.dividerHairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.primary.base, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EagerDialGestureRecognizer extends OneSequenceGestureRecognizer {
  ValueChanged<Offset>? onStart;
  ValueChanged<Offset>? onUpdate;
  VoidCallback? onEnd;
  VoidCallback? onCancel;

  int? _activePointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryMouseButton) == 0) {
      return false;
    }
    return super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    startTrackingPointer(event.pointer, event.transform);
    // Claim the gesture arena immediately on pointer down so ancestor
    // ScrollViews (especially iOS AlwaysScrollableScrollPhysics) never steal
    // vertical or diagonal drags on the hour/minute clock dial.
    resolve(GestureDisposition.accepted);
    onStart?.call(event.position);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      onUpdate?.call(event.position);
    } else if (event is PointerUpEvent) {
      _activePointer = null;
      stopTrackingPointer(event.pointer);
      onEnd?.call();
    } else if (event is PointerCancelEvent) {
      _activePointer = null;
      stopTrackingPointer(event.pointer);
      onCancel?.call();
    }
  }

  @override
  String get debugDescription => 'eagerClockDial';

  @override
  void didStopTrackingLastPointer(int pointer) {
    if (_activePointer == pointer) {
      _activePointer = null;
    }
  }
}

class _ClockDialPainter extends CustomPainter {
  const _ClockDialPainter({
    required this.tokens,
    required this.pickingHour,
    required this.hour,
    required this.minute,
    required this.handAngleDeg,
    required this.handRadius,
  });

  final VlThemeTokens tokens;
  final bool pickingHour;
  final int hour;
  final int minute;
  final double handAngleDeg;
  final double handRadius;

  static const double _baseSize = 276.0;
  static const double _c = 138.0;
  static const double _faceR = 129.0;
  static const double _outerR = 106.0;
  static const double _innerR = 68.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _baseSize;
    canvas.save();
    canvas.scale(scale, scale);

    // Outer face
    canvas.drawCircle(
      const Offset(_c, _c),
      _faceR,
      Paint()..color = tokens.bgActivity,
    );
    canvas.drawCircle(
      const Offset(_c, _c),
      _faceR,
      Paint()
        ..color = tokens.dividerHairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    if (pickingHour) {
      canvas.drawCircle(
        const Offset(_c, _c),
        _innerR,
        Paint()
          ..color = tokens.dividerHairline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Hand
    final rad = (handAngleDeg - 90.0) * math.pi / 180.0;
    final tip = Offset(
      _c + math.cos(rad) * handRadius,
      _c + math.sin(rad) * handRadius,
    );
    canvas.drawLine(
      const Offset(_c, _c),
      tip,
      Paint()
        ..color = tokens.primary.base
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 20.0, Paint()..color = tokens.primary.base);
    if (!pickingHour && minute % 5 != 0) {
      canvas.drawCircle(tip, 3.2, Paint()..color = tokens.primary.ink);
    }
    canvas.drawCircle(
      const Offset(_c, _c),
      4.5,
      Paint()..color = tokens.primary.base,
    );

    void paintNum(String text, Offset pos, bool selected, bool inner) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: selected
                ? tokens.primary.ink
                : (inner ? tokens.textMuted : tokens.textPrimary),
            fontSize: inner ? 13.0 : 14.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    if (pickingHour) {
      for (var i = 1; i <= 12; i++) {
        final a = ((i * 30 - 90) * math.pi) / 180.0;
        final val = i == 12 ? 12 : i;
        paintNum(
          '$i',
          Offset(_c + math.cos(a) * _outerR, _c + math.sin(a) * _outerR),
          val == hour,
          false,
        );
      }
      for (var i = 1; i <= 12; i++) {
        final val = i == 12 ? 0 : i + 12;
        final a = ((i * 30 - 90) * math.pi) / 180.0;
        paintNum(
          val == 0 ? '00' : '$val',
          Offset(_c + math.cos(a) * _innerR, _c + math.sin(a) * _innerR),
          val == hour,
          true,
        );
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final val = i * 5;
        final a = ((val * 6 - 90) * math.pi) / 180.0;
        paintNum(
          val.toString().padLeft(2, '0'),
          Offset(_c + math.cos(a) * _outerR, _c + math.sin(a) * _outerR),
          val == minute,
          false,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter oldDelegate) =>
      oldDelegate.tokens != tokens ||
      oldDelegate.pickingHour != pickingHour ||
      oldDelegate.hour != hour ||
      oldDelegate.minute != minute ||
      oldDelegate.handAngleDeg != handAngleDeg ||
      oldDelegate.handRadius != handRadius;
}

/// Opens a standalone standard-width (460px) 24H time picker dialog sharing the
/// exact chrome, button sizing, and non-bouncing scroll clamping of
/// [VlDateTimePicker].
Future<({int hour, int minute})?> showVlTimePickerDialog({
  required BuildContext context,
  required int initialHour,
  required int initialMinute,
  String title = '选择时间',
  String? subtitle,
  String cancelText = '取消',
  String confirmText = '确定',
  String nowText = '此刻',
}) async {
  var pickedHour = initialHour.clamp(0, 23);
  var pickedMinute = initialMinute.clamp(0, 59);

  return showGeneralDialog<({int hour, int minute})>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: VlMotion.medium,
    transitionBuilder: vlDialogTransitionBuilder,
    pageBuilder: (ctx, _, _) => VlPredictiveDialogHost(
      enabled: true,
      child: StatefulBuilder(
        builder: (ctx, setS) {
          final t = context.vl;
          final scale = context.vlScale;
          final viewInsets = MediaQuery.viewInsetsOf(ctx);
          final safeInsets = MediaQuery.paddingOf(ctx);
          final maxH = (MediaQuery.sizeOf(ctx).height -
                  viewInsets.vertical -
                  safeInsets.vertical -
                  40)
              .clamp(240.0, 860.0);
          return Center(
            child: Padding(
              padding: viewInsets + const EdgeInsets.all(16),
              child: Material(
                color: Colors.transparent,
                child: RepaintBoundary(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 460,
                      maxHeight: maxH,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: t.bgElevated,
                        border: Border.all(
                          color: t.dividerStrong,
                          width: 1,
                        ),
                      ),
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(ctx).copyWith(
                          overscroll: false,
                          physics: const ClampingScrollPhysics(),
                        ),
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(height: 3, color: t.primary.base),
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  12,
                                  10,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: t.dividerHairline,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: TextStyle(
                                              color: t.textPrimary,
                                              fontSize: scale.fontLg,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if (subtitle != null &&
                                              subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              subtitle,
                                              style: TextStyle(
                                                color: t.primary.text,
                                                fontSize: scale.fontSm,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    VlIconButton(
                                      icon: 'close',
                                      size: VlIconButtonSize.sm,
                                      morphOnHover: true,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                              ),
                              VlTimePicker(
                                embedded: true,
                                hour: pickedHour,
                                minute: pickedMinute,
                                nowText: nowText,
                                onChanged: (h, m) => setS(() {
                                  pickedHour = h;
                                  pickedMinute = m;
                                }),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bgSurface,
                                  border: Border(
                                    top: BorderSide(color: t.dividerHairline),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    VlButton(
                                      size: VlButtonSize.md,
                                      variant: VlButtonVariant.neutral,
                                      shape: VlButtonShape.morph,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      child: Text(cancelText),
                                    ),
                                    const SizedBox(width: 8),
                                    VlButton(
                                      size: VlButtonSize.md,
                                      variant: VlButtonVariant.primary,
                                      shape: VlButtonShape.morph,
                                      onPressed: () => Navigator.of(ctx).pop((
                                        hour: pickedHour,
                                        minute: pickedMinute,
                                      )),
                                      child: Text(confirmText),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

