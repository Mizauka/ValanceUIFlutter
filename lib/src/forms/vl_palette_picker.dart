import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../overlays/vl_overlays.dart';
import '../primitives/vl_button.dart';
import '../theme/color_engine.dart';
import '../theme/locale_controller.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
import '../theme/theme_controller.dart';
import 'vl_input_and_textarea.dart';

class VlPalettePicker extends StatefulWidget {
  const VlPalettePicker({
    super.key,
    required this.themeController,
    this.locale = VlLocale.zhCN,
    this.compact = false,
    this.showMonet = true,
    this.showPride = true,
  });

  final VlThemeController themeController;
  final VlLocale locale;
  final bool compact;
  final bool showMonet;
  final bool showPride;

  @override
  State<VlPalettePicker> createState() => _VlPalettePickerState();
}

class _VlPalettePickerState extends State<VlPalettePicker> {
  static const _monetSwatches = [
    '#F9841A',
    '#4282E8',
    '#E35B69',
    '#2F9C76',
    '#826AE8',
    '#E06388',
  ];

  late TextEditingController _hexCtrl;

  @override
  void initState() {
    super.initState();
    _hexCtrl = TextEditingController(
      text: widget.themeController.effectiveMonetSeed,
    );
    widget.themeController.addListener(_syncHexFromController);
  }

