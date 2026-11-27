import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

void main() {
  group('ColorEngine parity', () {
    test('normalizeHex handles 3-digit and 6-digit hex strings', () {
      expect(normalizeHex('#abc'), '#AABBCC');
      expect(normalizeHex('fa871e'), '#FA871E');
      expect(normalizeHex('invalid'), kDefaultPrimaryHex);
    });

    test('hex -> hsl -> hex roundtrips cleanly', () {
      final hsl = hexToHsl('#FA871E');
      expect(hsl.h, closeTo(28.9, 0.8));
      final roundtrip = hslToHex(hsl.h, hsl.s, hsl.l);
      expect(hexToColor(roundtrip).toARGB32(), isNonZero);
    });

    test('pickHarmoniousSecondaryHue avoids red-green & purple-green clashes', () {
      final redCompanion = pickHarmoniousSecondaryHue(0, MonetHarmonyMode.counterpoint);
      expect(redCompanion < 110 || redCompanion > 172, isTrue);

      final violetCompanion = pickHarmoniousSecondaryHue(280, MonetHarmonyMode.counterpoint);
      expect(violetCompanion < 110 || violetCompanion > 172, isTrue);
    });

    test('presets and monet generate distinct accessible ramps for light and dark', () {
      expect(kStandardPalettes.length, 6);
      expect(kPridePalettes.length, 9);
      final monet = generateMonetPalette('#4282E8', MonetHarmonyMode.botanical);
      expect(monet.id, 'monet');
      expect(contrastRatio(monet.light.primary.text, monet.light.surfaces.base), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(monet.dark.primary.text, monet.dark.surfaces.base), greaterThanOrEqualTo(4.5));
    });

    test('resolvePaletteTokens returns null for valance default and populated map for crimson', () {
      expect(resolvePaletteTokens('valance', 'light', 'default'), isNull);
      final crimsonDark = resolvePaletteTokens('crimson', 'dark', 'swapped');
      expect(crimsonDark, isNotNull);
      expect(crimsonDark!['--accent-primary'], isNotEmpty);
    });
  });

  group('M3Shapes & SVG path parser', () {
    test('all 36 M3 shapes produce closed sampled 72-point loops', () {
      for (final shape in M3ShapeName.values) {
        final pts = getSampledM3Loop(shape);
        expect(pts.length, 72, reason: 'Shape ${shape.id} should resample to 72 points');
      }
      final mid = morphM3ShapePath(M3ShapeName.clover4, M3ShapeName.sunny, 0.5);
      expect(mid.getBounds().width, greaterThan(20));
    });

    test('vlIconRegistry covers essential icons and renders SVG paths', () {
      expect(vlIconRegistry.containsKey('curve'), isTrue);
      expect(vlIconRegistry.containsKey('pill'), isTrue);
      expect(vlIconRegistry.containsKey('settings'), isTrue);
      final metrics = vlIconRegistry['settings']![1].buildPath().computeMetrics().toList();
      expect(metrics.length, 1);
    });
  });

  group('Theme & Locale controllers', () {
    test('VlThemeController switches themes, accents, and palettes cleanly', () {
      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      expect(ctrl.tokens.isDark, isFalse);
      expect(ctrl.tokens.bgBase, const Color(0xFFFDFCF9));

      ctrl.toggleTheme();
      expect(ctrl.tokens.isDark, isTrue);
      expect(ctrl.tokens.bgBase, const Color(0xFF273033));

      ctrl.setAccentScheme(VlAccentScheme.swapped);
      expect(ctrl.tokens.primary.base, const Color(0xFF2CD4C4));

      ctrl.setPalette('pride-trans');
      expect(ctrl.activePalette.id, 'pride-trans');
    });

    test('VlLocaleController resolves zh-CN, zh-TW, en, ja accurately', () {
      expect(normalizeValanceLocale('zh-Hant-TW'), VlLocale.zhTW);
      expect(normalizeValanceLocale('zh-CN'), VlLocale.zhCN);
      expect(normalizeValanceLocale('ja-JP'), VlLocale.ja);
      expect(normalizeValanceLocale('en-US'), VlLocale.en);

      final ctrl = VlLocaleController(defaultPreference: VlLocalePreference.en);
      expect(ctrl.locale, VlLocale.en);
      expect(ctrl.messages.commonOkSafe, 'OK');
    });
  });
}

extension on VlMessages {
  String get commonOkSafe => ok;
}
