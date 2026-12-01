import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

import '../demo_catalog.dart';

/// 6. ButtonsView — VlButton Matrix, VlIconButton, VlStepper, VlSegmentedControl, VlBadge & VlTag
class DemoButtonsView extends StatefulWidget {
  const DemoButtonsView({
    super.key,
    required this.locale,
    required this.toast,
  });

  final VlLocale locale;
  final VlToastController toast;

  @override
  State<DemoButtonsView> createState() => _DemoButtonsViewState();
}

class _DemoButtonsViewState extends State<DemoButtonsView> {
  bool _activeIconBtn = true;
  double _stepperSize = 18;
  double _stepperRatio = 1.95;
  String _segSlide = 'tree';
  String _segMorph = 'light';
  List<String> _tags = [
    'Flutter',
    'Flat Geometric',
    'No Shadow',
    'Dock-to-Sheet',
    'Push Drawer',
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VlCard(
          title: zh ? '按钮矩阵（VlButton）' : 'Button Matrix (VlButton)',
          subtitle: zh
              ? '默认 morph 形态：静态纯方 (0px) → 悬停/按下非线性变形为纯胶囊'
              : 'Default morph shape transitions from 0px rect to pill on hover/press.',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BtnRow(
                tag: zh ? '变体 Variants' : 'Variants',
                children: [
                  VlButton(
                    variant: VlButtonVariant.primary,
                    icon: 'plus',
                    onPressed: () => widget.toast.show(
                      zh ? '点击了 Primary' : 'Primary clicked',
                      tone: VlToastTone.info,
                    ),
                    child: Text(zh ? '主按钮 Primary' : 'Primary'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.secondary,
                    icon: 'sparkles',
                    onPressed: () => widget.toast.show(
                      zh ? '点击了 Secondary' : 'Secondary clicked',
                      tone: VlToastTone.success,
                    ),
                    child: Text(zh ? '次按钮 Secondary' : 'Secondary'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.neutral,
                    onPressed: () {},
                    child: Text(zh ? '中性 Neutral' : 'Neutral'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.outline,
                    onPressed: () {},
                    child: Text(zh ? '描边 Outline' : 'Outline'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.ghost,
                    onPressed: () {},
                    child: Text(zh ? '幽灵 Ghost' : 'Ghost'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.danger,
                    icon: 'trash',
                    onPressed: () => widget.toast.show(
                      zh ? '触发危险操作' : 'Danger action triggered',
                      tone: VlToastTone.error,
                    ),
                    child: Text(zh ? '危险 Danger' : 'Danger'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _BtnRow(
                tag: zh ? '形态 Shapes' : 'Shapes',
                children: [
                  VlButton(
                    variant: VlButtonVariant.primary,
                    shape: VlButtonShape.morph,
                    onPressed: () {},
                    child: Text(zh ? '悬停变形 Morph' : 'Morph'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.primary,
                    shape: VlButtonShape.rect,
                    onPressed: () {},
                    child: Text(zh ? '锁定直角 Rect' : 'Rect'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.primary,
                    shape: VlButtonShape.pill,
                    onPressed: () {},
                    child: Text(zh ? '锁定胶囊 Pill' : 'Pill'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.secondary,
                    shape: VlButtonShape.circle,
                    icon: 'plus',
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _BtnRow(
                tag: zh ? '尺寸 & 状态' : 'Sizes & States',
                children: [
                  VlButton(
                    size: VlButtonSize.xs,
                    onPressed: () {},
                    child: const Text('XS'),
                  ),
                  VlButton(
                    size: VlButtonSize.sm,
                    onPressed: () {},
                    child: const Text('SM'),
                  ),
                  VlButton(
                    size: VlButtonSize.md,
                    onPressed: () {},
                    child: const Text('MD'),
                  ),
                  VlButton(
                    size: VlButtonSize.lg,
                    onPressed: () {},
                    child: Text(zh ? 'LG 大按钮' : 'LG Large'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.secondary,
                    loading: true,
                    onPressed: () {},
                    child: Text(zh ? '加载中' : 'Loading'),
                  ),
                  VlButton(
                    variant: VlButtonVariant.neutral,
                    disabled: true,
                    onPressed: () {},
                    child: Text(zh ? '禁用态' : 'Disabled'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        DemoTwoCol(
          left: VlCard(
            title: zh
                ? '方圆变形图标按钮（VlIconButton）'
                : 'Square-to-Circle Icon Buttons',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                VlIconButton(
                  icon: 'panel-left',
                  tone: VlIconButtonTone.primary,
                  active: _activeIconBtn,
                  tooltip: zh ? '点击切换激活态' : 'Toggle active',
                  onPressed: () =>
                      setState(() => _activeIconBtn = !_activeIconBtn),
                ),
                VlIconButton(
                  icon: 'panel-right',
                  tone: VlIconButtonTone.secondary,
                  active: true,
                  onPressed: () {},
                ),
                VlIconButton(
                  icon: 'trash',
                  tone: VlIconButtonTone.danger,
                  morphOnHover: true,
                  onPressed: () {},
                ),
                VlIconButton(
                  icon: 'settings',
                  tone: VlIconButtonTone.primary,
                  morphOnHover: true,
                  onPressed: () {},
                ),
                VlIconButton(
                  icon: 'sun',
                  tone: VlIconButtonTone.neutral,
                  size: VlIconButtonSize.lg,
                  morphOnHover: true,
                  onPressed: () {},
                ),
                VlIconButton(
                  icon: 'close',
                  tone: VlIconButtonTone.danger,
                  size: VlIconButtonSize.xs,
                  morphOnHover: true,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '数值步进器（VlStepper）' : 'Numeric Stepper (VlStepper)',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlStepper(
                  value: _stepperSize,
                  min: 14,
                  max: 26,
                  step: 1,
                  precision: 0,
                  label: zh ? '正文字号' : 'Font size',
                  unit: 'px',
                  onChanged: (v) => setState(() => _stepperSize = v),
                ),
                const SizedBox(height: 10),
                VlStepper(
                  value: _stepperRatio,
                  min: 1.5,
                  max: 2.4,
                  step: 0.1,
                  precision: 2,
                  label: zh ? '正文行距' : 'Line height',
                  unit: 'x',
                  onChanged: (v) => setState(() => _stepperRatio = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        VlCard(
          title: zh
              ? '分段控制器（VlSegmentedControl）：滑动指示条 vs 方胶变形网格'
              : 'Segmented Control: Sliding Indicator vs Morph-Grid',
          accentSide: VlCardAccentSide.top,
          accentTone: VlTone.secondary,
          child: DemoTwoCol(
            left: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VlFieldLabel(
                  zh
                      ? 'Sliding 滑动胶囊指示条'
                      : 'Sliding pill indicator',
                ),
                VlSegmentedControl<String>(
                  value: _segSlide,
                  surface: VlSegmentSurface.activity,
                  options: [
                    VlSegmentOption(
                      value: 'tree',
                      label: zh ? '树状目录' : 'Tree',
                      icon: 'tree',
                    ),
                    VlSegmentOption(
                      value: 'tiles',
                      label: zh ? '平铺图标' : 'Tiles',
                      icon: 'tiles',
                    ),
                    VlSegmentOption(
                      value: 'list',
                      label: zh ? '紧凑列表' : 'List',
                      icon: 'list',
                    ),
                  ],
                  onChanged: (v) => setState(() => _segSlide = v),
                ),
              ],
            ),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VlFieldLabel(
                  zh ? 'Morph-Grid 方胶网格' : 'Morph-Grid',
                ),
                VlSegmentedControl<String>(
                  value: _segMorph,
                  variant: VlSegmentVariant.morphGrid,
                  columns: 3,
                  options: [
                    VlSegmentOption(
                      value: 'system',
                      label: zh ? '跟随系统' : 'System',
                    ),
                    VlSegmentOption(
                      value: 'light',
                      label: zh ? '亮色模式' : 'Light',
                    ),
                    VlSegmentOption(
                      value: 'dark',
                      label: zh ? '暗色模式' : 'Dark',
                    ),
                  ],
                  onChanged: (v) => setState(() => _segMorph = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        VlCard(
          title: zh ? '徽章（VlBadge）与交互标签（VlTag）' : 'Badges & Interactive Tags',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const VlBadge(
                    tone: VlTone.primary,
                    variant: VlBadgeVariant.solid,
                    child: Text('SOLID PRIMARY'),
                  ),
                  const VlBadge(
                    tone: VlTone.secondary,
                    variant: VlBadgeVariant.solid,
                    child: Text('SOLID SECONDARY'),
                  ),
                  VlBadge(
                    tone: VlTone.primary,
                    dot: true,
                    child: Text(zh ? '进行中' : 'In Progress'),
                  ),
                  VlBadge(
                    tone: VlTone.success,
                    dot: true,
                    child: Text(zh ? '已校验' : 'Verified'),
                  ),
                  VlBadge(
                    tone: VlTone.warning,
                    dot: true,
                    child: Text(zh ? '待处理' : 'Pending'),
                  ),
                  VlBadge(
                    tone: VlTone.danger,
                    dot: true,
                    child: Text(zh ? '异常' : 'Error'),
                  ),
                  VlBadge(
                    tone: VlTone.info,
                    dot: true,
                    child: Text(zh ? '提示' : 'Info'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: t.dividerHairline),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final tag in _tags)
                    VlTag(
                      clickable: true,
                      closable: true,
                      tone: VlTone.secondary,
                      onClose: () => setState(
                        () => _tags = _tags.where((e) => e != tag).toList(),
                      ),
                      child: Text('# $tag'),
                    ),
                  if (_tags.length < 5)
                    VlButton(
                      size: VlButtonSize.xs,
                      variant: VlButtonVariant.ghost,
                      icon: 'refresh',
                      onPressed: () => setState(
                        () => _tags = [
                          'Flutter',
                          'Flat Geometric',
                          'No Shadow',
                          'Dock-to-Sheet',
                          'Push Drawer',
                        ],
                      ),
                      child: Text(zh ? '恢复标签' : 'Restore tags'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BtnRow extends StatelessWidget {
  const _BtnRow({required this.tag, required this.children});

  final String tag;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            tag,
            style: TextStyle(
              color: t.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}

/// 7. FormsView — Inputs, Selects, TagInput, Switch/Checkbox/Radio/Slider, Dropzone & Calendar/Clock Pickers
class DemoFormsView extends StatefulWidget {
  const DemoFormsView({
    super.key,
    required this.locale,
    required this.toast,
  });

  final VlLocale locale;
  final VlToastController toast;

  @override
  State<DemoFormsView> createState() => _DemoFormsViewState();
}

class _DemoFormsViewState extends State<DemoFormsView> {
  String _name = 'Valence Workbench';
  String _search = '';
  String _errorInput = '';
  String _bio = '在严格直角 / 正圆 / 胶囊 / M3E 35 种几何图形与零阴影下，保持高密度交互质感。';
  String _route = 'im';
  String _model = 'two_compartment';
  List<String> _tags = ['自绘下拉框', '表盘时钟', 'Flat Geometric'];
  bool _switchA = true;
  bool _switchB = false;
  bool _checkA = true;
  bool _checkB = false;
  bool _checkIndet = true;
  String _radioVal = 'ou';
  double _weight = 62;
  double _ratio = 40;
  String? _fileName;

  DateTime _pickedDate = DateTime(2026, 11, 26);
  final TimeOfDay _pickedTime = const TimeOfDay(hour: 14, minute: 35);
  TimeOfDay _dial24 = const TimeOfDay(hour: 20, minute: 45);
  TimeOfDay _dial12 = const TimeOfDay(hour: 9, minute: 15);
  DateTime _pickedDateTime = DateTime(2026, 11, 26, 20, 45);

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoTwoCol(
          left: VlCard(
            title: zh ? '输入框与自绘选择器（无原生弹窗）' : 'Inputs & Custom Select',
            subtitle: zh
                ? '100% 自绘扁平弹出层 · 支持搜索、描述与图标'
                : '100% custom flat popups with icons, descriptions & search.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlInput(
                  value: _name,
                  label: zh ? '直角标准输入框' : 'Standard Rect Input',
                  placeholder: zh ? '请输入项目名称…' : 'Project name…',
                  clearable: true,
                  hint: zh ? '聚焦时高亮 2px 主色调内描边，保持零阴影。' : '2px focus ring, zero shadow.',
                  onChanged: (v) => setState(() => _name = v),
                ),
                const SizedBox(height: 12),
                VlInput(
                  value: _search,
                  shape: VlInputShape.pill,
                  prefixIcon: 'search',
                  label: zh ? '胶囊搜索框（shape: pill）' : 'Pill Search Input',
                  placeholder: zh ? '输入关键词…' : 'Search keywords…',
                  clearable: true,
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 12),
                VlSelect<String>(
                  value: _route,
                  label: zh ? '全自绘 Select 下拉（图标与副标题）' : 'Custom Select',
                  options: [
                    VlSelectOption(
                      value: 'oral',
                      label: zh ? '口服 · Oral' : 'Oral',
                      description: zh ? 'Bateman 一室胃肠道吸收模型' : '1-comp Bateman model',
                      icon: 'pill',
                      badge: zh ? '常规' : 'STD',
                    ),
                    VlSelectOption(
                      value: 'sublingual',
                      label: zh ? '舌下 · Sublingual' : 'Sublingual',
                      description: zh ? '黏膜快速首过绕过吸收' : 'Rapid mucosal absorption',
                      icon: 'sparkles',
                      badge: zh ? '快效' : 'FAST',
                    ),
                    VlSelectOption(
                      value: 'im',
                      label: zh ? '肌内注射 · IM' : 'Intramuscular (IM)',
                      description: zh ? '双相缓释长周期稳态曲线' : 'Biphasic depot release',
                      icon: 'curve',
                      badge: zh ? '推荐' : 'REC',
                    ),
                    VlSelectOption(
                      value: 'gel',
                      label: zh ? '透皮凝胶 · Gel' : 'Transdermal Gel',
                      description: zh ? '平滑皮肤储库释放曲线' : 'Smooth dermal depot',
                      icon: 'flask',
                    ),
                  ],
                  onChanged: (v) => setState(() => _route = v),
                ),
                const SizedBox(height: 12),
                VlSelect<String>(
                  value: _model,
                  searchable: true,
                  label: zh ? '可搜索自绘 Select' : 'Searchable Select',
                  options: [
                    VlSelectOption(
                      value: 'one_compartment',
                      label: zh ? '一室模型 (Bateman)' : '1-Compartment',
                      badge: '1C',
                    ),
                    VlSelectOption(
                      value: 'two_compartment',
                      label: zh ? '二室模型 (精确特征根)' : '2-Compartment',
                      badge: '2C',
                    ),
                    VlSelectOption(
                      value: 'three_compartment',
                      label: zh ? '三室深层储库模型' : '3-Compartment Depot',
                      badge: '3C',
                    ),
                    VlSelectOption(
                      value: 'ou_kalman',
                      label: zh ? 'OU-卡尔曼混合平滑' : 'OU-Kalman Smoother',
                      badge: 'ML',
                    ),
                  ],
                  onChanged: (v) => setState(() => _model = v),
                ),
                const SizedBox(height: 12),
                VlFieldLabel(zh ? '动态标签输入框（VlTagInput）' : 'Tag Input (VlTagInput)'),
                VlTagInput(
                  tags: _tags,
                  onChanged: (next) => setState(() => _tags = next),
                ),
                const SizedBox(height: 12),
                VlInput(
                  value: _errorInput,
                  label: zh ? '错误校验状态' : 'Error Validation State',
                  placeholder: zh ? '输入空值将显示错误态' : 'Leave empty to see error',
                  error: _errorInput.trim().isEmpty
                      ? (zh ? '此字段不能为空（演示错误描边）' : 'Field is required')
                      : null,
                  onChanged: (v) => setState(() => _errorInput = v),
                ),
                const SizedBox(height: 12),
                VlTextarea(
                  value: _bio,
                  label: zh ? '多行备注文本' : 'Multiline Textarea',
                  minLines: 3,
                  onChanged: (v) => setState(() => _bio = v),
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '开关、选择组、滑杆与文件拖拽区' : 'Switches, Radios, Sliders & Dropzone',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSwitch(
                  value: _switchA,
                  label: zh ? '启用桌面端多标签栏' : 'Enable Desktop Tab Bar',
                  description: zh
                      ? '在工作台顶部展示已打开文档标签页'
                      : 'Show open document tabs across the top bar',
                  onChanged: (v) => setState(() => _switchA = v),
                ),
                const SizedBox(height: 10),
                VlSwitch(
                  value: _switchB,
                  tone: VlTone.secondary,
                  label: zh ? '启用本地通知提醒' : 'Enable Local Reminders',
                  description: zh
                      ? '到达周期时间后触发系统通知'
                      : 'Send scheduled local notifications for doses',
                  onChanged: (v) => setState(() => _switchB = v),
                ),
                const VlSectionDivider(top: 12, bottom: 12),
                VlCheckbox(
                  value: _checkA,
                  label: zh ? '忽略正则大小写 (i)' : 'Case-insensitive regex (i)',
                  onChanged: (v) => setState(() => _checkA = v),
                ),
                const SizedBox(height: 8),
                VlCheckbox(
                  value: _checkB,
                  label: zh ? '打开新篇章时自动折叠旧章节' : 'Auto-collapse previous chapters',
                  onChanged: (v) => setState(() => _checkB = v),
                ),
                const SizedBox(height: 8),
                VlCheckbox(
                  value: _checkIndet,
                  label: zh ? '附加选项' : 'Additional option',
                  onChanged: (v) => setState(() => _checkIndet = v),
                ),
                const VlSectionDivider(top: 12, bottom: 12),
                VlRadioGroup<String>(
                  value: _radioVal,
                  variant: VlRadioVariant.card,
                  options: [
                    VlRadioOption(
                      value: 'ou',
                      label: zh ? 'OU-卡尔曼平滑模型' : 'OU-Kalman Smoother',
                      description: zh
                          ? '基于 Ornstein-Uhlenbeck 过程的连续置信区间估计'
                          : 'Continuous confidence band estimation',
                    ),
                    VlRadioOption(
                      value: 'ratio',
                      label: zh ? '分段比率线性插值' : 'Piecewise Ratio Scaling',
                      description: zh
                          ? '适用于少量离散实测值的快速校准'
                          : 'Fast calibration for sparse lab samples',
                    ),
                  ],
                  onChanged: (v) => setState(() => _radioVal = v),
                ),
                const SizedBox(height: 12),
                VlSlider(
                  value: _weight,
                  min: 35,
                  max: 120,
                  label: zh ? '生理体重参数' : 'Body Weight',
                  unit: ' kg',
                  onChanged: (v) => setState(() => _weight = v),
                ),
                const SizedBox(height: 10),
                VlSlider(
                  value: _ratio,
                  min: 20,
                  max: 65,
                  tone: VlTone.secondary,
                  label: zh ? '双栏分屏比例' : 'Split Ratio',
                  unit: '%',
                  onChanged: (v) => setState(() => _ratio = v),
                ),
                const SizedBox(height: 12),
                VlFileDropzone(
                  fileName: _fileName,
                  title: zh ? '拖拽或点击导入 JSON / Markdown 备份' : 'Drop or tap to import JSON backup',
                  subtitle: zh ? '支持本地选择展示文件名与清除管理' : 'Supports local selection and clearing',
                  onTapUpload: () {
                    setState(() => _fileName = 'valence-backup-2026-11-26.json');
                    widget.toast.show(
                      zh ? '已选中示例备份文件' : 'Sample backup selected',
                      tone: VlToastTone.info,
                    );
                  },
                  onClearFile: () => setState(() => _fileName = null),
                ),
                const SizedBox(height: 12),
                VlButton(
                  variant: VlButtonVariant.primary,
                  icon: 'check',
                  block: true,
                  onPressed: () {
                    if (_name.trim().isEmpty) {
                      widget.toast.show(
                        zh ? '请先填写名称' : 'Please enter a name first',
                        tone: VlToastTone.error,
                      );
                      return;
                    }
                    widget.toast.show(
                      zh
                          ? '已保存配置：$_name（${_fmtDate(_pickedDate)} ${_fmtTime(_pickedTime)}）'
                          : 'Saved: $_name (${_fmtDate(_pickedDate)} ${_fmtTime(_pickedTime)})',
                      tone: VlToastTone.success,
                    );
                  },
                  child: Text(zh ? '提交表单示例' : 'Submit Form'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Calendar + Analog Clock Time Picker Showcase
        VlCard(
          title: zh
              ? '自绘日历、拨动式时钟表盘与日期时间组合选择器'
              : 'Custom Calendar, Analog Clock Dial & DateTime Pickers',
          subtitle: zh
              ? 'Material 风格自绘表盘（支持指针拖拽拨动小时/分钟、24H 内外双圈与 12H AM/PM）+ 扁平日历网格'
              : 'Interactive 24h dual-ring & 12h AM/PM analog clock dials paired with flat calendar grid.',
          accentSide: VlCardAccentSide.top,
          accentTone: VlTone.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DemoResponsiveGrid(
                minItemWidth: 220,
                gap: 10,
                children: [
                  VlDatePicker(
                    value: _pickedDate,
                    label: zh ? '弹出式自绘日期框（VlDatePicker）' : 'Date Picker',
                    onChanged: (d) {
                      if (d != null) setState(() => _pickedDate = d);
                    },
                  ),
                  VlDateTimePicker(
                    value: _pickedDateTime,
                    label: zh ? '日期时间一体框（VlDateTimePicker）' : 'DateTime Picker',
                    onChanged: (dt) => setState(() => _pickedDateTime = dt),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DemoResponsiveGrid(
                minItemWidth: 280,
                gap: 12,
                children: [
                  _PickerPanel(
                    title: zh ? '内联自绘日历（VlCalendar）' : 'Inline VlCalendar',
                    value: _fmtDate(_pickedDate),
                    child: VlCalendar(
                      embedded: true,
                      selectedDate: _pickedDate,
                      onSelectDate: (d) => setState(() => _pickedDate = d),
                    ),
                  ),
                  _PickerPanel(
                    title: zh ? '24H 双圈拨动表盘（VlTimePicker）' : '24H Dual-Ring Dial',
                    value: _fmtTime(_dial24),
                    child: VlTimePicker(
                      embedded: true,
                      hour: _dial24.hour,
                      minute: _dial24.minute,
                      onChanged: (h, m) => setState(
                        () => _dial24 = TimeOfDay(hour: h, minute: m),
                      ),
                    ),
                  ),
                  _PickerPanel(
                    title: zh ? '快捷拨动表盘 #2' : 'Interactive Dial #2',
                    value: _fmtTime(_dial12),
                    child: VlTimePicker(
                      embedded: true,
                      hour: _dial12.hour,
                      minute: _dial12.minute,
                      onChanged: (h, m) => setState(
                        () => _dial12 = TimeOfDay(hour: h, minute: m),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Form state: $_route · $_model · ${_weight.round()}kg · ${_ratio.round()}%',
          style: TextStyle(color: t.textMuted, fontSize: 11),
        ),
      ],
    );
  }
}

class _PickerPanel extends StatelessWidget {
  const _PickerPanel({
    required this.title,
    required this.value,
    required this.child,
  });

  final String title;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.bgElevated,
        border: Border.all(color: t.dividerHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: t.primary.text,
                  fontSize: 11,
                  fontFamily: 'Consolas',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// 8. NavigationView — ActivityBar, SideNav, NavRail, BottomDock, TabBar, Tabs, Breadcrumb, Pagination, TitleBar, StatusBar & Steps
class DemoNavigationView extends StatefulWidget {
  const DemoNavigationView({super.key, required this.locale});

  final VlLocale locale;

  @override
  State<DemoNavigationView> createState() => _DemoNavigationViewState();
}

class _DemoNavigationViewState extends State<DemoNavigationView> {
  String _actActive = 'explorer';
  bool _actExpanded = false;
  String _sideActive = 'ch1-s2';
  String _dockCapsule = 'curve';
  String _dockBar = 'home';
  String _railTab = 'curve';
  String _subTab = 'calibration';
  int _page = 3;
  int _step = 1;
  int _tabSeq = 1;
  String _activeTabId = 'curve';
  final List<VlTabItem> _demoTabs = [
    const VlTabItem(
      id: 'curve',
      title: '浓度曲线',
      subtitle: 'PK',
      icon: 'curve',
      pinned: true,
    ),
    const VlTabItem(
      id: 'ev',
      title: 'Estradiol Valerate',
      subtitle: 'HRT',
      icon: 'flask',
      secondaryTone: true,
    ),
    const VlTabItem(
      id: 'plan',
      title: '常规 5 日周期',
      subtitle: 'PLAN',
      icon: 'calendar',
      secondaryTone: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final zh = isZhLocale(widget.locale);

    final actTop = [
      VlActivityItem(
        id: 'explorer',
        icon: 'files',
        label: zh ? '资源管理器' : 'Explorer',
      ),
      VlActivityItem(
        id: 'search',
        icon: 'search',
        label: zh ? '全文搜索' : 'Search',
        badge: '3',
      ),
      VlActivityItem(
        id: 'plans',
        icon: 'calendar',
        label: zh ? '周期方案' : 'Plans',
      ),
    ];
    final actBottom = [
      VlActivityItem(
        id: 'comment',
        icon: 'comment',
        label: zh ? '评论面板' : 'Comments',
        secondaryTone: true,
      ),
      VlActivityItem(
        id: 'settings',
        icon: 'settings',
        label: zh ? '工作台设置' : 'Settings',
      ),
    ];

    final capsuleItems = [
      VlDockItem(id: 'curve', label: zh ? '曲线' : 'Curve', icon: 'curve'),
      VlDockItem(
        id: 'records',
        label: zh ? '记录' : 'Records',
        icon: 'clock',
        badge: '4',
      ),
      VlDockItem(
        id: 'calibration',
        label: zh ? '校准' : 'Calib',
        icon: 'biotech',
      ),
    ];
    final barItems = [
      VlDockItem(id: 'home', label: zh ? '首页' : 'Home', icon: 'home'),
      VlDockItem(id: 'explore', label: zh ? '探索' : 'Explore', icon: 'compass'),
      VlDockItem(id: 'archive', label: zh ? '归档' : 'Archive', icon: 'archive'),
      VlDockItem(id: 'user', label: zh ? '我的' : 'Profile', icon: 'user'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoTwoCol(
          left: VlCard(
            title: zh ? '侧面活动栏 · 工作台式（VlActivityBar）' : 'Workbench ActivityBar',
            subtitle: zh
                ? '激活态由 0px 纯方变形为正圆 + 左侧强调条'
                : 'Active square-to-circle morph with left accent indicator.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.primary,
            extra: VlSwitch(
              value: _actExpanded,
              size: VlSwitchSize.sm,
              label: zh ? '展开标签' : 'Labels',
              onChanged: (v) => setState(() => _actExpanded = v),
            ),
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                color: t.bgBase,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Row(
                children: [
                  VlActivityBar(
                    items: actTop,
                    bottomItems: actBottom,
                    activeId: _actActive,
                    expanded: _actExpanded,
                    onSelect: (it) => setState(() => _actActive = it.id),
                  ),
                  Container(width: 1, color: t.dividerHairline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            zh ? '当前工作台分区：$_actActive' : 'Active section: $_actActive',
                            style: TextStyle(
                              color: t.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            zh
                                ? '点击左侧图标体验方圆变形与双色调区分，点击右上角开关可展开文本标签。'
                                : 'Tap icons to see square-to-circle morphing; toggle Labels to expand.',
                            style: TextStyle(
                              color: t.textSecondary,
                              fontSize: 12,
                              height: 1.5,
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
          right: VlCard(
            title: zh ? '侧边导航树（VlFolderSection + VlTreeFileRow）' : 'Collapsible SideNav Tree',
            subtitle: zh
                ? '采用高初速减速收起动效 + 3px 左侧激活条'
                : 'Decelerating collapse animation + 3px left active accent.',
            accentSide: VlCardAccentSide.left,
            accentTone: VlTone.secondary,
            child: Container(
              decoration: BoxDecoration(
                color: t.bgSurface,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Column(
                children: [
                  VlFolderSection(
                    label: zh ? '第 0 章 序幕' : 'Chapter 0 · Prologue',
                    count: 2,
                    defaultOpen: true,
                    showDivider: true,
                    child: Column(
                      children: [
                        VlTreeFileRow(
                          title: zh ? '幕 1 放出' : 'Scene 1 · Release',
                          icon: 'doc',
                          active: _sideActive == 'ch0-s1',
                          trailing: const [VlPillBadge(label: '3.2k')],
                          onTap: () => setState(() => _sideActive = 'ch0-s1'),
                        ),
                        VlTreeFileRow(
                          title: zh ? '第 0 章 全文' : 'Full Chapter',
                          icon: 'book',
                          active: _sideActive == 'ch0-full',
                          trailing: const [
                            VlPillBadge(label: '12k', tone: VlTone.secondary),
                          ],
                          onTap: () => setState(() => _sideActive = 'ch0-full'),
                        ),
                      ],
                    ),
                  ),
                  VlFolderSection(
                    label: zh ? '第 1 章 平原之上' : 'Chapter 1 · On the Plains',
                    count: 2,
                    defaultOpen: true,
                    child: Column(
                      children: [
                        VlTreeFileRow(
                          title: zh ? '幕 1 初遇' : 'Scene 1 · Encounter',
                          icon: 'doc',
                          active: _sideActive == 'ch1-s1',
                          trailing: const [VlPillBadge(label: '4.1k')],
                          onTap: () => setState(() => _sideActive = 'ch1-s1'),
                        ),
                        VlTreeFileRow(
                          title: zh ? '幕 2 晚风与信号' : 'Scene 2 · Evening Signal',
                          icon: 'doc',
                          active: _sideActive == 'ch1-s2',
                          trailing: const [VlPillBadge(label: '5.6k')],
                          onTap: () => setState(() => _sideActive = 'ch1-s2'),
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

        // BottomDock + NavRail
        VlCard(
          title: zh ? '底部导航栏（VlBottomDock）与竖向导轨（VlNavRail）' : 'BottomDock & NavRail',
          accentSide: VlCardAccentSide.top,
          accentTone: VlTone.primary,
          child: DemoTwoCol(
            left: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.bgElevated,
                border: Border.all(color: t.dividerHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          zh ? '悬浮纯胶囊模式 (capsule)' : 'Floating Capsule Dock',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      VlBadge(
                        tone: VlTone.primary,
                        child: Text(_dockCapsule),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  VlBottomDock(
                    activeId: _dockCapsule,
                    items: capsuleItems,
                    onSelect: (id) => setState(() => _dockCapsule = id),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          zh ? '嵌入式底栏 & VlNavRail' : 'Embedded Dock & NavRail',
                          style: TextStyle(
                            color: t.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      VlBadge(
                        tone: VlTone.secondary,
                        child: Text('$_dockBar · $_railTab'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  VlBottomDock(
                    embedded: true,
                    activeId: _dockBar,
                    items: barItems,
                    onSelect: (id) => setState(() => _dockBar = id),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 120,
                    child: Row(
                      children: [
                        VlNavRail(
                          items: actTop,
                          activeId: _railTab,
                          onSelect: (id) => setState(() => _railTab = id),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: VlSideNav(
                            items: actTop,
                            activeId: _railTab,
                            onSelect: (id) => setState(() => _railTab = id),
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

        // TabBar, Tabs, Breadcrumb, Pagination
        VlCard(
          title: zh
              ? '多标签栏（VlTabBar）、选项卡（VlTabs）、面包屑与分页'
              : 'TabBar, Tabs, Breadcrumb & Pagination',
          accentSide: VlCardAccentSide.left,
          accentTone: VlTone.secondary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: t.dividerHairline),
                ),
                child: VlTabBar(
                  tabs: _demoTabs,
                  activeId: _activeTabId,
                  onSelect: (id) => setState(() => _activeTabId = id),
                  onClose: (id) => setState(() {
                    _demoTabs.removeWhere((tab) => tab.id == id);
                    if (_activeTabId == id && _demoTabs.isNotEmpty) {
                      _activeTabId = _demoTabs.first.id;
                    }
                  }),
                  actions: VlButton(
                    size: VlButtonSize.xs,
                    variant: VlButtonVariant.primary,
                    icon: 'plus',
                    onPressed: () {
                      final id = 'doc-${_tabSeq++}';
                      setState(() {
                        _demoTabs.add(
                          VlTabItem(
                            id: id,
                            title: zh ? '新建文档 #${_tabSeq - 1}' : 'Doc #${_tabSeq - 1}',
                            subtitle: 'DOC',
                            icon: 'doc',
                          ),
                        );
                        _activeTabId = id;
                      });
                    },
                    child: Text(zh ? '新增标签' : 'Add Tab'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              VlTabs(
                activeValue: _subTab,
                items: [
                  VlDockItem(
                    id: 'calibration',
                    label: zh ? '血检校准' : 'Calibration',
                    icon: 'biotech',
                  ),
                  VlDockItem(
                    id: 'inspector',
                    label: zh ? '记录编辑' : 'Inspector',
                    icon: 'sliders',
                  ),
                  VlDockItem(
                    id: 'logs',
                    label: zh ? '计算日志' : 'Logs',
                    icon: 'terminal',
                  ),
                ],
                onChanged: (v) => setState(() => _subTab = v),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  VlBreadcrumb(
                    items: [
                      'ValanceUI',
                      zh ? '导航体系' : 'Navigation',
                      zh ? '面包屑与分页示例' : 'Breadcrumb & Pagination',
                    ],
                    onTap: (_) {},
                  ),
                  VlPagination(
                    page: _page,
                    totalPages: 7,
                    onChanged: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // TitleBar, StatusBar & Steps
        DemoTwoCol(
          left: VlCard(
            title: zh ? '顶栏（VlTitleBar）与状态栏（VlStatusBar）' : 'TitleBar & StatusBar',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: t.dividerHairline),
                  ),
                  child: VlTitleBar(
                    mode: VlTitleBarMode.desktop,
                    brandName: 'VALENCE',
                    brandTag: 'PREVIEW',
                    centerText: zh ? '第 1 章 / 幕 2 晚风与信号' : 'Ch.1 / Scene 2',
                    showLeftToggle: false,
                    showRightToggle: false,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: t.dividerHairline),
                  ),
                  child: VlStatusBar(
                    brand: 'VALANCE UI',
                    left: const [
                      VlBadge(
                        tone: VlTone.secondary,
                        size: VlBadgeSize.xs,
                        child: Text('v0.2.1'),
                      ),
                    ],
                    right: [
                      VlBadge(
                        tone: VlTone.primary,
                        size: VlBadgeSize.xs,
                        child: Text(zh ? '进度 68%' : '68%'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          right: VlCard(
            title: zh ? '步骤引导条（VlSteps）' : 'Step Indicator (VlSteps)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VlSteps(
                  current: _step,
                  steps: [
                    zh ? '色彩引擎' : 'Colors',
                    zh ? '几何装配' : 'Geometry',
                    zh ? '多端发布' : 'Deploy',
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.outline,
                      disabled: _step <= 0,
                      onPressed: () => setState(() => _step--),
                      child: Text(zh ? '上一步' : 'Prev'),
                    ),
                    const SizedBox(width: 8),
                    VlButton(
                      size: VlButtonSize.sm,
                      variant: VlButtonVariant.primary,
                      disabled: _step >= 2,
                      onPressed: () => setState(() => _step++),
                      child: Text(zh ? '下一步' : 'Next'),
                    ),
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
