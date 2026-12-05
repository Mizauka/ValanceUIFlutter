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
import 'vl_selection_controls.dart';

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
    // The input remains mounted for the dialog's reverse transition after
    // showVlDialog's future completes. Disposing immediately lets the closing
    // dialog touch a disposed TextEditingController.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    draft.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msgs = kVlMessages[widget.locale]!;

    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        final ctrl = widget.themeController;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPaletteGrid(
              palettes: [
                for (final p in kStandardPalettes)
                  getPaletteById(p.id, monetHarmonyOrShift: ctrl.monetHarmony),
              ],
              activeId: ctrl.paletteId,
              msgs: msgs,
              isPride: false,
              columns: 2,
              onSelect: (id, origin) => ctrl.setPalette(id, origin: origin),
            ),
            const SizedBox(height: 8),
            _buildSpecialCards(ctrl, msgs),
            if (ctrl.paletteId == 'monet') ...[
              const SizedBox(height: 14),
              _SectionHeader(title: msgs.secondaryStrategyTitle),
              const SizedBox(height: 8),
              _buildStrategyButtons(ctrl, msgs),
            ],
            if (widget.showPride) ...[
              const SizedBox(height: 8),
              _buildPaletteGrid(
                palettes: [
                  for (final p in kPridePalettes)
                    getPaletteById(
                      p.id,
                      monetHarmonyOrShift: ctrl.monetHarmony,
                    ),
                ],
                activeId: ctrl.paletteId,
                msgs: msgs,
                isPride: true,
                columns: 3,
                onSelect: (id, origin) => ctrl.setPalette(id, origin: origin),
              ),
            ],
            const SizedBox(height: 14),
            _SectionHeader(title: msgs.surfaceModeTitle),
            const SizedBox(height: 8),
            _buildSurfaceModeButtons(ctrl),
          ],
        );
      },
    );
  }

  Widget _buildSpecialCards(VlThemeController ctrl, VlMessages msgs) {
    final t = context.vl;
    final systemActive = ctrl.paletteId == 'monet' && ctrl.monetFollowSystem;
    final customActive = ctrl.paletteId == 'monet' && !ctrl.monetFollowSystem;

    Widget card({
      required String keyName,
      required String label,
      required String icon,
      required Color swatch,
      required bool active,
      required VoidCallback onTap,
    }) {
      return _HoverTapTarget(
        onTapUp: (_) => onTap(),
        builder: (hover) => AnimatedContainer(
          key: ValueKey<String>(keyName),
          duration: const Duration(milliseconds: 160),
          curve: VlMotion.decel,
          height: widget.compact ? 40 : 44,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 8 : 10,
            vertical: widget.compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: active ? t.primary.soft : (hover ? t.bgHover : t.bgElevated),
            border: Border.all(
              color: active
                  ? t.primary.base
                  : (hover ? t.dividerStrong : t.dividerHairline),
            ),
          ),
          child: Row(
            children: [
              VlIcon(icon, size: 13, color: t.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: widget.compact ? 11 : 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Dot(swatch),
            ],
          ),
        ),
      );
    }

    // iOS has no system accent picker. Let the custom seed entry use the full
    // row instead of leaving an empty half-width slot.
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return card(
        keyName: 'palette-custom',
        label: msgs.customPaletteTitle,
        icon: 'palette',
        swatch: hexToColor(ctrl.effectiveMonetSeed),
        active: customActive,
        onTap: () => _openSeedDialog(ctrl),
      );
    }

    return Row(
      children: [
        Expanded(
          child: card(
            keyName: 'palette-system',
            label: msgs.systemPaletteTitle,
            icon: 'monitor',
            swatch: hexToColor(ctrl.systemAccentHex ?? ctrl.effectiveMonetSeed),
            active: systemActive,
            onTap: () => ctrl.setMonetFollowSystem(true),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: card(
            keyName: 'palette-custom',
            label: msgs.customPaletteTitle,
            icon: 'palette',
            swatch: hexToColor(ctrl.effectiveMonetSeed),
            active: customActive,
            onTap: () => _openSeedDialog(ctrl),
          ),
        ),
      ],
    );
  }

  Widget _buildStrategyButtons(VlThemeController ctrl, VlMessages msgs) {
    return VlSegmentedControl<MonetHarmonyMode>(
      value: ctrl.monetHarmony,
      variant: VlSegmentVariant.morphGrid,
      columns: 3,
      fullWidth: true,
      options: [
        for (final option in kMonetHarmonyOptions)
          VlSegmentOption(
            value: option.id,
            label: msgs.harmonies[option.id]?.label ?? option.label,
          ),
      ],
      onSelectWithOrigin: (mode, origin) =>
          ctrl.setSecondaryStrategy(mode, origin: origin),
      onChanged: (_) {},
    );
  }

  Widget _buildSurfaceModeButtons(VlThemeController ctrl) {
    return VlSegmentedControl<VlSurfaceMode>(
      value: ctrl.surfaceMode,
      variant: VlSegmentVariant.morphGrid,
      columns: 3,
      fullWidth: true,
      options: const [
        VlSegmentOption(value: VlSurfaceMode.monet, label: 'Monet'),
        VlSegmentOption(value: VlSurfaceMode.simple, label: 'Simple'),
        VlSegmentOption(value: VlSurfaceMode.oled, label: 'OLED'),
      ],
      onSelectWithOrigin: (mode, origin) =>
          ctrl.setSurfaceMode(mode, origin: origin),
      onChanged: (_) {},
    );
  }

  Widget _buildPaletteGrid({
    required List<PaletteDefinition> palettes,
    required String activeId,
    required VlMessages msgs,
    required bool isPride,
    required void Function(String id, Offset origin) onSelect,
    int? columns,
  }) {
    final t = context.vl;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the grid measurable even if a transient transition lays the
        // panel out without a bounded width. An unbounded width previously
        // let the Wrap collapse to one full-width card per row.
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final cols = columns ?? (widget.compact || width < 460 ? 2 : 3);

        Widget buildPalette(PaletteDefinition pal) {
          return Semantics(
            label: msgs.palettes[pal.id]?.name ?? pal.name,
            button: true,
            selected: activeId == pal.id,
            child: _HoverTapTarget(
              onTapUp: (d) => onSelect(pal.id, d.globalPosition),
              builder: (hover) => AnimatedContainer(
                key: ValueKey<String>('palette-${pal.id}'),
                duration: const Duration(milliseconds: 160),
                curve: VlMotion.decel,
                height: widget.compact ? 40 : 44,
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
                        child: VlIcon('check', size: 12, color: t.primary.text),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        // Build explicit rows instead of a Wrap. A Wrap can collapse to one
        // card per run for a single frame if a predictive-back transition
        // reports a transient width; rows keep the column count stable.
        final rows = <Widget>[];
        for (var start = 0; start < palettes.length; start += cols) {
          final cells = <Widget>[];
          for (var column = 0; column < cols; column++) {
            if (column > 0) cells.add(const SizedBox(width: 8));
            final index = start + column;
            cells.add(
              Expanded(
                child: index < palettes.length
                    ? buildPalette(palettes[index])
                    : const SizedBox.shrink(),
              ),
            );
          }
          if (rows.isNotEmpty) rows.add(const SizedBox(height: 8));
          rows.add(
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells),
          );
        }

        return SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          ),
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
