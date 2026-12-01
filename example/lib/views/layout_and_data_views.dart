import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

import '../demo_catalog.dart';

/// 9. LayoutGesturesView — PushDrawer Lab, DockSheet Lab, SplitPane + ScrollArea Lab, PullRefresh & Collapse Lab
class DemoLayoutGesturesView extends StatefulWidget {
  const DemoLayoutGesturesView({
    super.key,
    required this.locale,
    required this.toast,
  });

  final VlLocale locale;
  final VlToastController toast;

  @override
  State<DemoLayoutGesturesView> createState() => _DemoLayoutGesturesViewState();
}

class _DemoLayoutGesturesViewState extends State<DemoLayoutGesturesView> {
  // Lab 1: PushDrawer
  bool _drawerOpen = false;
  double _drawerWidth = 220;

  // Lab 2: DockSheet
  VlDockDetent _dockDetent = VlDockDetent.docked;
  String _dockTab = 'read';

  // Lab 3: SplitPane
  bool _splitLeft = true;
  bool _splitRight = true;
  double _splitLeftW = 190;
  double _splitRightW = 180;

  // Lab 4: PullRefresh
  int _refreshCount = 0;

  // Lab 5: Long-list Collapse deceleration lab
  bool _longListOpen = true;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoTwoCol(
          left: VlCard(
            title: zh ? '实验室 1 · 挤压式侧边栏（VlPushDrawer）' : 'Lab 1 · Push Drawer',
            subtitle: zh
                ? '1:1 实时跟手挤压抽屉，支持调节宽度与物理回弹'
                : '1:1 gesture-driven push drawer with configurable width.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            extra: VlButton(
              size: VlButtonSize.sm,
              variant: _drawerOpen
                  ? VlButtonVariant.primary
                  : VlButtonVariant.outline,
              icon: 'panel-left',
              onPressed: () => setState(() => _drawerOpen = !_drawerOpen),
              child: Text(_drawerOpen ? (zh ? '收起' : 'Close') : (zh ? '展开' : 'Open')),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSlider(
                  value: _drawerWidth,
                  min: 180,
                  max: 260,
                  label: zh ? '抽屉宽度' : 'Drawer width',
                  unit: 'px',
                  onChanged: (v) => setState(() => _drawerWidth = v),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 300,
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    color: t.bgBase,
                    border: Border.all(color: t.dividerStrong),
                  ),
                  child: VlPushDrawer(
                    open: _drawerOpen,
                    onOpenChanged: (v) => setState(() => _drawerOpen = v),
                    drawer: SizedBox(
                      width: _drawerWidth,
                      child: Container(
                        color: t.bgSurface,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            VlPanelHeader(
                              title: zh ? '章节目录' : 'Chapters',
                              badge: 'DRAWER',
                              padding: EdgeInsets.zero,
                            ),
                            const SizedBox(height: 8),
                            VlTreeFileRow(
                              title: zh ? '幕 1 放出' : 'Scene 1',
                              active: true,
                              indent: 12,
                              onTap: () => setState(() => _drawerOpen = false),
                            ),
                            VlTreeFileRow(
                              title: zh ? '幕 2 荒原信号' : 'Scene 2',
                              indent: 12,
                              onTap: () => setState(() => _drawerOpen = false),
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VlTitleBar(
                          mode: VlTitleBarMode.mobile,
                          centerText: zh ? '幕 1 放出' : 'Scene 1',
                          leftActive: _drawerOpen,
                          showRightToggle: false,
                          onToggleLeft: () =>
                              setState(() => _drawerOpen = !_drawerOpen),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                VlAlert(
                                  tone: VlTone.info,
                                  title: zh ? '向右滑动或点击左上角按钮' : 'Swipe right or tap menu',
                                  child: Text(
                                    zh
                                        ? '主画布与左侧抽屉同步位移，零遮罩闪烁。'
                                        : 'Canvas pushes smoothly alongside the drawer.',
                                  ),
                                ),
                              ],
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
          right: VlCard(
            title: zh ? '实验室 2 · Dock to Sheet（VlDockSheet）' : 'Lab 2 · Dock-to-Sheet',
            subtitle: zh
                ? '向上拖拽把手从悬浮胶囊变形为半屏/全高面板，底部常驻导航触手可及'
                : 'Drag handle up to morph from floating capsule into half/full sheet.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSegmentedControl<VlDockDetent>(
                  value: _dockDetent,
                  size: VlSegmentSize.sm,
                  surface: VlSegmentSurface.activity,
                  options: [
                    VlSegmentOption(
                      value: VlDockDetent.docked,
                      label: zh ? '停靠 Docked' : 'Docked',
                    ),
                    VlSegmentOption(
                      value: VlDockDetent.half,
                      label: zh ? '半屏 Half' : 'Half',
                    ),
                    VlSegmentOption(
                      value: VlDockDetent.full,
                      label: zh ? '全高 Full' : 'Full',
                    ),
                  ],
                  onChanged: (d) => setState(() => _dockDetent = d),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 332,
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    color: t.bgBase,
                    border: Border.all(color: t.dividerStrong),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              zh ? '当前底部导航：$_dockTab' : 'Active dock tab: $_dockTab',
                              style: TextStyle(
                                color: t.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              zh
                                  ? '拖动下方停靠栏把手，观察圆角与横向边距实时随高度变形。'
                                  : 'Drag the dock handle below to watch concentric radii and insets morph.',
                              style: TextStyle(
                                color: t.textSecondary,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      VlDockSheet(
                        detent: _dockDetent,
                        onDetentChanged: (d) =>
                            setState(() => _dockDetent = d),
                        title: zh ? '快捷大纲与设置' : 'Quick Sheet',
                        badge: zh ? '实时变形' : 'MORPH',
                        navBar: VlBottomDock(
                          embedded: true,
                          activeId: _dockTab,
                          items: [
                            VlDockItem(
                              id: 'read',
                              label: zh ? '阅读' : 'Read',
                              icon: 'home',
                            ),
                            VlDockItem(
                              id: 'archive',
                              label: zh ? '归档' : 'Archive',
                              icon: 'archive',
                            ),
                            VlDockItem(
                              id: 'about',
                              label: zh ? '关于' : 'About',
                              icon: 'user',
                            ),
                          ],
                          onSelect: (id) => setState(() => _dockTab = id),
                        ),
                        child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            for (var i = 1; i <= 5; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: VlCard(
                                  padding: VlCardPadding.sm,
                                  title: zh ? '快捷条目标记 #$i' : 'Quick item #$i',
                                  child: Text(
                                    zh
                                        ? '二合一结构保证底层导航始终触手可及。'
                                        : 'Embedded bottom dock remains reachable across detents.',
                                    style: TextStyle(
                                      color: t.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Lab 3: SplitPane + ScrollArea
        VlCard(
          title: zh
              ? '实验室 3 · 可拖拽三栏分屏（VlSplitPane）与弹性滚动条（VlScrollArea）'
              : 'Lab 3 · Draggable SplitPane & Elastic ScrollArea',
          subtitle: zh
              ? '拖动分屏把手调整宽窄；在 iOS 上启用越界弹性滚动与滚动条滑块压缩回弹'
              : 'Drag sashes to resize; iOS uses elastic overscroll bounce with thumb compression.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          extra: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VlButton(
                size: VlButtonSize.xs,
                variant: _splitLeft
                    ? VlButtonVariant.primary
                    : VlButtonVariant.outline,
                onPressed: () => setState(() => _splitLeft = !_splitLeft),
                child: Text(zh ? '左侧栏' : 'Left'),
              ),
              const SizedBox(width: 6),
              VlButton(
                size: VlButtonSize.xs,
                variant: _splitRight
                    ? VlButtonVariant.secondary
                    : VlButtonVariant.outline,
                onPressed: () => setState(() => _splitRight = !_splitRight),
                child: Text(zh ? '右侧栏' : 'Right'),
              ),
            ],
          ),
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              border: Border.all(color: t.dividerHairline),
            ),
            child: VlSplitPane(
              leftVisible: _splitLeft,
              rightVisible: _splitRight,
              leftWidth: _splitLeftW,
              rightWidth: _splitRightW,
              onLeftWidthChanged: (w) => setState(() => _splitLeftW = w),
              onRightWidthChanged: (w) => setState(() => _splitRightW = w),
              left: Container(
                color: t.bgSurface,
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${zh ? '左面板' : 'Left'} (${_splitLeftW.round()}px)',
                  style: TextStyle(
                    color: t.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              center: VlScrollArea(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 1; i <= 18; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          zh
                              ? '滚动测试行 #$i — 桌面端悬停展开橘色直角条，iOS 端越界滚动时滑块弹性压缩回弹。'
                              : 'Scroll row #$i — hover expands on desktop; elastic overscroll compression on iOS.',
                          style: TextStyle(
                            color: t.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              right: Container(
                color: t.bgSurface,
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${zh ? '右面板' : 'Right'} (${_splitRightW.round()}px)',
                  style: TextStyle(
                    color: t.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Lab 4 & 5: PullRefresh + Long-list Decelerating Collapse
        DemoTwoCol(
          left: VlCard(
            title: zh ? '实验室 4 · 下拉刷新（VlPullRefresh）' : 'Lab 4 · PullRefresh',
            subtitle: zh
                ? '在列表顶部下拉或点击按钮触发同步（已刷新 $_refreshCount 次）'
                : 'Pull down or tap refresh (count: $_refreshCount).',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            extra: VlButton(
              size: VlButtonSize.xs,
              variant: VlButtonVariant.secondary,
              icon: 'refresh',
              onPressed: () {
                setState(() => _refreshCount++);
                widget.toast.show(
                  zh ? '同步完成（第 $_refreshCount 次）' : 'Synced (#$_refreshCount)',
                  tone: VlToastTone.success,
                );
              },
              child: Text(zh ? '触发同步' : 'Sync'),
            ),
            child: SizedBox(
              height: 180,
              child: VlPullRefresh(
                onRefresh: () async {
                  await Future<void>.delayed(const Duration(milliseconds: 500));
                  if (!mounted) return;
                  setState(() => _refreshCount++);
                  widget.toast.show(
                    zh ? '下拉同步完成（第 $_refreshCount 次）' : 'Pull synced (#$_refreshCount)',
                    tone: VlToastTone.success,
                  );
                },
                child: ListView.builder(
                  itemCount: 6,
                  itemBuilder: (_, idx) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      color: t.bgElevated,
                      child: Text(
                        zh ? '动态数据条目 #${idx + 1}' : 'Feed item #${idx + 1}',
                        style: TextStyle(color: t.textPrimary, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          right: VlCard(
            title: zh
                ? '实验室 5 · 长列表有初速减速收起（VlCollapse）'
                : 'Lab 5 · Decelerating Collapse Lab',
            subtitle: zh
                ? '点击文件夹标题体验有初速度的减速收起，告别 0 初速加速收起的拖沓感'
                : 'Tap header to test initial-velocity decelerating close on a long list.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            child: Container(
              decoration: BoxDecoration(
                color: t.bgSurface,
                border: Border.all(color: t.dividerHairline),
              ),
              child: VlFolderSection(
                label: zh ? '长列表折叠测试分组' : 'Long Collapsible Group',
                count: 10,
                expanded: _longListOpen,
                onExpandedChanged: (v) => setState(() => _longListOpen = v),
                child: Column(
                  children: [
                    for (var i = 1; i <= 10; i++)
                      VlTreeFileRow(
                        title: zh ? '示例物质条目 #$i' : 'Sample Substance #$i',
                        subtitle: 'mg · Oral',
                        icon: 'pill',
                        onTap: () {},
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 10. OverlaysFeedbackView — Sheet, Dialogs, Toast, Tooltip, Dropdown, Alerts, Progress/Skeleton, EmptyState, Popover, Popconfirm, ContextMenu & CommandPalette
class DemoOverlaysFeedbackView extends StatefulWidget {
  const DemoOverlaysFeedbackView({
    super.key,
    required this.locale,
    required this.toast,
    required this.onOpenCommandPalette,
    required this.onOpenBottomSheet,
  });

  final VlLocale locale;
  final VlToastController toast;
  final VoidCallback onOpenCommandPalette;
  final VoidCallback onOpenBottomSheet;

  @override
  State<DemoOverlaysFeedbackView> createState() =>
      _DemoOverlaysFeedbackViewState();
}

class _DemoOverlaysFeedbackViewState extends State<DemoOverlaysFeedbackView> {
  double _progress = 68;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    final menuItems = [
      VlMenuAction(id: 'edit', label: zh ? '编辑条目' : 'Edit', icon: 'edit'),
      VlMenuAction(id: 'copy', label: zh ? '复制链接' : 'Copy', icon: 'copy'),
      VlMenuAction(id: 'share', label: zh ? '分享配置' : 'Share', icon: 'share'),
      VlMenuAction(
        id: 'delete',
        label: zh ? '删除项目' : 'Delete',
        icon: 'trash',
        danger: true,
      ),
    ];

    void onMenu(String id) {
      final isDanger = id == 'delete';
      widget.toast.show(
        isDanger
            ? (zh ? '已选择危险项：删除项目' : 'Danger action: Delete')
            : (zh ? '触发菜单操作：$id' : 'Menu action: $id'),
        tone: isDanger ? VlToastTone.error : VlToastTone.success,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoTwoCol(
          left: VlCard(
            title: zh ? 'Sheet 抽屉与模态弹窗（VlSheet / VlDialog）' : 'Sheets & Modal Dialogs',
            subtitle: zh
                ? '底部 Sheet 支持手柄下拉速度关闭；Dialog 支持标准与危险强调条'
                : 'Gesture-driven bottom sheets & flat zero-shadow dialogs.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                VlButton(
                  variant: VlButtonVariant.primary,
                  icon: 'arrow-up',
                  onPressed: widget.onOpenBottomSheet,
                  child: Text(zh ? '打开底部 Sheet' : 'Open Bottom Sheet'),
                ),
                VlButton(
                  variant: VlButtonVariant.outline,
                  icon: 'layers',
                  onPressed: () => showVlDialog<void>(
                    context: context,
                    title: zh ? '标准模态弹窗' : 'Standard Dialog',
                    description: zh ? '严格直角容器 + 3px 顶部主题色条' : 'Flat rect container + 3px accent bar',
                    builder: (_) => Text(
                      zh
                          ? '你可以通过点击遮罩、关闭按钮或按下 Esc 键退出弹窗。'
                          : 'Dismiss via backdrop tap, close button, or Esc.',
                    ),
                    footerBuilder: (ctx) => Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        VlButton(
                          variant: VlButtonVariant.neutral,
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(zh ? '关闭' : 'Close'),
                        ),
                        const SizedBox(width: 8),
                        VlButton(
                          variant: VlButtonVariant.primary,
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            widget.toast.show(
                              zh ? '已确认' : 'Confirmed',
                              tone: VlToastTone.info,
                            );
                          },
                          child: Text(zh ? '确认' : 'Confirm'),
                        ),
                      ],
                    ),
                  ),
                  child: Text(zh ? '打开标准 Dialog' : 'Standard Dialog'),
                ),
                VlButton(
                  variant: VlButtonVariant.danger,
                  icon: 'trash',
                  onPressed: () => showVlDialog<void>(
                    context: context,
                    tone: VlDialogTone.danger,
                    title: zh ? '危险操作确认' : 'Danger Confirmation',
                    description: zh ? '请核对以下不可逆变更' : 'Irreversible action',
                    builder: (_) => Text(
                      zh ? '确认清空当前测试环境中的临时演示缓存吗？' : 'Clear demo cache?',
                    ),
                    footerBuilder: (ctx) => Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        VlButton(
                          variant: VlButtonVariant.neutral,
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(zh ? '取消' : 'Cancel'),
                        ),
                        const SizedBox(width: 8),
                        VlButton(
                          variant: VlButtonVariant.danger,
                          icon: 'trash',
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            widget.toast.show(
                              zh ? '已确认执行' : 'Deleted',
                              tone: VlToastTone.error,
                            );
                          },
                          child: Text(zh ? '确认删除' : 'Delete'),
                        ),
                      ],
                    ),
                  ),
                  child: Text(zh ? '打开危险 Dialog' : 'Danger Dialog'),
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? 'Toast 胶囊、Tooltip 与 Dropdown 菜单' : 'Toast, Tooltip & Dropdown',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.primary,
                      onPressed: () => widget.toast.show(
                        zh ? '信息：已保存草稿' : 'Info: Draft saved',
                        tone: VlToastTone.info,
                      ),
                      child: Text(zh ? '信息 Toast' : 'Info'),
                    ),
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.secondary,
                      onPressed: () => widget.toast.show(
                        zh ? '成功：校准完成' : 'Success: Calibrated',
                        tone: VlToastTone.success,
                      ),
                      child: Text(zh ? '成功 Toast' : 'Success'),
                    ),
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.neutral,
                      onPressed: () => widget.toast.show(
                        zh ? '警告：请检查参数' : 'Warning: Check params',
                        tone: VlToastTone.warning,
                      ),
                      child: Text(zh ? '警告 Toast' : 'Warning'),
                    ),
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.danger,
                      onPressed: () => widget.toast.show(
                        zh ? '错误：格式无效' : 'Error: Invalid format',
                        tone: VlToastTone.error,
                      ),
                      child: Text(zh ? '错误 Toast' : 'Error'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VlTooltip(
                      message: zh ? '扁平几何工具提示' : 'Flat geometric tooltip',
                      child: VlButton(
                        size: VlButtonSize.sm,
                        variant: VlButtonVariant.outline,
                        onPressed: () {},
                        child: const Text('Tooltip'),
                      ),
                    ),
                    VlDropdown(
                      items: menuItems,
                      onSelected: onMenu,
                      child: AbsorbPointer(
                        child: VlButton(
                          size: VlButtonSize.sm,
                          variant: VlButtonVariant.primary,
                          icon: 'more-horizontal',
                          onPressed: () {},
                          child: Text(zh ? '下拉菜单' : 'Dropdown'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        VlCard(
          title: zh ? '扁平警告横幅（VlAlert）' : 'Flat Alerts (VlAlert)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VlAlert(
                tone: VlTone.info,
                title: zh ? '信息提示 Info' : 'Info',
                child: Text(
                  zh ? '使用 4px 左侧彩色条与浅色调底色呈现层级，绝不使用阴影。' : '4px left accent bar with soft tonal fill.',
                ),
              ),
              const SizedBox(height: 8),
              VlAlert(
                tone: VlTone.success,
                title: zh ? '最佳实践 Tip' : 'Tip / Success',
                child: Text(
                  zh ? '移动端与桌面端共用同一套设计 Token，仅通过断点调整流体尺度。' : 'Shared tokens across desktop and mobile tiers.',
                ),
              ),
              const SizedBox(height: 8),
              VlAlert(
                tone: VlTone.warning,
                title: zh ? '注意事项 Warning' : 'Warning',
                child: Text(
                  zh ? '建议先导出 JSON 备份再执行批量删除操作。' : 'Export a JSON backup before bulk deletion.',
                ),
              ),
              const SizedBox(height: 8),
              VlAlert(
                tone: VlTone.danger,
                title: zh ? '危险操作 Danger' : 'Danger',
                child: Text(
                  zh ? '此操作将清空历史记录且不可逆。' : 'This operation clears history irreversibly.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        DemoTwoCol(
          left: VlCard(
            title: zh ? '进度条（VlProgress） & 骨架屏（VlSkeleton）' : 'Progress & Skeleton',
            accentSide: VlCardAccentSide.top,
            accentTone: VlTone.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSlider(
                  value: _progress,
                  min: 0,
                  max: 100,
                  label: zh ? '调节演示进度' : 'Progress',
                  unit: '%',
                  onChanged: (v) => setState(() => _progress = v),
                ),
                const SizedBox(height: 10),
                VlProgress(value: _progress, showLabel: true, height: 6),
                const SizedBox(height: 8),
                VlProgress(
                  value: _progress,
                  tone: VlTone.secondary,
                  showLabel: true,
                  height: 4,
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    VlSkeleton(width: 42, height: 42, shape: VlTagShape.pill),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VlSkeleton(height: 12),
                          SizedBox(height: 6),
                          VlSkeleton(height: 12),
                          SizedBox(height: 6),
                          VlSkeleton(width: 140, height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '空状态 M3E 形变占位符（VlEmptyState）' : 'M3E EmptyState',
            accentSide: VlCardAccentSide.top,
            accentTone: VlTone.secondary,
            child: VlEmptyState(
              compact: true,
              shape: M3ShapeName.clover4,
              title: zh ? '尚未选中任何实验样本' : 'No sample selected',
              description: zh
                  ? '支持 M3E 几何形态占位与胶囊触发按钮。'
                  : 'Expressive M3 geometric placeholder with action CTA.',
              ctaLabel: zh ? '立即创建示例' : 'Create sample',
              ctaIcon: 'arrow-right',
              onAction: () => widget.toast.show(
                zh ? '触发 EmptyState CTA 回调' : 'EmptyState CTA triggered',
                tone: VlToastTone.success,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        VlCard(
          title: zh
              ? '气泡浮层、微确认、右键菜单与全局命令面板'
              : 'Popover, Popconfirm, ContextMenu & CommandPalette',
          subtitle: zh
              ? '支持 Ctrl+K 呼出全文正则搜索命令面板'
              : 'Press Ctrl+K anywhere to launch regex-capable CommandPalette.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              VlPopover(
                title: zh ? '扁平信息气泡（VlPopover）' : 'Flat Popover',
                content: Text(
                  zh
                      ? '零阴影直角悬浮气泡，支持点击触发与外部点击自动闭合。'
                      : 'Zero-shadow rect popover with click-outside dismiss.',
                ),
                child: AbsorbPointer(
                  child: VlButton(
                    size: VlButtonSize.sm,
                    variant: VlButtonVariant.outline,
                    icon: 'info',
                    onPressed: () {},
                    child: Text(zh ? '打开 Popover' : 'Open Popover'),
                  ),
                ),
              ),
              VlPopconfirm(
                title: zh ? '确认重置实验记录？' : 'Reset records?',
                description: zh ? '将清除当前会话所有未归档草稿。' : 'Clears unarchived drafts.',
                tone: VlPopconfirmTone.danger,
                onConfirm: () => widget.toast.show(
                  zh ? '已确认重置' : 'Reset confirmed',
                  tone: VlToastTone.error,
                ),
                child: AbsorbPointer(
                  child: VlButton(
                    size: VlButtonSize.sm,
                    variant: VlButtonVariant.danger,
                    icon: 'trash',
                    onPressed: () {},
                    child: Text(zh ? '危险 Popconfirm' : 'Danger Popconfirm'),
                  ),
                ),
              ),
              VlContextMenu(
                items: menuItems,
                onSelected: onMenu,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: t.bgElevated,
                    border: Border.all(color: t.dividerStrong),
                  ),
                  child: Text(
                    zh ? '在此区域右键点击（ContextMenu）' : 'Right-click here (ContextMenu)',
                    style: TextStyle(color: t.textSecondary, fontSize: 12),
                  ),
                ),
              ),
              VlButton(
                size: VlButtonSize.sm,
                variant: VlButtonVariant.primary,
                icon: 'search',
                onPressed: widget.onOpenCommandPalette,
                child: Text(zh ? '打开命令面板（Ctrl+K）' : 'Command Palette (Ctrl+K)'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 11. DataDisplayView — StatTile, VlLineChart, VlTable, VlTimeline, VlAccordion, VlAvatar & VlKbd
class DemoDataDisplayView extends StatelessWidget {
  const DemoDataDisplayView({
    super.key,
    required this.locale,
    required this.toast,
  });

  final VlLocale locale;
  final VlToastController toast;

  List<VlLineSeries> _buildSeries(bool zh) {
    final e2 = <Offset>[];
    final cpa = <Offset>[];
    for (var h = 0.0; h <= 72.0; h += 2.0) {
      final wave = math.exp(-h / 26.0) * math.sin(h / 7.5 + 0.4) * 55.0;
      final y1 = math.max(25.0, 195.0 + wave + math.sin(h / 5.0) * 28.0);
      final y2 = math.max(
        8.0,
        38.0 * math.exp(-h / 42.0) + 12.0 + math.cos(h / 9.0) * 6.0,
      );
      e2.add(Offset(h, y1));
      cpa.add(Offset(h, y2));
    }
    return [
      VlLineSeries(
        name: zh ? '雌二醇浓度 (Kalman 校准)' : 'Estradiol (Kalman)',
        unit: 'pg/mL',
        points: e2,
      ),
      VlLineSeries(
        name: zh ? '醋酸环丙孕酮 (CPA)' : 'Cyproterone (CPA)',
        unit: 'ng/mL',
        points: cpa,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoTwoCol(
          left: VlStatTile(
            title: zh ? '当前雌二醇估算' : 'Estimated Estradiol',
            value: '214.8 pg/mL',
            subtitle: zh ? '峰值 285.0 pg/mL (11/25 14:00)' : 'Peak 285.0 pg/mL',
            badge: zh ? '已校准' : 'CALIB',
            tone: VlTone.primary,
            m3Shape: M3ShapeName.clover4,
            icon: 'curve',
          ),
          right: VlStatTile(
            title: zh ? '抗雄激素稳态谷值' : 'Anti-Androgen Trough',
            value: '18.4 ng/mL',
            subtitle: zh ? '7 日连续平均浓度' : '7-day steady mean',
            badge: zh ? '稳态' : 'STEADY',
            tone: VlTone.secondary,
            m3Shape: M3ShapeName.cookie7,
            icon: 'flask',
          ),
        ),
        const SizedBox(height: 16),

        VlCard(
          title: zh ? '交互式扁平时序曲线图表（VlLineChart）' : 'Interactive Time-Series Chart (VlLineChart)',
          subtitle: zh
              ? '提炼自 The Valence Project 核心图表：支持多序列悬停读数'
              : 'Multi-series flat time-series chart with hover telemetry.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          child: VlLineChart(series: _buildSeries(zh), height: 220),
        ),
        const SizedBox(height: 16),

        DemoTwoCol(
          left: VlCard(
            title: zh ? '扁平数据表格（VlTable）' : 'Flat Data Table (VlTable)',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            child: VlTable(
              striped: true,
              compact: true,
              columns: [
                VlTableColumn(key: 'name', label: zh ? '化合物名称' : 'Compound'),
                VlTableColumn(key: 'model', label: zh ? '房室模型' : 'Model'),
                VlTableColumn(
                  key: 'halfLife',
                  label: zh ? '半衰期' : 'Half-life',
                  align: TextAlign.right,
                ),
                VlTableColumn(
                  key: 'status',
                  label: zh ? '状态' : 'Status',
                  align: TextAlign.center,
                ),
              ],
              rows: [
                {
                  'name': 'Estradiol Valerate (IM)',
                  'model': zh ? '三室双相储库' : '3-Comp Depot',
                  'halfLife': '120.5 h',
                  'status': zh ? '已校准' : 'Calibrated',
                },
                {
                  'name': 'Estradiol (Oral)',
                  'model': zh ? '一室 Bateman' : '1-Comp Bateman',
                  'halfLife': '14.2 h',
                  'status': zh ? '默认参数' : 'Default',
                },
                {
                  'name': 'Cyproterone Acetate',
                  'model': zh ? '二室特征根' : '2-Comp Eigen',
                  'halfLife': '48.0 h',
                  'status': zh ? '已校准' : 'Calibrated',
                },
                {
                  'name': 'Progesterone',
                  'model': zh ? '一室 Bateman' : '1-Comp Bateman',
                  'halfLife': '16.5 h',
                  'status': zh ? '自定义' : 'Custom',
                },
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '时间线分组记录（VlTimeline）' : 'Grouped Timeline (VlTimeline)',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: VlTimeline(
              items: [
                VlTimelineItem(
                  time: '08:30',
                  title: zh ? '戊酸雌二醇注射液 (EV)' : 'Estradiol Valerate (IM)',
                  subtitle: zh ? '4.0 mg · 肌内注射 (IM)' : '4.0 mg · IM',
                  tone: VlTone.primary,
                ),
                VlTimelineItem(
                  time: '14:15',
                  title: zh ? '静脉血检校准样点' : 'Serum Lab Calibration',
                  subtitle: zh ? 'E2 实测 238 pg/mL · ×1.14' : 'E2 238 pg/mL · ×1.14',
                  tone: VlTone.secondary,
                ),
                VlTimelineItem(
                  time: '21:00',
                  title: zh ? '醋酸环丙孕酮 (CPA)' : 'Cyproterone Acetate',
                  subtitle: zh ? '12.5 mg · 口服 (Oral)' : '12.5 mg · Oral',
                  tone: VlTone.success,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        DemoTwoCol(
          left: VlCard(
            title: zh ? '手风琴折叠块（VlAccordion）' : 'Accordion (VlAccordion)',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Column(
              children: [
                VlAccordion(
                  defaultOpen: true,
                  title: zh ? '第一章 · 大纲节选' : 'Chapter 1 · Excerpt',
                  count: '3',
                  icon: 'book',
                  bordered: true,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      zh
                          ? '底层采用 VlCollapse 高初速减速展开/收起曲线，长列表收起干脆利落。'
                          : 'Powered by VlCollapse with high-initial-velocity decelerating open and close curves.',
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                VlAccordion(
                  title: zh ? '第二章 · 药代动力学附录' : 'Chapter 2 · PK Appendix',
                  count: '5',
                  icon: 'flask',
                  bordered: true,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      zh ? '支持独立控制展开状态。' : 'Supports controlled or uncontrolled expansion.',
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '头像（M3E 剪裁轮廓）、键帽与分隔线' : 'M3E Avatars, Kbd & Divider',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VlAvatar(
                      name: 'Mizauka',
                      size: VlAvatarSize.sm,
                      status: VlAvatarStatus.online,
                    ),
                    VlAvatar(
                      name: 'Cats',
                      size: VlAvatarSize.md,
                      tone: VlTone.secondary,
                      status: VlAvatarStatus.busy,
                    ),
                    VlAvatar(
                      name: 'VU',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.clover4,
                      tone: VlTone.primary,
                    ),
                    VlAvatar(
                      name: 'M3',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.cookie6,
                      tone: VlTone.secondary,
                    ),
                    VlAvatar(
                      name: 'EX',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.sunny,
                      tone: VlTone.primary,
                    ),
                    VlAvatar(
                      name: 'LV',
                      size: VlAvatarSize.lg,
                      m3Shape: M3ShapeName.heart,
                      tone: VlTone.secondary,
                      status: VlAvatarStatus.online,
                    ),
                  ],
                ),
                const VlDivider(margin: EdgeInsets.symmetric(vertical: 12)),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      zh ? '命令搜索面板' : 'Command Palette',
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                    const VlKbd('Ctrl + K'),
                    Text(
                      zh ? '切换左侧栏' : 'Toggle Sidebar',
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                    const VlKbd('Ctrl + B'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 12. StandardsView — Canonical Flat Workbench Primitives Shared With ValenceFlutter
class DemoStandardsView extends StatefulWidget {
  const DemoStandardsView({super.key, required this.locale});

  final VlLocale locale;

  @override
  State<DemoStandardsView> createState() => _DemoStandardsViewState();
}

class _DemoStandardsViewState extends State<DemoStandardsView> {
  String _activeFile = 'ev';

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VlWorkspaceHeader(
          title: zh ? '工作台扁平标准组件' : 'Canonical Workbench Standards',
          badge: 'SHARED',
        ),
        Text(
          zh
              ? '以下组件已从 ValenceFlutter 抽象并同步回 ValanceUIFlutter：包含面板顶栏、可折叠文件夹分组（有初速减速收起）、树形文件行、表单标签、计数胶囊、时间线与强度点阵。'
              : 'Promoted from ValenceFlutter into ValanceUIFlutter: panel chrome, collapsible folder sections with decelerating close, tree file rows, field labels, pill badges, timeline rows, and severity dots.',
          style: TextStyle(color: t.textSecondary, height: 1.55),
        ),
        const SizedBox(height: 14),

        DemoTwoCol(
          left: VlCard(
            padding: VlCardPadding.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlPanelHeader(
                  title: 'VlPanelHeader',
                  meta: '44 px',
                  badge: 'PANEL',
                  action: VlIconButton(
                    icon: 'more-horizontal',
                    size: VlIconButtonSize.sm,
                    onPressed: () {},
                  ),
                ),
                Container(height: 1, color: t.dividerHairline),
                VlContextBar(
                  label: 'VlContextBar',
                  meta: zh ? '3 条记录' : '3 records',
                ),
                const VlGroupSectionBar(title: 'VlGroupSectionBar', count: 12),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const VlFieldLabel('VlFieldLabel · 表单字段标签'),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          VlPillBadge(label: 'Primary', tone: VlTone.primary),
                          VlPillBadge(
                            label: 'Secondary',
                            tone: VlTone.secondary,
                          ),
                          VlPillBadge(label: 'Neutral', tone: VlTone.neutral),
                          VlPillBadge(label: 'Warning', tone: VlTone.warning),
                        ],
                      ),
                      const VlSectionDivider(top: 12, bottom: 10),
                      VlSubHeader(
                        title: 'VlSeverityDots',
                        trailing: VlBadge(
                          tone: VlTone.warning,
                          size: VlBadgeSize.xs,
                          child: const Text('TIER'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      VlSeverityDots(
                        dots: 5,
                        color: t.success.base,
                        label: zh ? '常规剂量' : 'Common',
                        trailingText: '4.0 mg',
                      ),
                      VlSeverityDots(
                        dots: 10,
                        overflowDots: 2,
                        color: t.danger.base,
                        label: zh ? '高危 1.8×' : 'Danger 1.8×',
                        trailingText: '12.0 mg',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          right: VlCard(
            padding: VlCardPadding.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlFolderSection(
                  label: zh ? 'VlFolderSection · 资料库分组' : 'VlFolderSection · Library',
                  count: 3,
                  defaultOpen: true,
                  showDivider: true,
                  child: Column(
                    children: [
                      VlTreeFileRow(
                        title: 'Estradiol Valerate',
                        subtitle: '戊酸雌二醇',
                        icon: 'pill',
                        active: _activeFile == 'ev',
                        trailing: const [
                          VlPillBadge(label: 'HRT', tone: VlTone.primary),
                          VlPillBadge(label: 'E2'),
                        ],
                        onTap: () => setState(() => _activeFile = 'ev'),
                      ),
                      VlTreeFileRow(
                        title: 'Cyproterone Acetate',
                        subtitle: '醋酸环丙孕酮',
                        icon: 'pill',
                        active: _activeFile == 'cpa',
                        trailing: const [
                          VlPillBadge(label: 'AA', tone: VlTone.secondary),
                        ],
                        onTap: () => setState(() => _activeFile = 'cpa'),
                      ),
                      VlTreeFileRow(
                        title: 'Progesterone',
                        subtitle: '黄体酮',
                        icon: 'pill',
                        active: _activeFile == 'p4',
                        trailing: const [VlPillBadge(label: 'P4')],
                        onTap: () => setState(() => _activeFile = 'p4'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const VlTimelineDateRow(
                        date: '2026-11-26',
                        count: 2,
                        isFirst: true,
                        isLast: false,
                      ),
                      VlTimelineEntryRow(
                        timeText: '08:30',
                        dotColor: t.primary.base,
                        title: 'Estradiol Valerate',
                        subtitle: '4.0 mg · IM',
                        active: true,
                        isLast: false,
                        onTap: () {},
                      ),
                      VlTimelineEntryRow(
                        timeText: '20:00',
                        dotColor: t.secondary.base,
                        title: 'Progesterone',
                        subtitle: '200 mg · Oral',
                        isLast: true,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
