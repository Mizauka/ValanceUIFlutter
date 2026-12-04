import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _wrap(
  Widget child, {
  bool disableAnimations = false,
  TargetPlatform platform = TargetPlatform.android,
  Brightness brightness = Brightness.light,
}) {
  final ctrl = VlThemeController(
    defaultTheme: brightness == Brightness.dark
        ? VlThemePreference.dark
        : VlThemePreference.light,
  );
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ctrl.materialTheme.copyWith(platform: platform),
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: inner!,
    ),
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(420),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  test('VlDockSheetMetrics bodyFade stays 0 until 45% morph then reaches 1', () {
    final metrics = VlDockSheetMetrics.compute(
      platform: TargetPlatform.android,
      hostWidth: 420,
      hostHeight: 820,
      paddingTop: 24,
      viewPaddingTop: 24,
      paddingBottom: 24,
      viewPaddingBottom: 24,
      imeBottom: 0,
      hasNav: true,
      dockCapsuleHeight: 58,
      dockFloatingInset: 10,
    );
    final docked = metrics.frameForHeight(metrics.dockedHeight);
    expect(docked.navFade, 1.0);
    expect(docked.bodyFade, 0.0);

    final earlyH =
        metrics.dockedHeight + (metrics.fullHeight - metrics.dockedHeight) * 0.14;
    final early = metrics.frameForHeight(earlyH);
    expect(early.morphFactor, lessThanOrEqualTo(0.45));
    expect(early.bodyFade, 0.0);

    final half = metrics.frameForHeight(metrics.halfHeight);
    expect(half.bodyFade, 1.0);
    expect(half.navFade, 0.0);
  });

  testWidgets(
    'VlDockSheet reports expandProgressNotifier and VlWorkbenchShell scales surface to 0.94 (exempt under Reduced Motion)',
    (tester) async {
      final progress = ValueNotifier<double>(0.0);
      addTearDown(progress.dispose);
      var detent = VlDockDetent.docked;
      late StateSetter setHostState;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return VlWorkbenchShell(
                isMobile: true,
                mobileDrawerCornerRadius: 42.0,
                mobileDockProgress: progress,
                center: const Center(child: Text('HOME_SURFACE')),
                mobileDock: VlDockSheet(
                  detent: detent,
                  onDetentChanged: (d) => setState(() => detent = d),
                  title: 'Record',
                  expandProgressNotifier: progress,
                  child: const Center(child: Text('SHEET_BODY')),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(progress.value, closeTo(0.0, 0.01));

      // When docked, the sheet body's opaque ColoredBox must be hidden inside
      // an Opacity(0.0) so it never paints white over the bottom dock capsule.
      final dockedBodyOpacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('SHEET_BODY'),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(dockedBodyOpacity.opacity, closeTo(0.0, 0.01));

      setHostState(() => detent = VlDockDetent.full);
      await tester.pumpAndSettle();
      expect(progress.value, closeTo(1.0, 0.02));

      final transforms = tester
          .widgetList<Transform>(find.byType(Transform))
          .where(
            (t) =>
                (t.transform.storage[0] - 0.94).abs() < 0.01 &&
                (t.transform.storage[5] - 0.94).abs() < 0.01,
          );
      expect(transforms, isNotEmpty);

      // Light mode recessed backdrop behind the 0.94 surface must use theme
      // tones (never harsh solid black).
      final backdropBox = tester.widget<ColoredBox>(
        find
            .ancestor(
              of: find.byWidget(transforms.first),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(backdropBox.color, isNot(Colors.black));

      // Recessed surface corner radius must follow the physical device corner
      // radius (42.0) rather than falling back to a sharp hardcoded 12px curve.
      final recessedClip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byWidget(transforms.first),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(recessedClip.borderRadius, BorderRadius.circular(42.0));

      // Reduced motion keeps underlying surface unscaled (1.0).
      await tester.pumpWidget(
        _wrap(
          VlWorkbenchShell(
            isMobile: true,
            mobileDockProgress: progress,
            center: const Center(child: Text('HOME_SURFACE')),
            mobileDock: VlDockSheet(
              detent: VlDockDetent.full,
              onDetentChanged: (_) {},
              title: 'Record',
              expandProgressNotifier: progress,
              child: const Center(child: Text('SHEET_BODY')),
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      final reducedScaled = tester
          .widgetList<Transform>(find.byType(Transform))
          .where((t) => (t.transform.storage[0] - 0.94).abs() < 0.01);
      expect(reducedScaled, isEmpty);
    },
  );

  testWidgets(
    'VlMasonryGrid animates reorder via paint FLIP and snaps without animation on resize/breakpoint change',
    (tester) async {
      var order = ['a', 'b', 'c'];
      var cols = 2;
      var width = 400.0;
      late StateSetter setHostState;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: VlMasonryGrid(
                    totalCols: cols,
                    children: [
                      for (final id in order)
                        VlMasonryItem(
                          key: ValueKey('tile-$id'),
                          colSpan: 1,
                          child: SizedBox(
                            height: 80,
                            child: ColoredBox(
                              color: Colors.amber,
                              child: Center(child: Text(id)),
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
      );
      await tester.pumpAndSettle();

      // Reorder at same width/cols triggers FLIP smoothly and settles cleanly.
      setHostState(() => order = ['c', 'a', 'b']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.text('c'), findsOneWidget);

      // Resize / column breakpoint change must snap immediately (static exemption).
      setHostState(() {
        width = 320.0;
        cols = 1;
      });
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets(
    'VlActivityBar & VlTabBar glide shared indicator on switch and handle rapid taps & reduced motion',
    (tester) async {
      var activeRail = 'history';
      var activeTab = 't1';
      late StateSetter setHostState;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Row(
                children: [
                  VlActivityBar(
                    activeId: activeRail,
                    items: const [
                      VlActivityItem(
                        id: 'history',
                        icon: 'clock',
                        label: 'History',
                      ),
                      VlActivityItem(
                        id: 'library',
                        icon: 'flask',
                        label: 'Library',
                      ),
                    ],
                    bottomItems: const [
                      VlActivityItem(
                        id: 'settings',
                        icon: 'settings',
                        label: 'Settings',
                      ),
                    ],
                    onSelect: (it) => setState(() => activeRail = it.id),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        VlTabBar(
                          activeId: activeTab,
                          tabs: const [
                            VlTabItem(id: 't1', title: 'Curve', pinned: true),
                            VlTabItem(id: 't2', title: 'Day Detail'),
                            VlTabItem(id: 't3', title: 'Stats'),
                          ],
                          onSelect: (id) => setState(() => activeTab = id),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          platform: TargetPlatform.windows,
        ),
      );
      await tester.pumpAndSettle();

      // Rapid switches interrupt cleanly without error.
      setHostState(() {
        activeRail = 'library';
        activeTab = 't3';
      });
      await tester.pump(const Duration(milliseconds: 50));
      setHostState(() {
        activeRail = 'settings';
        activeTab = 't2';
      });
      await tester.pumpAndSettle();
      expect(find.text('Day Detail'), findsOneWidget);

      // Verify VlActivityBar centers icons horizontally and pins bottomItems
      // strictly to the bottom of the rail (never collapsing to x=0 or mid-Y).
      final railRect = tester.getRect(find.byType(VlActivityBar));
      final icons = tester.widgetList<VlIcon>(
        find.descendant(
          of: find.byType(VlActivityBar),
          matching: find.byType(VlIcon),
        ),
      );
      expect(icons.length, 3);
      final settingsIconRect = tester.getRect(
        find
            .descendant(
              of: find.byType(VlActivityBar),
              matching: find.byType(VlIcon),
            )
            .last,
      );
      expect(
        settingsIconRect.center.dx,
        closeTo(railRect.center.dx, 1.5),
      );
      expect(
        settingsIconRect.bottom,
        greaterThan(railRect.bottom - 48.0),
      );
    },
  );

  testWidgets(
    'VlPushPage expands from sourceRect with delayed secondary content, flies sharedTitle, and honors Reduced Motion',
    (tester) async {
      var open = false;
      var closedCount = 0;
      late StateSetter setHostState;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const Center(child: Text('BASE_PAGE')),
                  VlPushPage(
                    open: open,
                    title: 'Stats Detail',
                    sourceRect: const Rect.fromLTWH(20, 260, 180, 120),
                    sharedTitle: const VlSharedTitleSource(
                      rect: Rect.fromLTWH(32, 272, 140, 24),
                      fontSize: 15,
                      backLabel: 'Curve',
                    ),
                    onClose: () => setState(() => open = false),
                    onClosed: () => closedCount++,
                    child: const VlPushPageDelayedContent(
                      child: Center(child: Text('DELAYED_TABLE')),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('DELAYED_TABLE'), findsNothing);

      setHostState(() => open = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      // Verify zero non-uniform aspect-ratio distortion (sx == sy on all transforms).
      for (final tr in tester.widgetList<Transform>(find.byType(Transform))) {
        final sx = tr.transform.storage[0];
        final sy = tr.transform.storage[5];
        expect((sx - sy).abs(), lessThan(0.02));
      }

      // Interrupt mid-flight and reopen cleanly
      setHostState(() => open = false);
      await tester.pump(const Duration(milliseconds: 30));
      setHostState(() => open = true);
      await tester.pumpAndSettle();

      expect(find.text('Stats Detail'), findsOneWidget);
      expect(find.text('DELAYED_TABLE'), findsOneWidget);
      expect(find.byKey(const ValueKey('vl-push-page-back-btn')), findsOneWidget);

      setHostState(() => open = false);
      await tester.pumpAndSettle();
      expect(closedCount, 1);

      // Reduced motion: pure 150ms fade, closes cleanly and calls onClosed.
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const Center(child: Text('BASE_PAGE')),
                  VlPushPage(
                    open: open,
                    title: 'Reduced Detail',
                    sourceRect: const Rect.fromLTWH(20, 260, 180, 120),
                    onClose: () => setState(() => open = false),
                    onClosed: () => closedCount++,
                    child: const VlPushPageDelayedContent(
                      child: Center(child: Text('REDUCED_BODY')),
                    ),
                  ),
                ],
              );
            },
          ),
          disableAnimations: true,
        ),
      );
      setHostState(() => open = true);
      await tester.pumpAndSettle();
      expect(find.text('REDUCED_BODY'), findsOneWidget);
      setHostState(() => open = false);
      await tester.pumpAndSettle();
      expect(closedCount, 2);
    },
  );

  testWidgets('VlAnimatedRowRemoval fires onRemoved once and blocks taps during exit', (
    tester,
  ) async {
    var removing = false;
    var removedCalls = 0;
    var rowTaps = 0;
    late StateSetter setHostState;

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return VlAnimatedRowRemoval(
              removing: removing,
              onRemoved: () => removedCalls++,
              child: GestureDetector(
                onTap: () => rowTaps++,
                child: const SizedBox(height: 48, child: Text('ROW_ITEM')),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    setHostState(() => removing = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('ROW_ITEM'), warnIfMissed: false);
    expect(rowTaps, 0);

    await tester.pumpAndSettle();
    expect(removedCalls, 1);
  });

  testWidgets(
    'VlFlipListScope slides visible items ONLY on filterKey change and never on accordion expand',
    (tester) async {
      var items = ['Alpha', 'Beta', 'Gamma'];
      var filterKey = 'all';
      var expanded = false;
      late StateSetter setHostState;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return VlFlipListScope(
                filterKey: filterKey,
                child: ListView(
                  children: [
                    for (final it in items)
                      VlFlipListTile(
                        key: ValueKey('flip-$it'),
                        itemKey: it,
                        child: Column(
                          children: [
                            SizedBox(height: 44, child: Text(it)),
                            if (it == 'Alpha' && expanded)
                              const SizedBox(height: 80),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();

      // Expanding an item without changing filterKey must NOT schedule FLIP transforms.
      setHostState(() => expanded = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final transformsDuringExpand = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(VlFlipListScope),
              matching: find.byType(Transform),
            ),
          )
          .where((tr) => tr.transform.storage[13].abs() > 0.5);
      expect(transformsDuringExpand, isEmpty);

      // Changing filterKey triggers smooth FLIP glide cleanly.
      setHostState(() {
        filterKey = 'gamma';
        items = ['Gamma'];
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.text('Gamma'), findsOneWidget);
      expect(find.text('Alpha'), findsNothing);
    },
  );

  testWidgets(
    'VlElasticPress swells on press, stretches diagonally when dragged out of bounds, rebounds on release, and honors Reduced Motion',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: VlIconButton(
              key: const ValueKey('elastic-icon-btn'),
              icon: 'check',
              size: VlIconButtonSize.lg,
              onPressed: () => taps++,
            ),
          ),
          platform: TargetPlatform.windows,
        ),
      );
      await tester.pumpAndSettle();

      final btnFinder = find.byKey(const ValueKey('elastic-icon-btn'));
      final center = tester.getCenter(btnFinder);

      // Press down and drag far down-left out of bounds.
      final gesture = await tester.startGesture(center);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.moveTo(center + const Offset(-90, 90));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      // Button must swell uniformly, pull down-left (tx < 0, ty > 0), and apply
      // ZERO shear/tilt angle (m01 == 0, m10 == 0).
      final elasticTransforms = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(VlElasticPress),
              matching: find.byType(Transform),
            ),
          )
          .toList();
      expect(elasticTransforms, isNotEmpty);
      final m = elasticTransforms.first.transform.storage;
      expect(m[0], greaterThan(1.04)); // swollen X scale
      expect(m[5], greaterThan(1.04)); // swollen Y scale
      expect((m[0] - m[5]).abs(), lessThan(1e-4)); // strictly uniform (no tilt)
      expect(m[1].abs(), lessThan(1e-4)); // zero off-diagonal shear
      expect(m[4].abs(), lessThan(1e-4)); // zero off-diagonal shear
      expect(m[12], lessThan(-2.0)); // magnetic pull left
      expect(m[13], greaterThan(2.0)); // magnetic pull down

      // Release far out of bounds -> cancels tap and springs smoothly back to rest.
      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 0);
      bool hasNonIdentityTransform() => tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(VlElasticPress),
              matching: find.byType(Transform),
            ),
          )
          .any((tr) {
            final s = tr.transform.storage;
            return (s[0] - 1.0).abs() > 1e-3 ||
                (s[5] - 1.0).abs() > 1e-3 ||
                s[1].abs() > 1e-3 ||
                s[12].abs() > 0.1 ||
                s[13].abs() > 0.1;
          });
      expect(hasNonIdentityTransform(), isFalse);

      // Normal tap still triggers onPressed cleanly.
      await tester.tap(btnFinder);
      await tester.pumpAndSettle();
      expect(taps, 1);

      // Reduced Motion disables elastic swell & drag completely.
      await tester.pumpWidget(
        _wrap(
          Center(
            child: VlIconButton(
              key: const ValueKey('elastic-icon-btn'),
              icon: 'check',
              size: VlIconButtonSize.lg,
              onPressed: () => taps++,
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      final rmGesture = await tester.startGesture(tester.getCenter(btnFinder));
      await rmGesture.moveTo(center + const Offset(-60, 60));
      await tester.pump(const Duration(milliseconds: 60));
      expect(hasNonIdentityTransform(), isFalse);
      await rmGesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'VlBottomDock & VlSegmentedControl boldly enlarge active pill past track frame when pressed/dragged, and morphGrid options support VlElasticPress',
    (tester) async {
      var dockTab = 'curve';
      var segVal = 'day';
      var gridVal = 'sys';

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                VlSegmentedControl<String>(
                  key: const ValueKey('test-sliding-seg'),
                  value: segVal,
                  options: const [
                    VlSegmentOption(value: 'day', label: 'D'),
                    VlSegmentOption(value: 'week', label: 'W'),
                    VlSegmentOption(value: 'month', label: 'M'),
                  ],
                  onChanged: (v) => setState(() => segVal = v),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 300,
                  child: VlSegmentedControl<String>(
                    key: const ValueKey('test-morph-grid'),
                    variant: VlSegmentVariant.morphGrid,
                    columns: 3,
                    value: gridVal,
                    options: const [
                      VlSegmentOption(value: 'sys', label: 'System'),
                      VlSegmentOption(value: 'light', label: 'Light'),
                      VlSegmentOption(value: 'dark', label: 'Dark'),
                    ],
                    onChanged: (v) => setState(() => gridVal = v),
                  ),
                ),
                const SizedBox(height: 28),
                VlBottomDock(
                  key: const ValueKey('test-bottom-dock'),
                  activeId: dockTab,
                  items: const [
                    VlDockItem(id: 'curve', icon: 'curve', label: 'Curve'),
                    VlDockItem(id: 'records', icon: 'clock', label: 'Records'),
                    VlDockItem(id: 'plan', icon: 'calendar', label: 'Plan'),
                  ],
                  onSelect: (v) => setState(() => dockTab = v),
                ),
              ],
            ),
          ),
          platform: TargetPlatform.windows,
        ),
      );
      await tester.pumpAndSettle();

      // 1. SegmentedControl sliding pill overflows boldly (sy > 1.25) when pressed.
      final segGesture = await tester.startGesture(
        tester.getCenter(find.text('D')),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final segPills = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byKey(const ValueKey('test-sliding-seg')),
              matching: find.byType(Transform),
            ),
          )
          .where((tr) => tr.transform.storage[5] > 1.25);
      expect(segPills, isNotEmpty);
      await segGesture.up();
      await tester.pumpAndSettle();

      // 2. morphGrid option wraps VlElasticPress and moves magnetically on drag.
      final gridCenter = tester.getCenter(find.text('Light'));
      final gridGesture = await tester.startGesture(gridCenter);
      await gridGesture.moveTo(gridCenter + const Offset(60, 40));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final gridDragged = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byKey(const ValueKey('test-morph-grid')),
              matching: find.byType(Transform),
            ),
          )
          .where((tr) => tr.transform.storage[12] > 2.0);
      expect(gridDragged, isNotEmpty);
      await gridGesture.up();
      await tester.pumpAndSettle();

      // 3. VlBottomDock active pill overflows boldly (sy > 1.25) when pressed.
      final dockGesture = await tester.startGesture(
        tester.getCenter(find.text('Curve')),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final dockPills = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byKey(const ValueKey('test-bottom-dock')),
              matching: find.byType(Transform),
            ),
          )
          .where((tr) => tr.transform.storage[5] > 1.25);
      expect(dockPills, isNotEmpty);
      await dockGesture.up();
      await tester.pumpAndSettle();
    },
  );
}
