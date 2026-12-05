import 'package:material_ui/material_ui.dart';

import 'color_engine.dart';

enum VlThemePreference { system, light, dark }

enum VlResolvedTheme { light, dark }

enum VlAccentScheme { standard, swapped }

enum VlSurfaceMode { monet, simple, oled }

enum ViewportTier { phone, dual, desktop }

ViewportTier detectViewportTier(
  double width, {
  double phoneMaxWidth = 640,
  double dualMaxWidth = 1080,
}) {
  if (width <= phoneMaxWidth) return ViewportTier.phone;
  if (width <= dualMaxWidth) return ViewportTier.dual;
  return ViewportTier.desktop;
}

class VlAccentColors {
  const VlAccentColors({
    required this.base,
    required this.hover,
    required this.text,
    required this.soft,
    required this.mid,
    required this.ink,
  });

  final Color base;
  final Color hover;
  final Color text;
  final Color soft;
  final Color mid;
  final Color ink;

  factory VlAccentColors.fromRamp(AccentRamp ramp) => VlAccentColors(
    base: hexToColor(ramp.base),
    hover: hexToColor(ramp.hover),
    text: hexToColor(ramp.text),
    soft: hexToColor(ramp.soft),
    mid: hexToColor(ramp.mid),
    ink: hexToColor(ramp.ink),
  );

  static VlAccentColors lerp(VlAccentColors a, VlAccentColors b, double t) =>
      VlAccentColors(
        base: Color.lerp(a.base, b.base, t)!,
        hover: Color.lerp(a.hover, b.hover, t)!,
        text: Color.lerp(a.text, b.text, t)!,
        soft: Color.lerp(a.soft, b.soft, t)!,
        mid: Color.lerp(a.mid, b.mid, t)!,
        ink: Color.lerp(a.ink, b.ink, t)!,
      );
}

class VlThemeTokens extends ThemeExtension<VlThemeTokens> {
  const VlThemeTokens({
    required this.resolvedTheme,
    required this.bgBase,
    required this.bgEditor,
    required this.bgSurface,
    required this.bgActivity,
    required this.bgTitlebar,
    required this.bgSidebar,
    required this.bgElevated,
    required this.bgChip,
    required this.bgHover,
    required this.bgStatusbar,
    required this.dividerHairline,
    required this.dividerStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textProse,
    required this.textStatusbar,
    required this.primary,
    required this.secondary,
    required this.danger,
    required this.success,
    required this.warning,
    required this.info,
    required this.chartSeries,
    required this.scrollbarThumb,
    required this.sashHandle,
  });

  final VlResolvedTheme resolvedTheme;
  final Color bgBase;
  final Color bgEditor;
  final Color bgSurface;
  final Color bgActivity;
  final Color bgTitlebar;
  final Color bgSidebar;
  final Color bgElevated;
  final Color bgChip;
  final Color bgHover;
  final Color bgStatusbar;
  final Color dividerHairline;
  final Color dividerStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textProse;
  final Color textStatusbar;
  final VlAccentColors primary;
  final VlAccentColors secondary;
  final VlAccentColors danger;
  final VlAccentColors success;
  final VlAccentColors warning;
  final VlAccentColors info;
  final List<Color> chartSeries;
  final Color scrollbarThumb;
  final Color sashHandle;

  bool get isDark => resolvedTheme == VlResolvedTheme.dark;

  factory VlThemeTokens.resolve({
    required VlResolvedTheme theme,
    required VlAccentScheme accentScheme,
    required String paletteId,
    String monetSeed = kDefaultPrimaryHex,
    MonetHarmonyMode monetHarmony = MonetHarmonyMode.counterpoint,
    VlSurfaceMode surfaceMode = VlSurfaceMode.monet,
  }) {
    final base = _resolveBase(
      theme: theme,
      accentScheme: accentScheme,
      paletteId: paletteId,
      monetSeed: monetSeed,
      monetHarmony: monetHarmony,
    );
    if (surfaceMode == VlSurfaceMode.monet) return base;
    return _applySurfaceMode(base, surfaceMode);
  }

