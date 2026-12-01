import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

import '../demo_catalog.dart';

/// 1. OverviewView — Hero Banner, Stats, 3-Geometry Law, Prohibition Alert & Module Grid
class DemoOverviewView extends StatelessWidget {
  const DemoOverviewView({
    super.key,
    required this.theme,
    required this.locale,
    required this.onNavigate,
  });

  final VlThemeController theme;
  final VlLocale locale;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final zh = isZhLocale(locale);
    final isDark = theme.resolvedTheme == VlResolvedTheme.dark;
    final iconCount = getAllIconNames().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Banner
        Container(
          decoration: BoxDecoration(
            color: t.bgSurface,
            border: Border.all(color: t.dividerHairline),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: t.primary.base),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            VlBadge(
                              tone: VlTone.primary,
                              variant: VlBadgeVariant.solid,
                              child: Text('VALANCE UI'),
                            ),
                            VlBadge(
                              tone: VlTone.secondary,
                              child: Text('M3E FLAT'),
                            ),
                            VlBadge(
                              tone: VlTone.neutral,
                              child: Text('ZERO SHADOW'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Valance Flat Geometric Design System',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.isPhone ? 22 : 26,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          zh
                              ? '提炼并统一自 CatsOnPlains 阅读工作台 与 The Valence Project 的高表现力扁平几何组件库。坚持严格的三大几何法则、零投影色调层级与非线性物理手势交互。'
                              : 'A flat-geometric Material 3 Expressive design system distilled from CatsOnPlains and The Valence Project. Built on the Three-Geometry Law, tonal elevation without shadows, and spring-driven gestures.',
                          style: TextStyle(
                            color: t.textSecondary,
                            fontSize: scale.fontBase,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            VlButton(
                              variant: VlButtonVariant.primary,
                              iconRight: 'arrow-right',
                              onPressed: () => onNavigate('gestures'),
                              child: Text(
                                zh
                                    ? '体验手势抽屉与 Dock-to-Sheet'
                                    : 'Explore Gestures & Dock-to-Sheet',
                              ),
                            ),
                            VlButton(
                              variant: VlButtonVariant.secondary,
                              icon: 'palette',
                              onPressedWithOrigin: (origin) =>
                                  theme.toggleAccent(origin: origin),
                              child: Text(
                                zh
                                    ? '对调主题色 (${theme.accentScheme == VlAccentScheme.standard ? '主橘 / 辅青' : '主青 / 辅橘'})'
                                    : 'Swap Accent (${theme.accentScheme.name})',
                              ),
                            ),
                            VlButton(
                              variant: VlButtonVariant.outline,
                              icon: isDark ? 'sun' : 'moon',
                              onPressedWithOrigin: (origin) =>
                                  theme.toggleTheme(origin: origin),
                              child: Text(
                                zh
                                    ? '切换${isDark ? '亮色暖纸' : '暗色炭岩'}'
                                    : 'Switch to ${isDark ? 'Light Paper' : 'Dark Slate'}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Stats Grid
        DemoResponsiveGrid(
          minItemWidth: 200,
          gap: 10,
          children: [
            VlStatTile(
              title: zh ? '核心组件数量' : 'Core Components',
              value: '65+',
              subtitle: zh
                  ? '含图表、时间线、命令面板、自绘表盘/日历/工作台标准件'
                  : 'Charts, timelines, pickers, workbench & overlays',
              badge: 'FLUTTER',
              tone: VlTone.primary,
              icon: 'layers',
            ),
            VlStatTile(
              title: zh ? '内置几何图标' : 'Geometric Icons',
              value: '$iconCount',
              subtitle: zh
                  ? '16×16 统一视框 · 路径级缓存'
                  : '16×16 unified grid · cached SVG paths',
              badge: 'SVG',
              tone: VlTone.secondary,
              icon: 'grid',
            ),
            VlStatTile(
              title: zh ? '几何轮廓体系' : 'Geometry System',
              value: '3 + 35',
              subtitle: zh
                  ? '0px · 50% · 9999px + M3E 35 图形（禁用中圆角）'
                  : '0px · 50% · Pill + 35 M3E shapes',
              badge: 'STRICT',
              tone: VlTone.primary,
              icon: 'star',
            ),
            VlStatTile(
              title: zh ? '阴影与模糊' : 'Shadows & Blur',
              value: '0 px',
              subtitle: zh
                  ? '禁用一切 box-shadow / drop-shadow'
                  : 'Zero elevation shadows · pure tonal contrast',
              badge: 'FLAT',
              tone: VlTone.secondary,
              icon: 'sparkles',
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Three-Geometry Law Visual Proof
        VlCard(
          title: zh
              ? '三大严格几何法则（Three-Geometry Law）'
              : 'Three-Geometry Law',
          subtitle: zh
              ? '任何元素仅允许在这三种几何形态之间存在或进行非线性形变过渡'
              : 'Every surface exists exclusively in these three geometries or morphs cleanly between them.',
          accentSide: VlCardAccentSide.top,
          accentTone: VlTone.primary,
          child: DemoResponsiveGrid(
            minItemWidth: 220,
            gap: 12,
            children: [
              _GeoProofCard(
                title: zh ? '1. 纯直角矩形 · Pure Rect' : '1. Pure Rect',
                code: 'BorderRadius.zero',
                desc: zh
                    ? '用于页面画布、分割面板、卡片容器、工具栏、表格及按钮静态。'
                    : 'Used for canvases, split panes, cards, toolbars, tables, and resting buttons.',
                preview: Container(
                  width: 44,
                  height: 44,
                  color: t.primary.base,
                ),
              ),
              _GeoProofCard(
                title: zh ? '2. 纯正圆 · Pure Circle' : '2. Pure Circle',
                code: 'BoxShape.circle (W == H)',
                desc: zh
                    ? '用于活动栏激活态、图标按钮、关闭按钮、状态点、头像与空状态核心。'
                    : 'Used for active activity-rail icons, icon buttons, dots, and avatars.',
                preview: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: t.secondary.base,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              _GeoProofCard(
                title: zh ? '3. 纯胶囊 · Pure Pill' : '3. Pure Pill',
                code: 'StadiumBorder / radius = H / 2',
                desc: zh
                    ? '用于悬浮 Dock、分段滑动指示器、药丸徽章、搜索框及按钮悬停形变终态。'
                    : 'Used for floating docks, sliding segments, badges, search inputs & morph hover.',
                preview: Container(
                  width: 96,
                  height: 36,
                  decoration: BoxDecoration(
                    color: t.primary.base,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        VlAlert(
          tone: VlTone.warning,
          title: zh ? '设计禁令：零中等圆角 · 零阴影' : 'Design Prohibition: Zero Mid-Radius · Zero Shadow',
          child: Text(
            zh
                ? '严禁使用 4px / 8px / 12px 等中间圆角，严禁使用任何阴影。层级感完全通过 5 阶表面色阶梯 + 1px 结构细线 + 3~4px 强调条建立。'
                : 'Never use intermediate 4px–12px rounded rectangles or drop shadows. Depth is established exclusively through 5 surface tones, 1px hairlines, and 3–4px accent bars.',
          ),
        ),
        const SizedBox(height: 16),

        // Quick Module Directory
        DemoResponsiveGrid(
          minItemWidth: 230,
          gap: 10,
          children: [
            for (final sec in kDemoSections.skip(1))
              VlCard(
                title: sec.title(locale),
                accentSide: VlCardAccentSide.left,
                accentTone: sec.secondaryTone
                    ? VlTone.secondary
                    : VlTone.primary,
                interactive: true,
                padding: VlCardPadding.sm,
                onTap: () => onNavigate(sec.id),
                extra: VlBadge(
                  tone: sec.secondaryTone ? VlTone.secondary : VlTone.primary,
                  size: VlBadgeSize.xs,
                  child: Text(sec.subtitle),
                ),
                child: Text(
                  sec.summary(locale),
                  style: TextStyle(
                    color: t.textSecondary,
                    fontSize: scale.fontSm,
                    height: 1.5,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _GeoProofCard extends StatelessWidget {
  const _GeoProofCard({
    required this.title,
    required this.code,
    required this.desc,
    required this.preview,
  });

  final String title;
  final String code;
  final String desc;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 64,
            color: t.bgSurface,
            alignment: Alignment.center,
            child: preview,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: scale.fontMd,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            code,
            style: TextStyle(
              color: t.primary.text,
              fontSize: scale.fontXs,
              fontFamily: 'Consolas',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: scale.fontSm,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. ColorsView — Theme Ripple, Palette Picker & Live Swatch Grids
class DemoColorsView extends StatelessWidget {
  const DemoColorsView({
    super.key,
    required this.theme,
    required this.locale,
    required this.toast,
  });

  final VlThemeController theme;
  final VlLocale locale;
  final VlToastController toast;

  static String _toHex(Color c) {
    final argb = c.toARGB32() & 0xFFFFFF;
    return '#${argb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(locale);
    final isDark = theme.resolvedTheme == VlResolvedTheme.dark;

    void onCopy(String hex) => toast.show(
      zh ? '已复制色值 $hex' : 'Copied $hex',
      tone: VlToastTone.success,
    );

    final surfaceSwatches = [
      ('Activity Rail', '--bg-activity', t.bgActivity),
      ('Titlebar', '--bg-titlebar', t.bgTitlebar),
      ('Surface', '--bg-surface', t.bgSurface),
      ('Base / Canvas', '--bg-base', t.bgBase),
      ('Elevated', '--bg-elevated', t.bgElevated),
      ('Chip / Hover', '--bg-chip', t.bgChip),
    ];

    final accentSwatches = [
      ('Primary Base', '--accent-primary', t.primary.base),
      ('Primary Hover', '--accent-primary-hover', t.primary.hover),
      ('Primary Soft', '--accent-primary-soft', t.primary.soft),
      ('Primary Text', '--accent-primary-text', t.primary.text),
      ('Secondary Base', '--accent-secondary', t.secondary.base),
      ('Secondary Soft', '--accent-secondary-soft', t.secondary.soft),
      ('Secondary Text', '--accent-secondary-text', t.secondary.text),
    ];

    final inkSwatches = [
      ('Primary Ink', '--text-primary', t.textPrimary),
      ('Secondary Ink', '--text-secondary', t.textSecondary),
      ('Muted Ink', '--text-muted', t.textMuted),
      ('Hairline Divider', '--divider-hairline', t.dividerHairline),
      ('Strong Divider', '--divider-strong', t.dividerStrong),
      ('Sash Handle', '--sash-handle', t.sashHandle),
    ];

    final semanticSwatches = [
      ('Danger', '--accent-danger', t.danger.base),
      ('Danger Soft', '--accent-danger-soft', t.danger.soft),
      ('Success', '--accent-success', t.success.base),
      ('Success Soft', '--accent-success-soft', t.success.soft),
      ('Warning', '--accent-warning', t.warning.base),
      ('Info', '--accent-info', t.info.base),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VlCard(
          title: zh
              ? '主题模式与主辅色扩散波纹切换（Theme Ripple）'
              : 'Theme Mode & Circular Ripple Reveal',
          subtitle:
              '${theme.activePalette.name} · ${isDark ? (zh ? '暗色' : 'Dark') : (zh ? '亮色' : 'Light')} ${_toHex(t.bgBase)}',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VlFieldLabel(zh ? '外观模式' : 'Appearance Mode'),
              VlSegmentedControl<VlThemePreference>(
                value: theme.themePreference,
                variant: VlSegmentVariant.morphGrid,
                columns: 3,
                options: [
                  VlSegmentOption(
                    value: VlThemePreference.system,
                    label: zh ? '跟随系统' : 'System',
                  ),
                  VlSegmentOption(
                    value: VlThemePreference.light,
                    label: zh ? '亮色米白' : 'Light',
                  ),
                  VlSegmentOption(
                    value: VlThemePreference.dark,
                    label: zh ? '暗色炭岩' : 'Dark',
                  ),
                ],
                onSelectWithOrigin: (pref, origin) =>
                    theme.setThemePreference(pref, origin: origin),
                onChanged: (_) {},
              ),
              const SizedBox(height: 12),
              VlFieldLabel(zh ? '主辅强调色方案（点击触发圆形波纹过渡）' : 'Accent Pairing'),
              VlSegmentedControl<VlAccentScheme>(
                value: theme.accentScheme,
                variant: VlSegmentVariant.morphGrid,
                columns: 2,
                options: [
                  VlSegmentOption(
                    value: VlAccentScheme.standard,
                    label: zh ? '默认（主橘 / 辅青）' : 'Standard',
                  ),
                  VlSegmentOption(
                    value: VlAccentScheme.swapped,
                    label: zh ? '对调（主青 / 辅橘）' : 'Swapped',
                  ),
                ],
                onSelectWithOrigin: (acc, origin) =>
                    theme.setAccentScheme(acc, origin: origin),
                onChanged: (_) {},
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  VlButton(
                    variant: VlButtonVariant.primary,
                    icon: isDark ? 'sun' : 'moon',
                    onPressedWithOrigin: (origin) =>
                        theme.toggleTheme(origin: origin),
                    child: Text(
                      zh ? '从此处点击扩散切换明暗' : 'Ripple Toggle Light/Dark',
                    ),
                  ),
                  VlButton(
                    variant: VlButtonVariant.secondary,
                    icon: 'palette',
                    onPressedWithOrigin: (origin) =>
                        theme.toggleAccent(origin: origin),
                    child: Text(
                      zh ? '从此处点击扩散对调主辅色' : 'Ripple Swap Accents',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        VlCard(
          title: zh
              ? '主题配色库：明亮 6 色 / 莫奈智能对位取色 / Pride 特殊配色'
              : 'Palette Library: Standard · Monet Counterpoint · Pride',
          subtitle: zh
              ? '所有浅色方案保持高明度近白底面（L* ≥ 90），莫奈引擎自动避开灰褐浊区'
              : 'All light palettes keep high-luminance paper bases with harmonious secondary accents.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.secondary,
          child: VlPalettePicker(themeController: theme, locale: locale),
        ),
        const SizedBox(height: 18),
        _SwatchGroup(
          title: zh
              ? '表面阶梯 · Surface Ladder（点击色卡复制色值）'
              : 'Surface Ladder (Tap to copy hex)',
          items: surfaceSwatches,
          onCopy: onCopy,
        ),
        const SizedBox(height: 16),
        _SwatchGroup(
          title: zh
              ? '主辅强调色阶 · Primary & Secondary Accents'
              : 'Primary & Secondary Accents',
          items: accentSwatches,
          onCopy: onCopy,
        ),
        const SizedBox(height: 16),
        _SwatchGroup(
          title: zh
              ? '文字墨水与分隔线 · Ink & Structural Hairlines'
              : 'Ink & Structural Hairlines',
          items: inkSwatches,
          onCopy: onCopy,
        ),
        const SizedBox(height: 16),
        _SwatchGroup(
          title: zh ? '语义色 · Semantic Palette' : 'Semantic Palette',
          items: semanticSwatches,
          onCopy: onCopy,
        ),
      ],
    );
  }
}

class _SwatchGroup extends StatelessWidget {
  const _SwatchGroup({
    required this.title,
    required this.items,
    required this.onCopy,
  });

  final String title;
  final List<(String, String, Color)> items;
  final void Function(String hex) onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: t.secondary.base, width: 4)),
          ),
          child: VlSectionHeader(title: title),
        ),
        const SizedBox(height: 10),
        DemoResponsiveGrid(
          minItemWidth: 168,
          gap: 10,
          children: [
            for (final (name, token, color) in items)
              VlColorSwatch(
                name: name,
                token: token,
                hex: DemoColorsView._toHex(color),
                onCopied: onCopy,
              ),
          ],
        ),
      ],
    );
  }
}

/// 3. ShapesView — All 35 M3 Expressive Shapes & 72-Vertex Morph Lab
class DemoShapesView extends StatefulWidget {
  const DemoShapesView({super.key, required this.locale});

  final VlLocale locale;

  @override
  State<DemoShapesView> createState() => _DemoShapesViewState();
}

class _DemoShapesViewState extends State<DemoShapesView> {
  String _category = 'all';
  VlTone _tone = VlTone.primary;
  VlShapeVariant _variant = VlShapeVariant.solid;
  M3ShapeName _selected = M3ShapeName.clover4;
  bool _morphActive = false;
  M3ShapeName _morphTo = M3ShapeName.flower;
  double _morphRatio = 35;
  bool _autoCycle = true;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final zh = isZhLocale(widget.locale);

    final allShapes = M3ShapeName.values
        .where((s) => s != M3ShapeName.rect)
        .toList();
    final filtered = _category == 'all'
        ? allShapes
        : allShapes.where((s) => s.category.name == _category).toList();
    final activeMeta = allShapes.firstWhere(
      (s) => s == _selected,
      orElse: () => allShapes.first,
    );

    return VlCard(
      title: zh
          ? 'Material 3 Expressive 35 种原生几何轮廓（VlShape）'
          : 'Material 3 Expressive 35 Native Shapes (VlShape)',
      subtitle: zh
          ? '严格避开中等圆角矩形（0px / 50% / 9999px + 35 种高表现力矢量图形）'
          : '0px / Circle / Pill + 35 expressive vector geometries with zero mid-radius rectangles.',
      accentSide: VlCardAccentSide.left,
      accentTone: VlTone.primary,
      extra: const VlBadge(
        tone: VlTone.secondary,
        size: VlBadgeSize.xs,
        child: Text('35 M3E SHAPES'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              VlSegmentedControl<String>(
                value: _category,
                size: VlSegmentSize.sm,
                surface: VlSegmentSurface.activity,
                options: [
                  VlSegmentOption(value: 'all', label: zh ? '全部 35 种' : 'All'),
                  VlSegmentOption(
                    value: 'basic',
                    label: zh ? '基础' : 'Basic',
                  ),
                  VlSegmentOption(
                    value: 'polygon',
                    label: zh ? '多边形' : 'Polygon',
                  ),
                  VlSegmentOption(
                    value: 'scalloped',
                    label: zh ? '太阳/曲奇' : 'Scalloped',
                  ),
                  VlSegmentOption(
                    value: 'organic',
                    label: zh ? '花草云朵' : 'Organic',
                  ),
                  VlSegmentOption(
                    value: 'expressive',
                    label: zh ? '高表现力' : 'Expressive',
                  ),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              VlSegmentedControl<VlShapeVariant>(
                value: _variant,
                size: VlSegmentSize.sm,
                options: [
                  VlSegmentOption(
                    value: VlShapeVariant.solid,
                    label: zh ? '实心' : 'Solid',
                  ),
                  VlSegmentOption(
                    value: VlShapeVariant.soft,
                    label: zh ? '浅色' : 'Soft',
                  ),
                  VlSegmentOption(
                    value: VlShapeVariant.outline,
                    label: zh ? '描边' : 'Outline',
                  ),
                ],
                onChanged: (v) => setState(() => _variant = v),
              ),
              VlSegmentedControl<VlTone>(
                value: _tone,
                size: VlSegmentSize.sm,
                options: [
                  VlSegmentOption(
                    value: VlTone.primary,
                    label: zh ? '主色' : 'Primary',
                  ),
                  VlSegmentOption(
                    value: VlTone.secondary,
                    label: zh ? '副色' : 'Secondary',
                  ),
                  VlSegmentOption(
                    value: VlTone.neutral,
                    label: zh ? '中性' : 'Neutral',
                  ),
                ],
                onChanged: (v) => setState(() => _tone = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Interactive Inspector
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.bgSurface,
              border: Border(
                top: BorderSide(color: t.dividerHairline),
                right: BorderSide(color: t.dividerHairline),
                bottom: BorderSide(color: t.dividerHairline),
                left: BorderSide(color: t.secondary.base, width: 4),
              ),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                VlShape(
                  shape: _selected,
                  hoverShape: M3ShapeName.sunny,
                  active: _morphActive,
                  activeShape: M3ShapeName.flower,
                  tone: _tone,
                  variant: _variant,
                  size: 88,
                  interactive: true,
                  onPressed: () => setState(() => _morphActive = !_morphActive),
                  child: const VlIcon('sparkles', size: 22),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${activeMeta.label} · ${activeMeta.zhLabel}',
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: scale.fontBase,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          VlBadge(
                            tone: VlTone.primary,
                            size: VlBadgeSize.xs,
                            child: Text(activeMeta.category.name),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        zh
                            ? '当前选中 ${activeMeta.id}。点击左侧图形触发形态变换（悬停变形为 sunny，激活态切换为 flower）。'
                            : 'Selected ${activeMeta.id}. Tap the shape to toggle morph state (hover → sunny, active → flower).',
                        style: TextStyle(
                          color: t.textSecondary,
                          fontSize: scale.fontSm,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VlAvatar(
                      name: 'VU',
                      size: VlAvatarSize.lg,
                      m3Shape: _selected,
                      tone: VlTone.primary,
                    ),
                    const SizedBox(width: 8),
                    const VlAvatar(
                      name: 'M3',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.cookie6,
                      tone: VlTone.secondary,
                    ),
                    const SizedBox(width: 8),
                    const VlAvatar(
                      name: 'EX',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.heart,
                      tone: VlTone.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Continuous 72-Vertex Morphing Lab
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.bgElevated,
              border: Border.all(color: t.dividerHairline),
            ),
            child: DemoTwoCol(
              breakpoint: 560,
              left: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  VlShape(
                    shape: _selected,
                    morphTo: _morphTo,
                    morphProgress: _morphRatio / 100.0,
                    tone: _tone,
                    variant: _variant,
                    size: 84,
                  ),
                  const SizedBox(width: 18),
                  VlShape(
                    shape: M3ShapeName.circle,
                    autoMorph: _autoCycle
                        ? const [
                            M3ShapeName.circle,
                            M3ShapeName.clover4,
                            M3ShapeName.sunny,
                            M3ShapeName.flower,
                            M3ShapeName.cookie9,
                            M3ShapeName.heart,
                            M3ShapeName.puffy,
                          ]
                        : null,
                    cycleInterval: const Duration(milliseconds: 950),
                    morphDuration: const Duration(milliseconds: 520),
                    tone: VlTone.secondary,
                    size: 84,
                    child: const VlIcon('refresh', size: 20),
                  ),
                ],
              ),
              right: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        zh
                            ? '实时 72 顶点等弧长形变引擎'
                            : '72-Vertex Arc-Length Morph Engine',
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      VlBadge(
                        tone: VlTone.secondary,
                        size: VlBadgeSize.xs,
                        child: Text('${_selected.name} → ${_morphTo.name}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  VlSlider(
                    value: _morphRatio,
                    min: 0,
                    max: 100,
                    label: zh ? '手动混合形变插值比例' : 'Morph interpolation',
                    unit: '%',
                    onChanged: (v) => setState(() => _morphRatio = v),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final target in const [
                        M3ShapeName.flower,
                        M3ShapeName.heart,
                        M3ShapeName.sunny,
                        M3ShapeName.burst,
                      ])
                        VlButton(
                          size: VlButtonSize.xs,
                          variant: _morphTo == target
                              ? VlButtonVariant.primary
                              : VlButtonVariant.outline,
                          shape: VlButtonShape.pill,
                          onPressed: () => setState(() => _morphTo = target),
                          child: Text(target.name),
                        ),
                      VlButton(
                        size: VlButtonSize.xs,
                        variant: VlButtonVariant.secondary,
                        shape: VlButtonShape.pill,
                        onPressed: () =>
                            setState(() => _autoCycle = !_autoCycle),
                        child: Text(
                          _autoCycle
                              ? (zh ? '暂停连续循环' : 'Pause Auto')
                              : (zh ? '开启连续循环' : 'Start Auto'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Complete 35-shape Grid
          DemoResponsiveGrid(
            minItemWidth: 104,
            gap: 8,
            children: [
              for (final item in filtered)
                InkWell(
                  onTap: () => setState(() => _selected = item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _selected == item ? t.secondary.soft : t.bgSurface,
                      border: Border.all(
                        color: _selected == item
                            ? t.secondary.base
                            : t.dividerHairline,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VlShape(
                          shape: item,
                          tone: _selected == item ? VlTone.secondary : _tone,
                          variant: _variant,
                          size: 46,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          item.zhLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 4. TypographyMotionView — Curve Racer, Square↔Circle/Pill Morph, Measure & Typography
class DemoTypographyMotionView extends StatefulWidget {
  const DemoTypographyMotionView({super.key, required this.locale});

  final VlLocale locale;

  @override
  State<DemoTypographyMotionView> createState() =>
      _DemoTypographyMotionViewState();
}

class _DemoTypographyMotionViewState extends State<DemoTypographyMotionView> {
  bool _raceGo = false;
  bool _circleActive = false;
  bool _pillActive = false;
  String _measure = 'standard';

  double get _measureWidth => switch (_measure) {
    'narrow' => 420,
    'wide' => 820,
    _ => 620,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final zh = isZhLocale(widget.locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Easing Curve Racer
        VlCard(
          title: zh ? '非线性缓动曲线赛跑实验室' : 'Easing Curve Racer Lab',
          subtitle: zh
              ? '对比 Valance 的三种核心时间函数（高初速减速 / 稳态落定 / 标准缓动）'
              : 'Compare Valance core curves side by side.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          extra: VlButton(
            variant: VlButtonVariant.primary,
            icon: 'play',
            size: VlButtonSize.sm,
            onPressed: () => setState(() => _raceGo = !_raceGo),
            child: Text(
              _raceGo
                  ? (zh ? '复位起点' : 'Reset')
                  : (zh ? '触发齐发' : 'Launch'),
            ),
          ),
          child: Column(
            children: [
              _CurveRaceRow(
                label: 'VlMotion.decel',
                spec: 'cubic-bezier(0.20, 0.60, 0.30, 1.0)',
                badge: zh ? '高初速减速' : 'Decel',
                color: t.primary.base,
                curve: VlMotion.decel,
                go: _raceGo,
              ),
              const SizedBox(height: 12),
              _CurveRaceRow(
                label: 'VlMotion.settle',
                spec: 'cubic-bezier(0.22, 1.0, 0.36, 1.0)',
                badge: zh ? '收起/落定减速' : 'Settle',
                color: t.secondary.base,
                curve: VlMotion.settle,
                go: _raceGo,
              ),
              const SizedBox(height: 12),
              _CurveRaceRow(
                label: 'VlMotion.standard',
                spec: 'cubic-bezier(0.40, 0.0, 0.20, 1.0)',
                badge: zh ? '标准加速减速' : 'Standard',
                color: t.textPrimary,
                curve: VlMotion.standard,
                go: _raceGo,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Geometric Morph Playground
        VlCard(
          title: zh
              ? '几何形变演练场（Square ↔ Circle & Square ↔ Pill）'
              : 'Geometric Morph Playground',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.secondary,
          child: DemoTwoCol(
            breakpoint: 540,
            left: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.bgElevated,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _circleActive = !_circleActive),
                    child: AnimatedContainer(
                      duration: VlMotion.morph,
                      curve: VlMotion.settle,
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _circleActive ? t.primary.base : t.bgChip,
                        borderRadius: BorderRadius.circular(
                          _circleActive ? 26 : 0,
                        ),
                      ),
                      child: Text(
                        _circleActive ? '26px' : '0px',
                        style: TextStyle(
                          color: _circleActive ? t.primary.ink : t.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Consolas',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          zh ? '方圆变形 · 活动栏 / 图标钮' : 'Square ↔ Circle',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          zh
                              ? '在 0px（纯方）与精确半高 26px（纯圆）之间连续插值，点击触发。'
                              : 'Continuous interpolation between 0px square and 26px circle. Tap to morph.',
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontXs,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            right: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.bgElevated,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _pillActive = !_pillActive),
                    child: AnimatedContainer(
                      duration: VlMotion.morph,
                      curve: VlMotion.settle,
                      width: 88,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _pillActive ? t.secondary.base : t.bgChip,
                        borderRadius: BorderRadius.circular(
                          _pillActive ? 19 : 0,
                        ),
                      ),
                      child: Text(
                        _pillActive ? '19px' : '0px',
                        style: TextStyle(
                          color: _pillActive ? t.secondary.ink : t.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Consolas',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          zh ? '方胶变形 · 主按钮 / 选项条' : 'Square ↔ Pill',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontSize: scale.fontMd,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          zh
                              ? '在 0px（直角）与精确半高 19px 之间平滑过渡，点击触发。'
                              : 'Smooth morph between 0px rect and 19px pill radius. Tap to morph.',
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: scale.fontXs,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Reading Measure Preview
        VlCard(
          title: zh ? '版心宽度切换与排版节奏' : 'Reading Measure & Prose Rhythm',
          subtitle: zh
              ? '按窄 / 标准 / 宽三种版心约束正文行宽，保持最佳阅读扫视距离'
              : 'Constrain prose column width across narrow, standard, and wide measures.',
          accentSide: VlCardAccentSide.top,
          accentTone: VlTone.primary,
          extra: VlSegmentedControl<String>(
            value: _measure,
            size: VlSegmentSize.sm,
            surface: VlSegmentSurface.activity,
            options: [
              VlSegmentOption(value: 'narrow', label: zh ? '窄 420px' : '420px'),
              VlSegmentOption(
                value: 'standard',
                label: zh ? '标准 620px' : '620px',
              ),
              VlSegmentOption(value: 'wide', label: zh ? '宽 820px' : '820px'),
            ],
            onChanged: (v) => setState(() => _measure = v),
          ),
          child: Center(
            child: AnimatedContainer(
              duration: VlMotion.settleDuration,
              curve: VlMotion.settle,
              constraints: BoxConstraints(maxWidth: _measureWidth),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: t.bgElevated,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Text(
                zh
                    ? 'Valance UI 的长文阅读画布在切换版心宽度时保持高对比排版与稳定行高，通过 1px 结构细线与温和纸面色阶取代传统卡片投影，适合科学数据说明与高密度工作台文档。'
                    : 'Valance UI keeps comfortable measure widths and crisp typographic hierarchy without heavy drop shadows, making dense technical documentation and scientific workbenches effortless to scan.',
                style: TextStyle(
                  color: t.textSecondary,
                  fontSize: scale.fontBase,
                  height: 1.7,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Responsive Typography Scale
        VlCard(
          title: zh ? '桌面端 / 平板 / 手机自适应字号阶梯' : 'Fluid Typography Scale',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TypoRow('scale.fontXs', scale.fontXs, zh ? '徽章、时间戳与辅助角标' : 'Badges, timestamps & captions'),
              _TypoRow('scale.fontSm', scale.fontSm, zh ? '次级元信息与表单标签' : 'Secondary metadata & labels'),
              _TypoRow('scale.fontMd', scale.fontMd, zh ? '按钮、输入框与面板标题' : 'Buttons, inputs & panel titles'),
              _TypoRow('scale.fontBase', scale.fontBase, zh ? '主列表与导航项' : 'Primary list & nav items'),
              _TypoRow('scale.fontLg', scale.fontLg, zh ? 'Sheet 与弹窗标题' : 'Sheet & dialog headings'),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurveRaceRow extends StatelessWidget {
  const _CurveRaceRow({
    required this.label,
    required this.spec,
    required this.badge,
    required this.color,
    required this.curve,
    required this.go,
  });

  final String label;
  final String spec;
  final String badge;
  final Color color;
  final Curve curve;
  final bool go;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: scale.fontSm,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              spec,
              style: TextStyle(
                color: t.textMuted,
                fontSize: scale.fontXs,
                fontFamily: 'Consolas',
              ),
            ),
            VlBadge(
              tone: VlTone.neutral,
              size: VlBadgeSize.xs,
              child: Text(badge),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 28,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: t.bgActivity,
            border: Border.all(color: t.dividerHairline),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 720),
            curve: curve,
            alignment: go ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 56,
              height: 18,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TypoRow extends StatelessWidget {
  const _TypoRow(this.token, this.size, this.sample);

  final String token;
  final double size;
  final String sample;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$token (${size.toStringAsFixed(0)}px)',
              style: TextStyle(
                color: t.textMuted,
                fontSize: 11,
                fontFamily: 'Consolas',
              ),
            ),
          ),
          Expanded(
            child: Text(
              sample,
              style: TextStyle(color: t.textPrimary, fontSize: size),
            ),
          ),
        ],
      ),
    );
  }
}

/// 5. IconsView — Searchable Categorized 16×16 SVG Icon Gallery
class DemoIconsView extends StatefulWidget {
  const DemoIconsView({
    super.key,
    required this.locale,
    required this.toast,
  });

  final VlLocale locale;
  final VlToastController toast;

  @override
  State<DemoIconsView> createState() => _DemoIconsViewState();
}

class _DemoIconsViewState extends State<DemoIconsView> {
  String _query = '';
  String _category = 'all';
  double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final zh = isZhLocale(widget.locale);
    final q = _query.trim().toLowerCase();

    final cats = <({String id, String label, List<String> icons})>[];
    var total = 0;
    for (final c in vlIconCategories) {
      if (_category != 'all' && c.id != _category) continue;
      final icons = c.icons
          .where((name) => q.isEmpty || name.toLowerCase().contains(q))
          .toList();
      if (icons.isEmpty) continue;
      total += icons.length;
      cats.add((id: c.id, label: c.label, icons: icons));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VlCard(
          title: zh ? '几何 SVG 图标系统（VlIcon）' : 'Geometric SVG Icon System (VlIcon)',
          subtitle: zh
              ? '统一 16×16 网格、路径级缓存，点击任意图标复制 Flutter 代码片段'
              : 'Unified 16×16 grid with cached SVG paths. Tap any tile to copy Dart usage.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.secondary,
          extra: VlBadge(
            tone: VlTone.primary,
            child: Text(zh ? '$total 个图标' : '$total icons'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DemoTwoCol(
                breakpoint: 540,
                left: VlInput(
                  value: _query,
                  shape: VlInputShape.pill,
                  prefixIcon: 'search',
                  clearable: true,
                  placeholder: zh
                      ? '搜索图标名称，如 curve、panel、arrow…'
                      : 'Filter icon names, e.g. curve, panel…',
                  onChanged: (v) => setState(() => _query = v),
                ),
                right: VlSlider(
                  value: _iconSize,
                  min: 12,
                  max: 36,
                  step: 2,
                  label: zh ? '预览尺寸' : 'Size',
                  unit: 'px',
                  onChanged: (v) => setState(() => _iconSize = v),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  VlTag(
                    clickable: true,
                    active: _category == 'all',
                    tone: VlTone.primary,
                    onTap: () => setState(() => _category = 'all'),
                    child: Text(zh ? '全部分类' : 'All'),
                  ),
                  for (final c in vlIconCategories)
                    VlTag(
                      clickable: true,
                      active: _category == c.id,
                      tone: VlTone.secondary,
                      onTap: () => setState(() => _category = c.id),
                      child: Text(c.label),
                    ),
                ],
              ),
            ],
          ),
        ),
        for (final c in cats) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                c.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: scale.fontBase,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              VlPillBadge(label: '${c.icons.length}', tone: VlTone.neutral),
            ],
          ),
          const SizedBox(height: 10),
          DemoResponsiveGrid(
            minItemWidth: 106,
            gap: 8,
            children: [
              for (final name in c.icons)
                _IconTile(
                  name: name,
                  size: _iconSize,
                  onTap: () {
                    final snippet =
                        "VlIcon('$name', size: ${_iconSize.round()})";
                    Clipboard.setData(ClipboardData(text: snippet));
                    widget.toast.show(
                      zh ? '已复制 $snippet' : 'Copied $snippet',
                      tone: VlToastTone.success,
                    );
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _IconTile extends StatefulWidget {
  const _IconTile({
    required this.name,
    required this.size,
    required this.onTap,
  });

  final String name;
  final double size;
  final VoidCallback onTap;

  @override
  State<_IconTile> createState() => _IconTileState();
}

class _IconTileState extends State<_IconTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: VlMotion.fast,
          curve: VlMotion.decel,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: _hover ? t.bgElevated : t.bgSurface,
            border: Border.all(
              color: _hover ? t.primary.base : t.dividerHairline,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: VlMotion.normal,
                curve: VlMotion.settle,
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _hover ? t.primary.base : t.bgActivity,
                  borderRadius: BorderRadius.circular(_hover ? 22 : 0),
                ),
                child: VlIcon(
                  widget.name,
                  size: widget.size,
                  color: _hover ? t.primary.ink : t.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textSecondary,
                  fontSize: 10.5,
                  fontFamily: 'Consolas',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
