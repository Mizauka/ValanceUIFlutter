import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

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

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _theme,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Valance UI Demo',
          themeAnimationDuration: Duration.zero,
          theme: _theme.materialTheme,
          home: LayoutBuilder(
            builder: (context, constraints) {
              final scale = VlScaleMetrics.fromWidth(constraints.maxWidth);
              return VlScaleScope(
                scale: scale,
                child: VlThemeRippleHost(
                  controller: _theme,
                  child: _DemoShell(theme: _theme),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _DemoPageInfo {
  const _DemoPageInfo({
    required this.id,
    required this.title,
    required this.icon,
    required this.label,
  });

  final String id;
  final String title;
  final String icon;
  final String label;
}

const List<_DemoPageInfo> _pages = [
  _DemoPageInfo(
    id: 'overview',
    title: 'Overview',
    icon: 'home',
    label: 'Overview',
  ),
  _DemoPageInfo(
    id: 'forms',
    title: 'Forms & Controls',
    icon: 'sliders',
    label: 'Forms',
  ),
  _DemoPageInfo(
    id: 'data',
    title: 'Data Display',
    icon: 'table',
    label: 'Data',
  ),
  _DemoPageInfo(
    id: 'standards',
    title: 'Layout Standards',
    icon: 'layout',
    label: 'Standards',
  ),
  _DemoPageInfo(
    id: 'palette',
    title: 'Theme & Palette',
    icon: 'palette',
    label: 'Palette',
  ),
  _DemoPageInfo(
    id: 'overlays',
    title: 'Overlays',
    icon: 'layers',
    label: 'Overlays',
  ),
];

class _DemoShell extends StatefulWidget {
  const _DemoShell({required this.theme});

  final VlThemeController theme;

  @override
  State<_DemoShell> createState() => _DemoShellState();
}

class _DemoShellState extends State<_DemoShell> {
  int _page = 0;

  _DemoPageInfo get _pageInfo => _pages[_page];

  void _selectPage(String id) {
    final next = _pages.indexWhere((p) => p.id == id);
    if (next >= 0) setState(() => _page = next);
  }

  Widget _themeButton() {
    final dark = widget.theme.resolvedTheme == VlResolvedTheme.dark;
    return VlButton(
      variant: VlButtonVariant.ghost,
      size: VlButtonSize.sm,
      icon: dark ? 'sun' : 'moon',
      tooltip: dark ? 'Switch to light' : 'Switch to dark',
      onPressedWithOrigin: (origin) => widget.theme.setThemePreference(
        dark ? VlThemePreference.light : VlThemePreference.dark,
        origin: origin,
      ),
    );
  }

  Widget _pageStack() {
    return IndexedStack(
      index: _page,
      children: [
        _OverviewPage(theme: widget.theme),
        const _FormsPage(),
        const _DataPage(),
        const _StandardsPage(),
        _PalettePage(theme: widget.theme),
        const _OverlaysPage(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final desktop = MediaQuery.sizeOf(context).width >= 760;
    final items = [
      for (final page in _pages)
        VlActivityItem(
          id: page.id,
          icon: page.icon,
          label: page.label,
          title: page.title,
        ),
    ];

    return Scaffold(
      backgroundColor: t.bgBase,
      body: Column(
        children: [
          VlTitleBar(
            mode: desktop ? VlTitleBarMode.desktop : VlTitleBarMode.mobile,
            brandName: 'VALENCE UI',
            brandTag: '0.2.0',
            centerText: _pageInfo.title,
            showLeftToggle: false,
            showRightToggle: false,
            right: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _themeButton(),
            ),
          ),
          Expanded(
            child: desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VlActivityBar(
                        items: items,
                        activeId: _pageInfo.id,
                        expanded: true,
                        onSelect: (item) => _selectPage(item.id),
                      ),
                      Container(width: 1, color: t.dividerHairline),
                      Expanded(child: _pageStack()),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: _pageStack()),
                      SafeArea(
                        top: false,
                        minimum: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                        child: VlBottomDock(
                          activeId: _pageInfo.id,
                          items: [
                            for (final page in _pages)
                              VlDockItem(
                                id: page.id,
                                icon: page.icon,
                                label: page.label,
                              ),
                          ],
                          onSelect: _selectPage,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = context.vlScale;
    return VlScrollArea(
      padding: EdgeInsets.fromLTRB(
        scale.isPhone ? 16 : 28,
        18,
        scale.isPhone ? 16 : 28,
        scale.isPhone ? 120 : 40,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: child,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: VlSectionHeader(title: title),
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.theme});

  final VlThemeController theme;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final dark = theme.resolvedTheme == VlResolvedTheme.dark;

    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VlWorkspaceHeader(
            title: 'Valance UI',
            badge: '0.2.0',
            trailing: VlBadge(
              tone: VlTone.success,
              dot: true,
              child: Text(dark ? 'Dark' : 'Light'),
            ),
          ),
          const SizedBox(height: 10),
          VlAlert(
            tone: VlTone.info,
            title: 'Flat-geometric Material 3',
            icon: 'sparkles',
            child: const Text(
              'A zero-shadow, hairline-driven design system for desktop and mobile. '
              'The same primitives power the Valence workbench and this catalog.',
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StatCard(
                title: 'Components',
                value: '120+',
                subtitle: 'primitives, forms, navigation',
                icon: 'layers',
              ),
              _StatCard(
                title: 'Icons',
                value: '88',
                subtitle: 'hand-authored SVG paths',
                icon: 'sparkles',
                tone: VlTone.secondary,
              ),
              _StatCard(
                title: 'Shapes',
                value: '35',
                subtitle: 'M3 expressive morphs',
                icon: 'palette',
                tone: VlTone.success,
              ),
              _StatCard(
                title: 'Palettes',
                value: '15',
                subtitle: 'standard, Pride and seeds',
                icon: 'palette',
                tone: VlTone.warning,
              ),
            ],
          ),
          const _SectionTitle('Design tokens'),
          VlCard(
            title: 'Current palette',
            subtitle: theme.activePalette.name,
            child: Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                _Swatch(
                  label: 'Primary',
                  color: hexToColor(theme.activePalette.primaryHex),
                ),
                _Swatch(
                  label: 'Secondary',
                  color: hexToColor(theme.activePalette.secondaryHex),
                ),
                _Swatch(label: 'Surface', color: t.bgSurface),
                _Swatch(label: 'Activity', color: t.bgActivity),
                _Swatch(label: 'Hairline', color: t.dividerHairline),
                _Swatch(label: 'Ink', color: t.textPrimary),
              ],
            ),
          ),
          const _SectionTitle('Buttons'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              VlButton(
                variant: VlButtonVariant.primary,
                icon: 'plus',
                onPressed: () {},
                child: const Text('Primary'),
              ),
              VlButton(
                variant: VlButtonVariant.secondary,
                icon: 'sparkles',
                onPressed: () {},
                child: const Text('Secondary'),
              ),
              VlButton(
                variant: VlButtonVariant.outline,
                shape: VlButtonShape.pill,
                onPressed: () {},
                child: const Text('Outline'),
              ),
              VlButton(
                variant: VlButtonVariant.ghost,
                iconRight: 'chevron-right',
                onPressed: () {},
                child: const Text('Ghost'),
              ),
            ],
          ),
          const _SectionTitle('Motion'),
          VlCard(
            title: 'Ripple, spring and morph',
            subtitle: 'Every interactive surface settles with a spring.',
            child: Row(
              children: [
                VlIconButton(
                  icon: dark ? 'sun' : 'moon',
                  morphOnHover: true,
                  onPressedWithOrigin: (origin) => theme.setThemePreference(
                    dark ? VlThemePreference.light : VlThemePreference.dark,
                    origin: origin,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Toggle the theme to preview the circular reveal, or open '
                    'Palette to change the live token set.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.tone = VlTone.primary,
  });

  final String title;
  final String value;
  final String subtitle;
  final String icon;
  final VlTone tone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 236,
      child: VlStatTile(
        title: title,
        value: value,
        subtitle: subtitle,
        icon: icon,
        tone: tone,
        badge: 'CORE',
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return SizedBox(
      width: 94,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: t.dividerHairline),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: t.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

class _FormsPage extends StatefulWidget {
  const _FormsPage();

  @override
  State<_FormsPage> createState() => _FormsPageState();
}

class _FormsPageState extends State<_FormsPage> {
  String _name = '';
  String _compound = 'valerate';
  String _segment = 'compact';
  bool _notifications = true;
  double _progress = 62;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VlWorkspaceHeader(title: 'Forms & Controls', badge: 'INPUT'),
          const SizedBox(height: 14),
          VlCard(
            title: 'Text fields',
            subtitle: 'Labels, icons, validation and clear affordances.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlInput(
                  value: _name,
                  label: 'Display name',
                  placeholder: 'e.g. Estradiol valerate',
                  prefixIcon: 'user',
                  clearable: true,
                  onChanged: (value) => setState(() => _name = value),
                ),
                const SizedBox(height: 12),
                VlSelect<String>(
                  value: _compound,
                  label: 'Compound',
                  options: const [
                    VlSelectOption(
                      value: 'valerate',
                      label: 'Estradiol valerate',
                      description: 'IM · 5 day half-life',
                    ),
                    VlSelectOption(
                      value: 'enanthate',
                      label: 'Estradiol enanthate',
                      description: 'IM · 7 day half-life',
                    ),
                    VlSelectOption(
                      value: 'benzoate',
                      label: 'Estradiol benzoate',
                      description: 'IM · 2 day half-life',
                    ),
                  ],
                  onChanged: (value) => setState(() => _compound = value),
                ),
              ],
            ),
          ),
          const _SectionTitle('Selection'),
          VlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSegmentedControl<String>(
                  value: _segment,
                  fullWidth: true,
                  options: const [
                    VlSegmentOption(value: 'compact', label: 'Compact'),
                    VlSegmentOption(value: 'comfortable', label: 'Comfortable'),
                    VlSegmentOption(value: 'spacious', label: 'Spacious'),
                  ],
                  onChanged: (value) => setState(() => _segment = value),
                ),
                const SizedBox(height: 14),
                VlSwitch(
                  value: _notifications,
                  label: 'Reminders',
                  description: 'Local notifications for upcoming doses',
                  onChanged: (value) => setState(() => _notifications = value),
                ),
                const SizedBox(height: 16),
                VlProgress(
                  value: _progress,
                  label: 'Profile completeness',
                  showLabel: true,
                  tone: VlTone.secondary,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: VlButton(
                        variant: VlButtonVariant.outline,
                        onPressed: () => setState(() => _progress = 25),
                        child: const Text('Reset progress'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: VlButton(
                        variant: VlButtonVariant.primary,
                        icon: 'check',
                        onPressed: () => setState(() => _progress = 100),
                        child: const Text('Complete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const _SectionTitle('Buttons'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final size in VlButtonSize.values)
                VlButton(
                  size: size,
                  variant: VlButtonVariant.secondary,
                  onPressed: () {},
                  child: Text(size.name.toUpperCase()),
                ),
              VlButton(
                variant: VlButtonVariant.primary,
                shape: VlButtonShape.circle,
                icon: 'plus',
                onPressed: () {},
              ),
              VlButton(
                variant: VlButtonVariant.danger,
                icon: 'trash',
                onPressed: () {},
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DataPage extends StatelessWidget {
  const _DataPage();

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VlWorkspaceHeader(title: 'Data Display', badge: 'DATA'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              SizedBox(
                width: 236,
                child: VlStatTile(
                  title: 'Serum level',
                  value: '184 pg/mL',
                  subtitle: 'at 24 hours',
                  icon: 'curve',
                  badge: 'LIVE',
                ),
              ),
              SizedBox(
                width: 236,
                child: VlStatTile(
                  title: 'Adherence',
                  value: '96%',
                  subtitle: 'last 30 days',
                  tone: VlTone.success,
                  icon: 'check-circle',
                  badge: 'GOOD',
                ),
              ),
              SizedBox(
                width: 236,
                child: VlStatTile(
                  title: 'Next dose',
                  value: '2h 18m',
                  subtitle: 'Estradiol valerate',
                  tone: VlTone.warning,
                  icon: 'clock',
                  badge: 'SOON',
                ),
              ),
            ],
          ),
          const _SectionTitle('Table'),
          VlTable(
            compact: true,
            striped: true,
            columns: const [
              VlTableColumn(key: 'time', label: 'Time'),
              VlTableColumn(key: 'compound', label: 'Compound'),
              VlTableColumn(key: 'dose', label: 'Dose', align: TextAlign.right),
              VlTableColumn(key: 'status', label: 'Status'),
            ],
            rows: const [
              {
                'time': '08:00',
                'compound': 'Estradiol valerate',
                'dose': '4 mg',
                'status': 'Taken',
              },
              {
                'time': '20:00',
                'compound': 'Progesterone',
                'dose': '200 mg',
                'status': 'Scheduled',
              },
              {
                'time': 'Tomorrow',
                'compound': 'Estradiol valerate',
                'dose': '4 mg',
                'status': 'Upcoming',
              },
            ],
          ),
          const _SectionTitle('Timeline'),
          VlCard(
            child: VlTimeline(
              items: const [
                VlTimelineItem(
                  title: 'Dose logged',
                  time: '08:00',
                  subtitle: '4 mg estradiol valerate',
                  tone: VlTone.primary,
                ),
                VlTimelineItem(
                  title: 'Mood check-in',
                  time: '09:30',
                  subtitle: 'Calm · energy stable',
                  tone: VlTone.secondary,
                ),
                VlTimelineItem(
                  title: 'Next reminder',
                  time: '20:00',
                  subtitle: 'Progesterone 200 mg',
                  tone: VlTone.warning,
                ),
              ],
            ),
          ),
          const _SectionTitle('Feedback'),
          const VlAlert(
            tone: VlTone.success,
            title: 'All changes saved',
            child: Text('Your latest dose was written to the local timeline.'),
          ),
          const SizedBox(height: 10),
          const VlAlert(
            tone: VlTone.warning,
            title: 'Check your schedule',
            child: Text('Two doses are due within the next six hours.'),
          ),
        ],
      ),
    );
  }
}

class _StandardsPage extends StatelessWidget {
  const _StandardsPage();

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VlWorkspaceHeader(title: 'Layout Standards', badge: 'SHARED'),
          const SizedBox(height: 8),
          Text(
            'The flat header, section and timeline primitives below are now '
            'canonical Valance UI components and are shared with the app.',
            style: TextStyle(color: t.textSecondary, height: 1.55),
          ),
          const _SectionTitle('Panel chrome'),
          VlCard(
            padding: VlCardPadding.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlPanelHeader(
                  title: 'PanelHeader',
                  meta: '44 px',
                  badge: 'PANEL',
                  action: VlIconButton(
                    icon: 'more-horizontal',
                    size: VlIconButtonSize.sm,
                    onPressed: () {},
                  ),
                ),
                VlDivider(),
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Canonical panel title row with badge and meta.'),
                ),
              ],
            ),
          ),
          const _SectionTitle('Section primitives'),
          VlCard(
            padding: VlCardPadding.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: VlWorkspaceHeader(
                    title: 'WorkspaceViewHeader',
                    badge: 'NEW',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                  child: VlGroupSectionBar(title: 'GroupSectionBar', count: 6),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: VlSectionHeader(title: 'Section header', meta: 'meta'),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: VlSubHeader(title: 'Subsection header'),
                ),
                const VlSectionDivider(top: 0, bottom: 0),
                const VlContextBar(label: 'ContextBar', meta: 'right meta'),
              ],
            ),
          ),
          const _SectionTitle('Timeline standards'),
          VlCard(
            child: Column(
              children: [
                const VlTimelineDateRow(
                  date: '2026-12-01',
                  count: 2,
                  isFirst: true,
                  isLast: false,
                ),
                VlTimelineEntryRow(
                  timeText: '08:00',
                  dotColor: t.primary.base,
                  title: 'TimelineEntryRow',
                  subtitle: 'Shared row with time rail and trailing chevron',
                  badge: const VlBadge(child: Text('CORE')),
                  isLast: false,
                  onTap: () {},
                ),
                VlTimelineEntryRow(
                  timeText: '20:00',
                  dotColor: t.secondary.base,
                  title: 'Second entry',
                  subtitle: 'Last item closes the rail',
                  isLast: true,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PalettePage extends StatefulWidget {
  const _PalettePage({required this.theme});

  final VlThemeController theme;

  @override
  State<_PalettePage> createState() => _PalettePageState();
}

class _PalettePageState extends State<_PalettePage> {
  VlThemePreference _mode = VlThemePreference.light;
  bool _swapped = false;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VlWorkspaceHeader(title: 'Theme & Palette', badge: 'LIVE'),
          const _SectionTitle('Appearance'),
          VlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSegmentedControl<VlThemePreference>(
                  value: _mode,
                  fullWidth: true,
                  options: const [
                    VlSegmentOption(
                      value: VlThemePreference.system,
                      label: 'System',
                    ),
                    VlSegmentOption(
                      value: VlThemePreference.light,
                      label: 'Light',
                    ),
                    VlSegmentOption(
                      value: VlThemePreference.dark,
                      label: 'Dark',
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _mode = value);
                    widget.theme.setThemePreference(value);
                  },
                ),
                const SizedBox(height: 12),
                VlSwitch(
                  value: _swapped,
                  label: 'Swap primary / secondary accents',
                  onChanged: (value) {
                    setState(() => _swapped = value);
                    widget.theme.setAccentScheme(
                      value ? VlAccentScheme.swapped : VlAccentScheme.standard,
                    );
                  },
                ),
              ],
            ),
          ),
          const _SectionTitle('Palette presets'),
          VlCard(
            child: VlPalettePicker(
              themeController: widget.theme,
              locale: VlLocale.zhCN,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlaysPage extends StatelessWidget {
  const _OverlaysPage();

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VlWorkspaceHeader(title: 'Overlays', badge: 'LAYERS'),
          const SizedBox(height: 14),
          VlCard(
            title: 'Dialogs',
            subtitle:
                'Predictive back aware, keyboard safe and spring-dismissed.',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                VlButton(
                  variant: VlButtonVariant.primary,
                  icon: 'comment',
                  onPressed: () => _openDialog(context),
                  child: const Text('Open dialog'),
                ),
                VlButton(
                  variant: VlButtonVariant.outline,
                  icon: 'warning',
                  onPressed: () => _openDialog(context, danger: true),
                  child: const Text('Danger dialog'),
                ),
              ],
            ),
          ),
          const _SectionTitle('States'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 300,
                child: VlEmptyState(
                  compact: true,
                  title: 'No records yet',
                  description: 'Add your first dose to populate the timeline.',
                  ctaLabel: 'Add dose',
                  ctaIcon: 'plus',
                  onAction: () {},
                ),
              ),
              const SizedBox(
                width: 300,
                child: VlAlert(
                  tone: VlTone.info,
                  title: 'Predictive back',
                  child: Text(
                    'Drag from the screen edge to preview the dialog dismissal.',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openDialog(BuildContext context, {bool danger = false}) {
    showVlDialog<void>(
      context: context,
      title: danger ? 'Delete dose?' : 'Dose details',
      description: danger
          ? 'This action removes the local dose record from the timeline.'
          : 'A standard Valance dialog with the predictive-back host.',
      tone: danger ? VlDialogTone.danger : VlDialogTone.primary,
      builder: (_) => const Text(
        'Dialog content sits on the shared flat surface, with a crisp hairline '
        'and zero shadows. Files, charts and forms can be composed here.',
      ),
      footerBuilder: (dialogContext) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          VlButton(
            variant: VlButtonVariant.neutral,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 8),
          VlButton(
            variant: danger ? VlButtonVariant.danger : VlButtonVariant.primary,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(danger ? 'Delete' : 'Continue'),
          ),
        ],
      ),
    );
  }
}
