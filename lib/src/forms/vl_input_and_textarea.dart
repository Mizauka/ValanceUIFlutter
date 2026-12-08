import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../icons/vl_icon.dart';
import '../layout/vl_layout_widgets.dart' show VlGestureIgnoreZone;
import '../primitives/vl_elastic_press.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

enum VlInputShape { rect, pill }

class VlInput extends StatefulWidget {
  const VlInput({
    super.key,
    this.value,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.shape = VlInputShape.rect,
    this.elastic,
    this.label,
    this.hint,
    this.error,
    this.placeholder,
    this.prefixIcon,
    this.prefix,
    this.suffix,
    this.clearable = false,
    this.disabled = false,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.focusNode,
    this.textAlign = TextAlign.start,
  });

  final String? value;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VlInputShape shape;
  /// Enables tactile press swell and 2D elastic drag animation.
  /// Defaults to `true` for pill and search inputs (`shape == VlInputShape.pill`
  /// or `prefixIcon == 'search'`), and `false` for plain rectangular form inputs.
  final bool? elastic;
  final String? label;
  final String? hint;
  final String? error;
  final String? placeholder;
  final String? prefixIcon;
  final Widget? prefix;
  final Widget? suffix;
  final bool clearable;
  final bool disabled;
  final bool readOnly;
  final bool autofocus;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final TextAlign textAlign;

  @override
  State<VlInput> createState() => _VlInputState();
}

class _VlInputState extends State<VlInput> {
  late TextEditingController _ctrl;
  late FocusNode _focusNode;
  bool _ownsController = false;
  bool _ownsFocus = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _ctrl = widget.controller!;
    } else {
      _ctrl = TextEditingController(text: widget.value ?? '');
      _ownsController = true;
    }
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsFocus = true;
    }
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  void _handleShellTap() {
    if (widget.disabled) return;
    if (!_focusNode.hasFocus) {
      _focusNode.requestFocus();
    } else if (!widget.readOnly) {
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    }
  }

  @override
  void didUpdateWidget(covariant VlInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _ctrl.dispose();
        _ownsController = false;
      }
      if (widget.controller != null) {
        _ctrl = widget.controller!;
      } else {
        _ctrl = TextEditingController(text: widget.value ?? '');
        _ownsController = true;
      }
    } else if (_ownsController &&
        widget.value != null &&
        widget.value != _ctrl.text) {
      _ctrl.value = _ctrl.value.copyWith(
        text: widget.value!,
        selection: TextSelection.collapsed(offset: widget.value!.length),
      );
    }
    if (widget.focusNode != oldWidget.focusNode) {
      _focusNode.removeListener(_onFocusChange);
      if (_ownsFocus) {
        _focusNode.dispose();
        _ownsFocus = false;
      }
      if (widget.focusNode != null) {
        _focusNode = widget.focusNode!;
      } else {
        _focusNode = FocusNode();
        _ownsFocus = true;
      }
      _focusNode.addListener(_onFocusChange);
      _focused = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    if (_ownsController) _ctrl.dispose();
    if (_ownsFocus) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.rowHeight;
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final isPill = widget.shape == VlInputShape.pill;
    final elasticEnabled =
        widget.elastic ?? (isPill || widget.prefixIcon == 'search');
    final sideColor = hasError
        ? t.danger.base
        : (_focused ? t.primary.base : t.dividerHairline);
    final bottomColor = hasError
        ? t.danger.base
        : (_focused ? t.primary.base : t.dividerStrong);
    final strokeW = _focused || hasError ? 1.5 : 1.0;
    final rightPad = widget.clearable || widget.suffix != null ? 8.0 : 10.0;

    // Paint the border via `foregroundDecoration` while keeping layout
    // `padding` constant so focusing/error border-width transitions (1.0 <-> 1.5)
    // NEVER shift the inner prefix icon or inline text coordinates.
    Widget box = AnimatedContainer(
      duration: VlMotion.fast,
      curve: VlMotion.decel,
      height: h,
      decoration: BoxDecoration(
        color: _focused ? t.bgBase : t.bgElevated,
        borderRadius: isPill ? BorderRadius.circular(h / 2) : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: isPill ? BorderRadius.circular(h / 2) : null,
        border: isPill
            ? Border.all(color: sideColor, width: strokeW)
            : Border(
                top: BorderSide(color: sideColor, width: strokeW),
                left: BorderSide(color: sideColor, width: strokeW),
                right: BorderSide(color: sideColor, width: strokeW),
                bottom: BorderSide(color: bottomColor, width: 2.0),
              ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!widget.disabled)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleShellTap,
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              13.0,
              1.0,
              rightPad + 1.0,
              isPill ? 1.0 : 2.0,
            ),
            child: Row(
              children: [
                if (widget.prefix != null) ...[
                  widget.prefix!,
                  const SizedBox(width: 7),
                ] else if (widget.prefixIcon != null) ...[
                  IgnorePointer(
                    child: VlIcon(
                      widget.prefixIcon!,
                      size: 14,
                      color: t.primary.text,
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focusNode,
                    enabled: !widget.disabled,
                    readOnly: widget.readOnly,
                    autofocus: widget.autofocus,
                    obscureText: widget.obscureText,
                    textAlign: widget.textAlign,
                    keyboardType: widget.keyboardType,
                    textInputAction:
                        widget.textInputAction ?? TextInputAction.done,
                    inputFormatters: widget.inputFormatters,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontMd,
                      height: 1.25,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: widget.placeholder,
                      hintStyle: TextStyle(
                        color: t.textMuted,
                        fontSize: scale.fontMd,
                      ),
                    ),
                  ),
                ),
                if (widget.clearable &&
                    _ctrl.text.isNotEmpty &&
                    !widget.disabled &&
                    !widget.readOnly) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      _ctrl.clear();
                      widget.onChanged?.call('');
                      widget.onClear?.call();
                      _focusNode.requestFocus();
                      setState(() {});
                    },
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: t.bgChip,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: VlIcon(
                          'close',
                          size: 10,
                          color: t.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
                if (widget.suffix != null) ...[
                  const SizedBox(width: 6),
                  widget.suffix!,
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (elasticEnabled && !widget.disabled) {
      box = VlElasticPress(
        enabled: true,
        maxPull: 10.0,
        elevateWhileActive: false,
        captureDrag: false,
        child: box,
      );
    }

    if (widget.disabled) {
      box = Opacity(opacity: 0.52, child: box);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 5),
        ],
        box,
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            widget.error!,
            style: TextStyle(
              color: t.danger.text,
              fontSize: scale.fontXs,
              fontWeight: FontWeight.w700,
            ),
          ),
        ] else if (widget.hint != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.hint!,
            style: TextStyle(
              color: t.textMuted,
              fontSize: scale.fontXs,
            ),
          ),
        ],
      ],
    );
  }
}

