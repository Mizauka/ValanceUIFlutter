import 'color_engine.dart';

enum VlLocale { zhCN, zhTW, en, ja }

enum VlLocalePreference { system, zhCN, zhTW, en, ja }

class VlLocaleOption {
  const VlLocaleOption({
    required this.value,
    required this.label,
    required this.nativeLabel,
    required this.shortLabel,
  });

  final VlLocalePreference value;
  final String label;
  final String nativeLabel;
  final String shortLabel;
}

class VlMessages {
  const VlMessages({
    required this.localeNames,
    required this.close,
    required this.clear,
    required this.confirm,
    required this.ok,
    required this.cancel,
    required this.done,
    required this.now,
    required this.today,
    required this.alertCloseLabel,
    required this.chartEmptyText,
    required this.chartLegendTip,
    required this.timelineEmptyText,
    required this.timelineAllGroup,
    required this.prevYear,
    required this.prevMonth,
    required this.nextMonth,
    required this.nextYear,
    required this.weekdaysMon,
    required this.weekdaysSun,
    required this.months,
    required this.datePlaceholder,
    required this.dateTimePlaceholder,
    required this.selectDateTitle,
    required this.selectDateTimeTitle,
    required this.timePlaceholder,
    required this.selectTimeTitle,
    required this.hourLabel,
    required this.minuteLabel,
    required this.switchToInput,
    required this.switchToDial,
    required this.fileDropTitle,
    required this.fileDropSubtitle,
    required this.selectPlaceholder,
    required this.searchPlaceholder,
    required this.selectEmptyText,
    required this.pullLabel,
    required this.releaseLabel,
    required this.refreshingLabel,
    required this.prevPage,
    required this.nextPage,
    required this.tabBarEmpty,
    required this.closeTabTitle,
    required this.commandPlaceholder,
    required this.commandEmptyText,
    required this.commandNavHint,
    required this.commandSelectHint,
    required this.commandCloseHint,
    required this.expandPill,
    required this.fullPill,
    required this.collapsePill,
    required this.halfLabel,
    required this.fullLabel,
    required this.standardTitle,
    required this.standardMeta,
    required this.monetTitle,
    required this.monetActive,
    required this.enableMonet,
    required this.monetFollowSystem,
    required this.pickSeedTitle,
    required this.seedLabel,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.surfaceLabel,
    required this.harmonyLabel,
    required this.prideTitle,
    required this.systemPaletteTitle,
    required this.customPaletteTitle,
    required this.secondaryStrategyTitle,
    required this.surfaceModeTitle,
    required this.harmonies,
    required this.palettes,
    required this.iconGroups,
    required this.shapes,
  });

  final Map<VlLocalePreference, String> localeNames;
  final String close;
  final String clear;
  final String confirm;
  final String ok;
  final String cancel;
  final String done;
  final String now;
  final String today;
  final String alertCloseLabel;
  final String chartEmptyText;
  final String chartLegendTip;
  final String timelineEmptyText;
  final String timelineAllGroup;
  final String prevYear;
  final String prevMonth;
  final String nextMonth;
  final String nextYear;
  final List<String> weekdaysMon;
  final List<String> weekdaysSun;
  final List<String> months;
  final String datePlaceholder;
  final String dateTimePlaceholder;
  final String selectDateTitle;
  final String selectDateTimeTitle;
  final String timePlaceholder;
  final String selectTimeTitle;
  final String hourLabel;
  final String minuteLabel;
  final String switchToInput;
  final String switchToDial;
  final String fileDropTitle;
  final String fileDropSubtitle;
  final String selectPlaceholder;
  final String searchPlaceholder;
  final String selectEmptyText;
  final String pullLabel;
  final String releaseLabel;
  final String refreshingLabel;
  final String prevPage;
  final String nextPage;
  final String tabBarEmpty;
  final String closeTabTitle;
  final String commandPlaceholder;
  final String commandEmptyText;
  final String commandNavHint;
  final String commandSelectHint;
  final String commandCloseHint;
  final String expandPill;
  final String fullPill;
  final String collapsePill;
  final String halfLabel;
  final String fullLabel;
  final String standardTitle;
  final String standardMeta;
  final String monetTitle;
  final String monetActive;
  final String enableMonet;
  final String monetFollowSystem;
  final String pickSeedTitle;
  final String seedLabel;
  final String primaryLabel;
  final String secondaryLabel;
  final String surfaceLabel;
  final String harmonyLabel;
  final String prideTitle;
  final String systemPaletteTitle;
  final String customPaletteTitle;
  final String secondaryStrategyTitle;
  final String surfaceModeTitle;
  final Map<MonetHarmonyMode, ({String label, String hint})> harmonies;
  final Map<String, ({String name, String subtitle})> palettes;
  final Map<String, String> iconGroups;
  final Map<String, String> shapes;

  String copiedColor(String val, String hex) => switch (months[0]) {
    'Jan' => 'Copied $val ($hex)',
    '1月' when close == '閉じる' => '$val ($hex) をコピーしました',
    '1月' when close == '關閉' => '已複製 $val ($hex)',
    _ => '已复制 $val ($hex)',
  };

  String formatYearMonth(int year, int month) {
    if (months[0] == 'Jan') return '${months[(month - 1).clamp(0, 11)]} $year';
    return '$year年 ${month.toString().padLeft(2, '0')}月';
  }
}

