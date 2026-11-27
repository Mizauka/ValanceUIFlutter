import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _host(Widget child) {
  final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ctrl.materialTheme,
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(900),
      child: Scaffold(body: child),
    ),
  );
}

class _PagerHost extends StatefulWidget {
  const _PagerHost();
  @override
  State<_PagerHost> createState() => _PagerHostState();
}

class _PagerHostState extends State<_PagerHost> {
  String _active = 'a';
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        VlButton(
          onPressed: () => setState(() => _active = 'b'),
          child: const Text('switch'),
        ),
        Expanded(
          child: VlSnapPager(
            activeId: _active,
            pages: const [
              VlSnapPage(id: 'a', child: Center(child: Text('Page A'))),
              VlSnapPage(id: 'b', child: Center(child: Text('Page B'))),
            ],
          ),
        ),
      ],
    );
  }
}

class _DrawerHost extends StatefulWidget {
  const _DrawerHost();
  @override
  State<_DrawerHost> createState() => _DrawerHostState();
}

class _DrawerHostState extends State<_DrawerHost> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        VlButton(
          onPressed: () => setState(() => _open = true),
          child: const Text('open drawer'),
        ),
        Expanded(
          child: VlPushDrawer(
            open: _open,
            onOpenChanged: (value) => setState(() => _open = value),
            drawer: const ColoredBox(
              color: Color(0xFFEAE7E0),
              child: Center(child: Text('Drawer content')),
            ),
            child: const Center(child: Text('Main content')),
          ),
        ),
      ],
    );
  }
}

void main() {
  testWidgets('snap pager cross-fades and settles on the new page',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(const _PagerHost()));
    expect(find.text('Page A'), findsOneWidget);

    await tester.tap(find.text('switch'));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('Page A'), findsOneWidget);
    expect(find.text('Page B'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Page A'), findsNothing);
    expect(find.text('Page B'), findsOneWidget);
  });

  testWidgets('push drawer animates in and reports open state',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(const _DrawerHost()));
    expect(find.text('Drawer content'), findsNothing);

    await tester.tap(find.text('open drawer'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('Drawer content'), findsOneWidget);
  });

  testWidgets('theme ripple settles to the new theme without errors',
      (tester) async {
    final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VlThemeRippleHost(
            controller: ctrl,
            child: const Center(child: Text('theme host')),
          ),
        ),
      ),
    );
    ctrl.setThemePreference(
      VlThemePreference.dark,
      origin: const Offset(100, 100),
    );
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 600));
    expect(ctrl.resolvedTheme, VlResolvedTheme.dark);
    expect(tester.takeException(), isNull);
  });
}