class VlTextarea extends StatefulWidget {
  const VlTextarea({
    super.key,
    this.value,
    this.controller,
    this.onChanged,
    this.label,
    this.hint,
    this.error,
    this.placeholder,
    this.minLines = 3,
    this.maxLines = 6,
    this.disabled = false,
  });

  final String? value;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? label;
  final String? hint;
  final String? error;
  final String? placeholder;
  final int minLines;
  final int maxLines;
  final bool disabled;

  @override
  State<VlTextarea> createState() => _VlTextareaState();
}

class _VlTextareaState extends State<VlTextarea> {
  late TextEditingController _ctrl;
  bool _owns = false;
  bool _focused = false;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _ctrl = widget.controller!;
    } else {
      _ctrl = TextEditingController(text: widget.value ?? '');
      _owns = true;
    }
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
  }

  @override
  void didUpdateWidget(covariant VlTextarea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_owns) {
        _ctrl.dispose();
        _owns = false;
      }
      if (widget.controller != null) {
        _ctrl = widget.controller!;
      } else {
        _ctrl = TextEditingController(text: widget.value ?? '');
        _owns = true;
      }
    } else if (_owns && widget.value != null && widget.value != _ctrl.text) {
      _ctrl.text = widget.value!;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    if (_owns) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
        ],
        AnimatedContainer(
          duration: VlMotion.fast,
          curve: VlMotion.decel,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(color: _focused ? t.bgBase : t.bgElevated),
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: hasError
                  ? t.danger.base
                  : (_focused ? t.primary.base : t.dividerHairline),
              width: _focused || hasError ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            enabled: !widget.disabled,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            onChanged: widget.onChanged,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: scale.fontMd,
              height: 1.5,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: widget.placeholder,
              hintStyle: TextStyle(color: t.textMuted, fontSize: scale.fontMd),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            widget.error!,
            style: TextStyle(
              color: t.danger.text,
              fontSize: scale.fontXs,
              fontWeight: FontWeight.w700,
            ),
          ),
        ] else if (widget.hint != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.hint!,
            style: TextStyle(color: t.textMuted, fontSize: scale.fontXs),
          ),
        ],
      ],
    );
  }
}

