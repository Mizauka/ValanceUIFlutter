import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

class DemoSectionMeta {
  const DemoSectionMeta({
    required this.id,
    required this.titleZh,
    required this.titleEn,
    required this.subtitle,
    required this.groupId,
    required this.groupZh,
    required this.groupEn,
    required this.icon,
    required this.summaryZh,
    required this.summaryEn,
    this.secondaryTone = false,
    this.badgeZh,
    this.badgeEn,
  });

  final String id;
  final String titleZh;
  final String titleEn;
  final String subtitle;
  final String groupId;
  final String groupZh;
  final String groupEn;
  final String icon;
  final String summaryZh;
  final String summaryEn;
  final bool secondaryTone;
  final String? badgeZh;
  final String? badgeEn;

  bool _isZh(VlLocale locale) =>
      locale == VlLocale.zhCN || locale == VlLocale.zhTW;

  String title(VlLocale locale) => _isZh(locale) ? titleZh : titleEn;
  String group(VlLocale locale) => _isZh(locale) ? groupZh : groupEn;
  String summary(VlLocale locale) => _isZh(locale) ? summaryZh : summaryEn;
  String? badge(VlLocale locale) => _isZh(locale) ? badgeZh : badgeEn;
}

const List<DemoSectionMeta> kDemoSections = [
  DemoSectionMeta(
    id: 'overview',
    titleZh: '设计规范总览',
    titleEn: 'Design Spec Overview',
    subtitle: 'SPEC',
    groupId: 'foundation',
    groupZh: '设计系统 Foundation',
    groupEn: 'Foundation',
    icon: 'compass',
    badgeZh: '必读',
    badgeEn: 'READ',
    summaryZh: '三大允许几何形状、零阴影色调层级、响应式三端架构。',
    summaryEn:
        'Three-geometry law, zero-shadow tonal elevation, responsive 3-tier workbench.',
  ),
  DemoSectionMeta(
    id: 'colors',
    titleZh: '色彩系统与主题切换',
    titleEn: 'Colors & Theme Ripple',
    subtitle: 'COLOR',
    groupId: 'foundation',
    groupZh: '设计系统 Foundation',
    groupEn: 'Foundation',
    icon: 'palette',
    secondaryTone: true,
    badgeZh: 'Ripple',
    badgeEn: 'Ripple',
    summaryZh: '高明度近白纸底 / 莫奈冷暖对位 / Pride 特殊色板 / 语义色。',
    summaryEn:
        'High-luminance paper surfaces, Monet counterpoint engine, Pride palettes & semantic tokens.',
  ),
  DemoSectionMeta(
    id: 'shapes',
    titleZh: 'M3E 35 种几何图形',
    titleEn: 'M3E 35 Shapes',
    subtitle: 'SHAPES',
    groupId: 'foundation',
    groupZh: '设计系统 Foundation',
    groupEn: 'Foundation',
    icon: 'star',
    badgeZh: '35 图形',
    badgeEn: '35',
    summaryZh: 'Material 3 Expressive 全套 35 种矢量几何轮廓与 72 顶点实时形变。',
    summaryEn:
        'All 35 Material 3 Expressive vector shapes, avatar masks & 72-vertex smooth morphing.',
  ),
  DemoSectionMeta(
    id: 'motion',
    titleZh: '字体、动效与形态变形',
    titleEn: 'Typography & Motion',
    subtitle: 'MOTION',
    groupId: 'foundation',
    groupZh: '设计系统 Foundation',
    groupEn: 'Foundation',
    icon: 'sparkles',
    summaryZh: '非线性缓动曲线、方圆/方胶囊变形、可折叠减速收起动效与自适应字号。',
    summaryEn:
        'Decelerating curves, square-circle/pill morphing, collapse physics & fluid typography.',
  ),
  DemoSectionMeta(
    id: 'icons',
    titleZh: '几何图标系统',
    titleEn: 'Geometric Icons',
    subtitle: 'ICONS',
    groupId: 'foundation',
    groupZh: '设计系统 Foundation',
    groupEn: 'Foundation',
    icon: 'grid',
    secondaryTone: true,
    badgeZh: '85+',
    badgeEn: '85+',
    summaryZh: '覆盖阅读器、科学工作台与通用博客的全部 16×16 线性图标（已缓存路径）。',
    summaryEn:
        'Unified 16×16 hand-authored SVG icon set with cached paths and click-to-copy snippets.',
  ),
  DemoSectionMeta(
    id: 'buttons',
    titleZh: '按钮、分段器与标签',
    titleEn: 'Buttons & Segments',
    subtitle: 'ACTION',
    groupId: 'controls',
    groupZh: '基础与表单 Controls',
    groupEn: 'Controls',
    icon: 'plus',
    summaryZh: 'Morph 按钮矩阵、图标按钮、步进器、滑块分段控制器、徽章标签。',
    summaryEn:
        'Morph button matrix, square-to-circle icon buttons, steppers, segmented controls & tags.',
  ),
  DemoSectionMeta(
    id: 'forms',
    titleZh: '表单与输入控件',
    titleEn: 'Forms & Pickers',
    subtitle: 'FORMS',
    groupId: 'controls',
    groupZh: '基础与表单 Controls',
    groupEn: 'Controls',
    icon: 'sliders',
    secondaryTone: true,
    summaryZh: '输入框、自绘下拉框、标签输入、开关、复选/单选、滑杆、自绘日历与拨动表盘。',
    summaryEn:
        'Inputs, custom selects, tag input, switches, radios, sliders, calendar & analog clock pickers.',
  ),
  DemoSectionMeta(
    id: 'navigation',
    titleZh: '导航栏、侧边栏与底栏',
    titleEn: 'Navigation System',
    subtitle: 'NAV',
    groupId: 'navigation',
    groupZh: '导航体系 Navigation',
    groupEn: 'Navigation',
    icon: 'menu',
    summaryZh: 'TitleBar、ActivityBar、SideNav、NavRail、BottomDock、TabBar、步骤条与分页。',
    summaryEn:
        'TitleBar, ActivityBar, SideNav, NavRail, BottomDock, TabBar, Breadcrumb, Steps & Pagination.',
  ),
  DemoSectionMeta(
    id: 'gestures',
    titleZh: '挤压侧边栏与 Dock-to-Sheet',
    titleEn: 'Gestures & Dock-to-Sheet',
    subtitle: 'GESTURE',
    groupId: 'layout',
    groupZh: '手势与布局 Layout & UX',
    groupEn: 'Layout & UX',
    icon: 'gesture',
    secondaryTone: true,
    badgeZh: '交互实验',
    badgeEn: 'LAB',
    summaryZh: '1:1 拖拽挤压抽屉、Dock 变形为 Sheet、分屏滑块、iOS 弹性滚动条与下拉刷新。',
    summaryEn:
        '1:1 push drawer, Dock-to-Sheet morphing, draggable SplitPane, elastic scrollbars & PullRefresh.',
  ),
  DemoSectionMeta(
    id: 'overlays',
    titleZh: 'Sheet、弹窗与反馈',
    titleEn: 'Overlays & Feedback',
    subtitle: 'OVERLAY',
    groupId: 'layout',
    groupZh: '手势与布局 Layout & UX',
    groupEn: 'Layout & UX',
    icon: 'layers',
    summaryZh: '底部 Sheet、模态弹窗、Toast 胶囊、Tooltip、Dropdown、Popover、右键菜单与命令面板。',
    summaryEn:
        'Bottom Sheet, Dialogs, Toast pills, Tooltip, Dropdown, Popover, Popconfirm, ContextMenu & CommandPalette.',
  ),
  DemoSectionMeta(
    id: 'data',
    titleZh: '数据展示与排版',
    titleEn: 'Data & Prose',
    subtitle: 'DATA',
    groupId: 'data',
    groupZh: '数据与排版 Data & Prose',
    groupEn: 'Data & Prose',
    icon: 'book',
    secondaryTone: true,
    summaryZh: 'StatTile、交互时序折线图 VlLineChart、Table、Timeline、Accordion、Avatar 与 Kbd。',
    summaryEn:
        'StatTile, interactive VlLineChart, Table, Timeline, Accordion, M3 Avatars & Kbd.',
  ),
  DemoSectionMeta(
    id: 'standards',
    titleZh: '工作台扁平标准组件',
    titleEn: 'Workbench Standards',
    subtitle: 'SHARED',
    groupId: 'data',
    groupZh: '数据与排版 Data & Prose',
    groupEn: 'Data & Prose',
    icon: 'layout',
    badgeZh: 'NEW',
    badgeEn: 'NEW',
    summaryZh: '与 ValenceFlutter 同步的 PanelHeader、FolderSection、TreeFileRow、时间线与强度点阵。',
    summaryEn:
        'Canonical workbench primitives shared with ValenceFlutter: FolderSection, TreeFileRow & SeverityDots.',
  ),
];

DemoSectionMeta findDemoSection(String id) => kDemoSections.firstWhere(
  (s) => s.id == id,
  orElse: () => kDemoSections.first,
);

/// Shared responsive two-column container (stacks vertically below [breakpoint]).
class DemoTwoCol extends StatelessWidget {
  const DemoTwoCol({
    super.key,
    required this.left,
    required this.right,
    this.gap = 14,
    this.breakpoint = 680,
  });

  final Widget left;
  final Widget right;
  final double gap;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              SizedBox(height: gap),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            SizedBox(width: gap),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

/// Shared responsive multi-column grid using [LayoutBuilder].
class DemoResponsiveGrid extends StatelessWidget {
  const DemoResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 220,
    this.gap = 10,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 800.0;
        final cols = ((width + gap) / (minItemWidth + gap))
            .floor()
            .clamp(1, 6);
        final itemWidth = (width - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

bool isZhLocale(VlLocale locale) =>
    locale == VlLocale.zhCN || locale == VlLocale.zhTW;