  static VlThemeTokens _resolveBase({
    required VlResolvedTheme theme,
    required VlAccentScheme accentScheme,
    required String paletteId,
    String monetSeed = kDefaultPrimaryHex,
    MonetHarmonyMode monetHarmony = MonetHarmonyMode.counterpoint,
  }) {
    final isDark = theme == VlResolvedTheme.dark;

    const lightDanger = VlAccentColors(
      base: Color(0xFFC84032),
      hover: Color(0xFFAD3327),
      text: Color(0xFF9E2A1E),
      soft: Color(0xFFF7DFDC),
      mid: Color(0xFFECC0BB),
      ink: Color(0xFFFFFEFC),
    );
    const lightSuccess = VlAccentColors(
      base: Color(0xFF3E7F3E),
      hover: Color(0xFF326932),
      text: Color(0xFF2B5E2B),
      soft: Color(0xFFE1EFE1),
      mid: Color(0xFFC2DFC2),
      ink: Color(0xFFFAFDF9),
    );
    const lightWarning = VlAccentColors(
      base: Color(0xFFC27A0E),
      hover: Color(0xFFA66709),
      text: Color(0xFF8D5506),
      soft: Color(0xFFF9ECD6),
      mid: Color(0xFFF0D7AE),
      ink: Color(0xFF1F140A),
    );
    const lightInfo = VlAccentColors(
      base: Color(0xFF2A6FB0),
      hover: Color(0xFF215A91),
      text: Color(0xFF1E5487),
      soft: Color(0xFFDFECF8),
      mid: Color(0xFFBED8F0),
      ink: Color(0xFFFAFDFD),
    );

    const darkDanger = VlAccentColors(
      base: Color(0xFFE05A4B),
      hover: Color(0xFFEC6F61),
      text: Color(0xFFFF8E80),
      soft: Color(0xFF452421),
      mid: Color(0xFF5F2F2A),
      ink: Color(0xFF1F0D0B),
    );
    const darkSuccess = VlAccentColors(
      base: Color(0xFF6BC46D),
      hover: Color(0xFF7FD481),
      text: Color(0xFF8CE08E),
      soft: Color(0xFF1F3923),
      mid: Color(0xFF2A4E2F),
      ink: Color(0xFF0B1B0D),
    );
    const darkWarning = VlAccentColors(
      base: Color(0xFFE5B454),
      hover: Color(0xFFF0C46C),
      text: Color(0xFFF2C978),
      soft: Color(0xFF3D321D),
      mid: Color(0xFF544324),
      ink: Color(0xFF1E170A),
    );
    const darkInfo = VlAccentColors(
      base: Color(0xFF63A9EB),
      hover: Color(0xFF7DBAF2),
      text: Color(0xFF8CC5F7),
      soft: Color(0xFF1D3347),
      mid: Color(0xFF264663),
      ink: Color(0xFF0A1724),
    );

    if (paletteId == 'valance') {
      const defaultLightOrange = VlAccentColors(
        base: Color(0xFFFA871E),
        hover: Color(0xFFE8760E),
        text: Color(0xFFB85700),
        soft: Color(0xFFFDEBD6),
        mid: Color(0xFFFAD8B4),
        ink: Color(0xFFFFFFFF),
      );
      const defaultLightTeal = VlAccentColors(
        base: Color(0xFF1EB5A8),
        hover: Color(0xFF169B90),
        text: Color(0xFF117D74),
        soft: Color(0xFFDCF5F2),
        mid: Color(0xFFBCE8E3),
        ink: Color(0xFFFFFFFF),
      );
      const defaultDarkOrange = VlAccentColors(
        base: Color(0xFFFF942B),
        hover: Color(0xFFFFA84D),
        text: Color(0xFFFFB15E),
        soft: Color(0xFF413022),
        mid: Color(0xFF593D22),
        ink: Color(0xFF1A1108),
      );
      const defaultDarkTeal = VlAccentColors(
        base: Color(0xFF2CD4C4),
        hover: Color(0xFF47E3D4),
        text: Color(0xFF5CE8DA),
        soft: Color(0xFF1B3B3E),
        mid: Color(0xFF214D51),
        ink: Color(0xFF091E1F),
      );

      if (!isDark) {
        final primary = accentScheme == VlAccentScheme.swapped
            ? defaultLightTeal
            : defaultLightOrange;
        final secondary = accentScheme == VlAccentScheme.swapped
            ? defaultLightOrange
            : defaultLightTeal;
        return VlThemeTokens(
          resolvedTheme: VlResolvedTheme.light,
          bgBase: const Color(0xFFFDFCF9),
          bgEditor: const Color(0xFFFDFCF9),
          bgSurface: const Color(0xFFF7F6F2),
          bgActivity: const Color(0xFFF1EFEA),
          bgTitlebar: const Color(0xFFF5F4EF),
          bgSidebar: const Color(0xFFF7F6F2),
          bgElevated: const Color(0xFFFFFEFC),
          bgChip: const Color(0xFFEFECE6),
          bgHover: const Color(0xFFE9E6DF),
          bgStatusbar: const Color(0xFFF1EFEA),
          dividerHairline: const Color(0xFFEAE7E0),
          dividerStrong: const Color(0xFFD9D5CC),
          textPrimary: const Color(0xFF3F3933),
          textSecondary: const Color(0xFF6E665D),
          textMuted: const Color(0xFF9C9389),
          textProse: const Color(0xFF3F3933),
          textStatusbar: const Color(0xFF433D36),
          primary: primary,
          secondary: secondary,
          danger: lightDanger,
          success: lightSuccess,
          warning: lightWarning,
          info: lightInfo,
          chartSeries: [
            primary.base,
            secondary.base,
            const Color(0xFF7A5AF8),
            const Color(0xFFD4476A),
            const Color(0xFF4E8B3B),
            const Color(0xFFB57614),
          ],
          scrollbarThumb: const Color(0xFFCFCBC2),
          sashHandle: const Color(0xFFC1BDB3),
        );
      } else {
        final primary = accentScheme == VlAccentScheme.swapped
            ? defaultDarkTeal
            : defaultDarkOrange;
        final secondary = accentScheme == VlAccentScheme.swapped
            ? defaultDarkOrange
            : defaultDarkTeal;
        return VlThemeTokens(
          resolvedTheme: VlResolvedTheme.dark,
          bgBase: const Color(0xFF273033),
          bgEditor: const Color(0xFF273033),
          bgSurface: const Color(0xFF20282B),
          bgActivity: const Color(0xFF1A2124),
          bgTitlebar: const Color(0xFF1D2427),
          bgSidebar: const Color(0xFF20282B),
          bgElevated: const Color(0xFF2F3A3E),
          bgChip: const Color(0xFF313C40),
          bgHover: const Color(0xFF384449),
          bgStatusbar: const Color(0xFF1A2124),
          dividerHairline: const Color(0xFF323D41),
          dividerStrong: const Color(0xFF47555B),
          textPrimary: const Color(0xFFEBF0F2),
          textSecondary: const Color(0xFFB0BEC3),
          textMuted: const Color(0xFF7F9096),
          textProse: const Color(0xFFE3EAEC),
          textStatusbar: const Color(0xFFBAC7CC),
          primary: primary,
          secondary: secondary,
          danger: darkDanger,
          success: darkSuccess,
          warning: darkWarning,
          info: darkInfo,
          chartSeries: [
            primary.base,
            secondary.base,
            const Color(0xFFA48BFF),
            const Color(0xFFF07191),
            const Color(0xFF7EC864),
            const Color(0xFFE5B454),
          ],
          scrollbarThumb: const Color(0xFF4D5B61),
          sashHandle: const Color(0xFF607178),
        );
      }
    }

    final pal = getPaletteById(
      paletteId,
      monetSeed: monetSeed,
      monetHarmonyOrShift: monetHarmony,
    );
    final mode = isDark ? pal.dark : pal.light;
    final pRamp = accentScheme == VlAccentScheme.swapped
        ? mode.secondary
        : mode.primary;
    final sRamp = accentScheme == VlAccentScheme.swapped
        ? mode.primary
        : mode.secondary;
    final primary = VlAccentColors.fromRamp(pRamp);
    final secondary = VlAccentColors.fromRamp(sRamp);

    return VlThemeTokens(
      resolvedTheme: theme,
      bgBase: hexToColor(mode.surfaces.base),
      bgEditor: hexToColor(mode.surfaces.editor),
      bgSurface: hexToColor(mode.surfaces.surface),
      bgActivity: hexToColor(mode.surfaces.activity),
      bgTitlebar: hexToColor(mode.surfaces.titlebar),
      bgSidebar: hexToColor(mode.surfaces.surface),
      bgElevated: hexToColor(mode.surfaces.elevated),
      bgChip: hexToColor(mode.surfaces.chip),
      bgHover: hexToColor(mode.surfaces.hover),
      bgStatusbar: hexToColor(mode.surfaces.statusbar),
      dividerHairline: hexToColor(mode.surfaces.dividerHairline),
      dividerStrong: hexToColor(mode.surfaces.dividerStrong),
      textPrimary: hexToColor(mode.surfaces.textPrimary),
      textSecondary: hexToColor(mode.surfaces.textSecondary),
      textMuted: hexToColor(mode.surfaces.textMuted),
      textProse: hexToColor(mode.surfaces.textProse),
      textStatusbar: hexToColor(mode.surfaces.textStatusbar),
      primary: primary,
      secondary: secondary,
      danger: isDark ? darkDanger : lightDanger,
      success: isDark ? darkSuccess : lightSuccess,
      warning: isDark ? darkWarning : lightWarning,
      info: isDark ? darkInfo : lightInfo,
      chartSeries: [
        primary.base,
        secondary.base,
        ...mode.chartPalette.skip(2).take(4).map(hexToColor),
      ],
      scrollbarThumb: isDark
          ? const Color(0xFF4D5B61)
          : const Color(0xFFCFCBC2),
      sashHandle: isDark ? const Color(0xFF607178) : const Color(0xFFC1BDB3),
    );
  }