class VlStepper extends StatefulWidget {
  const VlStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999999,
    this.step = 1,
    this.label,
    this.unit,
    this.precision = 2,
    this.disabled = false,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final double step;
  final String? label;
  final String? unit;
  final int precision;
  final bool disabled;

  @override
  State<VlStepper> createState() => _VlStepperState();
}

class _VlStepperState extends State<VlStepper> {
  late TextEditingController _ctrl;
  final FocusNode _focus = FocusNode();

  String _format(double v) {
    final fixed = v.toStringAsFixed(widget.precision);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _format(widget.value));
    _focus.addListener(() {
      if (!_focus.hasFocus) _commitText();
    });
  }

  @override
  void didUpdateWidget(covariant VlStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && oldWidget.value != widget.value) {
      _ctrl.text = _format(widget.value);
    }
  }

  void _commitText() {
    final parsed = double.tryParse(_ctrl.text.trim());
    if (parsed != null && parsed.isFinite) {
      final clamped = parsed.clamp(widget.min, widget.max).toDouble();
      widget.onChanged(clamped);
      _ctrl.text = _format(clamped);
    } else {
      _ctrl.text = _format(widget.value);
    }
  }

  void _bump(double delta) {
    if (widget.disabled) return;
    final next = (widget.value + delta).clamp(widget.min, widget.max).toDouble();
    final factor = math.pow(10, widget.precision);
    final rounded = (next * factor).round() / factor;
    widget.onChanged(rounded);
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final h = scale.rowHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
        ],
        Container(
          height: h,
          decoration: BoxDecoration(
            color: t.bgElevated,
            border: Border.all(color: t.dividerHairline),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.disabled ? null : () => _bump(-widget.step),
                child: Container(
                  width: h,
                  height: h,
                  color: t.bgChip,
                  alignment: Alignment.center,
                  child: VlIcon('minus', size: 13, color: t.textPrimary),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          focusNode: _focus,
                          enabled: !widget.disabled,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          onChanged: (raw) {
                            final p = double.tryParse(raw.trim());
                            if (p != null && p.isFinite) {
                              widget.onChanged(
                                p.clamp(widget.min, widget.max).toDouble(),
                              );
                            }
                          },
                          onSubmitted: (_) => _commitText(),
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: const InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      if (widget.unit != null && widget.unit!.isNotEmpty)
                        Text(
                          widget.unit!,
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontSm,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: widget.disabled ? null : () => _bump(widget.step),
                child: Container(
                  width: h,
                  height: h,
                  color: t.bgChip,
                  alignment: Alignment.center,
                  child: VlIcon('plus', size: 13, color: t.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class VlSlider extends StatelessWidget {
  const VlSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.unit = '',
    this.showValue = true,
    this.tone = VlTone.primary,
    this.disabled = false,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final double step;
  final String? label;
  final String unit;
  final bool showValue;
  final VlTone tone;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final activeColor =
        tone == VlTone.secondary ? t.secondary.base : t.primary.base;
    final divisions =
        step > 0 ? math.max(1, ((max - min) / step).round()) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null || showValue) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (label != null)
                Text(
                  label!,
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (showValue)
                Text(
                  '${value == value.roundToDouble() ? value.toInt() : value.toStringAsFixed(1)}$unit',
                  style: TextStyle(
                    color: activeColor,
                    fontSize: scale.fontSm,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
        ],
        VlGestureIgnoreZone(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: activeColor,
              inactiveTrackColor: t.bgChip,
              thumbColor: activeColor,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: SliderComponentShape.noOverlay,
              trackShape: const RectangularSliderTrackShape(),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: disabled ? null : onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
