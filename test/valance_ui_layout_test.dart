import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _shell(Widget child) {
  final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ctrl.materialTheme,
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(1200),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('renders split pane, drawer, dock sheet, pager and refresh', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _shell(
        SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 1000,
                height: 260,
                child: VlSplitPane(
                  left: const ColoredBox(color: Color(0xFFEFEAE2)),
                  center: const ColoredBox(color: Color(0xFFFDFCF9)),
                  right: const ColoredBox(color: Color(0xFFF7F6F2)),
                  rightVisible: true,
                  onLeftWidthChanged: (_) {},
                  onRightWidthChanged: (_) {},
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 500,
                height: 260,
                child: VlPushDrawer(
                  open: true,
                  onOpenChanged: (_) {},
                  drawer: const ColoredBox(
                    color: Color(0xFFF7F6F2),
                    child: Text('Drawer'),
                  ),
                  child: const ColoredBox(
                    color: Color(0xFFFDFCF9),
                    child: Text('Content'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 400,
                height: 320,
                child: VlDockSheet(
                  detent: VlDockDetent.half,
                  onDetentChanged: (_) {},
                  title: 'Sheet',
                  child: const Text('Sheet body'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 400,
                height: 200,
                child: VlSnapPager(
                  activeId: 'a',
                  pages: const [
                    VlSnapPage(
                      id: 'a',
                      child: Center(child: Text('Page A')),
                    ),
                    VlSnapPage(
                      id: 'b',
                      child: Center(child: Text('Page B')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 400,
                height: 200,
                child: VlPullRefresh(
                  onRefresh: () async {},
                  child: ListView(children: const [Text('Refreshable')]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('Drawer'), findsOneWidget);
    expect(find.text('Sheet body'), findsOneWidget);
    expect(find.text('Page A'), findsOneWidget);
    expect(find.text('Refreshable'), findsOneWidget);
  });
}