  static VlThemeTokens _applySurfaceMode(
    VlThemeTokens base,
    VlSurfaceMode mode,
  ) {
    if (!base.isDark) {
      // Simple & OLED share the same achromatic high-lightness light surfaces.
      return VlThemeTokens(
        resolvedTheme: base.resolvedTheme,
        bgBase: const Color(0xFFFFFFFF),
        bgEditor: const Color(0xFFFFFFFF),
        bgSurface: const Color(0xFFF8F8F8),
        bgActivity: const Color(0xFFF2F2F2),
        bgTitlebar: const Color(0xFFF5F5F5),
        bgSidebar: const Color(0xFFF8F8F8),
        bgElevated: const Color(0xFFFFFFFF),
        bgChip: const Color(0xFFEFEFEF),
        bgHover: const Color(0xFFE5E5E5),
        bgStatusbar: const Color(0xFFF2F2F2),
        dividerHairline: const Color(0xFFE8E8E8),
        dividerStrong: const Color(0xFFD2D2D2),
        textPrimary: const Color(0xFF1A1A1A),
        textSecondary: const Color(0xFF5C5C5C),
        textMuted: const Color(0xFF8C8C8C),
        textProse: const Color(0xFF1A1A1A),
        textStatusbar: const Color(0xFF333333),
        primary: base.primary,
        secondary: base.secondary,
        danger: base.danger,
        success: base.success,
        warning: base.warning,
        info: base.info,
        chartSeries: base.chartSeries,
        scrollbarThumb: const Color(0xFFC8C8C8),
        sashHandle: const Color(0xFFB8B8B8),
      );
    }

    if (mode == VlSurfaceMode.oled) {
      return VlThemeTokens(
        resolvedTheme: base.resolvedTheme,
        bgBase: const Color(0xFF000000),
        bgEditor: const Color(0xFF000000),
        bgSurface: const Color(0xFF000000),
        bgActivity: const Color(0xFF0A0A0A),
        bgTitlebar: const Color(0xFF000000),
        bgSidebar: const Color(0xFF000000),
        bgElevated: const Color(0xFF121212),
        bgChip: const Color(0xFF181818),
        bgHover: const Color(0xFF222222),
        bgStatusbar: const Color(0xFF000000),
        dividerHairline: const Color(0xFF1F1F1F),
        dividerStrong: const Color(0xFF333333),
        textPrimary: const Color(0xFFF2F2F2),
        textSecondary: const Color(0xFFB0B0B0),
        textMuted: const Color(0xFF7D7D7D),
        textProse: const Color(0xFFEBEBEB),
        textStatusbar: const Color(0xFFBABABA),
        primary: base.primary,
        secondary: base.secondary,
        danger: base.danger,
        success: base.success,
        warning: base.warning,
        info: base.info,
        chartSeries: base.chartSeries,
        scrollbarThumb: const Color(0xFF404040),
        sashHandle: const Color(0xFF545454),
      );
    }

    // VlSurfaceMode.simple (Dark): achromatic lower-lightness neutral grays.
    return VlThemeTokens(
      resolvedTheme: base.resolvedTheme,
      bgBase: const Color(0xFF161616),
      bgEditor: const Color(0xFF161616),
      bgSurface: const Color(0xFF121212),
      bgActivity: const Color(0xFF0E0E0E),
      bgTitlebar: const Color(0xFF101010),
      bgSidebar: const Color(0xFF121212),
      bgElevated: const Color(0xFF1E1E1E),
      bgChip: const Color(0xFF222222),
      bgHover: const Color(0xFF2B2B2B),
      bgStatusbar: const Color(0xFF0E0E0E),
      dividerHairline: const Color(0xFF262626),
      dividerStrong: const Color(0xFF3A3A3A),
      textPrimary: const Color(0xFFF0F0F0),
      textSecondary: const Color(0xFFB3B3B3),
      textMuted: const Color(0xFF808080),
      textProse: const Color(0xFFE8E8E8),
      textStatusbar: const Color(0xFFBDBDBD),
      primary: base.primary,
      secondary: base.secondary,
      danger: base.danger,
      success: base.success,
      warning: base.warning,
      info: base.info,
      chartSeries: base.chartSeries,
      scrollbarThumb: const Color(0xFF484848),
      sashHandle: const Color(0xFF5C5C5C),
    );
  }