  @override
  void didUpdateWidget(covariant VlPalettePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeController != widget.themeController) {
      oldWidget.themeController.removeListener(_syncHexFromController);
      widget.themeController.addListener(_syncHexFromController);
    }
    _syncHexFromController();
  }

  void _syncHexFromController() {
    final next = widget.themeController.effectiveMonetSeed;
    if (_hexCtrl.text != next) {
      _hexCtrl.text = next;
    }
  }

  @override
  void dispose() {
    widget.themeController.removeListener(_syncHexFromController);
    _hexCtrl.dispose();
    super.dispose();
  }

  Future<void> _openSeedDialog(VlThemeController ctrl) async {
    final msgs = kVlMessages[widget.locale]!;
    final draft = TextEditingController(text: ctrl.effectiveMonetSeed);
    await showVlDialog<void>(
      context: context,
      title: msgs.pickSeedTitle,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final hex in _monetSwatches)
                GestureDetector(
                  onTap: () {
                    draft.text = hex;
                    ctrl.setMonetSeed(hex);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: hexToColor(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ctrl.monetSeed == hex
                            ? context.vl.textPrimary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          VlInput(controller: draft, placeholder: '#FA871E'),
        ],
      ),
      footerBuilder: (dlgCtx) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          VlButton(
            variant: VlButtonVariant.neutral,
            onPressed: () => Navigator.of(dlgCtx).pop(),
            child: Text(msgs.cancel),
          ),
          const SizedBox(width: 8),
          VlButton(
            variant: VlButtonVariant.primary,
            onPressed: () {
              final clean = draft.text.trim();
              if (RegExp(r'^#?[0-9a-fA-F]{3,6}$').hasMatch(clean)) {
                ctrl.setMonetSeed(normalizeHex(clean));
              }
              Navigator.of(dlgCtx).pop();
            },
            child: Text(msgs.ok),
          ),
        ],
      ),
    );
    draft.dispose();
  }

  void _applyHex() {
    final clean = _hexCtrl.text.trim();
    if (RegExp(r'^#?[0-9a-fA-F]{3,6}$').hasMatch(clean)) {
      final norm = normalizeHex(clean);
      _hexCtrl.text = norm;
      widget.themeController.setMonetSeed(norm);
    } else {
      _hexCtrl.text = widget.themeController.monetSeed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final msgs = kVlMessages[widget.locale]!;

    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        final ctrl = widget.themeController;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _SectionHeader(title: msgs.standardTitle),
            const SizedBox(height: 8),
            _buildPaletteGrid(
              palettes: kStandardPalettes,
              activeId: ctrl.paletteId,
              msgs: msgs,
              isPride: false,
              onSelect: (id, origin) => ctrl.setPalette(id, origin: origin),
            ),
            if (widget.showMonet) ...[
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    msgs.monetTitle,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _HoverTapTarget(
                        onTapUp: (d) => ctrl.setMonetFollowSystem(
                          !(ctrl.paletteId == 'monet' && ctrl.monetFollowSystem),
                          origin: d.globalPosition,
                        ),
                        builder: (hover) {
                          final active =
                              ctrl.paletteId == 'monet' && ctrl.monetFollowSystem;
                          final sysHex = ctrl.systemAccentHex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: VlMotion.decel,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: ShapeDecoration(
                              color: active
                                  ? t.primary.soft
                                  : (hover ? t.bgHover : t.bgChip),
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: active
                                      ? t.primary.base
                                      : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (sysHex != null) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: hexToColor(sysHex),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: t.dividerStrong),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Text(
                                  msgs.monetFollowSystem,
                                  style: TextStyle(
                                    color: active
                                        ? t.primary.text
                                        : (hover
                                            ? t.textPrimary
                                            : t.textSecondary),
                                    fontSize: scale.fontXs,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      _HoverTapTarget(
                        onTapUp: (d) =>
                            ctrl.setPalette('monet', origin: d.globalPosition),
                        builder: (hover) => AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: VlMotion.decel,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: ShapeDecoration(
                            color: ctrl.paletteId == 'monet'
                                ? t.primary.base
                                : (hover ? t.bgHover : t.bgChip),
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            ctrl.paletteId == 'monet'
                                ? msgs.monetActive
                                : msgs.enableMonet,
                            style: TextStyle(
                              color: ctrl.paletteId == 'monet'
                                  ? t.primary.ink
                                  : (hover ? t.textPrimary : t.textSecondary),
                              fontSize: scale.fontXs,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.bgSurface,
                  border: Border.all(
                    color: ctrl.paletteId == 'monet'
                        ? t.primary.base
                        : t.dividerHairline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final seedChip = GestureDetector(
                          onTap: () => _openSeedDialog(ctrl),
                          child: Container(
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            color: t.bgChip,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                  Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: hexToColor(ctrl.effectiveMonetSeed),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: t.dividerStrong),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  msgs.seedLabel,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: scale.fontSm,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                        final hexInput = VlInput(
                          controller: _hexCtrl,
                          placeholder: '#FA871E',
                          onSubmitted: (_) => _applyHex(),
                        );
                        final swatches = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < _monetSwatches.length; i++) ...[
                              if (i > 0) const SizedBox(width: 4),
                              _HoverTapTarget(
                                onTapUp: (d) => ctrl.setMonetSeed(
                                  _monetSwatches[i],
                                  origin: d.globalPosition,
                                ),
                                builder: (hover) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  curve: VlMotion.decel,
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: hexToColor(_monetSwatches[i]),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: !ctrl.monetFollowSystem &&
                                              ctrl.monetSeed ==
                                                  _monetSwatches[i]
                                          ? t.textPrimary
                                          : (hover
                                                ? t.dividerStrong
                                                : Colors.transparent),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                        if (constraints.maxWidth < 280) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  seedChip,
                                  const SizedBox(width: 8),
                                  Expanded(child: hexInput),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: swatches,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            seedChip,
                            const SizedBox(width: 8),
                            Expanded(child: hexInput),
                            const SizedBox(width: 8),
                            swatches,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          msgs.harmonyLabel,
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontXs,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.bgSurface,
                              border: Border.all(color: t.dividerHairline),
                            ),
                            child: Row(
                              children: [
                                for (
                                  var i = 0;
                                  i < kMonetHarmonyOptions.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    Container(
                                      width: 1,
                                      height: 28,
                                      color: t.dividerHairline,
                                    ),
                                  Expanded(
                                    child: _HoverTapTarget(
                                      onTapUp: (d) => ctrl.setMonetHarmony(
                                        kMonetHarmonyOptions[i].id,
                                        origin: d.globalPosition,
                                      ),
                                      builder: (hover) {
                                        final selected =
                                            ctrl.monetHarmony ==
                                            kMonetHarmonyOptions[i].id;
                                        return AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          curve: VlMotion.decel,
                                          height: 28,
                                          alignment: Alignment.center,
                                          color: selected
                                              ? t.secondary.base
                                              : (hover
                                                    ? t.bgHover
                                                    : Colors.transparent),
                                          child: Text(
                                            msgs
                                                    .harmonies[kMonetHarmonyOptions[i]
                                                        .id]
                                                    ?.label ??
                                                kMonetHarmonyOptions[i].label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: selected
                                                  ? t.secondary.ink
                                                  : (hover
                                                        ? t.textPrimary
                                                        : t.textSecondary),
                                              fontSize: scale.fontXs,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (widget.showPride) ...[
              const SizedBox(height: 14),
              _SectionHeader(title: msgs.prideTitle),
              const SizedBox(height: 8),
              _buildPaletteGrid(
                palettes: kPridePalettes,
                activeId: ctrl.paletteId,
                msgs: msgs,
                isPride: true,
                onSelect: (id, origin) => ctrl.setPalette(id, origin: origin),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPaletteGrid({
    required List<PaletteDefinition> palettes,
    required String activeId,
    required VlMessages msgs,
    required bool isPride,
    required void Function(String id, Offset origin) onSelect,
  }) {
    final t = context.vl;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = widget.compact || constraints.maxWidth < 460 ? 2 : 3;
        final w = (constraints.maxWidth - (cols - 1) * 8) / cols;

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pal in palettes)
              Semantics(
                label: msgs.palettes[pal.id]?.name ?? pal.name,
                button: true,
                selected: activeId == pal.id,
                child: _HoverTapTarget(
                  onTapUp: (d) => onSelect(pal.id, d.globalPosition),
                  builder: (hover) => AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: VlMotion.decel,
                    width: w,
                    height: isPride
                        ? (widget.compact ? 40 : 44)
                        : (widget.compact ? 38 : 42),
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.compact ? 8 : 10,
                      vertical: widget.compact ? 4 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: activeId == pal.id
                          ? t.primary.soft
                          : (hover ? t.bgHover : t.bgElevated),
                      border: Border.all(
                        color: activeId == pal.id
                            ? t.primary.base
                            : (hover ? t.dividerStrong : t.dividerHairline),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (isPride)
                          _FlagStrip(
                            hexes: pal.swatches,
                            width: widget.compact ? 40 : 48,
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 3,
                                height: widget.compact ? 16 : 20,
                                color: hexToColor(pal.primaryHex),
                              ),
                              SizedBox(width: widget.compact ? 6 : 8),
                              _Dot(hexToColor(pal.primaryHex)),
                              SizedBox(width: widget.compact ? 4 : 5),
                              _Dot(hexToColor(pal.secondaryHex)),
                              SizedBox(width: widget.compact ? 4 : 5),
                              _Dot(
                                hexToColor(pal.light.surfaces.base),
                                border: t.dividerStrong,
                              ),
                            ],
                          ),
                        if (activeId == pal.id)
                          Positioned(
                            right: 0,
                            child: VlIcon(
                              'check',
                              size: 12,
                              color: t.primary.text,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Text(
      title,
      style: TextStyle(
        color: t.textPrimary,
        fontSize: scale.fontSm,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color, {this.border});
  final Color color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border!),
    ),
  );
}

class _FlagStrip extends StatelessWidget {
  const _FlagStrip({required this.hexes, this.width = 24});
  final List<String> hexes;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Container(
      width: width,
      height: 22,
      decoration: BoxDecoration(border: Border.all(color: t.dividerHairline)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final hex in hexes)
            Expanded(child: Container(color: hexToColor(hex))),
        ],
      ),
    );
  }
}

class _HoverTapTarget extends StatefulWidget {
  const _HoverTapTarget({required this.onTapUp, required this.builder});

  final void Function(TapUpDetails details) onTapUp;
  final Widget Function(bool hovering) builder;

  @override
  State<_HoverTapTarget> createState() => _HoverTapTargetState();
}

class _HoverTapTargetState extends State<_HoverTapTarget> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: widget.onTapUp,
        child: widget.builder(_hover),
      ),
    );
  }
}
