import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Valance UI — Editorial High-Clarity Color Engine
///
/// 1. Curated non-clashing secondary pairing (strictly avoids red-green / purple-green clashes)
/// 2. Primary leads in clarity; Secondary supports with calmer mineral/warm-neutral chroma
/// 3. High-lightness near-white rice-paper surfaces (L* >= 92, never #FFFFFF)
/// 4. Standard 6 refined palettes + Monet Seed generator + 9 Pride palettes

enum PaletteGroup { standard, monet, pride }

enum MonetHarmonyMode { counterpoint, botanical, prism }

class MonetHarmonyOption {
  const MonetHarmonyOption({
    required this.id,
    required this.label,
    required this.hint,
  });

  final MonetHarmonyMode id;
  final String label;
  final String hint;
}

const List<MonetHarmonyOption> kMonetHarmonyOptions = [
  MonetHarmonyOption(
    id: MonetHarmonyMode.counterpoint,
    label: '冷暖矿石',
    hint: '以沉稳矿石冷暖副色衬托主色，彻底避开红绿/紫绿俗艳撞色',
  ),
  MonetHarmonyOption(
    id: MonetHarmonyMode.botanical,
    label: '茶木柔搭',
    hint: '温润低饱和陶杏、雾蓝、鼠尾草搭配，耐看舒缓',
  ),
  MonetHarmonyOption(
    id: MonetHarmonyMode.prism,
    label: '晴空邻阶',
    hint: '同一清澄象限的阶梯邻色对位，多曲线图表高度协调',
  ),
];

class AccentRamp {
  const AccentRamp({
    required this.base,
    required this.hover,
    required this.text,
    required this.soft,
    required this.mid,
    required this.ink,
  });

  final String base;
  final String hover;
  final String text;
  final String soft;
  final String mid;
  final String ink;
}

class SurfacePalette {
  const SurfacePalette({
    required this.base,
    required this.editor,
    required this.surface,
    required this.activity,
    required this.titlebar,
    required this.elevated,
    required this.chip,
    required this.hover,
    required this.dividerHairline,
    required this.dividerStrong,
    required this.statusbar,
    required this.textStatusbar,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textProse,
  });

  final String base;
  final String editor;
  final String surface;
  final String activity;
  final String titlebar;
  final String elevated;
  final String chip;
  final String hover;
  final String dividerHairline;
  final String dividerStrong;
  final String statusbar;
  final String textStatusbar;
  final String textPrimary;
  final String textSecondary;
  final String textMuted;
  final String textProse;
}

class PaletteThemeMode {
  const PaletteThemeMode({
    required this.primary,
    required this.secondary,
    required this.chartPalette,
    required this.surfaces,
  });

  final AccentRamp primary;
  final AccentRamp secondary;
  final List<String> chartPalette;
  final SurfacePalette surfaces;
}

class PaletteDefinition {
  const PaletteDefinition({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.group,
    required this.primaryHex,
    required this.secondaryHex,
    required this.swatches,
    required this.hueShift,
    this.harmonyMode,
    required this.light,
    required this.dark,
  });

  final String id;
  final String name;
  final String subtitle;
  final PaletteGroup group;
  final String primaryHex;
  final String secondaryHex;
  final List<String> swatches;
  final int hueShift;
  final MonetHarmonyMode? harmonyMode;
  final PaletteThemeMode light;
  final PaletteThemeMode dark;
}

class HslColor {
  const HslColor(this.h, this.s, this.l);
  final double h;
  final double s;
  final double l;
}

class RgbColor {
  const RgbColor(this.r, this.g, this.b);
  final int r;
  final int g;
  final int b;
}

const String kDefaultPrimaryHex = '#F9841A';

double clampDouble(double val, double min, double max) =>
    val < min ? min : (val > max ? max : val);

double normalizeHue(double h) => ((h % 360) + 360) % 360;

String normalizeHex(String raw) {
  final clean = raw.trim().replaceFirst(RegExp(r'^#'), '');
  if (RegExp(r'^[0-9a-fA-F]{3}$').hasMatch(clean)) {
    return '#${clean[0]}${clean[0]}${clean[1]}${clean[1]}${clean[2]}${clean[2]}'
        .toUpperCase();
  }
  if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) {
    return '#${clean.toUpperCase()}';
  }
  return kDefaultPrimaryHex;
}