  @override
  VlThemeTokens copyWith({VlResolvedTheme? resolvedTheme, Color? bgBase}) =>
      this;

  @override
  VlThemeTokens lerp(ThemeExtension<VlThemeTokens>? other, double t) {
    if (other is! VlThemeTokens) return this;
    return VlThemeTokens(
      resolvedTheme: t < 0.5 ? resolvedTheme : other.resolvedTheme,
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgEditor: Color.lerp(bgEditor, other.bgEditor, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgActivity: Color.lerp(bgActivity, other.bgActivity, t)!,
      bgTitlebar: Color.lerp(bgTitlebar, other.bgTitlebar, t)!,
      bgSidebar: Color.lerp(bgSidebar, other.bgSidebar, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgChip: Color.lerp(bgChip, other.bgChip, t)!,
      bgHover: Color.lerp(bgHover, other.bgHover, t)!,
      bgStatusbar: Color.lerp(bgStatusbar, other.bgStatusbar, t)!,
      dividerHairline: Color.lerp(dividerHairline, other.dividerHairline, t)!,
      dividerStrong: Color.lerp(dividerStrong, other.dividerStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textProse: Color.lerp(textProse, other.textProse, t)!,
      textStatusbar: Color.lerp(textStatusbar, other.textStatusbar, t)!,
      primary: VlAccentColors.lerp(primary, other.primary, t),
      secondary: VlAccentColors.lerp(secondary, other.secondary, t),
      danger: VlAccentColors.lerp(danger, other.danger, t),
      success: VlAccentColors.lerp(success, other.success, t),
      warning: VlAccentColors.lerp(warning, other.warning, t),
      info: VlAccentColors.lerp(info, other.info, t),
      chartSeries: List.generate(
        chartSeries.length,
        (i) => Color.lerp(chartSeries[i], other.chartSeries[i], t)!,
      ),
      scrollbarThumb: Color.lerp(scrollbarThumb, other.scrollbarThumb, t)!,
      sashHandle: Color.lerp(sashHandle, other.sashHandle, t)!,
    );
  }
}

class VlScaleMetrics {
  const VlScaleMetrics({
    required this.tier,
    required this.viewportWidth,
    required this.fontXs,
    required this.fontSm,
    required this.fontMd,
    required this.fontBase,
    required this.fontLg,
    required this.rowHeight,
    required this.activityBarWidth,
    required this.activityBtnSize,
    required this.activityIconSize,
    required this.activityGap,
    required this.activityPadY,
    required this.titlebarHeight,
    required this.titlebarBtnSize,
    required this.titlebarPillHeight,
    required this.titlebarIconSize,
    required this.dockCapsuleHeight,
    required this.dockFloatingInset,
    required this.dockFloatingMaxWidth,
    required this.dockIconSize,
    required this.dockLabelSize,
    required this.listBottomPad,
    required this.panePad,
    required this.paneGap,
  });

  final ViewportTier tier;
  final double viewportWidth;
  final double fontXs;
  final double fontSm;
  final double fontMd;
  final double fontBase;
  final double fontLg;
  final double rowHeight;
  final double activityBarWidth;
  final double activityBtnSize;
  final double activityIconSize;
  final double activityGap;
  final double activityPadY;
  final double titlebarHeight;
  final double titlebarBtnSize;
  final double titlebarPillHeight;
  final double titlebarIconSize;
  final double dockCapsuleHeight;
  final double dockFloatingInset;
  final double dockFloatingMaxWidth;
  final double dockIconSize;
  final double dockLabelSize;
  final double listBottomPad;
  final double panePad;
  final double paneGap;

  bool get isPhone => tier == ViewportTier.phone;
  bool get isDual => tier == ViewportTier.dual;
  bool get isDesktop => tier == ViewportTier.desktop;

  static double _clampVw(double vw, double factor, double min, double max) =>
      clampDouble((vw * factor) / 100.0, min, max);

  factory VlScaleMetrics.fromWidth(double width) {
    final tier = detectViewportTier(width);
    if (tier == ViewportTier.phone) {
      final vw = width <= 0 ? 390.0 : width;
      return VlScaleMetrics(
        tier: tier,
        viewportWidth: width,
        fontXs: 16.0,
        fontSm: 16.0,
        fontMd: 18.0,
        fontBase: 18.0,
        fontLg: 20.0,
        rowHeight: 44.0,
        activityBarWidth: _clampVw(vw, 16.0, 60.0, 76.0),
        activityBtnSize: _clampVw(vw, 11.8, 44.0, 56.0),
        activityIconSize: _clampVw(vw, 5.6, 21.0, 27.0),
        activityGap: _clampVw(vw, 2.8, 10.0, 14.0),
        activityPadY: _clampVw(vw, 2.8, 10.0, 14.0),
        titlebarHeight: _clampVw(vw, 15.2, 58.0, 66.0),
        titlebarBtnSize: _clampVw(vw, 10.6, 40.0, 46.0),
        titlebarPillHeight: _clampVw(vw, 10.0, 38.0, 44.0),
        titlebarIconSize: _clampVw(vw, 4.8, 18.0, 22.0),
        dockCapsuleHeight: _clampVw(vw, 18.4, 72.0, 80.0).roundToDouble(),
        dockFloatingInset: 12.0,
        dockFloatingMaxWidth: 380.0,
        dockIconSize: _clampVw(vw, 5.0, 19.0, 23.0),
        dockLabelSize: _clampVw(vw, 3.2, 12.5, 14.0),
        listBottomPad: 122.0,
        panePad: 12.0,
        paneGap: 8.0,
      );
    }
    if (tier == ViewportTier.dual) {
      return VlScaleMetrics(
        tier: tier,
        viewportWidth: width,
        fontXs: 10.5,
        fontSm: 11.5,
        fontMd: 12.5,
        fontBase: 13.5,
        fontLg: 14.5,
        rowHeight: 34.0,
        activityBarWidth: 52.0,
        activityBtnSize: 38.0,
        activityIconSize: 19.0,
        activityGap: 9.0,
        activityPadY: 9.0,
        titlebarHeight: 42.0,
        titlebarBtnSize: 32.0,
        titlebarPillHeight: 30.0,
        titlebarIconSize: 15.0,
        dockCapsuleHeight: 70.0,
        dockFloatingInset: 12.0,
        dockFloatingMaxWidth: 380.0,
        dockIconSize: 18.0,
        dockLabelSize: 12.5,
        listBottomPad: 14.0,
        panePad: 12.0,
        paneGap: 8.0,
      );
    }
    return VlScaleMetrics(
      tier: tier,
      viewportWidth: width,
      fontXs: 10.0,
      fontSm: 11.0,
      fontMd: 12.0,
      fontBase: 13.0,
      fontLg: 14.0,
      rowHeight: 34.0,
      activityBarWidth: 50.0,
      activityBtnSize: 36.0,
      activityIconSize: 18.0,
      activityGap: 8.0,
      activityPadY: 8.0,
      titlebarHeight: 40.0,
      titlebarBtnSize: 28.0,
      titlebarPillHeight: 28.0,
      titlebarIconSize: 15.0,
      dockCapsuleHeight: 70.0,
      dockFloatingInset: 12.0,
      dockFloatingMaxWidth: 380.0,
      dockIconSize: 18.0,
      dockLabelSize: 12.5,
      listBottomPad: 14.0,
      panePad: 12.0,
      paneGap: 8.0,
    );
  }
}

class VlScaleScope extends InheritedWidget {
  const VlScaleScope({super.key, required this.scale, required super.child});

  final VlScaleMetrics scale;

  static VlScaleMetrics of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<VlScaleScope>();
    if (inherited != null) return inherited.scale;
    return VlScaleMetrics.fromWidth(MediaQuery.sizeOf(context).width);
  }

  @override
  bool updateShouldNotify(VlScaleScope oldWidget) =>
      oldWidget.scale.tier != scale.tier ||
      (oldWidget.scale.fontMd - scale.fontMd).abs() > 0.1 ||
      (oldWidget.scale.rowHeight - scale.rowHeight).abs() > 0.25 ||
      (oldWidget.scale.activityBarWidth - scale.activityBarWidth).abs() >
          0.25 ||
      (oldWidget.scale.titlebarHeight - scale.titlebarHeight).abs() > 0.25 ||
      (oldWidget.scale.dockCapsuleHeight - scale.dockCapsuleHeight).abs() >
          0.25;
}

extension VlBuildContextX on BuildContext {
  VlThemeTokens get vl =>
      Theme.of(this).extension<VlThemeTokens>() ??
      VlThemeTokens.resolve(
        theme: Theme.of(this).brightness == Brightness.dark
            ? VlResolvedTheme.dark
            : VlResolvedTheme.light,
        accentScheme: VlAccentScheme.standard,
        paletteId: 'valance',
      );

  VlScaleMetrics get vlScale => VlScaleScope.of(this);
  ViewportTier get vlTier => vlScale.tier;
}

/// Returns a tactile pressed-state surface tint:
///
/// - **Dark mode**: ALWAYS **brightens** every surface (high-saturation accents,
///   neutrals, soft tints, and transparent controls) so pressed feedback stays
///   luminous and legible against dark canvases.
/// - **Light mode**: adaptively chooses **brightening** vs. **darkening** —
///   high-saturation accent fills (solid primary, secondary, danger buttons and
///   active pills) **brighten** toward white, while neutral, transparent,
///   near-background, and pale soft surfaces **darken** cleanly.
Color vlPressBrighten(
  Color color, {
  required VlThemeTokens tokens,
  double amount = 1.0,
}) {
  final t = amount.clamp(0.0, 1.0);
  if (t <= 1e-4) return color;

  // Dark mode: uniformly brighten all surfaces (never darken on dark themes).
  if (tokens.isDark) {
    if (color.a < 0.05) {
      final base = Color.lerp(tokens.bgHover, Colors.white, 0.08)!;
      return Color.lerp(color, base, t) ?? base;
    }

    final hsl = HSLColor.fromColor(color);
    final chroma = (1.0 - (2.0 * hsl.lightness - 1.0).abs()) * hsl.saturation;
    final isVibrantAccent =
        chroma >= 0.32 && hsl.lightness >= 0.25 && hsl.lightness <= 0.78;
    if (isVibrantAccent) {
      final brightened = Color.lerp(color, Colors.white, 0.18) ?? color;
      return Color.lerp(color, brightened, t) ?? brightened;
    }

    final liftDelta = hsl.lightness < 0.25 ? 0.10 : 0.085;
    final brightened = hsl
        .withLightness((hsl.lightness + liftDelta).clamp(0.0, 0.96))
        .toColor();
    return Color.lerp(color, brightened, t) ?? brightened;
  }

  // Light mode: transparent surfaces darken subtly relative to bgHover.
  if (color.a < 0.05) {
    final base = Color.lerp(tokens.bgHover, Colors.black, 0.08)!;
    return Color.lerp(color, base, t) ?? base;
  }

  final hsl = HSLColor.fromColor(color);
  final chroma = (1.0 - (2.0 * hsl.lightness - 1.0).abs()) * hsl.saturation;

  // Light mode: high-saturation solid accents brighten toward white.
  final isVibrantAccent =
      chroma >= 0.32 && hsl.lightness >= 0.25 && hsl.lightness <= 0.78;
  if (isVibrantAccent) {
    final brightened = Color.lerp(color, Colors.white, 0.20) ?? color;
    return Color.lerp(color, brightened, t) ?? brightened;
  }

  // Light mode: near-white neutral surfaces (e.g. bgElevated #FFFEFC) have tiny
  // chroma despite high HSL saturation; blend toward black so they darken
  // neutrally without picking up a yellow/warm hue cast.
  if (hsl.lightness >= 0.95 && chroma < 0.08) {
    final darkened = Color.lerp(color, Colors.black, 0.09) ?? color;
    return Color.lerp(color, darkened, t) ?? darkened;
  }

  // Light mode: neutral chips and pale soft pastel tints darken cleanly in HSL
  // lightness while keeping hue & saturation crisp.
  final darkenDelta = hsl.lightness > 0.85 ? 0.085 : 0.075;
  final darkened = hsl
      .withLightness((hsl.lightness - darkenDelta).clamp(0.03, 1.0))
      .toColor();
  return Color.lerp(color, darkened, t) ?? darkened;
}

/// Builds a strict flat-geometric Material 3 [ThemeData] conforming to Valance UI laws:
/// zero shadows, zero medium radii (`BorderRadius.zero`), crisp 1px hairlines.
ThemeData buildValanceMaterialTheme(VlThemeTokens tokens) {
  final brightness = tokens.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: tokens.primary.base,
    onPrimary: tokens.primary.ink,
    primaryContainer: tokens.primary.soft,
    onPrimaryContainer: tokens.primary.text,
    secondary: tokens.secondary.base,
    onSecondary: tokens.secondary.ink,
    secondaryContainer: tokens.secondary.soft,
    onSecondaryContainer: tokens.secondary.text,
    error: tokens.danger.base,
    onError: tokens.danger.ink,
    errorContainer: tokens.danger.soft,
    onErrorContainer: tokens.danger.text,
    surface: tokens.bgSurface,
    onSurface: tokens.textPrimary,
    onSurfaceVariant: tokens.textSecondary,
    outline: tokens.dividerStrong,
    outlineVariant: tokens.dividerHairline,
    shadow: Colors.transparent,
    scrim: Colors.black.withValues(alpha: tokens.isDark ? 0.45 : 0.25),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: tokens.bgBase,
    surfaceContainerLow: tokens.bgSurface,
    surfaceContainer: tokens.bgChip,
    surfaceContainerHigh: tokens.bgElevated,
    surfaceContainerHighest: tokens.bgHover,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
    colorScheme: scheme,
    scaffoldBackgroundColor: tokens.bgBase,
    canvasColor: tokens.bgElevated,
    cardColor: tokens.bgSurface,
    dividerColor: tokens.dividerHairline,
    shadowColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: tokens.bgHover.withValues(alpha: 0.55),
    focusColor: tokens.primary.soft.withValues(alpha: 0.55),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: tokens.primary.base,
      selectionColor: tokens.primary.soft,
      selectionHandleColor: tokens.primary.base,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(4),
      radius: Radius.zero,
      thumbColor: WidgetStatePropertyAll(tokens.scrollbarThumb),
      trackColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    cardTheme: CardThemeData(
      color: tokens.bgSurface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: tokens.dividerHairline, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.bgElevated,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: tokens.dividerStrong, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.dividerHairline,
      thickness: 1,
      space: 1,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tokens.bgElevated,
        border: Border.all(color: tokens.dividerStrong),
      ),
      textStyle: TextStyle(color: tokens.textPrimary, fontSize: 12),
    ),
    iconTheme: IconThemeData(color: tokens.textSecondary, size: 16),
    fontFamilyFallback: const [
      'SF Pro Text',
      'SF Pro',
      'PingFang SC',
      'MiSans',
      'OPPO Sans',
      'HarmonyOS Sans SC',
      'HarmonyOS Sans',
      'Noto Sans SC',
      'Noto Sans CJK SC',
      'Microsoft YaHei UI',
      'Segoe UI',
      'sans-serif',
    ],
    extensions: [tokens],
  );
}
