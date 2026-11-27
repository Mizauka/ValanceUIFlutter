import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

Future<void> _loadSystemFonts() async {
  Future<void> load(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }

  await load('Roboto', r'C:\Windows\Fonts\simhei.ttf');
  await load('Microsoft YaHei UI', r'C:\Windows\Fonts\simhei.ttf');
  await load('Segoe UI', r'C:\Windows\Fonts\segoeui.ttf');
}

Widget _buildGallery(VlThemeController ctrl) {
  return ListenableBuilder(
    listenable: ctrl,
    builder: (context, _) {
      return MaterialApp(
        key: ValueKey(ctrl.resolvedTheme),
        debugShowCheckedModeBanner: false,
        theme: ctrl.materialTheme,
        themeAnimationDuration: Duration.zero,
        home: VlScaleScope(
          scale: VlScaleMetrics.fromWidth(1120),
          child: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VlTitleBar(
                  brandName: 'VALENCE UI',
                  brandTag: 'FLUTTER M3',
                  centerText: 'Flat Geometric Gallery · 2026',
                  centerActive: true,
                  leftActive: true,
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VlActivityBar(
                        items: const [
                          VlActivityItem(id: 'pk', icon: 'curve', label: '曲线'),
                          VlActivityItem(
                            id: 'pill',
                            icon: 'pill',
                            label: '用药',
                            badge: '3',
                          ),
                          VlActivityItem(
                            id: 'pal',
                            icon: 'palette',
                            label: '配色',
                          ),
                        ],
                        bottomItems: const [
                          VlActivityItem(
                            id: 'set',
                            icon: 'settings',
                            label: '设置',
                          ),
                        ],
                        activeId: 'pk',
                        onSelect: (_) {},
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Expanded(
                                    child: VlStatTile(
                                      title: '雌二醇 E2',
                                      value: '218.4 pg/mL',
                                      subtitle: '稳态峰值 245 · 11/28',
                                      badge: '目标区间',
                                      m3Shape: M3ShapeName.clover4,
                                      icon: 'curve',
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: VlStatTile(
                                      title: '药物相互作用',
                                      value: '安全 · Safe',
                                      subtitle: '最近 24h 无高风险冲突',
                                      badge: 'DDI',
                                      tone: VlTone.secondary,
                                      badgeTone: VlTone.primary,
                                      m3Shape: M3ShapeName.sunny,
                                      icon: 'check-circle',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  VlButton(
                                    variant: VlButtonVariant.primary,
                                    icon: 'plus',
                                    onPressed: () {},
                                    child: const Text('新增记录'),
                                  ),
                                  VlButton(
                                    variant: VlButtonVariant.secondary,
                                    shape: VlButtonShape.pill,
                                    icon: 'flask',
                                    onPressed: () {},
                                    child: const Text('血检校准'),
                                  ),
                                  VlButton(
                                    variant: VlButtonVariant.outline,
                                    onPressed: () {},
                                    child: const Text('导出档案'),
                                  ),
                                  const VlBadge(
                                    tone: VlTone.primary,
                                    dot: true,
                                    child: Text('Live PK'),
                                  ),
                                  const VlTag(
                                    tone: VlTone.secondary,
                                    active: true,
                                    icon: 'pill',
                                    child: Text('舌下 · 2mg'),
                                  ),
                                  for (final sh in const [
                                    M3ShapeName.clover4,
                                    M3ShapeName.cookie7,
                                    M3ShapeName.flower,
                                    M3ShapeName.sunny,
                                    M3ShapeName.heart,
                                  ])
                                    VlShape(
                                      shape: sh,
                                      size: 30,
                                      tone: VlTone.primary,
                                      variant: VlShapeVariant.soft,
                                      child: const VlIcon('sparkles', size: 12),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: VlSegmentedControl<String>(
                                      value: 'week',
                                      fullWidth: true,
                                      options: const [
                                        VlSegmentOption(value: 'day', label: '日'),
                                        VlSegmentOption(
                                          value: 'week',
                                          label: '周',
                                        ),
                                        VlSegmentOption(
                                          value: 'month',
                                          label: '月',
                                        ),
                                        VlSegmentOption(
                                          value: 'all',
                                          label: '全部',
                                        ),
                                      ],
                                      onChanged: (_) {},
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  VlSwitch(
                                    value: true,
                                    label: '日志模式',
                                    onChanged: (_) {},
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: Row(
                                  children: [
                                    const Expanded(
                                      flex: 3,
                                      child: VlLineChart(
                                        height: 240,
                                        series: [
                                          VlLineSeries(
                                            name: 'E2',
                                            points: [
                                              Offset(0, 42),
                                              Offset(4, 215),
                                              Offset(8, 178),
                                              Offset(12, 134),
                                              Offset(24, 72),
                                              Offset(48, 224),
                                              Offset(60, 148),
                                              Offset(72, 95),
                                            ],
                                          ),
                                          VlLineSeries(
                                            name: 'CPA',
                                            points: [
                                              Offset(0, 30),
                                              Offset(12, 120),
                                              Offset(24, 96),
                                              Offset(48, 84),
                                              Offset(72, 62),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: VlPalettePicker(
                                        themeController: ctrl,
                                        compact: true,
                                        showMonet: false,
                                        showPride: false,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const VlStatusBar(
                  brand: 'VALENCE UI',
                  left: [Text('Light/Dark Geometric Engine')],
                  right: [Text('Zero Shadows · 3-Geometry Law')],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadSystemFonts();
  });

  testWidgets('Render ValanceUI Light and Dark Golden Galleries', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1120, 680));

    final lightCtrl = VlThemeController(defaultTheme: VlThemePreference.light);
    await tester.pumpWidget(_buildGallery(lightCtrl));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/valance_ui_light.png'),
    );

    final darkCtrl = VlThemeController(defaultTheme: VlThemePreference.dark);
    await tester.pumpWidget(_buildGallery(darkCtrl));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/valance_ui_dark.png'),
    );
  });
}