Color hexToColor(String hex, [double alpha = 1.0]) {
  final clean = normalizeHex(hex).substring(1);
  final value = int.parse(clean, radix: 16);
  final base = Color(0xFF000000 | value);
  return alpha >= 1.0 ? base : base.withValues(alpha: alpha);
}

String colorToHex(Color color) {
  final r = (color.r * 255).round().clamp(0, 255);
  final g = (color.g * 255).round().clamp(0, 255);
  final b = (color.b * 255).round().clamp(0, 255);
  return rgbToHex(RgbColor(r, g, b));
}

RgbColor hexToRgb(String hex) {
  final clean = normalizeHex(hex).substring(1);
  return RgbColor(
    int.parse(clean.substring(0, 2), radix: 16),
    int.parse(clean.substring(2, 4), radix: 16),
    int.parse(clean.substring(4, 6), radix: 16),
  );
}

String rgbToHex(RgbColor rgb) {
  String fmt(int n) =>
      n.clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
  return '#${fmt(rgb.r)}${fmt(rgb.g)}${fmt(rgb.b)}';
}

HslColor hexToHsl(String hex) {
  final rgb = hexToRgb(hex);
  final r = rgb.r / 255.0;
  final g = rgb.g / 255.0;
  final b = rgb.b / 255.0;
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final l = (max + min) / 2.0;
  double h = 0;
  double s = 0;
  if (max != min) {
    final d = max - min;
    s = l > 0.5 ? d / (2.0 - max - min) : d / (max + min);
    if (max == r) {
      h = (g - b) / d + (g < b ? 6.0 : 0.0);
    } else if (max == g) {
      h = (b - r) / d + 2.0;
    } else {
      h = (r - g) / d + 4.0;
    }
    h *= 60.0;
  }
  return HslColor(normalizeHue(h), s * 100.0, l * 100.0);
}

String hslToHex(double h, double s, double l) {
  final hue = normalizeHue(h) / 360.0;
  final sat = clampDouble(s, 0, 100) / 100.0;
  final lig = clampDouble(l, 0, 100) / 100.0;
  if (sat == 0) {
    final v = (lig * 255.0).round();
    return rgbToHex(RgbColor(v, v, v));
  }
  double hue2rgb(double p, double q, double t) {
    var tt = t;
    if (tt < 0) tt += 1;
    if (tt > 1) tt -= 1;
    if (tt < 1 / 6) return p + (q - p) * 6 * tt;
    if (tt < 1 / 2) return q;
    if (tt < 2 / 3) return p + (q - p) * (2 / 3 - tt) * 6;
    return p;
  }

  final q = lig < 0.5 ? lig * (1 + sat) : lig + sat - lig * sat;
  final p = 2 * lig - q;
  return rgbToHex(
    RgbColor(
      (hue2rgb(p, q, hue + 1 / 3) * 255).round(),
      (hue2rgb(p, q, hue) * 255).round(),
      (hue2rgb(p, q, hue - 1 / 3) * 255).round(),
    ),
  );
}

