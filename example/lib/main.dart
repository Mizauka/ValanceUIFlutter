import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

import 'demo_catalog.dart';
import 'views/controls_and_nav_views.dart';
import 'views/foundation_views.dart';
import 'views/layout_and_data_views.dart';

void main() {
  runApp(const ValanceDemoApp());
}

class ValanceDemoApp extends StatefulWidget {
  const ValanceDemoApp({super.key});

  @override
  State<ValanceDemoApp> createState() => _ValanceDemoAppState();
}

class _ValanceDemoAppState extends State<ValanceDemoApp> {
  final VlThemeController _theme = VlThemeController(
    defaultTheme: VlThemePreference.light,
  );
  final VlLocaleController _locale = VlLocaleController(
    defaultPreference: VlLocalePreference.zhCN,
  );
  final VlToastController _toast = VlToastController();

  @override
  void dispose() {
    _theme.dispose();
    _locale.dispose();
    _toast.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_theme, _locale]),
      builder: (context, _) {
        final zh = isZhLocale(_locale.locale);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: zh
              ? 'Valance UI · 扁平几何设计系统与组件库演示'
              : 'Valance UI · Flat Geometric Design System Showcase',
          themeAnimationDuration: Duration.zero,
          theme: _theme.materialTheme,
          scrollBehavior: const VlScrollBehavior(),
          home: LayoutBuilder(
            builder: (context, constraints) {
              final scale = VlScaleMetrics.fromWidth(constraints.maxWidth);
              return VlScaleScope(
                scale: scale,
                child: VlThemeRippleHost(
                  controller: _theme,
                  child: _ValanceDemoShell(
                    theme: _theme,
                    locale: _locale,
                    toast: _toast,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

enum _ActivitySection { catalog, search, settings }

class _ValanceDemoShell extends StatefulWidget {
  const _ValanceDemoShell({
    required this.theme,
    required this.locale,
    required this.toast,
  });

  final VlThemeController theme;
  final VlLocaleController locale;
  final VlToastController toast;

  @override
  State<_ValanceDemoShell> createState() => _ValanceDemoShellState();
}

class _ValanceDemoShellState extends State<_ValanceDemoShell> {
  _ActivitySection _activitySection = _ActivitySection.catalog;
  int _activityDir = 1;
  bool _leftVisible = true;
  bool _rightVisible = true;
  double _leftWidth = 278;
  double _rightWidth = 276;
  String _dualSide = 'left'; // 'left' | 'right' | 'none'
  double _dualRatio = 0.36;

  bool _mobileDrawerOpen = false;
  VlDockDetent _mobileDockDetent = VlDockDetent.docked;
  bool _demoBottomSheetOpen = false;
  bool _demoBottomSheetFull = false;
  String _sheetNote = '';

  final List<String> _openIds = ['overview', 'gestures', 'buttons'];
  String _activeId = 'overview';
  int _viewDir = 1;
  String _searchQuery = '';

  DemoSectionMeta get _activeSection => findDemoSection(_activeId);

  void _openSection(String id, {bool isPhone = false}) {
    final fromIdx = kDemoSections.indexWhere((s) => s.id == _activeId);
    final toIdx = kDemoSections.indexWhere((s) => s.id == id);
    setState(() {
      if (fromIdx != -1 && toIdx != -1 && fromIdx != toIdx) {
        _viewDir = toIdx > fromIdx ? 1 : -1;
      }
      if (!_openIds.contains(id)) {
        _openIds.add(id);
      }
      _activeId = id;
      if (isPhone) {
        _mobileDrawerOpen = false;
        _mobileDockDetent = VlDockDetent.docked;
      }
    });
  }

  void _closeTab(String id) {
    if (id == 'overview') return;
    final idx = _openIds.indexOf(id);
    if (idx < 0) return;
    setState(() {
      _openIds.removeAt(idx);
      if (_activeId == id) {
        _activeId = _openIds.isEmpty
            ? 'overview'
            : _openIds[idx.clamp(0, _openIds.length - 1)];
      }
    });
  }

  void _closeOtherTabs() {
    setState(() {
      _openIds
        ..clear()
        ..add('overview');
      if (_activeId != 'overview') {
        _openIds.add(_activeId);
      }
    });
  }

  void _toggleLeft({required bool isPhone, required bool isDual}) {
    setState(() {
      if (isPhone) {
        _mobileDrawerOpen = !_mobileDrawerOpen;
      } else if (isDual) {
        _dualSide = _dualSide == 'left' ? 'none' : 'left';
      } else {
        _leftVisible = !_leftVisible;
      }
    });
  }

  void _toggleRight({required bool isDual}) {
    setState(() {
      if (isDual) {
        _dualSide = _dualSide == 'right' ? 'none' : 'right';
      } else {
        _rightVisible = !_rightVisible;
      }
    });
  }

  void _onActivitySelect(
    VlActivityItem item, {
    required bool isPhone,
    required bool isDual,
  }) {
    if (item.id == 'inspector') {
      _toggleRight(isDual: isDual);
      return;
    }
    final next = _ActivitySection.values.firstWhere(
      (s) => s.name == item.id,
      orElse: () => _ActivitySection.catalog,
    );
    setState(() {
      if (next != _activitySection) {
        _activityDir = next.index >= _activitySection.index ? 1 : -1;
      }
      if (isPhone) {
        _activitySection = next;
        _mobileDrawerOpen = true;
      } else if (isDual) {
        if (_activitySection == next && _dualSide == 'left') {
          _dualSide = 'none';
        } else {
          _activitySection = next;
          _dualSide = 'left';
        }
      } else {
        if (_activitySection == next && _leftVisible) {
          _leftVisible = false;
        } else {
          _activitySection = next;
          _leftVisible = true;
        }
      }
    });
  }

  void _cycleLocale() {
    const order = [
      VlLocalePreference.zhCN,
      VlLocalePreference.zhTW,
      VlLocalePreference.en,
      VlLocalePreference.ja,
    ];
    final idx = order.indexOf(widget.locale.preference);
    final next = order[(idx + 1) % order.length];
    widget.locale.setLocale(next);
  }

  void _openCommandPalette(BuildContext context, {required bool isPhone}) {
    final loc = widget.locale.locale;
    showVlCommandPalette(
      context: context,
      items: [
        for (final sec in kDemoSections)
          VlCommandItem(
            id: sec.id,
            title: sec.title(loc),
            subtitle: '${sec.subtitle} · ${sec.summary(loc)}',
            icon: sec.icon,
            onTrigger: () => _openSection(sec.id, isPhone: isPhone),
          ),
      ],
    );
  }

  Widget _buildActiveView(
    BuildContext context,
    String id, {
    required bool isPhone,
  }) {
    final loc = widget.locale.locale;
    switch (id) {
      case 'overview':
        return DemoOverviewView(
          theme: widget.theme,
          locale: loc,
          onNavigate: (next) => _openSection(next, isPhone: isPhone),
        );
      case 'colors':
        return DemoColorsView(
          theme: widget.theme,
          locale: loc,
          toast: widget.toast,
        );
      case 'shapes':
        return DemoShapesView(locale: loc);
      case 'motion':
        return DemoTypographyMotionView(locale: loc);
      case 'icons':
        return DemoIconsView(locale: loc, toast: widget.toast);
      case 'buttons':
        return DemoButtonsView(locale: loc, toast: widget.toast);
      case 'forms':
        return DemoFormsView(locale: loc, toast: widget.toast);
      case 'navigation':
        return DemoNavigationView(locale: loc);
      case 'gestures':
        return DemoLayoutGesturesView(locale: loc, toast: widget.toast);
      case 'overlays':
        return DemoOverlaysFeedbackView(
          locale: loc,
          toast: widget.toast,
          onOpenCommandPalette: () =>
              _openCommandPalette(context, isPhone: isPhone),
          onOpenBottomSheet: () => setState(() => _demoBottomSheetOpen = true),
        );
      case 'data':
        return DemoDataDisplayView(locale: loc, toast: widget.toast);
      case 'standards':
        return DemoStandardsView(locale: loc);
      default:
        return DemoOverviewView(
          theme: widget.theme,
          locale: loc,
          onNavigate: (next) => _openSection(next, isPhone: isPhone),
        );
    }
  }

  Widget _buildLeftPanel(BuildContext context, {required bool isPhone}) {
    final t = context.vl;
    final loc = widget.locale.locale;
    final zh = isZhLocale(loc);

    Widget body;
    switch (_activitySection) {
      case _ActivitySection.catalog:
        final grouped = <String, List<DemoSectionMeta>>{};
        for (final sec in kDemoSections) {
          grouped.putIfAbsent(sec.group(loc), () => []).add(sec);
        }
        body = VlPanel(
          title: zh ? '组件与规范目录' : 'Component Catalog',
          headerActions: VlPillBadge(
            label: zh ? '${kDemoSections.length} 模块' : '${kDemoSections.length}',
            tone: VlTone.secondary,
          ),
          child: VlScrollArea(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in grouped.entries)
                  VlFolderSection(
                    label: entry.key,
                    count: entry.value.length,
                    defaultOpen: true,
                    showDivider: true,
                    child: Column(
                      children: [
                        for (final sec in entry.value)
                          VlTreeFileRow(
                            title: sec.title(loc),
                            icon: sec.icon,
                            active: sec.id == _activeId,
                            trailing: [
                              if (sec.badge(loc) != null)
                                VlPillBadge(
                                  label: sec.badge(loc)!,
                                  tone: sec.secondaryTone
                                      ? VlTone.secondary
                                      : VlTone.primary,
                                ),
                            ],
                            onTap: () => _openSection(sec.id, isPhone: isPhone),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      case _ActivitySection.search:
        final q = _searchQuery.trim().toLowerCase();
        final matches = q.isEmpty
            ? kDemoSections
            : kDemoSections.where((s) {
                return s.titleZh.toLowerCase().contains(q) ||
                    s.titleEn.toLowerCase().contains(q) ||
                    s.summaryZh.toLowerCase().contains(q) ||
                    s.summaryEn.toLowerCase().contains(q) ||
                    s.subtitle.toLowerCase().contains(q);
              }).toList();
        body = VlPanel(
          title: zh ? '搜索演示模块' : 'Search Modules',
          headerActions: const VlPillBadge(label: 'SEARCH', tone: VlTone.secondary),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlInput(
                  value: _searchQuery,
                  shape: VlInputShape.pill,
                  prefixIcon: 'search',
                  clearable: true,
                  placeholder: zh ? '筛选组件或主题…' : 'Filter modules…',
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: VlScrollArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in matches)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              onTap: () =>
                                  _openSection(item.id, isPhone: isPhone),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: item.id == _activeId
                                      ? t.primary.soft
                                      : t.bgElevated,
                                  border: Border(
                                    left: BorderSide(
                                      color: item.id == _activeId
                                          ? t.primary.base
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title(loc),
                                      style: TextStyle(
                                        color: t.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.summary(loc),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: t.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case _ActivitySection.settings:
        body = VlPanel(
          title: zh ? '外观与主题配置' : 'Appearance & Tokens',
          headerActions: const VlPillBadge(label: 'TOKENS', tone: VlTone.secondary),
          child: VlScrollArea(
            padding: const EdgeInsets.all(12),
            child: _buildAppearanceControls(context),
          ),
        );
    }

    return VlTransitionSwitcher(
      activeKey: _activitySection.name,
      preset: VlTransitionPreset.slideFadeV,
      direction: _activityDir,
      child: body,
    );
  }

  Widget _buildAppearanceControls(BuildContext context) {
    final loc = widget.locale.locale;
    final zh = isZhLocale(loc);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VlFieldLabel(zh ? '界面语言' : 'Language'),
        VlSegmentedControl<VlLocalePreference>(
          value: widget.locale.preference,
          variant: VlSegmentVariant.morphGrid,
          columns: 2,
          options: const [
            VlSegmentOption(value: VlLocalePreference.zhCN, label: '简体中文'),
            VlSegmentOption(value: VlLocalePreference.zhTW, label: '繁體中文'),
            VlSegmentOption(value: VlLocalePreference.en, label: 'English'),
            VlSegmentOption(value: VlLocalePreference.ja, label: '日本語'),
          ],
          onChanged: widget.locale.setLocale,
        ),
        const SizedBox(height: 12),
        VlFieldLabel(zh ? '外观模式' : 'Theme Mode'),
        VlSegmentedControl<VlThemePreference>(
          value: widget.theme.themePreference,
          variant: VlSegmentVariant.morphGrid,
          columns: 3,
          options: [
            VlSegmentOption(
              value: VlThemePreference.system,
              label: zh ? '系统' : 'System',
            ),
            VlSegmentOption(
              value: VlThemePreference.light,
              label: zh ? '亮色' : 'Light',
            ),
            VlSegmentOption(
              value: VlThemePreference.dark,
              label: zh ? '暗色' : 'Dark',
            ),
          ],
          onSelectWithOrigin: (pref, origin) =>
              widget.theme.setThemePreference(pref, origin: origin),
          onChanged: (_) {},
        ),
        const SizedBox(height: 12),
        VlFieldLabel(zh ? '主辅色对调' : 'Accent Pairing'),
        VlSegmentedControl<VlAccentScheme>(
          value: widget.theme.accentScheme,
          variant: VlSegmentVariant.morphGrid,
          columns: 2,
          options: [
            VlSegmentOption(
              value: VlAccentScheme.standard,
              label: zh ? '默认（橘 / 青）' : 'Standard',
            ),
            VlSegmentOption(
              value: VlAccentScheme.swapped,
              label: zh ? '对调（青 / 橘）' : 'Swapped',
            ),
          ],
          onSelectWithOrigin: (acc, origin) =>
              widget.theme.setAccentScheme(acc, origin: origin),
          onChanged: (_) {},
        ),
        const SizedBox(height: 12),
        VlFieldLabel(zh ? '配色方案与莫奈 / Pride' : 'Palette & Monet'),
        VlPalettePicker(
          themeController: widget.theme,
          locale: loc,
          compact: true,
        ),
      ],
    );
  }

  Widget _buildRightInspector(BuildContext context) {
    final t = context.vl;
    final loc = widget.locale.locale;
    final zh = isZhLocale(loc);
    final sec = _activeSection;

    Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(color: t.textMuted, fontSize: 11.5)),
          Flexible(
            child: Text(
              v,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: 11.5,
                fontFamily: 'Consolas',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    return VlPanel(
      title: zh ? '实时设计检查器' : 'Live Spec Inspector',
      headerActions: const VlPillBadge(label: 'LIVE SPEC', tone: VlTone.primary),
      child: VlScrollArea(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VlCard(
              title: zh ? '当前视图模块' : 'Current Module',
              accentSide: VlCardAccentSide.left,
              accentTone: VlTone.primary,
              surface: VlCardSurface.elevated,
              padding: VlCardPadding.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kv(zh ? '模块 ID' : 'Module ID', sec.id),
                  kv(zh ? '所属分组' : 'Group', sec.group(loc)),
                  const SizedBox(height: 6),
                  Text(
                    sec.summary(loc),
                    style: TextStyle(
                      color: t.textSecondary,
                      fontSize: 11.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            VlCard(
              title: zh ? '当前主题状态' : 'Live Theme State',
              accentSide: VlCardAccentSide.left,
              accentTone: VlTone.secondary,
              surface: VlCardSurface.elevated,
              padding: VlCardPadding.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kv(
                    zh ? '明暗模式' : 'Mode',
                    widget.theme.resolvedTheme.name,
                  ),
                  kv(
                    zh ? '配色方案' : 'Palette',
                    widget.theme.activePalette.name,
                  ),
                  kv(
                    zh ? '强调方案' : 'Accent',
                    widget.theme.accentScheme.name,
                  ),
                  kv(zh ? '当前语言' : 'Locale', loc.name),
                  kv(zh ? '已打开标签' : 'Open Tabs', '${_openIds.length}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            VlButton(
              variant: VlButtonVariant.primary,
              icon: 'gesture',
              block: true,
              onPressed: () => _openSection('gestures'),
              child: Text(
                zh ? '前往手势 & Dock 实验室' : 'Open Gestures & Dock Lab',
              ),
            ),
            const SizedBox(height: 8),
            VlButton(
              variant: VlButtonVariant.outline,
              icon: 'search',
              block: true,
              onPressed: () => _openCommandPalette(context, isPhone: false),
              child: Text(zh ? '命令搜索面板 (Ctrl+K)' : 'Command Palette (Ctrl+K)'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final loc = widget.locale.locale;
    final zh = isZhLocale(loc);
    final isMobile = scale.isPhone;
    final isDual = scale.isDual;
    final isDark = widget.theme.resolvedTheme == VlResolvedTheme.dark;

    final leftShown = isDual ? _dualSide == 'left' : _leftVisible;
    final rightShown = isDual ? _dualSide == 'right' : _rightVisible;

    final topActivity = [
      VlActivityItem(
        id: 'catalog',
        icon: 'files',
        label: zh ? '组件目录' : 'Catalog',
      ),
      VlActivityItem(
        id: 'search',
        icon: 'search',
        label: zh ? '搜索模块' : 'Search',
      ),
    ];
    final bottomActivity = [
      if (!isMobile)
        VlActivityItem(
          id: 'inspector',
          icon: 'sliders',
          label: zh ? '规范检查器' : 'Inspector',
          secondaryTone: true,
        ),
      VlActivityItem(
        id: 'settings',
        icon: 'settings',
        label: zh ? '外观设置' : 'Settings',
      ),
    ];

    final mobileDockItems = [
      VlDockItem(id: 'overview', label: zh ? '总览' : 'Overview', icon: 'compass'),
      VlDockItem(id: 'gestures', label: zh ? '手势' : 'Gestures', icon: 'gesture'),
      VlDockItem(id: 'buttons', label: zh ? '控件' : 'Controls', icon: 'plus'),
    ];
    final activeMobileDockId = mobileDockItems.any((e) => e.id == _activeId)
        ? _activeId
        : 'overview';

    final openTabs = [
      for (final id in _openIds)
        () {
          final s = findDemoSection(id);
          return VlTabItem(
            id: s.id,
            title: s.title(loc),
            subtitle: s.subtitle,
            icon: s.icon,
            secondaryTone: s.secondaryTone,
            pinned: s.id == 'overview',
          );
        }(),
    ];

    final titlebar = VlTitleBar(
      mode: isMobile
          ? VlTitleBarMode.mobile
          : isDual
          ? VlTitleBarMode.tablet
          : VlTitleBarMode.desktop,
      brandName: 'VALANCE UI',
      brandTag: isMobile ? null : 'COMPONENT SHOWCASE',
      centerText: isMobile
          ? _activeSection.title(loc)
          : '${_activeSection.subtitle} / ${_activeSection.title(loc)}',
      leftActive: isMobile ? _mobileDrawerOpen : leftShown,
      rightActive: isMobile
          ? _mobileDockDetent != VlDockDetent.docked
          : rightShown,
      onToggleLeft: () => _toggleLeft(isPhone: isMobile, isDual: isDual),
      onToggleRight: () {
        if (isMobile) {
          setState(
            () => _mobileDockDetent = _mobileDockDetent == VlDockDetent.docked
                ? VlDockDetent.half
                : VlDockDetent.docked,
          );
        } else {
          _toggleRight(isDual: isDual);
        }
      },
      right: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          VlIconButton(
            icon: 'globe',
            size: VlIconButtonSize.sm,
            morphOnHover: true,
            tooltip: zh ? '切换界面语言 (${loc.name})' : 'Cycle language',
            onPressed: _cycleLocale,
          ),
          const SizedBox(width: 4),
          VlIconButton(
            icon: isDark ? 'sun' : 'moon',
            size: VlIconButtonSize.sm,
            morphOnHover: true,
            tooltip: zh ? '切换明暗模式' : 'Toggle theme',
            onPressedWithOrigin: (origin) =>
                widget.theme.toggleTheme(origin: origin),
          ),
          if (!isMobile) ...[
            const SizedBox(width: 4),
            VlIconButton(
              icon: 'palette',
              size: VlIconButtonSize.sm,
              tone: widget.theme.accentScheme == VlAccentScheme.swapped
                  ? VlIconButtonTone.secondary
                  : VlIconButtonTone.primary,
              active: widget.theme.accentScheme == VlAccentScheme.swapped,
              tooltip: zh ? '对调主辅主题色' : 'Swap accent colors',
              onPressedWithOrigin: (origin) =>
                  widget.theme.toggleAccent(origin: origin),
            ),
            const SizedBox(width: 4),
            VlIconButton(
              icon: 'search',
              size: VlIconButtonSize.sm,
              morphOnHover: true,
              tooltip: 'Ctrl+K',
              onPressed: () => _openCommandPalette(context, isPhone: false),
            ),
          ],
          const SizedBox(width: 6),
        ],
      ),
    );

    final desktopCenter = Container(
      color: t.bgBase,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VlTabBar(
            tabs: openTabs,
            activeId: _activeId,
            onSelect: (id) => _openSection(id),
            onClose: _closeTab,
            actions: openTabs.length > 1
                ? VlButton(
                    size: VlButtonSize.xs,
                    shape: VlButtonShape.pill,
                    variant: VlButtonVariant.ghost,
                    onPressed: _closeOtherTabs,
                    child: Text(zh ? '清理标签' : 'Clean Tabs'),
                  )
                : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: t.bgSurface,
              border: Border(bottom: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: VlBreadcrumb(
                    items: [
                      'ValanceUI',
                      _activeSection.group(loc),
                      _activeSection.title(loc),
                    ],
                    onTap: (i) {
                      if (i == 0) _openSection('overview');
                    },
                  ),
                ),
                VlBadge(
                  tone: VlTone.secondary,
                  size: VlBadgeSize.xs,
                  child: Text(_activeSection.subtitle),
                ),
              ],
            ),
          ),
          Expanded(
            child: VlScrollArea(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 56),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1060),
                  child: VlTransitionSwitcher(
                    activeKey: _activeId,
                    preset: VlTransitionPreset.slideFadeV,
                    direction: _viewDir,
                    child: _buildActiveView(
                      context,
                      _activeId,
                      isPhone: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final mobileCenter = VlScrollArea(
      padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        VlDockSheet.dockedClearance(context, extraGap: 24),
      ),
      child: _buildActiveView(context, _activeId, isPhone: true),
    );

    final shell = Stack(
      fit: StackFit.expand,
      children: [
        VlWorkbenchShell(
          isMobile: isMobile,
          mobileDrawerOpen: _mobileDrawerOpen,
          mobileDrawerDisabled:
              _mobileDockDetent != VlDockDetent.docked || _demoBottomSheetOpen,
          onMobileDrawerChanged: (open) =>
              setState(() => _mobileDrawerOpen = open),
          dualMode: isDual,
          leftVisible: leftShown,
          rightVisible: rightShown,
          leftWidth: _leftWidth,
          rightWidth: _rightWidth,
          dualSideRatio: _dualRatio,
          onLeftWidthChanged: (w) => setState(() => _leftWidth = w),
          onRightWidthChanged: (w) => setState(() => _rightWidth = w),
          onDualSideRatioChanged: (r) => setState(() => _dualRatio = r),
          titlebar: titlebar,
          activity: isMobile
              ? null
              : VlActivityBar(
                  items: topActivity,
                  bottomItems: bottomActivity,
                  activeId: _activitySection.name,
                  activeVisible: leftShown,
                  onSelect: (it) =>
                      _onActivitySelect(it, isPhone: false, isDual: isDual),
                ),
          left: isMobile ? null : _buildLeftPanel(context, isPhone: false),
          center: isMobile ? mobileCenter : desktopCenter,
          right: isMobile ? null : _buildRightInspector(context),
          statusbar: isMobile
              ? null
              : VlStatusBar(
                  brand: 'VALANCE UI',
                  left: [
                    const VlBadge(
                      tone: VlTone.secondary,
                      size: VlBadgeSize.xs,
                      child: Text('v0.2.1'),
                    ),
                    Text(
                      zh
                          ? '${openTabs.length} 个标签页'
                          : '${openTabs.length} tabs',
                      style: TextStyle(color: t.textMuted, fontSize: 11),
                    ),
                  ],
                  right: [
                    VlBadge(
                      tone: VlTone.primary,
                      size: VlBadgeSize.xs,
                      child: Text(_activeSection.subtitle),
                    ),
                    Text(
                      '${widget.theme.activePalette.name} · ${isDark ? (zh ? '暗色' : 'Dark') : (zh ? '亮色' : 'Light')}',
                      style: TextStyle(color: t.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
          mobileDrawer: isMobile
              ? ColoredBox(
                  color: t.bgSurface,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VlActivityBar(
                        items: topActivity,
                        bottomItems: bottomActivity,
                        activeId: _activitySection.name,
                        mobile: true,
                        onSelect: (it) => _onActivitySelect(
                          it,
                          isPhone: true,
                          isDual: false,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: MediaQuery.paddingOf(context).top,
                          ),
                          child: _buildLeftPanel(context, isPhone: true),
                        ),
                      ),
                    ],
                  ),
                )
              : null,
          mobileDock: isMobile
              ? VlDockSheet(
                  detent: _mobileDockDetent,
                  onDetentChanged: (d) =>
                      setState(() => _mobileDockDetent = d),
                  title: _activeSection.title(loc),
                  badge: widget.theme.activePalette.name,
                  actionIcon: 'compass',
                  navBar: VlBottomDock(
                    activeId: activeMobileDockId,
                    items: mobileDockItems,
                    onSelect: (id) => _openSection(id, isPhone: true),
                  ),
                  child: VlScrollArea(
                    padding: const EdgeInsets.all(14),
                    child: _buildAppearanceControls(context),
                  ),
                )
              : null,
        ),
        VlSheet(
          open: _demoBottomSheetOpen,
          title: zh ? '移动端底部 Sheet 抽屉' : 'Bottom Sheet Drawer',
          expandable: true,
          full: _demoBottomSheetFull,
          onToggleDetent: () =>
              setState(() => _demoBottomSheetFull = !_demoBottomSheetFull),
          onClose: () => setState(() => _demoBottomSheetOpen = false),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  zh
                      ? '向下拖拽顶部手柄或点击关闭按钮即可收起此抽屉。'
                      : 'Drag the top handle down or tap close to dismiss.',
                  style: TextStyle(color: t.textSecondary),
                ),
                const SizedBox(height: 12),
                VlInput(
                  value: _sheetNote,
                  label: zh ? '快捷输入示例' : 'Quick note',
                  placeholder: zh ? '输入内容试试…' : 'Type something…',
                  clearable: true,
                  onChanged: (v) => setState(() => _sheetNote = v),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    VlButton(
                      variant: VlButtonVariant.neutral,
                      onPressed: () =>
                          setState(() => _demoBottomSheetOpen = false),
                      child: Text(zh ? '取消' : 'Cancel'),
                    ),
                    const SizedBox(width: 8),
                    VlButton(
                      variant: VlButtonVariant.primary,
                      icon: 'check',
                      onPressed: () {
                        setState(() => _demoBottomSheetOpen = false);
                        widget.toast.show(
                          zh ? 'Sheet 已保存' : 'Sheet saved',
                          tone: VlToastTone.success,
                        );
                      },
                      child: Text(zh ? '保存' : 'Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        VlToastOverlay(
          controller: widget.toast,
          bottomOffset: isMobile
              ? VlDockSheet.dockedClearance(context, extraGap: 10)
              : 38,
        ),
      ],
    );

    return Scaffold(
      backgroundColor: t.bgBase,
      resizeToAvoidBottomInset: false,
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
              _openCommandPalette(context, isPhone: isMobile),
          const SingleActivator(LogicalKeyboardKey.keyB, control: true): () =>
              _toggleLeft(isPhone: isMobile, isDual: isDual),
          const SingleActivator(
            LogicalKeyboardKey.keyB,
            control: true,
            shift: true,
          ): () => _toggleRight(isDual: isDual),
        },
        child: Focus(autofocus: true, child: shell),
      ),
    );
  }
}
