import 'package:flutter/foundation.dart';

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

const Map<VlLocale, VlMessages> kVlMessages = {
  VlLocale.zhCN: VlMessages(
    localeNames: {
      VlLocalePreference.system: '跟随系统',
      VlLocalePreference.zhCN: '简体中文',
      VlLocalePreference.zhTW: '繁體中文',
      VlLocalePreference.en: 'English',
      VlLocalePreference.ja: '日本語',
    },
    close: '关闭',
    clear: '清空',
    confirm: '确认',
    ok: '确定',
    cancel: '取消',
    done: '完成选择',
    now: '此刻',
    today: '今天',
    alertCloseLabel: '关闭提示',
    chartEmptyText: '暂无可视化时序数据',
    chartLegendTip: '滚轮缩放 · 拖拽平移 · 双击复原',
    timelineEmptyText: '暂无时间线记录',
    timelineAllGroup: '全部记录',
    prevYear: '上一年',
    prevMonth: '上一月',
    nextMonth: '下一月',
    nextYear: '下一年',
    weekdaysMon: ['一', '二', '三', '四', '五', '六', '日'],
    weekdaysSun: ['日', '一', '二', '三', '四', '五', '六'],
    months: [
      '1月',
      '2月',
      '3月',
      '4月',
      '5月',
      '6月',
      '7月',
      '8月',
      '9月',
      '10月',
      '11月',
      '12月',
    ],
    datePlaceholder: '选择日期 (YYYY-MM-DD)',
    dateTimePlaceholder: '选择日期与时间…',
    selectDateTitle: '选择日期',
    selectDateTimeTitle: '选择日期与时间',
    timePlaceholder: '选择时间…',
    selectTimeTitle: '选择时间',
    hourLabel: '时 (0–23)',
    minuteLabel: '分 (0–59)',
    switchToInput: '切换数字输入',
    switchToDial: '切换表盘拨动',
    fileDropTitle: '拖入文件到此处，或点击选择上传',
    fileDropSubtitle: '支持 JSON、Markdown、CSV 等本地文件导入',
    selectPlaceholder: '请选择…',
    searchPlaceholder: '搜索选项…',
    selectEmptyText: '无匹配选项',
    pullLabel: '下拉刷新数据',
    releaseLabel: '松开立即刷新',
    refreshingLabel: '正在同步刷新…',
    prevPage: '上一页',
    nextPage: '下一页',
    tabBarEmpty: '暂无打开的标签页',
    closeTabTitle: '关闭标签页',
    commandPlaceholder: '搜索页面、组件、章节或正则模式…',
    commandEmptyText: '未找到匹配的命令或页面结果',
    commandNavHint: '↑↓ 选择',
    commandSelectHint: 'Enter 跳转',
    commandCloseHint: 'Esc 关闭',
    expandPill: '展开',
    fullPill: '全屏',
    collapsePill: '收起',
    halfLabel: '半屏',
    fullLabel: '全高',
    standardTitle: '配色预设',
    standardMeta: '高明度微暖白底 + 矿物冷暖主辅',
    monetTitle: '莫奈取色',
    monetActive: '已启用',
    enableMonet: '启用',
    monetFollowSystem: '跟随系统强调色',
    pickSeedTitle: '选择种子颜色',
    seedLabel: '种子',
    primaryLabel: '主色',
    secondaryLabel: '和谐副色',
    surfaceLabel: '高明度底',
    harmonyLabel: '副色策略',
    prideTitle: 'Pride 配色',
    systemPaletteTitle: '系统配色',
    customPaletteTitle: '自定义配色',
    secondaryStrategyTitle: '副色策略',
    harmonies: {
      MonetHarmonyMode.counterpoint: (
        label: '冷暖矿石',
        hint: '以沉稳矿石冷暖副色衬托主色，彻底避开红绿/紫绿俗艳撞色',
      ),
      MonetHarmonyMode.botanical: (
        label: '茶木柔搭',
        hint: '温润低饱和陶杏、雾蓝、鼠尾草搭配，耐看舒缓',
      ),
      MonetHarmonyMode.prism: (label: '晴空邻阶', hint: '同一清澄象限的阶梯邻色对位，多曲线图表高度协调'),
    },
    palettes: {
      'monet': (name: '莫奈动态取色', subtitle: '动态种子协调方案'),
      'valance': (name: '暖橙青碧', subtitle: '晴橙 #F9841A × 矿青 #1FA8A0'),
      'crimson': (name: '绯樱靛蓝', subtitle: '朱樱 #E35B69 × 晴靛 #3F7FC2'),
      'cobalt': (name: '晴空茶金', subtitle: '晴蓝 #4282E8 × 柔茶 #CE9356'),
      'forest': (name: '松林暖杏', subtitle: '雪松 #2F9C76 × 陶杏 #CF8B53'),
      'violet': (name: '鸢尾海蓝', subtitle: '鸢尾 #826AE8 × 云蓝 #3B9AD9'),
      'rose': (name: '山茶丁香', subtitle: '山茶 #E06388 × 雾紫 #7B72CF'),
      'pride-rainbow': (name: 'Rainbow 彩虹', subtitle: '亮虹炽橙 × 晴空海蓝'),
      'pride-trans': (name: 'Transgender 跨性别', subtitle: '透亮晴蓝 × 柔润樱粉 × 极轻纸白'),
      'pride-lesbian': (name: 'Lesbian 日落', subtitle: '暖阳杏橘 × 晚霞玫紫'),
      'pride-bi': (name: 'Bisexual 双性恋', subtitle: '洋红霓粉 × 星蓝靛青'),
      'pride-pan': (name: 'Pansexual 泛性恋', subtitle: '洋红桃粉 × 晴空湖蓝'),
      'pride-nonbinary': (name: 'Non-Binary 非二元', subtitle: '紫罗兰光 × 向日琥珀'),
      'pride-ace': (name: 'Asexual 无性恋', subtitle: '暮兰紫晶 × 青石岩蓝'),
      'pride-aro': (name: 'Aromantic 无浪漫', subtitle: '春叶新绿 × 温润海青'),
      'pride-gay': (name: 'MLM 海洋青蓝', subtitle: '海盐青碧 × 琉璃靛蓝'),
    },
    iconGroups: {
      'navigation': '导航与布局',
      'files': '文档与视图',
      'actions': '操作与交互',
      'status': '状态与主题',
      'domain': '科学、设备与社交',
    },
    shapes: {
      'circle': '正圆',
      'square': 'M3 方圆',
      'slanted': '斜切方',
      'arch': '拱门',
      'semicircle': '半圆',
      'oval': '斜椭圆',
      'pill': '斜胶囊',
      'triangle': '三角',
      'arrow': '箭头三角',
      'fan': '折扇',
      'diamond': '菱形',
      'clamshell': '贝壳',
      'pentagon': '五边形',
      'gem': '宝石',
      'very-sunny': '八芒晴日',
      'sunny': '柔芒太阳',
      'cookie-4': '四瓣曲奇',
      'cookie-6': '六瓣曲奇',
      'cookie-7': '七瓣曲奇',
      'cookie-9': '九瓣曲奇',
      'cookie-12': '十二瓣曲奇',
      'clover-4': '四叶草',
      'clover-8': '八叶草',
      'burst': '星芒爆发',
      'soft-burst': '柔角星爆',
      'boom': '尖峰辐射',
      'soft-boom': '绒花辐射',
      'flower': '繁花',
      'puffy': '蓬松云朵',
      'puffy-diamond': '蓬松菱花',
      'ghost': '波浪幽灵',
      'pixel-circle': '像素圆',
      'pixel-triangle': '像素三角',
      'bun': '双层软包',
      'heart': '爱心',
      'rect': '标准直角',
    },
  ),
  VlLocale.zhTW: VlMessages(
    localeNames: {
      VlLocalePreference.system: '跟隨系統',
      VlLocalePreference.zhCN: '简体中文',
      VlLocalePreference.zhTW: '繁體中文',
      VlLocalePreference.en: 'English',
      VlLocalePreference.ja: '日本語',
    },
    close: '關閉',
    clear: '清空',
    confirm: '確認',
    ok: '確定',
    cancel: '取消',
    done: '完成選擇',
    now: '此刻',
    today: '今天',
    alertCloseLabel: '關閉提示',
    chartEmptyText: '暫無視覺化時序資料',
    chartLegendTip: '滾輪縮放 · 拖曳平移 · 雙擊還原',
    timelineEmptyText: '暫無時間軸記錄',
    timelineAllGroup: '全部記錄',
    prevYear: '上一年',
    prevMonth: '上一月',
    nextMonth: '下一月',
    nextYear: '下一年',
    weekdaysMon: ['一', '二', '三', '四', '五', '六', '日'],
    weekdaysSun: ['日', '一', '二', '三', '四', '五', '六'],
    months: [
      '1月',
      '2月',
      '3月',
      '4月',
      '5月',
      '6月',
      '7月',
      '8月',
      '9月',
      '10月',
      '11月',
      '12月',
    ],
    datePlaceholder: '選擇日期 (YYYY-MM-DD)',
    dateTimePlaceholder: '選擇日期與時間…',
    selectDateTitle: '選擇日期',
    selectDateTimeTitle: '選擇日期與時間',
    timePlaceholder: '選擇時間…',
    selectTimeTitle: '選擇時間',
    hourLabel: '時 (0–23)',
    minuteLabel: '分 (0–59)',
    switchToInput: '切換數字輸入',
    switchToDial: '切換錶盤撥動',
    fileDropTitle: '拖入檔案至此處，或點擊選擇上傳',
    fileDropSubtitle: '支援 JSON、Markdown、CSV 等本地檔案匯入',
    selectPlaceholder: '請選擇…',
    searchPlaceholder: '搜尋選項…',
    selectEmptyText: '無符合選項',
    pullLabel: '下拉重新整理資料',
    releaseLabel: '放開立即重新整理',
    refreshingLabel: '正在同步重新整理…',
    prevPage: '上一頁',
    nextPage: '下一頁',
    tabBarEmpty: '暫無開啟的分頁',
    closeTabTitle: '關閉分頁',
    commandPlaceholder: '搜尋頁面、元件、章節或正則表達式…',
    commandEmptyText: '找不到符合的指令或頁面結果',
    commandNavHint: '↑↓ 選擇',
    commandSelectHint: 'Enter 跳轉',
    commandCloseHint: 'Esc 關閉',
    expandPill: '展開',
    fullPill: '全螢幕',
    collapsePill: '收合',
    halfLabel: '半螢幕',
    fullLabel: '全高',
    standardTitle: '配色預設',
    standardMeta: '高明度微暖白底 + 礦物冷暖主輔',
    monetTitle: '莫內取色',
    monetActive: '已啟用',
    enableMonet: '啟用',
    monetFollowSystem: '跟隨系統強調色',
    pickSeedTitle: '選擇種子顏色',
    seedLabel: '種子',
    primaryLabel: '主色',
    secondaryLabel: '和諧副色',
    surfaceLabel: '高明度底',
    harmonyLabel: '副色策略',
    prideTitle: 'Pride 配色',
    systemPaletteTitle: '系統配色',
    customPaletteTitle: '自訂配色',
    secondaryStrategyTitle: '副色策略',
    harmonies: {
      MonetHarmonyMode.counterpoint: (
        label: '冷暖礦石',
        hint: '以沉穩礦石冷暖副色襯托主色，徹底避開紅綠/紫綠俗豔撞色',
      ),
      MonetHarmonyMode.botanical: (
        label: '茶木柔搭',
        hint: '溫潤低飽和陶杏、霧藍、鼠尾草搭配，耐看舒緩',
      ),
      MonetHarmonyMode.prism: (label: '晴空鄰階', hint: '同一清澄象限的階梯鄰色對位，多曲線圖表高度協調'),
    },
    palettes: {
      'monet': (name: '莫內動態取色', subtitle: '動態種子協調方案'),
      'valance': (name: '暖橙青碧', subtitle: '晴橙 #F9841A × 礦青 #1FA8A0'),
      'crimson': (name: '緋櫻靛藍', subtitle: '朱櫻 #E35B69 × 晴靛 #3F7FC2'),
      'cobalt': (name: '晴空茶金', subtitle: '晴藍 #4282E8 × 柔茶 #CE9356'),
      'forest': (name: '松林暖杏', subtitle: '雪松 #2F9C76 × 陶杏 #CF8B53'),
      'violet': (name: '鳶尾海藍', subtitle: '鳶尾 #826AE8 × 雲藍 #3B9AD9'),
      'rose': (name: '山茶丁香', subtitle: '山茶 #E06388 × 霧紫 #7B72CF'),
      'pride-rainbow': (name: 'Rainbow 彩虹', subtitle: '亮虹熾橙 × 晴空海藍'),
      'pride-trans': (name: 'Transgender 跨性別', subtitle: '透亮晴藍 × 柔潤櫻粉 × 極輕紙白'),
      'pride-lesbian': (name: 'Lesbian 日落', subtitle: '暖陽杏橘 × 晚霞玫紫'),
      'pride-bi': (name: 'Bisexual 雙性戀', subtitle: '洋紅霓粉 × 星藍靛青'),
      'pride-pan': (name: 'Pansexual 泛性戀', subtitle: '洋紅桃粉 × 晴空湖藍'),
      'pride-nonbinary': (name: 'Non-Binary 非二元', subtitle: '紫羅蘭光 × 向日琥珀'),
      'pride-ace': (name: 'Asexual 無性戀', subtitle: '暮蘭紫晶 × 青石岩藍'),
      'pride-aro': (name: 'Aromantic 無浪漫', subtitle: '春葉新綠 × 溫潤海青'),
      'pride-gay': (name: 'MLM 海洋青藍', subtitle: '海鹽青碧 × 琉璃靛藍'),
    },
    iconGroups: {
      'navigation': '導覽與版面',
      'files': '文件與檢視',
      'actions': '操作與互動',
      'status': '狀態與主題',
      'domain': '科學、裝置與社群',
    },
    shapes: {
      'circle': '正圓',
      'square': 'M3 方圓',
      'slanted': '斜切方',
      'arch': '拱門',
      'semicircle': '半圓',
      'oval': '斜橢圓',
      'pill': '斜膠囊',
      'triangle': '三角',
      'arrow': '箭頭三角',
      'fan': '折扇',
      'diamond': '菱形',
      'clamshell': '貝殼',
      'pentagon': '五邊形',
      'gem': '寶石',
      'very-sunny': '八芒晴日',
      'sunny': '柔芒太陽',
      'cookie-4': '四瓣曲奇',
      'cookie-6': '六瓣曲奇',
      'cookie-7': '七瓣曲奇',
      'cookie-9': '九瓣曲奇',
      'cookie-12': '十二瓣曲奇',
      'clover-4': '四葉草',
      'clover-8': '八葉草',
      'burst': '星芒爆發',
      'soft-burst': '柔角星爆',
      'boom': '尖峰輻射',
      'soft-boom': '絨花輻射',
      'flower': '繁花',
      'puffy': '蓬鬆雲朵',
      'puffy-diamond': '蓬鬆菱花',
      'ghost': '波浪幽靈',
      'pixel-circle': '像素圓',
      'pixel-triangle': '像素三角',
      'bun': '雙層軟包',
      'heart': '愛心',
      'rect': '標準直角',
    },
  ),
  VlLocale.en: VlMessages(
    localeNames: {
      VlLocalePreference.system: 'System',
      VlLocalePreference.zhCN: '简体中文',
      VlLocalePreference.zhTW: '繁體中文',
      VlLocalePreference.en: 'English',
      VlLocalePreference.ja: '日本語',
    },
    close: 'Close',
    clear: 'Clear',
    confirm: 'Confirm',
    ok: 'OK',
    cancel: 'Cancel',
    done: 'Done',
    now: 'Now',
    today: 'Today',
    alertCloseLabel: 'Dismiss alert',
    chartEmptyText: 'No time-series data yet',
    chartLegendTip: 'Wheel to zoom · Drag to pan · Double-click to reset',
    timelineEmptyText: 'No timeline records',
    timelineAllGroup: 'All Records',
    prevYear: 'Previous year',
    prevMonth: 'Previous month',
    nextMonth: 'Next month',
    nextYear: 'Next year',
    weekdaysMon: ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
    weekdaysSun: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'],
    months: [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ],
    datePlaceholder: 'Select date (YYYY-MM-DD)',
    dateTimePlaceholder: 'Select date & time…',
    selectDateTitle: 'Select Date',
    selectDateTimeTitle: 'Select Date & Time',
    timePlaceholder: 'Select time…',
    selectTimeTitle: 'Select Time',
    hourLabel: 'Hour (0–23)',
    minuteLabel: 'Min (0–59)',
    switchToInput: 'Switch to numeric input',
    switchToDial: 'Switch to analog dial',
    fileDropTitle: 'Drop files here, or click to upload',
    fileDropSubtitle: 'Supports JSON, Markdown, CSV and local files',
    selectPlaceholder: 'Select…',
    searchPlaceholder: 'Search options…',
    selectEmptyText: 'No matching options',
    pullLabel: 'Pull down to refresh',
    releaseLabel: 'Release to refresh',
    refreshingLabel: 'Refreshing…',
    prevPage: 'Prev',
    nextPage: 'Next',
    tabBarEmpty: 'No open tabs',
    closeTabTitle: 'Close tab',
    commandPlaceholder: 'Search views, components, or regex…',
    commandEmptyText: 'No matching commands or pages',
    commandNavHint: '↑↓ Select',
    commandSelectHint: 'Enter Open',
    commandCloseHint: 'Esc Close',
    expandPill: 'Expand',
    fullPill: 'Full',
    collapsePill: 'Close',
    halfLabel: 'Half',
    fullLabel: 'Full',
    standardTitle: 'Palette Presets',
    standardMeta: 'Warm rice-paper light base + mineral pairs',
    monetTitle: 'Monet Palette',
    monetActive: 'Active',
    enableMonet: 'Enable',
    monetFollowSystem: 'System Accent',
    pickSeedTitle: 'Pick seed color',
    seedLabel: 'Seed',
    primaryLabel: 'Primary',
    secondaryLabel: 'Harmony',
    surfaceLabel: 'Surface',
    harmonyLabel: 'Harmony',
    prideTitle: 'Pride Palettes',
    systemPaletteTitle: 'System color',
    customPaletteTitle: 'Custom color',
    secondaryStrategyTitle: 'Secondary strategy',
    harmonies: {
      MonetHarmonyMode.counterpoint: (
        label: 'Mineral',
        hint: 'Balanced cool/warm mineral complement avoiding harsh contrasts',
      ),
      MonetHarmonyMode.botanical: (
        label: 'Botanical',
        hint: 'Soft muted terracotta, mist blue, and sage tones',
      ),
      MonetHarmonyMode.prism: (
        label: 'Adjacent',
        hint: 'Harmonic adjacent quadrant hues for multi-series readability',
      ),
    },
    palettes: {
      'monet': (name: 'Monet Dynamic', subtitle: 'Seed-derived harmony'),
      'valance': (
        name: 'Amber & Teal',
        subtitle: 'Sun Amber #F9841A × Mineral Teal #1FA8A0',
      ),
      'crimson': (
        name: 'Crimson & Indigo',
        subtitle: 'Vermilion #E35B69 × Cobalt Indigo #3F7FC2',
      ),
      'cobalt': (
        name: 'Azure & Tea Gold',
        subtitle: 'Sky Azure #4282E8 × Tea Gold #CE9356',
      ),
      'forest': (
        name: 'Cedar & Apricot',
        subtitle: 'Pine #2F9C76 × Warm Apricot #CF8B53',
      ),
      'violet': (
        name: 'Iris & Cerulean',
        subtitle: 'Iris #826AE8 × Cloud Blue #3B9AD9',
      ),
      'rose': (
        name: 'Camellia & Lilac',
        subtitle: 'Camellia #E06388 × Mist Violet #7B72CF',
      ),
      'pride-rainbow': (
        name: 'Rainbow',
        subtitle: 'Radiant Coral × Clear Azure',
      ),
      'pride-trans': (
        name: 'Transgender',
        subtitle: 'Translucent Sky × Soft Sakura × Warm Paper',
      ),
      'pride-lesbian': (
        name: 'Lesbian Sunset',
        subtitle: 'Warm Tangerine × Dusk Rose',
      ),
      'pride-bi': (name: 'Bisexual', subtitle: 'Neon Magenta × Indigo Azure'),
      'pride-pan': (name: 'Pansexual', subtitle: 'Bright Pink × Clear Cyan'),
      'pride-nonbinary': (
        name: 'Non-Binary',
        subtitle: 'Iris Violet × Sunflower Amber',
      ),
      'pride-ace': (
        name: 'Asexual',
        subtitle: 'Twilight Amethyst × Slate Blue',
      ),
      'pride-aro': (name: 'Aromantic', subtitle: 'Spring Leaf × Marine Teal'),
      'pride-gay': (
        name: 'MLM Ocean',
        subtitle: 'Sea Salt Teal × Lapis Indigo',
      ),
    },
    iconGroups: {
      'navigation': 'Navigation & Layout',
      'files': 'Docs & Views',
      'actions': 'Actions & Controls',
      'status': 'Status & Theme',
      'domain': 'Science, Devices & Social',
    },
    shapes: {
      'circle': 'Circle',
      'square': 'M3 Squircle',
      'slanted': 'Slanted',
      'arch': 'Arch',
      'semicircle': 'Semicircle',
      'oval': 'Oval',
      'pill': 'Tilted Pill',
      'triangle': 'Triangle',
      'arrow': 'Arrow',
      'fan': 'Fan',
      'diamond': 'Diamond',
      'clamshell': 'Clamshell',
      'pentagon': 'Pentagon',
      'gem': 'Gem',
      'very-sunny': 'Very Sunny',
      'sunny': 'Sunny',
      'cookie-4': '4-Sided Cookie',
      'cookie-6': '6-Sided Cookie',
      'cookie-7': '7-Sided Cookie',
      'cookie-9': '9-Sided Cookie',
      'cookie-12': '12-Sided Cookie',
      'clover-4': '4-Leaf Clover',
      'clover-8': '8-Leaf Clover',
      'burst': 'Burst',
      'soft-burst': 'Soft Burst',
      'boom': 'Boom',
      'soft-boom': 'Soft Boom',
      'flower': 'Flower',
      'puffy': 'Puffy Cloud',
      'puffy-diamond': 'Puffy Diamond',
      'ghost': 'Ghost',
      'pixel-circle': 'Pixel Circle',
      'pixel-triangle': 'Pixel Triangle',
      'bun': 'Bun',
      'heart': 'Heart',
      'rect': 'Canonical Rect',
    },
  ),
  VlLocale.ja: VlMessages(
    localeNames: {
      VlLocalePreference.system: 'システムに従う',
      VlLocalePreference.zhCN: '简体中文',
      VlLocalePreference.zhTW: '繁體中文',
      VlLocalePreference.en: 'English',
      VlLocalePreference.ja: '日本語',
    },
    close: '閉じる',
    clear: 'クリア',
    confirm: '確認',
    ok: '決定',
    cancel: 'キャンセル',
    done: '完了',
    now: '現在',
    today: '今日',
    alertCloseLabel: '通知を閉じる',
    chartEmptyText: '時系列データがありません',
    chartLegendTip: 'ホイールで拡大・ドラッグで移動・ダブルクリックでリセット',
    timelineEmptyText: 'タイムライン記録がありません',
    timelineAllGroup: 'すべて',
    prevYear: '前年',
    prevMonth: '前月',
    nextMonth: '翌月',
    nextYear: '翌年',
    weekdaysMon: ['月', '火', '水', '木', '金', '土', '日'],
    weekdaysSun: ['日', '月', '火', '水', '木', '金', '土'],
    months: [
      '1月',
      '2月',
      '3月',
      '4月',
      '5月',
      '6月',
      '7月',
      '8月',
      '9月',
      '10月',
      '11月',
      '12月',
    ],
    datePlaceholder: '日付を選択 (YYYY-MM-DD)',
    dateTimePlaceholder: '日時を選択…',
    selectDateTitle: '日付を選択',
    selectDateTimeTitle: '日時を選択',
    timePlaceholder: '時刻を選択…',
    selectTimeTitle: '時刻を選択',
    hourLabel: '時 (0–23)',
    minuteLabel: '分 (0–59)',
    switchToInput: '数値入力に切替',
    switchToDial: 'ダイヤル入力に切替',
    fileDropTitle: 'ここにファイルをドロップ、またはクリックしてアップロード',
    fileDropSubtitle: 'JSON・Markdown・CSV などのローカルファイルに対応',
    selectPlaceholder: '選択してください…',
    searchPlaceholder: '選択肢を検索…',
    selectEmptyText: '一致する項目がありません',
    pullLabel: '下に引いて更新',
    releaseLabel: '離してすぐ更新',
    refreshingLabel: '更新中…',
    prevPage: '前へ',
    nextPage: '次へ',
    tabBarEmpty: '開いているタブはありません',
    closeTabTitle: 'タブを閉じる',
    commandPlaceholder: 'ページ・コンポーネント・正規表現を検索…',
    commandEmptyText: '一致する結果が見つかりません',
    commandNavHint: '↑↓ 選択',
    commandSelectHint: 'Enter 移動',
    commandCloseHint: 'Esc 閉じる',
    expandPill: '展開',
    fullPill: '全画面',
    collapsePill: '閉じる',
    halfLabel: '半画面',
    fullLabel: '全高',
    standardTitle: '配色プリセット',
    standardMeta: '高明度ウォームペーパー＋ミネラル配色',
    monetTitle: 'モネ配色',
    monetActive: '有効',
    enableMonet: '有効化',
    monetFollowSystem: 'システムカラー',
    pickSeedTitle: 'シードカラーを選択',
    seedLabel: 'シード',
    primaryLabel: 'メイン',
    secondaryLabel: '補助色',
    surfaceLabel: '背景色',
    harmonyLabel: '調和ルール',
    prideTitle: 'Pride 配色',
    systemPaletteTitle: 'システム配色',
    customPaletteTitle: 'カスタム配色',
    secondaryStrategyTitle: 'サブカラー戦略',
    harmonies: {
      MonetHarmonyMode.counterpoint: (
        label: 'ミネラル',
        hint: '落ち着いた寒暖ミネラル補色でコントラストを整えます',
      ),
      MonetHarmonyMode.botanical: (
        label: 'ボタニカル',
        hint: '低彩度テラコッタ・ミストブルー・セージの柔らかな組み合わせ',
      ),
      MonetHarmonyMode.prism: (label: '隣接調和', hint: '同象限の隣接色相で複数系列チャートを見やすく構成'),
    },
    palettes: {
      'monet': (name: 'モネ動的配色', subtitle: 'シード連動ハーモニー'),
      'valance': (name: 'アンバー × ティール', subtitle: '晴橙 #F9841A × 鉱青 #1FA8A0'),
      'crimson': (name: '緋桜 × インディゴ', subtitle: '朱桜 #E35B69 × 晴藍 #3F7FC2'),
      'cobalt': (name: '晴空 × ティーゴールド', subtitle: '晴青 #4282E8 × 柔茶 #CE9356'),
      'forest': (name: '松林 × アプリコット', subtitle: '雪松 #2F9C76 × 陶杏 #CF8B53'),
      'violet': (name: 'アイリス × スカイブルー', subtitle: '鳶尾 #826AE8 × 雲青 #3B9AD9'),
      'rose': (name: 'カメリア × ライラック', subtitle: '山茶 #E06388 × 霧紫 #7B72CF'),
      'pride-rainbow': (name: 'Rainbow レインボー', subtitle: 'ブライトコーラル × スカイブルー'),
      'pride-trans': (
        name: 'Transgender トランスジェンダー',
        subtitle: 'クリアブルー × さくらピンク × 紙白',
      ),
      'pride-lesbian': (name: 'Lesbian サンセット', subtitle: 'アプリコット × ダスクローズ'),
      'pride-bi': (name: 'Bisexual バイセクシュアル', subtitle: 'ネオンマゼンタ × インディゴ'),
      'pride-pan': (name: 'Pansexual パンセクシュアル', subtitle: 'ブライトピンク × シアンブルー'),
      'pride-nonbinary': (
        name: 'Non-Binary ノンバイナリー',
        subtitle: 'バイオレット × サンフラワー',
      ),
      'pride-ace': (name: 'Asexual アセクシュアル', subtitle: 'アメジスト × スレートブルー'),
      'pride-aro': (name: 'Aromantic アロマンティック', subtitle: 'リーフグリーン × マリンティール'),
      'pride-gay': (name: 'MLM オーシャン', subtitle: 'シーティール × ラピスブルー'),
    },
    iconGroups: {
      'navigation': 'ナビゲーション・配置',
      'files': 'ドキュメント・表示',
      'actions': '操作・インタラクション',
      'status': 'ステータス・テーマ',
      'domain': '科学・デバイス・ソーシャル',
    },
    shapes: {
      'circle': '正円',
      'square': 'M3 スクワークル',
      'slanted': 'スラント',
      'arch': 'アーチ',
      'semicircle': '半円',
      'oval': '斜め楕円',
      'pill': '斜めピル',
      'triangle': '三角',
      'arrow': '矢印三角',
      'fan': '扇形',
      'diamond': 'ひし形',
      'clamshell': 'シェル',
      'pentagon': '五角形',
      'gem': 'ジェム',
      'very-sunny': '八芒サン',
      'sunny': 'ソフトサン',
      'cookie-4': '4弁クッキー',
      'cookie-6': '6弁クッキー',
      'cookie-7': '7弁クッキー',
      'cookie-9': '9弁クッキー',
      'cookie-12': '12弁クッキー',
      'clover-4': '四つ葉クローバー',
      'clover-8': '八つ葉クローバー',
      'burst': 'バースト',
      'soft-burst': 'ソフトバースト',
      'boom': 'ブーム',
      'soft-boom': 'ソフトブーム',
      'flower': 'フラワー',
      'puffy': 'クラウド',
      'puffy-diamond': 'フラワードット',
      'ghost': 'ゴースト',
      'pixel-circle': 'ピクセル円',
      'pixel-triangle': 'ピクセル三角',
      'bun': 'ダブルバン',
      'heart': 'ハート',
      'rect': '標準矩形',
    },
  ),
};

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
