import 'package:flutter/foundation.dart';

import 'vl_locale_types.dart';
import 'vl_messages_data.dart';

export 'vl_locale_types.dart';
export 'vl_messages_data.dart';

VlLocale? normalizeValanceLocale(String? tag) {
  if (tag == null) return null;
  final lower = tag.trim().toLowerCase().replaceAll('_', '-');
  if (lower.isEmpty) return null;
  if (RegExp(r'^zh\b.*(tw|hk|mo|hant)').hasMatch(lower) ||
      lower == 'zh-tw' ||
      lower == 'zh-hk' ||
      lower == 'zh-mo') {
    return VlLocale.zhTW;
  }
  if (lower.startsWith('zh')) return VlLocale.zhCN;
  if (lower.startsWith('ja')) return VlLocale.ja;
  if (lower.startsWith('en')) return VlLocale.en;
  return null;
}

class VlLocaleController extends ChangeNotifier {
  VlLocaleController({
    VlLocalePreference defaultPreference = VlLocalePreference.system,
  }) : _preference = defaultPreference;

  VlLocalePreference _preference;
  VlLocale _systemLocale = detectSystemLocale();

  static VlLocale detectSystemLocale() {
    try {
      final locales = PlatformDispatcher.instance.locales;
      for (final loc in locales) {
        final matched = normalizeValanceLocale(loc.toLanguageTag());
        if (matched != null) return matched;
      }
      final fallback = PlatformDispatcher.instance.locale;
      return normalizeValanceLocale(fallback.toLanguageTag()) ?? VlLocale.zhCN;
    } catch (_) {
      return VlLocale.zhCN;
    }
  }

  VlLocalePreference get preference => _preference;

  VlLocale get locale => switch (_preference) {
    VlLocalePreference.zhCN => VlLocale.zhCN,
    VlLocalePreference.zhTW => VlLocale.zhTW,
    VlLocalePreference.en => VlLocale.en,
    VlLocalePreference.ja => VlLocale.ja,
    VlLocalePreference.system => _systemLocale,
  };

  VlMessages get messages => kVlMessages[locale]!;

  List<VlLocaleOption> get localeOptions {
    final names = messages.localeNames;
    return [
      VlLocaleOption(
        value: VlLocalePreference.system,
        label: names[VlLocalePreference.system]!,
        nativeLabel: names[VlLocalePreference.system]!,
        shortLabel: 'AUTO',
      ),
      const VlLocaleOption(
        value: VlLocalePreference.zhCN,
        label: '简体中文',
        nativeLabel: '简体中文',
        shortLabel: '简',
      ),
      const VlLocaleOption(
        value: VlLocalePreference.zhTW,
        label: '繁體中文',
        nativeLabel: '繁體中文',
        shortLabel: '繁',
      ),
      const VlLocaleOption(
        value: VlLocalePreference.en,
        label: 'English',
        nativeLabel: 'English',
        shortLabel: 'EN',
      ),
      const VlLocaleOption(
        value: VlLocalePreference.ja,
        label: '日本語',
        nativeLabel: '日本語',
        shortLabel: 'JP',
      ),
    ];
  }

  void setLocale(VlLocalePreference pref) {
    if (_preference == pref) return;
    _preference = pref;
    notifyListeners();
  }

  void refreshSystemLocale() {
    _systemLocale = detectSystemLocale();
    if (_preference == VlLocalePreference.system) {
      notifyListeners();
    }
  }

  VlLocale cycleLocale({bool includeSystem = false}) {
    final order = includeSystem
        ? const [
            VlLocalePreference.system,
            VlLocalePreference.zhCN,
            VlLocalePreference.zhTW,
            VlLocalePreference.en,
            VlLocalePreference.ja,
          ]
        : const [
            VlLocalePreference.zhCN,
            VlLocalePreference.zhTW,
            VlLocalePreference.en,
            VlLocalePreference.ja,
          ];
    final current = includeSystem
        ? _preference
        : switch (locale) {
            VlLocale.zhCN => VlLocalePreference.zhCN,
            VlLocale.zhTW => VlLocalePreference.zhTW,
            VlLocale.en => VlLocalePreference.en,
            VlLocale.ja => VlLocalePreference.ja,
          };
    final idx = order.indexOf(current);
    setLocale(order[(idx + 1) % order.length]);
    return locale;
  }
}