double relativeLuminance(String hex) {
  final rgb = hexToRgb(hex);
  double chan(int c) {
    final n = c / 255.0;
    return n <= 0.03928
        ? n / 12.92
        : math.pow((n + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * chan(rgb.r) + 0.7152 * chan(rgb.g) + 0.0722 * chan(rgb.b);
}

double contrastRatio(String hexA, String hexB) {
  final lA = relativeLuminance(hexA);
  final lB = relativeLuminance(hexB);
  final hi = math.max(lA, lB);
  final lo = math.min(lA, lB);
  return (hi + 0.05) / (lo + 0.05);
}

String pickInkForBackground(
  String bgHex, {
  String darkInk = '#171C1E',
  String lightInk = '#FFFFFF',
}) {
  final cWhite = contrastRatio(lightInk, bgHex);
  if (cWhite >= 2.65) return lightInk;
  final cDark = contrastRatio(darkInk, bgHex);
  return cDark >= cWhite ? darkInk : lightInk;
}

String _ensureMinContrast(
  double h,
  double s,
  double startL,
  String againstHex,
  bool darker, {
  double minRatio = 4.6,
}) {
  var l = startL;
  for (var i = 0; i < 24; i++) {
    final candidate = hslToHex(h, s, l);
    if (contrastRatio(candidate, againstHex) >= minRatio) return candidate;
    l += darker ? -2.6 : 2.6;
    l = clampDouble(l, 12, 92);
  }
  return hslToHex(h, s, l);
}

SurfacePalette _makeLightSurfaces(double hue, [double tintSat = 20]) {
  final h = normalizeHue(hue);
  final sBase = clampDouble(tintSat, 10, 30);
  String safeNotWhite(String hex) => hex == '#FFFFFF' ? '#FDFCF9' : hex;

  return SurfacePalette(
    elevated: safeNotWhite(
      hslToHex(h, clampDouble(sBase * 0.85, 10, 28), 99.1),
    ),
    base: safeNotWhite(hslToHex(h, clampDouble(sBase, 14, 32), 98.2)),
    editor: safeNotWhite(hslToHex(h, clampDouble(sBase, 14, 32), 98.2)),
    surface: hslToHex(h, clampDouble(sBase * 0.75, 10, 26), 96.0),
    titlebar: hslToHex(h, clampDouble(sBase * 0.78, 10, 26), 96.4),
    activity: hslToHex(h, clampDouble(sBase * 0.7, 9, 22), 93.8),
    chip: hslToHex(h, clampDouble(sBase * 0.68, 8, 22), 92.8),
    hover: hslToHex(h, clampDouble(sBase * 0.68, 8, 22), 89.8),
    dividerHairline: hslToHex(h, clampDouble(sBase * 0.54, 7, 18), 89.5),
    dividerStrong: hslToHex(h, clampDouble(sBase * 0.56, 7, 20), 82.8),
    statusbar: hslToHex(h, clampDouble(sBase * 0.65, 8, 20), 93.8),
    textStatusbar: hslToHex(h, 16, 28),
    textPrimary: hslToHex(h, 14, 13.5),
    textSecondary: hslToHex(h, 12, 34),
    textMuted: hslToHex(h, 10, 51),
    textProse: hslToHex(h, 13, 17),
  );
}

SurfacePalette _makeDarkSurfaces(double hue, [double tintSat = 15]) {
  final h = normalizeHue(hue);
  final s = clampDouble(tintSat, 7, 20);

  return SurfacePalette(
    base: hslToHex(h, s, 17.5),
    editor: hslToHex(h, s, 17.5),
    surface: hslToHex(h, s, 14.8),
    activity: hslToHex(h, s, 12.2),
    titlebar: hslToHex(h, s, 13.5),
    elevated: hslToHex(h, s, 21.5),
    chip: hslToHex(h, s, 22.8),
    hover: hslToHex(h, s, 26.2),
    dividerHairline: hslToHex(h, s * 0.9, 23.2),
    dividerStrong: hslToHex(h, s * 0.9, 32.5),
    statusbar: hslToHex(h, s, 12.2),
    textStatusbar: hslToHex(h, 14, 77),
    textPrimary: hslToHex(h, 14, 94.0),
    textSecondary: hslToHex(h, 14, 76),
    textMuted: hslToHex(h, 11, 59),
    textProse: hslToHex(h, 14, 91),
  );
}

double _targetLightAccentL(double h, double seedL) {
  final hue = normalizeHue(h);
  final bandFloor = hue >= 132 && hue <= 198
      ? 42.0
      : hue >= 200 && hue <= 268
      ? 53.0
      : 52.0;
  final bandCeil = hue >= 132 && hue <= 198
      ? 52.0
      : hue >= 200 && hue <= 268
      ? 63.0
      : 62.0;
  return clampDouble(math.max(seedL, bandFloor + 2), bandFloor, bandCeil);
}

double _targetDarkAccentL(double h, double seedL) {
  final hue = normalizeHue(h);
  final minL = hue >= 210 && hue <= 285 ? 64.0 : 60.0;
  return clampDouble(math.max(seedL + 10, minL), minL, 74.0);
}

AccentRamp _buildLightRamp(String accentHex, String lightBaseHex) {
  final hsl = hexToHsl(accentHex);
  final sat = clampDouble(hsl.s, 42, 92);
  final baseL = _targetLightAccentL(hsl.h, hsl.l);
  final base = hslToHex(hsl.h, sat, baseL);
  final hover = hslToHex(
    hsl.h,
    clampDouble(sat * 1.03, 42, 94),
    clampDouble(baseL - 5, 38, 58),
  );
  final soft = hslToHex(hsl.h, clampDouble(sat * 0.72, 26, 76), 93.4);
  final mid = hslToHex(hsl.h, clampDouble(sat * 0.68, 24, 70), 84.0);
  final text = _ensureMinContrast(
    hsl.h,
    clampDouble(sat * 0.92, 38, 90),
    clampDouble(baseL - 12, 23, 44),
    lightBaseHex,
    true,
  );
  final ink = pickInkForBackground(
    base,
    darkInk: '#161B1D',
    lightInk: '#FFFFFF',
  );
  return AccentRamp(
    base: base,
    hover: hover,
    text: text,
    soft: soft,
    mid: mid,
    ink: ink,
  );
}

AccentRamp _buildDarkRamp(String accentHex, String darkBaseHex) {
  final hsl = hexToHsl(accentHex);
  final sat = clampDouble(hsl.s, 46, 90);
  final baseL = _targetDarkAccentL(hsl.h, hsl.l);
  final base = hslToHex(hsl.h, sat, baseL);
  final hover = hslToHex(
    hsl.h,
    clampDouble(sat * 1.04, 46, 92),
    clampDouble(baseL + 5.5, 64, 80),
  );
  final soft = hslToHex(hsl.h, clampDouble(sat * 0.42, 20, 46), 23.5);
  final mid = hslToHex(hsl.h, clampDouble(sat * 0.48, 22, 54), 32.5);
  final text = _ensureMinContrast(
    hsl.h,
    clampDouble(sat * 0.9, 44, 90),
    clampDouble(baseL + 9, 60, 79),
    darkBaseHex,
    false,
  );
  final ink = pickInkForBackground(
    base,
    darkInk: '#12181B',
    lightInk: '#FFFFFF',
  );
  return AccentRamp(
    base: base,
    hover: hover,
    text: text,
    soft: soft,
    mid: mid,
    ink: ink,
  );
}

({PaletteThemeMode light, PaletteThemeMode dark}) _buildDualAccentMode(
  String primaryHex,
  String secondaryHex,
  double surfaceHue,
  double secondaryHue, {
  List<String>? extras,
  double lightSat = 22,
  double darkSat = 14,
}) {
  final lightSurfaces = _makeLightSurfaces(surfaceHue, lightSat);
  final darkSurfaces = _makeDarkSurfaces(secondaryHue, darkSat);

  final h1 = hexToHsl(primaryHex).h;
  final h2 = hexToHsl(secondaryHex).h;
  final fallbackExtras = [
    hslToHex(normalizeHue(h2 + 32), 62, 56),
    hslToHex(normalizeHue(h1 + 210), 58, 56),
    hslToHex(normalizeHue(h1 - 28), 64, 56),
    hslToHex(normalizeHue(h2 - 36), 56, 56),
  ];

  final lightPrimary = _buildLightRamp(primaryHex, lightSurfaces.base);
  final lightSecondary = _buildLightRamp(secondaryHex, lightSurfaces.base);
  final darkPrimary = _buildDarkRamp(primaryHex, darkSurfaces.base);
  final darkSecondary = _buildDarkRamp(secondaryHex, darkSurfaces.base);

  final chosenExtras = (extras ?? fallbackExtras).take(4).toList();
  final lightCharts = [lightPrimary.base, lightSecondary.base, ...chosenExtras];
  final darkCharts = [
    darkPrimary.base,
    darkSecondary.base,
    ...chosenExtras.map((hex) {
      final hsl = hexToHsl(hex);
      return hslToHex(
        hsl.h,
        clampDouble(hsl.s, 52, 86),
        clampDouble(hsl.l + 10, 62, 74),
      );
    }),
  ];

  return (
    light: PaletteThemeMode(
      primary: lightPrimary,
      secondary: lightSecondary,
      chartPalette: lightCharts,
      surfaces: lightSurfaces,
    ),
    dark: PaletteThemeMode(
      primary: darkPrimary,
      secondary: darkSecondary,
      chartPalette: darkCharts,
      surfaces: darkSurfaces,
    ),
  );
}

const Map<MonetHarmonyMode, List<List<int>>> _kHarmonyAnchors = {
  MonetHarmonyMode.counterpoint: [
    [0, 212],
    [28, 176],
    [52, 222],
    [136, 30],
    [176, 26],
    [216, 32],
    [262, 204],
    [306, 216],
    [340, 248],
  ],
  MonetHarmonyMode.botanical: [
    [0, 222],
    [28, 180],
    [52, 168],
    [140, 32],
    [178, 30],
    [214, 34],
    [262, 212],
    [328, 250],
  ],
  MonetHarmonyMode.prism: [
    [0, 206],
    [28, 182],
    [52, 214],
    [140, 198],
    [178, 28],
    [216, 264],
    [262, 206],
    [332, 218],
  ],
};

double _lerpAngle(double a, double b, double t) {
  final diff = ((((b - a) % 360) + 540) % 360) - 180;
  return normalizeHue(a + diff * t);
}

int pickHarmoniousSecondaryHue(
  double primaryHue, [
  MonetHarmonyMode mode = MonetHarmonyMode.counterpoint,
]) {
  final h = normalizeHue(primaryHue);
  final stops = _kHarmonyAnchors[mode]!;
  double picked = stops[0][1].toDouble();

  for (var i = 0; i < stops.length; i++) {
    final aH = stops[i][0].toDouble();
    final aTarget = stops[i][1].toDouble();
    final next = stops[(i + 1) % stops.length];
    final bH = i == stops.length - 1
        ? next[0].toDouble() + 360
        : next[0].toDouble();
    final cmpH = h < stops[0][0] ? h + 360 : h;
    if (cmpH >= aH && cmpH <= bH) {
      final span = math.max(1.0, bH - aH);
      picked = _lerpAngle(aTarget, next[1].toDouble(), (cmpH - aH) / span);
      break;
    }
  }

  if (picked >= 64 && picked <= 90) {
    picked = 38;
  } else if (picked > 90 && picked <= 116) {
    picked = 174;
  }

  final isRedOrPurple = h <= 22 || h >= 242;
  if (isRedOrPurple && picked >= 110 && picked <= 172) {
    picked = 212;
  }
  final isGreenBand = h >= 100 && h <= 168;
  if (isGreenBand && (picked <= 16 || picked >= 265)) {
    picked = 30;
  }

  final angularDist = (((((picked - h) % 360) + 540) % 360) - 180).abs();
  if (angularDist < 42) {
    picked = h >= 190 && h <= 280 ? 32 : 212;
  }

  return picked.round();
}

double _seedLForSecondary(double h) {
  final hue = normalizeHue(h);
  if (hue >= 134 && hue <= 198) return 45;
  if (hue >= 200 && hue <= 270) return 58;
  return 56;
}

MonetHarmonyMode resolveMonetHarmony(dynamic option) {
  if (option is MonetHarmonyMode) return option;
  if (option is String) {
    if (option == 'botanical') return MonetHarmonyMode.botanical;
    if (option == 'prism') return MonetHarmonyMode.prism;
  }
  if (option is num && option.isFinite) {
    if (option <= 135) return MonetHarmonyMode.botanical;
    if (option >= 155) return MonetHarmonyMode.prism;
  }
  return MonetHarmonyMode.counterpoint;
}

PaletteDefinition generateMonetPalette(
  String seedHex, [
  dynamic harmonyOrShift = MonetHarmonyMode.counterpoint,
]) {
  final cleanSeed = normalizeHex(seedHex);
  final harmonyMode = resolveMonetHarmony(harmonyOrShift);
  final seedHsl = hexToHsl(cleanSeed);

  final effectiveSat = seedHsl.s < 16 ? 76.0 : clampDouble(seedHsl.s, 58, 90);
  final primaryL = _targetLightAccentL(seedHsl.h, seedHsl.l);
  final primaryHex = hslToHex(seedHsl.h, effectiveSat, primaryL);

  final h2 = pickHarmoniousSecondaryHue(seedHsl.h, harmonyMode).toDouble();
  final secSat = clampDouble(effectiveSat * 0.72, 46, 72);
  final secL = _targetLightAccentL(h2, _seedLForSecondary(h2));
  final secondaryHex = hslToHex(h2, secSat, secL);
  final hueShift = (((h2 - seedHsl.h) % 360 + 360) % 360).round();

  final modes = _buildDualAccentMode(
    primaryHex,
    secondaryHex,
    seedHsl.h,
    h2,
    lightSat: 24,
    darkSat: 14,
  );

  final harmonyLabel = kMonetHarmonyOptions
      .firstWhere((m) => m.id == harmonyMode)
      .label;

  return PaletteDefinition(
    id: 'monet',
    name: '莫奈动态取色',
    subtitle: '$cleanSeed · $harmonyLabel（辅色 $secondaryHex）',
    group: PaletteGroup.monet,
    primaryHex: primaryHex,
    secondaryHex: secondaryHex,
    swatches: [
      primaryHex,
      secondaryHex,
      modes.light.surfaces.base,
      modes.dark.surfaces.base,
    ],
    hueShift: hueShift,
    harmonyMode: harmonyMode,
    light: modes.light,
    dark: modes.dark,
  );
}

PaletteDefinition _createPresetPalette(
  String id,
  String name,
  String subtitle,
  PaletteGroup group,
  String primaryHex,
  String secondaryHex, {
  List<String>? flagColors,
  List<String>? chartExtras,
  double? surfaceHue,
  double lightSat = 20,
  int? hueShift,
}) {
  final h1 = hexToHsl(primaryHex).h;
  final h2 = hexToHsl(secondaryHex).h;
  final modes = _buildDualAccentMode(
    primaryHex,
    secondaryHex,
    surfaceHue ?? h1,
    h2,
    extras: chartExtras,
    lightSat: lightSat,
    darkSat: 14,
  );

  return PaletteDefinition(
    id: id,
    name: name,
    subtitle: subtitle,
    group: group,
    primaryHex: primaryHex,
    secondaryHex: secondaryHex,
    swatches: flagColors ?? [primaryHex, secondaryHex],
    hueShift: hueShift ?? (((h2 - h1) % 360 + 360) % 360).round(),
    light: modes.light,
    dark: modes.dark,
  );
}

final List<PaletteDefinition> kStandardPalettes = [
  _createPresetPalette(
    'valance',
    '暖橙青碧（默认）',
    '晴橙 #F9841A × 矿青 #1FA8A0',
    PaletteGroup.standard,
    '#F9841A',
    '#1FA8A0',
    surfaceHue: 34,
    lightSat: 24,
  ),
  _createPresetPalette(
    'crimson',
    '绯樱靛蓝',
    '朱樱 #E35B69 × 晴靛 #3F7FC2',
    PaletteGroup.standard,
    '#E35B69',
    '#3F7FC2',
    surfaceHue: 18,
    lightSat: 16,
  ),
  _createPresetPalette(
    'cobalt',
    '晴空茶金',
    '晴蓝 #4282E8 × 柔茶 #CE9356',
    PaletteGroup.standard,
    '#4282E8',
    '#CE9356',
    surfaceHue: 212,
    lightSat: 20,
  ),
  _createPresetPalette(
    'forest',
    '松林暖杏',
    '雪松 #2F9C76 × 陶杏 #CF8B53',
    PaletteGroup.standard,
    '#2F9C76',
    '#CF8B53',
    surfaceHue: 152,
    lightSat: 18,
  ),
  _createPresetPalette(
    'violet',
    '鸢尾海蓝',
    '鸢尾 #826AE8 × 云蓝 #3B9AD9',
    PaletteGroup.standard,
    '#826AE8',
    '#3B9AD9',
    surfaceHue: 256,
    lightSat: 18,
  ),
  _createPresetPalette(
    'rose',
    '山茶丁香',
    '山茶 #E06388 × 雾紫 #7B72CF',
    PaletteGroup.standard,
    '#E06388',
    '#7B72CF',
    surfaceHue: 340,
    lightSat: 18,
  ),
];

final List<PaletteDefinition> kPridePalettes = [
  _createPresetPalette(
    'pride-rainbow',
    'Rainbow 彩虹',
    '亮虹炽橙 × 晴空海蓝',
    PaletteGroup.pride,
    '#F05044',
    '#3B82F6',
    flagColors: [
      '#FF453A',
      '#FF9F0A',
      '#FFD60A',
      '#30D158',
      '#3B82F6',
      '#9B5DE5',
    ],
    surfaceHue: 36,
    lightSat: 18,
    chartExtras: ['#F5A623', '#30B87B', '#9B5DE5', '#FF8533'],
  ),
  _createPresetPalette(
    'pride-trans',
    'Transgender 跨性别',
    '透亮晴蓝 × 柔润樱粉 × 极轻纸白',
    PaletteGroup.pride,
    '#46B3EB',
    '#F27C99',
    flagColors: ['#5BCEFA', '#F5A9B8', '#FDFCF9', '#F5A9B8', '#5BCEFA'],
    surfaceHue: 202,
    lightSat: 26,
    chartExtras: ['#68BFF0', '#F491AA', '#5A9BE0', '#D97290'],
  ),
  _createPresetPalette(
    'pride-lesbian',
    'Lesbian 日落',
    '暖阳杏橘 × 晚霞玫紫',
    PaletteGroup.pride,
    '#F06A3E',
    '#C45396',
    flagColors: [
      '#E5461E',
      '#F78442',
      '#FFA86A',
      '#FDFCF9',
      '#DC74B2',
      '#C45396',
      '#A8266E',
    ],
    surfaceHue: 20,
    lightSat: 20,
    chartExtras: ['#F78442', '#DC74B2', '#FFA86A', '#B53D80'],
  ),
  _createPresetPalette(
    'pride-bi',
    'Bisexual 双性恋',
    '洋红霓粉 × 星蓝靛青',
    PaletteGroup.pride,
    '#E8428E',
    '#4B74E6',
    flagColors: ['#E8308C', '#E8308C', '#A663CC', '#2F5FE0', '#2F5FE0'],
    surfaceHue: 315,
    lightSat: 18,
    chartExtras: ['#A663CC', '#5E85EB', '#C954A6', '#3CA2D8'],
  ),
  _createPresetPalette(
    'pride-pan',
    'Pansexual 泛性恋',
    '洋红桃粉 × 晴空湖蓝',
    PaletteGroup.pride,
    '#F04694',
    '#24A8EB',
    flagColors: ['#FF3D9A', '#FFD83B', '#2EC4FF'],
    surfaceHue: 206,
    lightSat: 20,
    chartExtras: ['#F2B81C', '#6A7BF0', '#2BBF8D', '#F26B44'],
  ),
  _createPresetPalette(
    'pride-nonbinary',
    'Non-Binary 非二元',
    '紫罗兰光 × 向日琥珀',
    PaletteGroup.pride,
    '#9B5DE5',
    '#E8A81E',
    flagColors: ['#FCEB46', '#FDFCF9', '#A864EB', '#34363D'],
    surfaceHue: 274,
    lightSat: 18,
    chartExtras: ['#7682A6', '#46B37C', '#CC68A6', '#697BF0'],
  ),
  _createPresetPalette(
    'pride-ace',
    'Asexual 无性恋',
    '暮兰紫晶 × 青石岩蓝',
    PaletteGroup.pride,
    '#9A52B8',
    '#527999',
    flagColors: ['#2C2F36', '#A8AEB8', '#FDFCF9', '#9A52B8'],
    surfaceHue: 280,
    lightSat: 14,
    chartExtras: ['#A668C2', '#6C8FA8', '#C46894', '#4EA19C'],
  ),
  _createPresetPalette(
    'pride-aro',
    'Aromantic 无浪漫',
    '春叶新绿 × 温润海青',
    PaletteGroup.pride,
    '#38B258',
    '#2C8BA2',
    flagColors: ['#44B84D', '#AEE079', '#FDFCF9', '#B3B8BD', '#2C2F36'],
    surfaceHue: 136,
    lightSat: 18,
    chartExtras: ['#7EC452', '#3CA6C4', '#7C8C88', '#D9A634'],
  ),
  _createPresetPalette(
    'pride-gay',
    'MLM 海洋青蓝',
    '海盐青碧 × 琉璃靛蓝',
    PaletteGroup.pride,
    '#1EB89A',
    '#5D66E6',
    flagColors: [
      '#16A888',
      '#38D6B4',
      '#A2F0CE',
      '#FDFCF9',
      '#84B8EA',
      '#6368E8',
      '#5034A6',
    ],
    surfaceHue: 174,
    lightSat: 22,
    chartExtras: ['#38D6B4', '#69A0EB', '#8064DC', '#3296D4'],
  ),
];

final List<PaletteDefinition> kAllPresetPalettes = [
  ...kStandardPalettes,
  ...kPridePalettes,
];

PaletteDefinition _withSecondaryStrategy(
  PaletteDefinition base,
  MonetHarmonyMode strategy,
) {
  final generated = generateMonetPalette(base.primaryHex, strategy);
  return PaletteDefinition(
    id: base.id,
    name: base.name,
    subtitle: base.subtitle,
    group: base.group,
    primaryHex: base.primaryHex,
    secondaryHex: generated.secondaryHex,
    swatches: base.swatches,
    hueShift: base.hueShift,
    harmonyMode: strategy,
    light: generated.light,
    dark: generated.dark,
  );
}

PaletteDefinition getPaletteById(
  String id, {
  String monetSeed = kDefaultPrimaryHex,
  dynamic monetHarmonyOrShift = MonetHarmonyMode.counterpoint,
}) {
  if (id == 'monet') {
    return generateMonetPalette(monetSeed, monetHarmonyOrShift);
  }
  final base = kAllPresetPalettes.firstWhere(
    (p) => p.id == id,
    orElse: () => kStandardPalettes.first,
  );
  // Counterpoint keeps each preset's curated secondary pairing. The other
  // two strategies regenerate the secondary ramp from the preset primary.
  if (monetHarmonyOrShift is MonetHarmonyMode &&
      monetHarmonyOrShift != MonetHarmonyMode.counterpoint) {
    return _withSecondaryStrategy(base, monetHarmonyOrShift);
  }
  return base;
}

Map<String, String>? resolvePaletteTokens(
  String paletteId,
  String resolvedTheme,
  String accentScheme, {
  String monetSeed = kDefaultPrimaryHex,
  dynamic monetHarmonyOrShift = MonetHarmonyMode.counterpoint,
}) {
  if (paletteId == 'valance') return null;
  final palette = getPaletteById(
    paletteId,
    monetSeed: monetSeed,
    monetHarmonyOrShift: monetHarmonyOrShift,
  );
  final mode = resolvedTheme == 'dark' ? palette.dark : palette.light;
  final primary = accentScheme == 'swapped' ? mode.secondary : mode.primary;
  final secondary = accentScheme == 'swapped' ? mode.primary : mode.secondary;

  return {
    '--bg-base': mode.surfaces.base,
    '--bg-editor': mode.surfaces.editor,
    '--bg-surface': mode.surfaces.surface,
    '--bg-activity': mode.surfaces.activity,
    '--bg-titlebar': mode.surfaces.titlebar,
    '--bg-sidebar': mode.surfaces.surface,
    '--bg-elevated': mode.surfaces.elevated,
    '--bg-chip': mode.surfaces.chip,
    '--bg-hover': mode.surfaces.hover,
    '--bg-statusbar': mode.surfaces.statusbar,
    '--divider-hairline': mode.surfaces.dividerHairline,
    '--divider-strong': mode.surfaces.dividerStrong,
    '--text-primary': mode.surfaces.textPrimary,
    '--text-secondary': mode.surfaces.textSecondary,
    '--text-muted': mode.surfaces.textMuted,
    '--text-prose': mode.surfaces.textProse,
    '--text-statusbar': mode.surfaces.textStatusbar,
    '--accent-primary': primary.base,
    '--accent-primary-hover': primary.hover,
    '--accent-primary-text': primary.text,
    '--accent-primary-soft': primary.soft,
    '--accent-primary-mid': primary.mid,
    '--accent-primary-ink': primary.ink,
    '--accent-secondary': secondary.base,
    '--accent-secondary-hover': secondary.hover,
    '--accent-secondary-text': secondary.text,
    '--accent-secondary-soft': secondary.soft,
    '--accent-secondary-mid': secondary.mid,
    '--accent-secondary-ink': secondary.ink,
    '--chart-series-1': primary.base,
    '--chart-series-2': secondary.base,
    '--chart-series-3': mode.chartPalette.length > 2
        ? mode.chartPalette[2]
        : primary.hover,
    '--chart-series-4': mode.chartPalette.length > 3
        ? mode.chartPalette[3]
        : secondary.hover,
    '--chart-series-5': mode.chartPalette.length > 4
        ? mode.chartPalette[4]
        : primary.text,
    '--chart-series-6': mode.chartPalette.length > 5
        ? mode.chartPalette[5]
        : secondary.text,
  };
}
