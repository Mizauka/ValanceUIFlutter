import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

class _Catalog extends StatefulWidget {
  const _Catalog();

  @override
  State<_Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<_Catalog> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _input = TextEditingController(text: '2');
  final TextEditingController _textarea = TextEditingController(text: 'Notes');
  String _select = 'e2';
  String _segment = 'week';
  String _tab = 'pk';
  int _page = 2;
  bool _switch = false;
  bool _checked = true;
  String _radio = 'a';
  double _slider = 40;
  double _stepper = 2;
  List<String> _tags = ['HRT', 'Journal'];

  @override
  void dispose() {
    _scroll.dispose();
    _input.dispose();
    _textarea.dispose();
    super.dispose();
  }

  Widget _section(String title, List<Widget> children) {
    final t = context.vl;
    final scale = context.vlScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: t.textPrimary,
            fontSize: scale.fontBase,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
        const SizedBox(height: 26),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime(2026, 11, 28, 9, 30);
    return Scaffold(
      body: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('Primitives', [
              const VlAvatar(name: 'Valence', status: VlAvatarStatus.online),
              const VlAvatar(
                name: 'E2',
                size: VlAvatarSize.lg,
                m3Shape: M3ShapeName.flower,
              ),
              const VlKbd('Ctrl + B'),
              const VlDivider(),
              const VlBadge(child: Text('PK')),
              VlTag(
                closable: true,
                icon: 'pill',
                child: const Text('Oral 2 mg'),
                onClose: () {},
              ),
              const VlColorSwatch(name: 'E2 blue', hex: '#565CC2'),
            ]),
            _section('Data display', [
              const VlAlert(
                title: 'Interaction',
                icon: 'warning',
                tone: VlTone.warning,
                child: Text('Compounding sedation risks.'),
              ),
              const VlProgress(value: 62, showLabel: true),
              const VlSkeleton(width: 150),
              const VlBadge(
                tone: VlTone.danger,
                variant: VlBadgeVariant.solid,
                child: Text('High'),
              ),
              const VlStatTile(
                title: 'E2',
                value: '218.4 pg/mL',
                subtitle: 'Steady state',
                badge: 'Target',
                icon: 'curve',
              ),
              const VlEmptyState(
                compact: true,
                title: 'No records',
                description: 'Add a dose to begin.',
                ctaLabel: 'Add',
              ),
              VlTable(
                columns: const [
                  VlTableColumn(key: 'name', label: 'Name'),
                  VlTableColumn(key: 'value', label: 'Value', align: TextAlign.right),
                ],
                rows: const [
                  {'name': 'E2', 'value': '218.4'},
                  {'name': 'DXM', 'value': '190.5'},
                ],
                striped: true,
                compact: true,
              ),
              const VlTimeline(
                items: [
                  VlTimelineItem(
                    title: 'Dose recorded',
                    time: '09:30',
                    subtitle: '2 mg oral',
                    m3Shape: M3ShapeName.clover4,
                  ),
                  VlTimelineItem(
                    title: 'Lab sample',
                    time: '07:00',
                    tone: VlTone.secondary,
                  ),
                ],
              ),
            ]),
            _section('Forms', [
              SizedBox(
                width: 220,
                child: VlInput(
                  controller: _input,
                  label: 'Dose (mg)',
                  placeholder: '0.0',
                ),
              ),
              SizedBox(
                width: 220,
                child: VlTextarea(
                  controller: _textarea,
                  label: 'Notes',
                  minLines: 2,
                  maxLines: 3,
                ),
              ),
              SizedBox(
                width: 200,
                child: VlSelect<String>(
                  value: _select,
                  label: 'Compound',
                  searchable: true,
                  options: const [
                    VlSelectOption(value: 'e2', label: 'Estradiol'),
                    VlSelectOption(value: 'dxm', label: 'Dextromethorphan'),
                    VlSelectOption(value: 'oxa', label: 'Oxazepam'),
                  ],
                  onChanged: (value) => setState(() => _select = value),
                ),
              ),
              VlSwitch(
                value: _switch,
                label: 'Reminder',
                onChanged: (value) => setState(() => _switch = value),
              ),
              VlCheckbox(
                value: _checked,
                label: 'Include labs',
                onChanged: (value) => setState(() => _checked = value),
              ),
              VlRadioGroup<String>(
                value: _radio,
                direction: Axis.horizontal,
                options: const [
                  VlRadioOption(value: 'a', label: 'A'),
                  VlRadioOption(value: 'b', label: 'B'),
                ],
                onChanged: (value) => setState(() => _radio = value),
              ),
              SizedBox(
                width: 220,
                child: VlSlider(
                  value: _slider,
                  label: 'Intensity',
                  onChanged: (value) => setState(() => _slider = value),
                ),
              ),
              VlStepper(
                value: _stepper,
                label: 'Weight',
                unit: 'kg',
                onChanged: (value) => setState(() => _stepper = value),
              ),
              VlSegmentedControl<String>(
                value: _segment,
                options: const [
                  VlSegmentOption(value: 'day', label: 'Day'),
                  VlSegmentOption(value: 'week', label: 'Week'),
                  VlSegmentOption(value: 'month', label: 'Month'),
                ],
                onChanged: (value) => setState(() => _segment = value),
              ),
              SizedBox(
                width: 260,
                child: VlTagInput(
                  tags: _tags,
                  onChanged: (tags) => setState(() => _tags = tags),
                ),
              ),
              SizedBox(
                width: 300,
                child: VlFileDropzone(
                  fileName: 'backup.json',
                  onTapUpload: () {},
                  onClearFile: () {},
                ),
              ),
              VlCalendar(
                selectedDate: now,
                onSelectDate: (_) {},
              ),
              VlTimePicker(
                hour: 9,
                minute: 30,
                onChanged: (hour, minute) {},
              ),
              VlDatePicker(
                value: now,
                label: 'Date',
                onChanged: (_) {},
              ),
              VlDateTimePicker(
                value: now,
                label: 'Date & time',
                onChanged: (_) {},
              ),
            ]),
            _section('Navigation', [
              SizedBox(
                width: 420,
                child: VlTabs(
                  items: const [
                    VlDockItem(id: 'pk', icon: 'curve', label: 'PK'),
                    VlDockItem(id: 'labs', icon: 'biotech', label: 'Labs'),
                  ],
                  activeValue: _tab,
                  onChanged: (value) => setState(() => _tab = value),
                ),
              ),
              const VlBreadcrumb(items: ['Home', 'Journal', 'Detail']),
              VlPagination(
                page: _page,
                totalPages: 6,
                onChanged: (value) => setState(() => _page = value),
              ),
              const VlSteps(
                steps: ['Dose', 'Labs', 'Review'],
                current: 1,
              ),
              SizedBox(
                width: 220,
                child: VlSideNav(
                  items: const [
                    VlActivityItem(id: 'pk', icon: 'curve', label: 'PK'),
                    VlActivityItem(id: 'labs', icon: 'biotech', label: 'Labs'),
                  ],
                  activeId: 'pk',
                  onSelect: (_) {},
                ),
              ),
              SizedBox(
                height: 260,
                child: VlNavRail(
                  items: const [
                    VlActivityItem(id: 'pk', icon: 'curve', label: 'PK'),
                    VlActivityItem(id: 'labs', icon: 'biotech', label: 'Labs'),
                  ],
                  activeId: 'pk',
                  onSelect: (_) {},
                ),
              ),
              SizedBox(
                width: 320,
                child: VlBottomDock(
                  items: const [
                    VlDockItem(id: 'pk', icon: 'curve', label: 'Curves'),
                    VlDockItem(id: 'log', icon: 'clock', label: 'Logs'),
                    VlDockItem(id: 'lab', icon: 'biotech', label: 'Labs'),
                  ],
                  activeId: 'pk',
                  onSelect: (_) {},
                ),
              ),
              SizedBox(
                width: 520,
                child: VlTabBar(
                  tabs: const [
                    VlTabItem(id: 'curve', title: 'Curve', icon: 'curve'),
                    VlTabItem(id: 'plan', title: 'Plan', icon: 'calendar'),
                  ],
                  activeId: 'curve',
                  onSelect: (_) {},
                ),
              ),
              const VlStatusBar(
                left: [Text('3 PK')],
                right: [Text('FDFCF9')],
              ),
            ]),
            _section('Surfaces', [
              SizedBox(
                width: 320,
                child: VlCard(
                  title: 'Card',
                  subtitle: 'Flat surface',
                  child: const Text('Card body'),
                ),
              ),
              SizedBox(
                width: 320,
                height: 160,
                child: VlPanel(
                  title: 'Panel',
                  child: const Text('Panel body'),
                ),
              ),
              SizedBox(
                width: 320,
                child: VlAccordion(
                  title: 'Accordion',
                  defaultOpen: true,
                  child: const Text('Accordion body'),
                ),
              ),
              VlBackTop(controller: _scroll),
            ]),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('renders the full control catalog without layout exceptions',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ctrl.materialTheme,
        home: VlScaleScope(
          scale: VlScaleMetrics.fromWidth(1280),
          child: const _Catalog(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.byType(VlInput), findsWidgets);
    expect(find.byType(VlSelect<String>), findsOneWidget);
    expect(find.byType(VlCalendar), findsOneWidget);
    expect(find.byType(VlTabs), findsOneWidget);
    expect(find.byType(VlBottomDock), findsOneWidget);
    expect(find.byType(VlTable), findsOneWidget);
  });
}
