import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show MethodCall, SystemChannels;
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
  testWidgets('snap pager cross-fades and settles on the new page', (
    tester,
  ) async {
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

  testWidgets('push drawer animates in and reports open state', (tester) async {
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

  testWidgets('theme ripple settles to the new theme without errors', (
    tester,
  ) async {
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

  test('VlScaleScope only notifies when semantic tier metrics change', () {
    final w1280 = VlScaleScope(
      scale: VlScaleMetrics.fromWidth(1280),
      child: const SizedBox(),
    );
    final w1440 = VlScaleScope(
      scale: VlScaleMetrics.fromWidth(1440),
      child: const SizedBox(),
    );
    final w900 = VlScaleScope(
      scale: VlScaleMetrics.fromWidth(900),
      child: const SizedBox(),
    );

    expect(w1440.updateShouldNotify(w1280), isFalse);
    expect(w900.updateShouldNotify(w1280), isTrue);
  });

  testWidgets('VlSplitPane animates collapse and expand smoothly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var leftVisible = true;
    late void Function(VoidCallback) setHostState;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return VlSplitPane(
              leftVisible: leftVisible,
              left: const Center(child: Text('Left Panel')),
              center: const Center(child: Text('Center Workspace')),
            );
          },
        ),
      ),
    );
    expect(find.text('Left Panel'), findsOneWidget);

    setHostState(() => leftVisible = false);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    setHostState(() => leftVisible = true);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
    expect(find.text('Left Panel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VlSheet animates open/close and invokes onClosed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var open = true;
    var closedCount = 0;
    late void Function(VoidCallback) setHostState;

    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return Stack(
              children: [
                const Center(child: Text('Base')),
                VlSheet(
                  open: open,
                  title: 'Test Sheet',
                  onClose: () => setHostState(() => open = false),
                  onClosed: () => closedCount++,
                  child: const Center(child: Text('Body')),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Body'), findsOneWidget);

    setHostState(() => open = false);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Body'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(closedCount, 1);
    expect(find.text('Body'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'VlSegmentedControl slides pill thumb for intrinsic and fullWidth',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 300));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final fullWidth in [false, true]) {
        var val = 'a';
        late void Function(VoidCallback) setHostState;
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return Center(
                  child: VlSegmentedControl<String>(
                    value: val,
                    fullWidth: fullWidth,
                    options: const [
                      VlSegmentOption(value: 'a', label: 'Alpha'),
                      VlSegmentOption(value: 'b', label: 'Beta'),
                      VlSegmentOption(value: 'c', label: 'Gamma'),
                    ],
                    onChanged: (next) => setHostState(() => val = next),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          find.descendant(
            of: find.byType(VlSegmentedControl<String>),
            matching: find.byType(Positioned),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Beta'));
        await tester.pumpAndSettle();
        expect(val, 'b');

        await tester.tap(find.text('Gamma'));
        await tester.pumpAndSettle();
        expect(val, 'c');
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('VlToastOverlay animates in and out cleanly', (tester) async {
    final toast = VlToastController();
    addTearDown(toast.dispose);

    await tester.pumpWidget(
      _host(
        Stack(
          children: [
            const Center(child: Text('Main')),
            VlToastOverlay(controller: toast),
          ],
        ),
      ),
    );

    toast.show('Saved', duration: const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Saved'), findsOneWidget);

    toast.dismiss();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VlTransitionSwitcher handles fadeThrough and slideFadeV', (
    tester,
  ) async {
    for (final preset in [
      VlTransitionPreset.fadeThrough,
      VlTransitionPreset.slideFadeV,
    ]) {
      var activeKey = 'a';
      late void Function(VoidCallback) setHostState;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return VlTransitionSwitcher(
                key: ValueKey(preset),
                activeKey: activeKey,
                preset: preset,
                child: Text(activeKey.toUpperCase(), key: ValueKey(activeKey)),
              );
            },
          ),
        ),
      );
      expect(find.text('A'), findsOneWidget);

      setHostState(() => activeKey = 'b');
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('VlSelect opens inside viewport, selects, and closes cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var val = 'a';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => Center(
            child: SizedBox(
              width: 240,
              child: VlSelect<String>(
                value: val,
                searchable: true,
                options: const [
                  VlSelectOption(value: 'a', label: 'Option Alpha'),
                  VlSelectOption(value: 'b', label: 'Option Beta'),
                  VlSelectOption(value: 'c', label: 'Option Gamma'),
                ],
                onChanged: (next) => setState(() => val = next),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Option Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Option Beta'), findsOneWidget);

    await tester.tap(find.text('Option Beta'));
    await tester.pumpAndSettle();
    expect(val, 'b');
    expect(find.text('Option Gamma'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VlBottomDock and VlSegmentedControl scrub commits target tab', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var dockId = 'curve';
    var segId = 'a';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              VlSegmentedControl<String>(
                value: segId,
                options: const [
                  VlSegmentOption(value: 'a', label: 'Day'),
                  VlSegmentOption(value: 'b', label: 'Week'),
                  VlSegmentOption(value: 'c', label: 'Month'),
                ],
                onChanged: (next) => setState(() => segId = next),
              ),
              const SizedBox(height: 30),
              VlBottomDock(
                activeId: dockId,
                items: const [
                  VlDockItem(id: 'curve', icon: 'curve', label: 'Curve'),
                  VlDockItem(id: 'records', icon: 'clock', label: 'Logs'),
                  VlDockItem(id: 'help', icon: 'help-circle', label: 'Help'),
                ],
                onSelect: (next) => setState(() => dockId = next),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final segStart = tester.getCenter(find.text('Day'));
    final segEnd = tester.getCenter(find.text('Month'));
    await tester.dragFrom(segStart, segEnd - segStart);
    await tester.pumpAndSettle();
    expect(segId, 'c');

    final dockStart = tester.getCenter(find.text('Curve'));
    final dockEnd = tester.getCenter(find.text('Help'));
    await tester.dragFrom(dockStart, dockEnd - dockStart);
    await tester.pumpAndSettle();
    expect(dockId, 'help');
    expect(tester.takeException(), isNull);
  });

  testWidgets('button morph taxonomy matches Vue hover vs press rules', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 240,
                child: VlSegmentedControl<String>(
                  value: 'a',
                  variant: VlSegmentVariant.morphGrid,
                  options: const [
                    VlSegmentOption(value: 'a', label: 'ActiveOpt'),
                    VlSegmentOption(value: 'b', label: 'IdleOpt'),
                  ],
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(height: 16),
              VlButton(
                shape: VlButtonShape.morph,
                onPressed: () {},
                child: const Text('MorphBtn'),
              ),
              const SizedBox(height: 16),
              VlIconButton(
                icon: 'panel-left',
                morphOnHover: false,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    // 1. morphGrid idle option stays 0px rect on hover
    await mouse.moveTo(tester.getCenter(find.text('IdleOpt')));
    await tester.pumpAndSettle();
    final idleBox = tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text('IdleOpt'),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      (idleBox.decoration! as BoxDecoration).borderRadius,
      BorderRadius.zero,
    );

    // 2. VlButton(morph) morphs to pill radius (>0) on hover
    await mouse.moveTo(tester.getCenter(find.text('MorphBtn')));
    await tester.pumpAndSettle();
    final morphBox = tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text('MorphBtn'),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      ((morphBox.decoration! as BoxDecoration).borderRadius! as BorderRadius)
          .topLeft
          .x,
      greaterThan(0),
    );

    // 3. VlIconButton(morphOnHover: false) stays 0px on hover, morphs on press
    await mouse.moveTo(tester.getCenter(find.byType(VlIconButton)));
    await tester.pumpAndSettle();
    final iconHoverBox = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(VlIconButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(
      (iconHoverBox.decoration! as BoxDecoration).borderRadius,
      BorderRadius.zero,
    );

    final press = await tester.startGesture(
      tester.getCenter(find.byType(VlIconButton)),
    );
    await tester.pumpAndSettle();
    final iconPressBox = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(VlIconButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(
      ((iconPressBox.decoration! as BoxDecoration).borderRadius!
              as BorderRadius)
          .topLeft
          .x,
      greaterThan(0),
    );
    await press.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('VlSplitPane sash commits width once on drag end', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var leftW = 288.0;
    var commits = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => VlSplitPane(
            leftWidth: leftW,
            left: const Center(child: Text('Left')),
            center: const Center(child: Text('Center')),
            onLeftWidthChanged: (next) {
              commits++;
              setState(() => leftW = next);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sashFinder = find.byWidgetPredicate(
      (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeLeftRight,
    );
    final gesture = await tester.startGesture(tester.getCenter(sashFinder));
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(commits, 0);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(commits, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(commits, 1);
    expect(leftW, greaterThan(288.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('VlDockSheet animates detents and handles downward rubber-band', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var detent = VlDockDetent.docked;
    var navId = 'curve';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => Stack(
            fit: StackFit.expand,
            children: [
              const Center(child: Text('Stage')),
              VlDockSheet(
                detent: detent,
                onDetentChanged: (d) => setState(() => detent = d),
                title: 'Log Dose',
                badge: 'DOSE',
                navBar: VlBottomDock(
                  embedded: true,
                  activeId: navId,
                  items: const [
                    VlDockItem(id: 'curve', icon: 'curve', label: 'Curve'),
                    VlDockItem(id: 'logs', icon: 'clock', label: 'Logs'),
                  ],
                  onSelect: (id) => setState(() => navId = id),
                ),
                child: const SizedBox(
                  height: 300,
                  child: Center(child: Text('SheetBody')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Downward rubber-band past docked floor should not overflow
    await tester.drag(
      find.byKey(const ValueKey('vl-dock-trigger-btn')),
      const Offset(0, 80),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Tap detached trigger to open half, then cycle half -> full -> docked
    await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(detent, VlDockDetent.half);

    await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
    await tester.pumpAndSettle();
    expect(detent, VlDockDetent.full);

    await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
    await tester.pumpAndSettle();
    expect(detent, VlDockDetent.docked);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'VlSheet animates expandable full <-> half and theme ripple works',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      var full = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(500),
              child: Scaffold(
                body: VlThemeRippleHost(
                  controller: ctrl,
                  child: Stack(
                    children: [
                      Center(
                        child: VlSegmentedControl<VlThemePreference>(
                          value: ctrl.themePreference,
                          variant: VlSegmentVariant.morphGrid,
                          columns: 2,
                          options: const [
                            VlSegmentOption(
                              value: VlThemePreference.light,
                              label: 'Light',
                            ),
                            VlSegmentOption(
                              value: VlThemePreference.dark,
                              label: 'Dark',
                            ),
                          ],
                          onSelectWithOrigin: (pref, origin) =>
                              ctrl.setThemePreference(pref, origin: origin),
                          onChanged: (_) {},
                        ),
                      ),
                      VlSheet(
                        open: true,
                        title: 'ExpandSheet',
                        expandable: true,
                        full: full,
                        onToggleDetent: () => setState(() => full = !full),
                        onClose: () {},
                        child: const Center(child: Text('ExpandBody')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vl-sheet-detent-btn')));
      await tester.pumpAndSettle();
      expect(full, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlDockSheet keeps bottom dock fixed under keyboard, raises sheet height, and unfocuses on collapse',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var detent = VlDockDetent.half;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Center(child: Text('Stage')),
                    VlDockSheet(
                      detent: detent,
                      onDetentChanged: (d) => setState(() => detent = d),
                      title: 'Log Dose',
                      badge: 'DOSE',
                      navBar: VlBottomDock(
                        embedded: true,
                        activeId: 'curve',
                        items: const [
                          VlDockItem(
                            id: 'curve',
                            icon: 'curve',
                            label: 'Curve',
                          ),
                          VlDockItem(
                            id: 'logs',
                            icon: 'clock',
                            label: 'Logs',
                          ),
                        ],
                        onSelect: (_) {},
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: VlInput(
                          focusNode: focusNode,
                          placeholder: 'Dose mg',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      final dockRectBefore = tester.getRect(find.byType(VlBottomDock));
      final headerTopBefore = tester.getTopLeft(find.text('Log Dose')).dy;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      expect(find.byType(VlBottomDock), findsOneWidget);
      final dockRectAfter = tester.getRect(find.byType(VlBottomDock));
      final headerTopAfter = tester.getTopLeft(find.text('Log Dose')).dy;

      expect(dockRectAfter.bottom, closeTo(dockRectBefore.bottom, 0.5));
      expect(headerTopAfter, lessThan(headerTopBefore - 80));

      // Cycle half -> full -> docked via pill button; collapse dismisses focus.
      await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
      await tester.pumpAndSettle();
      expect(detent, VlDockDetent.full);
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
      await tester.pumpAndSettle();
      expect(detent, VlDockDetent.docked);
      expect(focusNode.hasFocus, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlSheet raises height under keyboard and unfocuses when close button is tapped',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var open = true;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Center(child: Text('Stage')),
                    VlSheet(
                      open: open,
                      title: 'Edit Lab',
                      expandable: true,
                      full: false,
                      onClose: () => setState(() => open = false),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: VlInput(
                          focusNode: focusNode,
                          placeholder: 'Lab value',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      final titleTopBefore = tester.getTopLeft(find.text('Edit Lab')).dy;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      final titleTopAfter = tester.getTopLeft(find.text('Edit Lab')).dy;
      expect(titleTopAfter, lessThan(titleTopBefore - 80));

      await tester.tap(find.byKey(const ValueKey('vl-sheet-detent-btn')));
      await tester.pumpAndSettle();
      expect(open, isFalse);
      expect(focusNode.hasFocus, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlWindowControls morphs to pure circle with themed colors and no transparent-black flicker on hover',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 300));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      final tokens = ctrl.tokens;

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ctrl.materialTheme,
          home: VlScaleScope(
            scale: VlScaleMetrics.fromWidth(1000),
            child: Scaffold(
              body: Center(
                child: VlWindowControls(
                  onMinimize: () {},
                  onToggleMaximize: () {},
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boxes = find.descendant(
        of: find.byType(VlWindowControls),
        matching: find.byType(AnimatedContainer),
      );
      expect(boxes, findsNWidgets(3));

      final expectedHoverColors = [
        tokens.primary.base,
        tokens.primary.base,
        tokens.danger.base,
      ];

      for (var i = 0; i < 3; i++) {
        final dec =
            tester.widget<AnimatedContainer>(boxes.at(i)).decoration!
                as BoxDecoration;
        expect(dec.borderRadius, BorderRadius.zero);
        expect(dec.color!.a, 0.0);
        // Idle transparent base must carry target RGB so Color.lerp never
        // interpolates through opaque/dark-gray black.
        expect(
          dec.color!.toARGB32() & 0x00FFFFFF,
          expectedHoverColors[i].toARGB32() & 0x00FFFFFF,
        );
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      for (var i = 0; i < 3; i++) {
        await mouse.moveTo(tester.getCenter(boxes.at(i)));
        await tester.pumpAndSettle();
        final dec =
            tester.widget<AnimatedContainer>(boxes.at(i)).decoration!
                as BoxDecoration;
        expect(dec.color, expectedHoverColors[i]);
        expect(dec.borderRadius, BorderRadius.circular(14.0));
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlWindowControls flush edge hit targets reach top/bottom/right edges without altering visual boxes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 300));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      final tokens = ctrl.tokens;
      var minTaps = 0;
      var maxTaps = 0;
      var closeTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ctrl.materialTheme,
          home: VlScaleScope(
            scale: VlScaleMetrics.fromWidth(1000),
            child: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: VlTitleBar(
                  mode: VlTitleBarMode.desktop,
                  rightPadding: 0,
                  right: VlWindowControls(
                    fillHeight: true,
                    edgeInsetLeft: 3,
                    edgeInsetRight: 7,
                    onMinimize: () => minTaps++,
                    onToggleMaximize: () => maxTaps++,
                    onClose: () => closeTaps++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boxes = find.descendant(
        of: find.byType(VlWindowControls),
        matching: find.byType(AnimatedContainer),
      );
      expect(boxes, findsNWidgets(3));

      // Visual boxes remain 28x28, 7px from top/bottom/right, 6px apart.
      final minVisual = tester.getRect(boxes.at(0));
      final maxVisual = tester.getRect(boxes.at(1));
      final closeVisual = tester.getRect(boxes.at(2));
      expect(minVisual.size, const Size(28, 28));
      expect(maxVisual.size, const Size(28, 28));
      expect(closeVisual.size, const Size(28, 28));
      expect(closeVisual.top, closeTo(7.0, 0.01));
      expect(closeVisual.bottom, closeTo(35.0, 0.01));
      expect(600.0 - closeVisual.right, closeTo(7.0, 0.01));
      expect(closeVisual.left - maxVisual.right, closeTo(6.0, 0.01));
      expect(maxVisual.left - minVisual.right, closeTo(6.0, 0.01));

      // Hovering extreme top-right corner (599.5, 0.5) triggers Close hover morph.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(10, 100));
      addTearDown(mouse.removePointer);

      await mouse.moveTo(const Offset(599.5, 0.5));
      await tester.pumpAndSettle();
      final closeDec =
          tester.widget<AnimatedContainer>(boxes.at(2)).decoration!
              as BoxDecoration;
      expect(closeDec.color, tokens.danger.base);
      expect(closeDec.borderRadius, BorderRadius.circular(14.0));

      // Tapping extreme top-right corner fires Close; top-edge above Max/Min fires Max/Min.
      await tester.tapAt(const Offset(599.5, 0.5));
      await tester.pumpAndSettle();
      expect(closeTaps, 1);

      await tester.tapAt(Offset(maxVisual.center.dx, 0.5));
      await tester.pumpAndSettle();
      expect(maxTaps, 1);

      await tester.tapAt(Offset(minVisual.center.dx, 41.5));
      await tester.pumpAndSettle();
      expect(minTaps, 1);

      // Inter-button gap midpoint belongs to adjacent buttons (zero dead gap).
      await tester.tapAt(Offset(maxVisual.right + 1.0, 21.0));
      await tester.pumpAndSettle();
      expect(maxTaps, 2);

      await tester.tapAt(Offset(closeVisual.left - 1.0, 21.0));
      await tester.pumpAndSettle();
      expect(closeTaps, 2);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlDockSheet floating state and fixed expanded state both keep safeBottom lift and list clearance',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);

      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      var detent = VlDockDetent.docked;
      late BuildContext sheetCtx;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Builder(
                  builder: (ctx) {
                    sheetCtx = ctx;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const Center(child: Text('Stage')),
                        VlDockSheet(
                          detent: detent,
                          onDetentChanged: (d) => setState(() => detent = d),
                          title: 'Log Dose',
                          badge: 'DOSE',
                          navBar: VlBottomDock(
                            embedded: true,
                            activeId: 'curve',
                            items: const [
                              VlDockItem(
                                id: 'curve',
                                icon: 'curve',
                                label: 'Curve',
                              ),
                              VlDockItem(
                                id: 'logs',
                                icon: 'clock',
                                label: 'Logs',
                              ),
                            ],
                            onSelect: (_) {},
                          ),
                          child: const SizedBox(height: 200),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Floating (docked): total bottomOffset = max(12, 24) = 24 (no excessive 12+24 gap).
      // Split nav pill & `+` circle both rest directly at bottom = 844 - 24 = 820.
      final floatingDockRect = tester.getRect(find.byType(VlBottomDock));
      expect(floatingDockRect.bottom, closeTo(820.0, 0.5));
      expect(
        VlDockSheet.dockedClearance(sheetCtx),
        greaterThan(844.0 - floatingDockRect.top),
      );

      // Fixed/expanded (half): VlBottomDock stays lifted above the 24dp gesture bar.
      detent = VlDockDetent.half;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Builder(
                  builder: (ctx) {
                    sheetCtx = ctx;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const Center(child: Text('Stage')),
                        VlDockSheet(
                          detent: detent,
                          onDetentChanged: (d) => setState(() => detent = d),
                          title: 'Log Dose',
                          badge: 'DOSE',
                          navBar: VlBottomDock(
                            embedded: true,
                            activeId: 'curve',
                            items: const [
                              VlDockItem(
                                id: 'curve',
                                icon: 'curve',
                                label: 'Curve',
                              ),
                              VlDockItem(
                                id: 'logs',
                                icon: 'clock',
                                label: 'Logs',
                              ),
                            ],
                            onSelect: (_) {},
                          ),
                          child: const SizedBox(height: 200),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Expanded (half): hidden nav capsule stays lifted above the 24dp gesture safe area.
      final fixedDockBottom = tester.getRect(find.byType(VlBottomDock)).bottom;
      expect(fixedDockBottom, lessThanOrEqualTo(844.0 - 24.0));

      // Tall 3-button nav (48dp > 36dp): floating dock lifts by 48dp and clearance grows.
      detent = VlDockDetent.docked;
      tester.view.padding = const FakeViewPadding(bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ctrl.materialTheme,
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Builder(
                  builder: (ctx) {
                    sheetCtx = ctx;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const Center(child: Text('Stage')),
                        VlDockSheet(
                          detent: detent,
                          onDetentChanged: (d) => setState(() => detent = d),
                          title: 'Log Dose',
                          badge: 'DOSE',
                          navBar: VlBottomDock(
                            embedded: true,
                            activeId: 'curve',
                            items: const [
                              VlDockItem(
                                id: 'curve',
                                icon: 'curve',
                                label: 'Curve',
                              ),
                              VlDockItem(
                                id: 'logs',
                                icon: 'clock',
                                label: 'Logs',
                              ),
                            ],
                            onSelect: (_) {},
                          ),
                          child: const SizedBox(height: 200),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final dock3BtnBottom = tester.getRect(find.byType(VlBottomDock)).bottom;
      expect(dock3BtnBottom, closeTo(844.0 - 12.0 - 48.0, 0.5));
      expect(VlDockSheet.dockedClearance(sheetCtx), greaterThan(130.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlTitleBar sidebar button is always circular, VlDockSheet expanded header is seamless with device top corners, and VlPushDrawer reveals stationary sunken sidebar with haptics',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments?.toString() ?? 'default');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final themeCtrl = VlThemeController(defaultTheme: VlThemePreference.light);
      var drawerOpen = false;
      var detent = VlDockDetent.full;
      final observedBackdropScales = <double>[];
      late StateSetter setHostState;

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeCtrl.materialTheme,
          home: VlScaleScope(
            scale: VlScaleMetrics.fromWidth(390),
            child: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return Scaffold(
                  body: VlPushDrawer(
                    open: drawerOpen,
                    contentCornerRadius: 42.0,
                    onOpenChanged: (v) => setState(() => drawerOpen = v),
                    drawerBackdropBuilder: (context, drawerScale) {
                      observedBackdropScales.add(drawerScale);
                      return Row(
                        key: const ValueKey('test-drawer-backdrop'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width:
                                VlActivityBar.resolvedWidth(context.vlScale) *
                                drawerScale,
                            child: ColoredBox(color: context.vl.bgActivity),
                          ),
                          Expanded(
                            child: ColoredBox(color: context.vl.bgSurface),
                          ),
                        ],
                      );
                    },
                    drawer: const SizedBox.expand(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text('STATIONARY_DRAWER'),
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Column(
                          children: [
                            VlTitleBar(
                              mode: VlTitleBarMode.mobile,
                              centerText: 'Home',
                              leftActive: drawerOpen,
                              onToggleLeft: () =>
                                  setState(() => drawerOpen = !drawerOpen),
                            ),
                            const Expanded(child: SizedBox.expand()),
                          ],
                        ),
                        VlDockSheet(
                          detent: detent,
                          onDetentChanged: (d) => setState(() => detent = d),
                          title: 'Record',
                          expandedBottomRadius: 42.0,
                          child: Center(
                            child: VlButton(
                              key: const ValueKey('test-primary-soft-btn'),
                              size: VlButtonSize.sm,
                              variant: VlButtonVariant.primarySoft,
                              shape: VlButtonShape.morph,
                              icon: 'check',
                              onPressed: () {},
                              child: const Text('QuickLog'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 0. VlButtonVariant.primarySoft stays flat 0px soft tint at rest,
      //    and morphs to pill + solid primary on mouse hover.
      final softBtnFinder = find.byKey(const ValueKey('test-primary-soft-btn'));
      expect(softBtnFinder, findsOneWidget);
      final idleSoftContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: softBtnFinder,
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final idleSoftDec = idleSoftContainer.decoration as BoxDecoration;
      expect(idleSoftDec.color, themeCtrl.tokens.primary.soft);
      expect(idleSoftDec.borderRadius, BorderRadius.zero);

      final hoverMouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await hoverMouse.addPointer(location: Offset.zero);
      addTearDown(hoverMouse.removePointer);
      await hoverMouse.moveTo(tester.getCenter(softBtnFinder));
      await tester.pumpAndSettle();
      final hoverSoftContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: softBtnFinder,
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final hoverSoftDec = hoverSoftContainer.decoration as BoxDecoration;
      expect(hoverSoftDec.color, themeCtrl.tokens.primary.base);
      expect(
        (hoverSoftDec.borderRadius! as BorderRadius).topLeft.x,
        greaterThan(0),
      );
      await hoverMouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();

      // 1. Mobile top-bar sidebar button is pure circular even when inactive.
      final sidebarBtnFinder = find.byWidgetPredicate(
        (w) => w is VlTitleToggleButton && w.icon == 'panel-left',
      );
      expect(sidebarBtnFinder, findsOneWidget);
      final sidebarBtn = tester.widget<VlTitleToggleButton>(sidebarBtnFinder);
      expect(sidebarBtn.circular, isTrue);
      final sidebarContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: sidebarBtnFinder,
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final sidebarDec = sidebarContainer.decoration as BoxDecoration;
      expect(
        sidebarDec.borderRadius,
        BorderRadius.circular(sidebarBtn.size / 2),
      );

      // 2. Expanded VlDockSheet uses concentric header top corners
      //    (`16 + 40 / 2 = 36.0`), independent of device bottom corners (42.0),
      //    and matches t.bgBase seamlessly (no distinct bgSurface header tint).
      final sheetClip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(VlDockSheet),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(
        sheetClip.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(36.0),
          bottom: Radius.circular(42.0),
        ),
      );
      final sheetSurface = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(VlDockSheet),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).color ==
                        themeCtrl.tokens.bgBase,
              ),
            )
            .first,
      );
      expect(
        (sheetSurface.decoration as BoxDecoration).color,
        themeCtrl.tokens.bgBase,
      );

      // Collapse sheet so we can open the drawer and inspect reveal-float + haptics.
      setHostState(() => detent = VlDockDetent.docked);
      await tester.pumpAndSettle();

      // 3. Open drawer via button -> emits lightImpact haptic, sidebar stays
      //    stationary while scaling up from recessed (<1.0) to 1.0 as main
      //    surface slides right.
      haptics.clear();
      setHostState(() => drawerOpen = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(haptics, contains('HapticFeedbackType.lightImpact'));

      final midTransform = tester.widget<Transform>(
        find
            .ancestor(
              of: find.text('STATIONARY_DRAWER'),
              matching: find.byType(Transform),
            )
            .first,
      );
      final midScale = midTransform.transform.storage[0];
      expect(midScale, greaterThanOrEqualTo(0.92));
      expect(midScale, lessThan(1.0));
      // Stationary drawer stays anchored flush at x = 0 with zero horizontal pull.
      expect(midTransform.alignment, Alignment.centerLeft);
      expect(midTransform.transform.storage[12], closeTo(0.0, 0.01));
      expect(
        tester.getTopLeft(find.text('STATIONARY_DRAWER')).dx,
        closeTo(0.0, 0.5),
      );
      // Full-bleed backdrop spans the entire viewport edge-to-edge while scaling
      // so neither top, bottom, nor left edges ever leak a contrasting strip.
      final backdropFinder = find.byKey(const ValueKey('test-drawer-backdrop'));
      expect(backdropFinder, findsOneWidget);
      final backdropRect = tester.getRect(backdropFinder);
      expect(backdropRect, const Rect.fromLTWH(0, 0, 390, 844));
      expect(observedBackdropScales.last, closeTo(midScale, 0.001));

      // Mid-transition: recessed sidebar shadow and cast edge boxShadow are active
      // and main surface itself has ZERO black dim overlay.
      final midMainShell = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('vl-push-drawer-main-shell')),
      );
      final midMainDec = midMainShell.decoration as BoxDecoration;
      expect(midMainDec.boxShadow, isNotNull);
      expect(midMainDec.boxShadow!.first.color.a, greaterThan(0.0));
      expect(
        find.byKey(const ValueKey('vl-push-drawer-recessed-shadow')),
        findsOneWidget,
      );
      // Confirm no translucent black dim overlay sits inside the sliding main shell.
      final blackMainDim = find.descendant(
        of: find.byKey(const ValueKey('vl-push-drawer-main-shell')),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.color != null &&
              w.color!.r == 0.0 &&
              w.color!.g == 0.0 &&
              w.color!.b == 0.0 &&
              w.color!.a > 0.0 &&
              w.color!.a < 1.0,
        ),
      );
      expect(blackMainDim, findsNothing);

      await tester.pumpAndSettle();
      final settledTransform = tester.widget<Transform>(
        find
            .ancestor(
              of: find.text('STATIONARY_DRAWER'),
              matching: find.byType(Transform),
            )
            .first,
      );
      expect(settledTransform.transform.storage[0], closeTo(1.0, 0.005));
      expect(tester.getTopLeft(find.text('STATIONARY_DRAWER')).dx, closeTo(0.0, 0.5));
      // Full-screen drawer covers 100% viewport width when fully open, and both
      // sidebar recessed shadow and cast edge shadow have faded all the way to 0.
      expect(
        tester.getSize(find.byKey(const ValueKey('test-drawer-backdrop'))).width,
        closeTo(390.0, 0.5),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('vl-push-drawer-main-shell'))).dx,
        closeTo(390.0, 0.5),
      );
      final settledMainShell = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('vl-push-drawer-main-shell')),
      );
      expect((settledMainShell.decoration as BoxDecoration).boxShadow, isNull);
      expect(
        find.byKey(const ValueKey('vl-push-drawer-recessed-shadow')),
        findsNothing,
      );

      // 4. Close drawer and verify interactive drag across open threshold emits
      //    selectionClick haptic.
      setHostState(() => drawerOpen = false);
      await tester.pumpAndSettle();
      haptics.clear();

      final gesture = await tester.startGesture(const Offset(24, 300));
      await gesture.moveBy(const Offset(220, 0));
      await tester.pump();
      expect(haptics, contains('HapticFeedbackType.selectionClick'));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(drawerOpen, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlPushPage back button is circular and VlDockStyle.flush renders full-width edge-to-edge dock sheet and flat bottom nav',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var detent = VlDockDetent.docked;
      var activeId = 'curve';
      var pageOpen = true;

      await tester.pumpWidget(
        _host(
          VlDockStyleScope(
            style: VlDockStyle.flush,
            child: StatefulBuilder(
              builder: (context, setState) => Stack(
                fit: StackFit.expand,
                children: [
                  VlDockSheet(
                    detent: detent,
                    onDetentChanged: (d) => setState(() => detent = d),
                    title: '快捷记录',
                    navBar: VlBottomDock(
                      embedded: true,
                      activeId: activeId,
                      items: const [
                        VlDockItem(id: 'curve', icon: 'curve', label: '阅读'),
                        VlDockItem(id: 'archive', icon: 'clock', label: '归档'),
                        VlDockItem(id: 'about', icon: 'user', label: '关于'),
                      ],
                      onSelect: (id) => setState(() => activeId = id),
                    ),
                    child: const SizedBox(height: 180),
                  ),
                  VlPushPage(
                    open: pageOpen,
                    title: '设置',
                    onClose: () => setState(() => pageOpen = false),
                    child: const SizedBox.expand(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. VlPushPage back button is pure circular.
      final backBtnFinder = find.byKey(const ValueKey('vl-push-page-back-btn'));
      expect(backBtnFinder, findsOneWidget);
      final backBtn = tester.widget<VlTitleToggleButton>(backBtnFinder);
      expect(backBtn.circular, isTrue);
      final backContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: backBtnFinder,
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        (backContainer.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(backBtn.size / 2),
      );

      // Dismiss push page to inspect flush dock sheet and bottom nav.
      await tester.tap(backBtnFinder);
      await tester.pumpAndSettle();
      expect(pageOpen, isFalse);

      // 2. Flush bottom nav spans 100% viewport width edge-to-edge at bottom
      //    (844), while the add `+` button floats detached as a 56x56 FAB above it.
      final dockRect = tester.getRect(find.byType(VlBottomDock));
      final triggerRect = tester.getRect(
        find.byKey(const ValueKey('vl-dock-trigger-btn')),
      );
      expect(dockRect.left, closeTo(0.0, 0.5));
      expect(dockRect.right, closeTo(390.0, 0.5));
      expect(dockRect.bottom, closeTo(844.0, 0.5));
      expect(triggerRect.width, closeTo(56.0, 0.5));
      expect(triggerRect.height, closeTo(56.0, 0.5));
      expect(triggerRect.right, closeTo(390.0 - 16.0, 0.5));
      expect(dockRect.top - triggerRect.bottom, closeTo(16.0, 0.5));
      expect(
        find.byKey(const ValueKey('vl-bottom-dock-flush-accent-bar')),
        findsOneWidget,
      );

      await tester.tap(find.text('关于'));
      await tester.pumpAndSettle();
      expect(activeId, 'about');

      // 3. Tapping the detached flush FAB morphs smoothly into a full-width 0px-corner sheet.
      await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
      await tester.pumpAndSettle();
      expect(detent, VlDockDetent.half);
      final headerRect = tester.getRect(
        find.byKey(const ValueKey('vl-dock-sheet-header')),
      );
      expect(headerRect.left, closeTo(0.0, 0.5));
      expect(headerRect.right, closeTo(390.0, 0.5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Flush VlBottomDock widens active slider, pops focus badge 1.0->1.2->1.0 with 0->circle radius, respects bottom safe area, and brightens 2-in-1 surfaces',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);

      // Verify embedded 2-in-1 nav colors are strictly brighter than sheet bgActivity
      // in both light & dark modes (for both floating and flush styles).
      for (final pref in const [
        VlThemePreference.light,
        VlThemePreference.dark,
      ]) {
        final ctrl = VlThemeController(defaultTheme: pref);
        final t = ctrl.tokens;
        final sheetLum = t.bgActivity.computeLuminance();
        final floatingNavLum =
            VlBottomDock.resolvedEmbeddedTrackColor(t).computeLuminance();
        final flushTrackLum = VlBottomDock.resolvedFlushTrackColor(
          t,
          embedded: true,
        ).computeLuminance();
        final flushActiveLum = VlBottomDock.resolvedFlushActiveTileColor(
          t,
          embedded: true,
        ).computeLuminance();
        expect(floatingNavLum, greaterThan(sheetLum));
        expect(flushTrackLum, greaterThan(sheetLum));
        expect(flushActiveLum, greaterThan(flushTrackLum));
      }

      var activeId = 'curve';
      await tester.pumpWidget(
        _host(
          VlDockStyleScope(
            style: VlDockStyle.flush,
            child: StatefulBuilder(
              builder: (context, setState) => VlDockSheet(
                detent: VlDockDetent.docked,
                onDetentChanged: (_) {},
                title: '快捷记录',
                navBar: VlBottomDock(
                  embedded: true,
                  activeId: activeId,
                  items: const [
                    VlDockItem(id: 'curve', icon: 'curve', label: '阅读'),
                    VlDockItem(id: 'archive', icon: 'clock', label: '归档'),
                    VlDockItem(id: 'about', icon: 'user', label: '关于'),
                  ],
                  onSelect: (id) => setState(() => activeId = id),
                ),
                child: const SizedBox(height: 180),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final dockRect = tester.getRect(find.byType(VlBottomDock));
      final cellW = dockRect.width / 3.0;
      final activeSliderFinder = find.byKey(
        const ValueKey('vl-bottom-dock-flush-active'),
      );
      final accentBarFinder = find.byKey(
        const ValueKey('vl-bottom-dock-flush-accent-bar'),
      );
      expect(dockRect.bottom, closeTo(844.0, 0.5));
      // Active slider must NOT extend into the 24px bottom home-indicator safe area.
      final restSliderRect = tester.getRect(activeSliderFinder);
      expect(restSliderRect.bottom, closeTo(844.0 - 24.0, 0.5));
      expect(restSliderRect.width, closeTo(cellW, 0.5));
      expect(tester.getSize(accentBarFinder).height, closeTo(3.0, 0.05));

      // Active tab 0 focus badge rests as a 1.0x full circle with comfortable
      // clearance above its label to accommodate 1.2x pop scaling.
      final badge0Finder = find.byKey(
        const ValueKey('vl-bottom-dock-flush-focus-badge-0'),
      );
      expect(badge0Finder, findsOneWidget);
      final badge0RestBox = tester.widget<DecoratedBox>(badge0Finder);
      final badge0RestRect = tester.getRect(badge0Finder);
      final label0Rect = tester.getRect(find.text('阅读'));
      expect(label0Rect.top - badge0RestRect.bottom, greaterThanOrEqualTo(5.5));
      final badge0RestRadius =
          ((badge0RestBox.decoration as BoxDecoration).borderRadius!
                  as BorderRadius)
              .topLeft
              .x;
      expect(badge0RestRadius, closeTo(badge0RestRect.width / 2.0, 0.1));

      // Press and hold on tab 0: active slider widens, top accent bar thickens,
      // and focus badge pops along Z from 1.0 -> ~1.2 (never shrinking below 1.0).
      final tabCenterY = restSliderRect.center.dy;
      final gesture = await tester.startGesture(
        Offset(dockRect.left + cellW * 0.5, tabCenterY),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));

      final holdSlider0Rect = tester.getRect(activeSliderFinder);
      expect(holdSlider0Rect.width, greaterThan(cellW + 5.0));
      expect(holdSlider0Rect.bottom, closeTo(844.0 - 24.0, 0.5));
      final badge0HoldScale = tester
          .widget<Transform>(
            find
                .ancestor(of: badge0Finder, matching: find.byType(Transform))
                .first,
          )
          .transform
          .storage[0];
      expect(badge0HoldScale, greaterThan(1.12));

      // Drag halfway toward middle tab 1: top accent bar stays thickened,
      // slider widens symmetrically wider than cellW, and tab 1's focus badge
      // emerges centered in place at scale >= 1.0 while radius morphs 0->circle.
      await gesture.moveTo(Offset(dockRect.left + cellW * 1.0, tabCenterY));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));

      final dragAccentHeight = tester.getSize(accentBarFinder).height;
      expect(dragAccentHeight, greaterThan(4.2));
      expect(dragAccentHeight, lessThanOrEqualTo(5.5));
      expect(tester.getSize(activeSliderFinder).width, greaterThan(cellW + 10.0));

      final badge1Finder = find.byKey(
        const ValueKey('vl-bottom-dock-flush-focus-badge-1'),
      );
      expect(badge1Finder, findsOneWidget);
      final badge1MidBox = tester.widget<DecoratedBox>(badge1Finder);
      final badge1MidCenter = tester.getCenter(badge1Finder);
      final badge1MidScale = tester
          .widget<Transform>(
            find
                .ancestor(of: badge1Finder, matching: find.byType(Transform))
                .first,
          )
          .transform
          .storage[0];
      final badge1MidRadius =
          ((badge1MidBox.decoration as BoxDecoration).borderRadius!
                  as BorderRadius)
              .topLeft
              .x;
      expect(badge1MidScale, greaterThanOrEqualTo(1.0));
      expect(badge1MidScale, greaterThan(1.08));
      expect(badge1MidRadius, greaterThan(0.0));
      expect(badge1MidRadius, lessThan(badge0RestRect.width / 2.0 - 1.0));

      // Complete drag onto tab 1 and release: slider returns to cellW above the
      // safe area, top accent bar returns to 3.0px, and focus badge settles
      // back from ~1.2 to 1.0x full circle at the exact same XY center.
      await gesture.moveTo(Offset(dockRect.left + cellW * 1.5, tabCenterY));
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(activeId, 'archive');
      final settledSliderRect = tester.getRect(activeSliderFinder);
      expect(settledSliderRect.width, closeTo(cellW, 0.5));
      expect(settledSliderRect.bottom, closeTo(844.0 - 24.0, 0.5));
      expect(tester.getSize(accentBarFinder).height, closeTo(3.0, 0.05));
      final badge1SettledBox = tester.widget<DecoratedBox>(badge1Finder);
      final badge1SettledCenter = tester.getCenter(badge1Finder);
      final badge1SettledScale = tester
          .widget<Transform>(
            find
                .ancestor(of: badge1Finder, matching: find.byType(Transform))
                .first,
          )
          .transform
          .storage[0];
      final badge1SettledRadius =
          ((badge1SettledBox.decoration as BoxDecoration).borderRadius!
                  as BorderRadius)
              .topLeft
              .x;
      expect(badge1MidCenter.dx, closeTo(badge1SettledCenter.dx, 0.5));
      expect(badge1MidCenter.dy, closeTo(badge1SettledCenter.dy, 0.5));
      expect(badge1SettledScale, closeTo(1.0, 0.01));
      expect(badge1SettledRadius, closeTo(badge0RestRect.width / 2.0, 0.1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VlPushPage suppresses collapsible top-bar expand/collapse during VlQuadrantCanvas sketching and general non-scroll drags',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final strokes = <VlQuadrantStroke>[];
      var panUpdates = 0;

      await tester.pumpWidget(
        _host(
          Stack(
            fit: StackFit.expand,
            children: [
              VlPushPage(
                open: true,
                title: '感受详情',
                onClose: () {},
                child: VlScrollArea(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 260,
                        child: VlQuadrantCanvas(
                          key: const ValueKey('test-pushpage-quadrant'),
                          onStrokeAdded: strokes.add,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        key: const ValueKey('test-generic-pan-box'),
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (_) => panUpdates++,
                        child: const SizedBox(height: 120),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final barFinder = find.byType(VlCollapsibleMobileBar);
      final canvasFinder = find.byKey(const ValueKey('test-pushpage-quadrant'));
      final collapsedBarHeight = tester.getSize(barFinder).height;
      final canvasTopBefore = tester.getRect(canvasFinder).top;

      // 1. Sketch a full vertical+horizontal circle with BOTH touch and mouse
      //    on VlQuadrantCanvas: header must stay locked collapsed with 0px Y drift.
      for (final kind in const [
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      ]) {
        final rect = tester.getRect(canvasFinder);
        final g = await tester.startGesture(
          Offset(rect.center.dx, rect.top + 40),
          kind: kind,
        );
        await g.moveBy(const Offset(0, 110));
        await tester.pump(const Duration(milliseconds: 60));
        expect(
          tester.getSize(barFinder).height,
          closeTo(collapsedBarHeight, 0.5),
        );
        expect(tester.getRect(canvasFinder).top, closeTo(canvasTopBefore, 0.5));

        await g.moveBy(const Offset(80, 0));
        await tester.pump(const Duration(milliseconds: 40));
        await g.moveBy(const Offset(0, -110));
        await tester.pump(const Duration(milliseconds: 60));
        expect(
          tester.getSize(barFinder).height,
          closeTo(collapsedBarHeight, 0.5),
        );
        expect(tester.getRect(canvasFinder).top, closeTo(canvasTopBefore, 0.5));

        await g.up();
        await tester.pumpAndSettle();
        expect(
          tester.getSize(barFinder).height,
          closeTo(collapsedBarHeight, 0.5),
        );
        expect(tester.getRect(canvasFinder).top, closeTo(canvasTopBefore, 0.5));
      }
      expect(strokes.length, 2);

      // 2. Drag straight down on a generic non-scroll GestureDetector (no
      //    VlGestureIgnoreZone) on a short page: Gesture Arena suppresses header expansion.
      final panRect = tester.getRect(
        find.byKey(const ValueKey('test-generic-pan-box')),
      );
      final panGesture = await tester.startGesture(
        Offset(panRect.center.dx, panRect.top + 12),
        kind: PointerDeviceKind.touch,
      );
      for (var step = 0; step < 10; step++) {
        await panGesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await panGesture.up();
      await tester.pumpAndSettle();
      expect(panUpdates, greaterThan(0));
      expect(
        tester.getSize(barFinder).height,
        closeTo(collapsedBarHeight, 0.5),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
