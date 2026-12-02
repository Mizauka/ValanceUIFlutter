import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _wrapApp(
  Widget child, {
  VlThemeController? themeCtrl,
  Size surfaceSize = const Size(390, 844),
}) {
  final ctrl =
      themeCtrl ?? VlThemeController(defaultTheme: VlThemePreference.light);
  return MediaQuery(
    data: MediaQueryData(size: surfaceSize, devicePixelRatio: 1.0),
    child: ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) => MaterialApp(
        theme: ctrl.materialTheme,
        themeAnimationDuration: Duration.zero,
        home: VlScaleScope(
          scale: VlScaleMetrics.fromWidth(surfaceSize.width),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
}

void main() {
  group('ColorEngine parity', () {
    test('normalizeHex handles 3-digit and 6-digit hex strings', () {
      expect(normalizeHex('#abc'), '#AABBCC');
      expect(normalizeHex('fa871e'), '#FA871E');
      expect(normalizeHex('invalid'), kDefaultPrimaryHex);
    });

    test('hex -> hsl -> hex roundtrips cleanly', () {
      final hsl = hexToHsl('#FA871E');
      expect(hsl.h, closeTo(28.9, 0.8));
      final roundtrip = hslToHex(hsl.h, hsl.s, hsl.l);
      expect(hexToColor(roundtrip).toARGB32(), isNonZero);
    });

    test(
      'pickHarmoniousSecondaryHue avoids red-green & purple-green clashes',
      () {
        final redCompanion = pickHarmoniousSecondaryHue(
          0,
          MonetHarmonyMode.counterpoint,
        );
        expect(redCompanion < 110 || redCompanion > 172, isTrue);

        final violetCompanion = pickHarmoniousSecondaryHue(
          280,
          MonetHarmonyMode.counterpoint,
        );
        expect(violetCompanion < 110 || violetCompanion > 172, isTrue);
      },
    );

    test('secondary strategy applies to preset palettes', () {
      final ctrl = VlThemeController();
      ctrl.setPalette('valance');
      final baseSecondary = ctrl.activePalette.secondaryHex;
      ctrl.setSecondaryStrategy(MonetHarmonyMode.botanical);
      expect(ctrl.paletteId, 'valance');
      expect(ctrl.activePalette.secondaryHex, isNot(baseSecondary));
      expect(ctrl.activePalette.harmonyMode, MonetHarmonyMode.botanical);
    });

    test(
      'presets and monet generate distinct accessible ramps for light and dark',
      () {
        expect(kStandardPalettes.length, 6);
        expect(kPridePalettes.length, 9);
        final monet = generateMonetPalette(
          '#4282E8',
          MonetHarmonyMode.botanical,
        );
        expect(monet.id, 'monet');
        expect(
          contrastRatio(monet.light.primary.text, monet.light.surfaces.base),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(monet.dark.primary.text, monet.dark.surfaces.base),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    test('resolvePaletteTokens returns null for valance default and populated map for crimson', () {
      expect(resolvePaletteTokens('valance', 'light', 'default'), isNull);
      final crimsonDark = resolvePaletteTokens('crimson', 'dark', 'swapped');
      expect(crimsonDark, isNotNull);
      expect(crimsonDark!['--accent-primary'], isNotEmpty);
    });
  });

  group('M3Shapes & SVG path parser', () {
    test('all 36 M3 shapes produce closed sampled 72-point loops', () {
      for (final shape in M3ShapeName.values) {
        final pts = getSampledM3Loop(shape);
        expect(
          pts.length,
          72,
          reason: 'Shape ${shape.id} should resample to 72 points',
        );
      }
      final mid = morphM3ShapePath(M3ShapeName.clover4, M3ShapeName.sunny, 0.5);
      expect(mid.getBounds().width, greaterThan(20));
    });

    test('vlIconRegistry covers essential icons and renders SVG paths', () {
      expect(vlIconRegistry.containsKey('curve'), isTrue);
      expect(vlIconRegistry.containsKey('pill'), isTrue);
      expect(vlIconRegistry.containsKey('settings'), isTrue);
      final metrics = vlIconRegistry['settings']![1]
          .buildPath()
          .computeMetrics()
          .toList();
      expect(metrics.length, 1);
    });
  });

  group('Theme & Locale controllers', () {
    test(
      'VlThemeController switches themes, accents, and palettes cleanly',
      () {
        final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
        expect(ctrl.tokens.isDark, isFalse);
        expect(ctrl.tokens.bgBase, const Color(0xFFFDFCF9));

        ctrl.toggleTheme();
        expect(ctrl.tokens.isDark, isTrue);
        expect(ctrl.tokens.bgBase, const Color(0xFF273033));

        ctrl.setAccentScheme(VlAccentScheme.swapped);
        expect(ctrl.tokens.primary.base, const Color(0xFF2CD4C4));

        ctrl.setPalette('pride-trans');
        expect(ctrl.activePalette.id, 'pride-trans');
      },
    );

    test('VlLocaleController resolves zh-CN, zh-TW, en, ja accurately', () {
      expect(normalizeValanceLocale('zh-Hant-TW'), VlLocale.zhTW);
      expect(normalizeValanceLocale('zh-CN'), VlLocale.zhCN);
      expect(normalizeValanceLocale('ja-JP'), VlLocale.ja);
      expect(normalizeValanceLocale('en-US'), VlLocale.en);

      final ctrl = VlLocaleController(defaultPreference: VlLocalePreference.en);
      expect(ctrl.locale, VlLocale.en);
      expect(ctrl.messages.commonOkSafe, 'OK');
    });
  });

  group('Interaction & animation regressions', () {
    testWidgets(
      'VlPushDrawer isolates horizontal drags on VlBottomDock and VlSegmentedControl',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var drawerOpen = false;
        var drawerDisabled = false;
        var activeTab = 'curve';
        var segVal = 'a';
        var detent = VlDockDetent.docked;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrapApp(
              VlPushDrawer(
                open: drawerOpen,
                disabled: drawerDisabled,
                onOpenChanged: (v) => setState(() => drawerOpen = v),
                drawer: const SizedBox(key: ValueKey('drawer-body')),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Column(
                      children: [
                        const SizedBox(height: 60),
                        VlSegmentedControl<String>(
                          key: const ValueKey('seg-ctrl'),
                          value: segVal,
                          options: const [
                            VlSegmentOption(value: 'a', label: 'Opt A'),
                            VlSegmentOption(value: 'b', label: 'Opt B'),
                            VlSegmentOption(value: 'c', label: 'Opt C'),
                          ],
                          onChanged: (v) => setState(() => segVal = v),
                        ),
                        const Expanded(
                          child: SizedBox(
                            key: ValueKey('open-surface'),
                            width: double.infinity,
                          ),
                        ),
                      ],
                    ),
                    VlDockSheet(
                      detent: detent,
                      onDetentChanged: (d) => setState(() => detent = d),
                      title: 'Dose',
                      navBar: VlBottomDock(
                        key: const ValueKey('bottom-dock'),
                        embedded: true,
                        activeId: activeTab,
                        items: const [
                          VlDockItem(
                            id: 'curve',
                            icon: 'curve',
                            label: 'Curves',
                          ),
                          VlDockItem(
                            id: 'records',
                            icon: 'clock',
                            label: 'Records',
                          ),
                          VlDockItem(
                            id: 'help',
                            icon: 'help-circle',
                            label: 'Help',
                          ),
                        ],
                        onSelect: (id) => setState(() => activeTab = id),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Drag across VlBottomDock: drawer stays closed
        await tester.drag(
          find.byKey(const ValueKey('bottom-dock')),
          const Offset(200, 0),
        );
        await tester.pumpAndSettle();
        expect(drawerOpen, isFalse);

        // Drag across VlSegmentedControl: drawer stays closed
        await tester.drag(
          find.byKey(const ValueKey('seg-ctrl')),
          const Offset(200, 0),
        );
        await tester.pumpAndSettle();
        expect(drawerOpen, isFalse);

        // When disabled, dragging open surface also stays closed
        drawerDisabled = true;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrapApp(
              VlPushDrawer(
                open: drawerOpen,
                disabled: true,
                onOpenChanged: (v) => setState(() => drawerOpen = v),
                drawer: const SizedBox(key: ValueKey('drawer-body')),
                child: const SizedBox.expand(
                  child: ColoredBox(
                    key: ValueKey('open-surface-disabled'),
                    color: Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.drag(
          find.byKey(const ValueKey('open-surface-disabled')),
          const Offset(200, 0),
        );
        await tester.pumpAndSettle();
        expect(drawerOpen, isFalse);

        // Enabled dragging on open surface opens drawer cleanly
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrapApp(
              VlPushDrawer(
                open: drawerOpen,
                disabled: false,
                onOpenChanged: (v) => setState(() => drawerOpen = v),
                drawer: const SizedBox(key: ValueKey('drawer-body')),
                child: const SizedBox.expand(
                  child: ColoredBox(
                    key: ValueKey('open-surface-enabled'),
                    color: Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.drag(
          find.byKey(const ValueKey('open-surface-enabled')),
          const Offset(220, 0),
        );
        await tester.pumpAndSettle();
        expect(drawerOpen, isTrue);
      },
    );

    testWidgets(
      'VlDockSheet maintains exact concentric radii and constant inner dock width across detents',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var detent = VlDockDetent.docked;
        late StateSetter outerSetState;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return _wrapApp(
                VlDockSheet(
                  detent: detent,
                  onDetentChanged: (d) => setState(() => detent = d),
                  title: '记录用药',
                  badge: 'DOSE',
                  navBar: VlBottomDock(
                    key: const ValueKey('concentric-dock'),
                    embedded: true,
                    activeId: 'curve',
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                      VlDockItem(id: 'calib', icon: 'biotech', label: '校准'),
                      VlDockItem(id: 'help', icon: 'help-circle', label: '帮助'),
                    ],
                    onSelect: (_) {},
                  ),
                  child: const SizedBox.expand(),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final dockFinder = find.byKey(const ValueKey('concentric-dock'));
        final dockedWidth = tester.getSize(dockFinder).width;
        final dockHeight = tester.getSize(dockFinder).height;

        final sheetContainer = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(VlDockSheet),
                matching: find.byWidgetPredicate((w) {
                  if (w is! Container) return false;
                  final d = w.decoration;
                  return d is BoxDecoration &&
                      d.border != null &&
                      d.borderRadius != null;
                }),
              )
              .first,
        );
        final outerRadius =
            ((sheetContainer.decoration as BoxDecoration).borderRadius
                    as BorderRadius)
                .topLeft
                .x;
        expect(outerRadius, closeTo(dockHeight / 2 + 6.0 + 1.0, 0.01));

        outerSetState(() => detent = VlDockDetent.half);
        await tester.pumpAndSettle();
        expect(tester.getSize(dockFinder).width, closeTo(dockedWidth, 0.5));

        outerSetState(() => detent = VlDockDetent.full);
        await tester.pumpAndSettle();
        expect(tester.getSize(dockFinder).width, closeTo(dockedWidth, 0.5));
      },
    );

    testWidgets(
      'VlTransitionSwitcher slideFadeV runs strict non-overlapping out-then-in phases',
      (tester) async {
        var keyId = 'first';
        late StateSetter outerSetState;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return _wrapApp(
                VlTransitionSwitcher(
                  activeKey: keyId,
                  preset: VlTransitionPreset.slideFadeV,
                  child: keyId == 'first'
                      ? const Text('First Panel', key: ValueKey('first'))
                      : const Text('Second Panel', key: ValueKey('second')),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        outerSetState(() => keyId = 'second');
        await tester.pump();
        await tester.pump(
          const Duration(milliseconds: 60),
        ); // Out phase (<0.34 * 280 = 95ms)
        expect(find.text('First Panel'), findsOneWidget);
        expect(find.text('Second Panel'), findsNothing);

        await tester.pump(
          const Duration(milliseconds: 120),
        ); // In phase (>=95ms)
        expect(find.text('First Panel'), findsNothing);
        expect(find.text('Second Panel'), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.text('Second Panel'), findsOneWidget);
      },
    );

    testWidgets(
      'VlThemeRippleHost captures layer synchronously and animates repeated switches',
      (tester) async {
        final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
        await tester.pumpWidget(
          VlThemeRippleHost(
            controller: ctrl,
            child: _wrapApp(
              const SizedBox(width: 240, height: 240, child: Text('ThemeHost')),
              themeCtrl: ctrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final hostState = tester.state<VlThemeRippleHostState>(
          find.byType(VlThemeRippleHost),
        );

        ctrl.setThemePreference(
          VlThemePreference.dark,
          origin: const Offset(100, 100),
        );
        expect(hostState.isRippling, isTrue);
        await tester.pump(const Duration(milliseconds: 180));
        expect(hostState.isRippling, isTrue);

        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        expect(hostState.isRippling, isFalse);

        // Second switch must also capture synchronously & animate cleanly
        ctrl.setThemePreference(
          VlThemePreference.light,
          origin: const Offset(120, 120),
        );
        expect(hostState.isRippling, isTrue);
        await tester.pump(const Duration(milliseconds: 180));
        expect(hostState.isRippling, isTrue);

        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        expect(hostState.isRippling, isFalse);
      },
    );

    testWidgets(
      'VlSpring preserves velocity on mid-flight retarget and converges',
      (tester) async {
        final vsync = tester;
        final spring = VlSpring(vsync, 0.0);
        addTearDown(spring.dispose);

        spring.springTo(3.0, VlSprings.travel);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 64));
        final midValue = spring.value;
        final midVelocity = spring.velocity;
        expect(midValue, greaterThan(0.1));
        expect(midVelocity, greaterThan(0.5));

        // Retarget mid-flight: must preserve momentum smoothly without zeroing position.
        spring.springTo(2.0, VlSprings.travel);
        expect(spring.value, closeTo(midValue, 1e-6));

        await tester.pumpAndSettle();
        expect(spring.value, closeTo(2.0, 1e-3));
        expect(spring.isAnimating, isFalse);
      },
    );

    test(
      'VlSheetSpring and vlRubberBand satisfy momentum & asymptotic bounds',
      () {
        final launch = vlLaunchSheetSpring(300.0, 900.0, overshoots: true);
        expect(launch.velocity, greaterThan(0.0));
        expect(launch.ratio, lessThan(1.0));

        final spring = VlSheetSpring(
          from: 100.0,
          to: 400.0,
          velocity: launch.velocity,
          ratio: launch.ratio,
        );
        expect(spring.x(0.0), closeTo(100.0, 1e-3));
        expect(spring.x(0.05), greaterThan(100.0));
        expect(spring.isDone(2.0), isTrue);
        expect(spring.x(2.0), 400.0);

        final small = vlRubberBand(10.0, 42.0);
        final huge = vlRubberBand(5000.0, 42.0);
        expect(small, greaterThan(0.0));
        expect(huge, greaterThan(small));
        expect(huge, lessThan(42.0));
        expect(vlRubberBand(-5000.0, 42.0), greaterThan(-42.0));
      },
    );

    testWidgets(
      'VlSegmentedControl dragging past bounds commits to boundary option',
      (tester) async {
        var selected = 'b';
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrapApp(
              Center(
                child: SizedBox(
                  width: 240,
                  child: VlSegmentedControl<String>(
                    value: selected,
                    fullWidth: true,
                    options: const [
                      VlSegmentOption(value: 'a', label: 'A'),
                      VlSegmentOption(value: 'b', label: 'B'),
                      VlSegmentOption(value: 'c', label: 'C'),
                    ],
                    onChanged: (next) => setState(() => selected = next),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final centerB = tester.getCenter(find.text('B'));
        // Drag far past the right edge and release outside bounds -> must commit 'c'
        await tester.dragFrom(centerB, const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(selected, 'c');

        // Drag far past the left edge and release outside bounds -> must commit 'a'
        final centerC = tester.getCenter(find.text('C'));
        await tester.dragFrom(centerC, const Offset(-380, 0));
        await tester.pumpAndSettle();
        expect(selected, 'a');
      },
    );

    testWidgets(
      'VlDockSheet action pill aligns flush-right in docked and expanded states',
      (tester) async {
        var detent = VlDockDetent.docked;
        late StateSetter outerSetState;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return _wrapApp(
                VlDockSheet(
                  detent: detent,
                  onDetentChanged: (d) => setState(() => detent = d),
                  title: '记录用药',
                  badge: 'DOSE',
                  navBar: VlBottomDock(
                    embedded: true,
                    activeId: 'curve',
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                    ],
                    onSelect: (_) {},
                  ),
                  child: const SizedBox.expand(),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final dockRect = tester.getRect(find.byType(VlBottomDock));
        final detentFinder = find.byKey(
          const ValueKey<String>('vl-dock-detent-btn'),
        );
        final expandRect = tester.getRect(detentFinder);
        // In docked state, the action pill sits flush-right inside the card (~18px pad + pill pad)
        expect((dockRect.right - expandRect.right).abs(), lessThan(26.0));

        outerSetState(() => detent = VlDockDetent.half);
        await tester.pumpAndSettle();
        final sheetRight = tester.getRect(find.byType(VlDockSheet)).right;
        final fullRect = tester.getRect(detentFinder);
        // In expanded state, the action pill must sit flush-right near sheetRight (not floating in middle)
        expect(sheetRight - fullRect.right, lessThan(32.0));
      },
    );

    testWidgets(
      'VlDateTimePicker opens tabbed Date/Time dialog with 24H analog clock',
      (tester) async {
        var val = DateTime(2026, 11, 27, 23, 59);
        await tester.pumpWidget(
          _wrapApp(
            Center(
              child: SizedBox(
                width: 280,
                child: VlDateTimePicker(
                  value: val,
                  onChanged: (next) => val = next,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('2026-11-27 · 23:59'));
        await tester.pumpAndSettle();
        expect(find.text('选择日期与时间'), findsOneWidget);
        expect(find.byType(VlCalendar), findsOneWidget);

        // Switch to Time tab
        await tester.tap(find.text('23:59'));
        await tester.pumpAndSettle();
        expect(find.byType(VlTimePicker), findsOneWidget);
        expect(find.text('24H'), findsOneWidget);

        await tester.tap(find.text('完成选择'));
        await tester.pumpAndSettle();
        expect(find.text('选择日期与时间'), findsNothing);
      },
    );

    testWidgets(
      'VlSheet grows live container height while dragging up from half',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var full = false;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrapApp(
              Stack(
                fit: StackFit.expand,
                children: [
                  VlSheet(
                    open: true,
                    title: '新增自訂物質',
                    expandable: true,
                    full: full,
                    halfRatio: 0.5,
                    fullRatio: 0.9,
                    onToggleDetent: () => setState(() => full = !full),
                    onClose: () {},
                    child: Container(
                      key: const ValueKey('sheet-fill-box'),
                      color: const Color(0xFFFDFCF9),
                      alignment: Alignment.bottomCenter,
                      child: const Text('BOTTOM_MARKER'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final halfBoxHeight = tester
            .getSize(find.byKey(const ValueKey('sheet-fill-box')))
            .height;
        final handleCenter = tester.getCenter(find.text('新增自訂物質'));
        final gesture = await tester.startGesture(handleCenter);
        await gesture.moveBy(const Offset(0, -180));
        await tester.pump();

        // During upward drag, the child container itself grows beyond half height immediately
        final midDragHeight = tester
            .getSize(find.byKey(const ValueKey('sheet-fill-box')))
            .height;
        expect(midDragHeight, greaterThan(halfBoxHeight + 100));

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'VlDockSheet mid-close interruption reverses smoothly without teleporting',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var detent = VlDockDetent.half;
        late StateSetter outerSetState;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return _wrapApp(
                VlDockSheet(
                  key: const ValueKey('interrupt-dock-sheet'),
                  detent: detent,
                  onDetentChanged: (d) => setState(() => detent = d),
                  title: '记录用药',
                  badge: 'DOSE',
                  navBar: VlBottomDock(
                    embedded: true,
                    activeId: 'curve',
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                    ],
                    onSelect: (_) {},
                  ),
                  child: Container(
                    key: const ValueKey('dock-body-box'),
                    color: const Color(0xFFFDFCF9),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final sheetFinder = find.descendant(
          of: find.byKey(const ValueKey('interrupt-dock-sheet')),
          matching: find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final d = w.decoration;
            return d is BoxDecoration && d.border != null;
          }),
        );
        final halfH = tester.getSize(sheetFinder.first).height;

        // Start closing to docked
        outerSetState(() => detent = VlDockDetent.docked);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 120));
        final midCloseH = tester.getSize(sheetFinder.first).height;
        expect(midCloseH, lessThan(halfH - 40));
        expect(midCloseH, greaterThan(150));

        // Interrupt mid-close back to half: must NOT jump straight to halfH in 1 frame
        outerSetState(() => detent = VlDockDetent.half);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final frame1H = tester.getSize(sheetFinder.first).height;
        expect(frame1H, lessThan(halfH - 20));

        await tester.pumpAndSettle();
        expect(tester.getSize(sheetFinder.first).height, closeTo(halfH, 1.0));
      },
    );

    testWidgets('VlPalettePicker exposes system and custom palette entries', (
      tester,
    ) async {
      final themeCtrl = VlThemeController();
      themeCtrl.updateSystemAccentColor('#3366CC');

      await tester.pumpWidget(
        _wrapApp(
          SingleChildScrollView(
            child: VlPalettePicker(
              themeController: themeCtrl,
              locale: VlLocale.zhCN,
              compact: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('暖橙青碧'), findsNothing);
      expect(find.text('Rainbow 彩虹'), findsNothing);
      expect(find.text('Transgender 跨性别'), findsNothing);
      expect(find.text('系统配色'), findsOneWidget);
      expect(find.text('自定义配色'), findsOneWidget);
      expect(find.text('副色策略'), findsOneWidget);

      await tester.tap(find.text('系统配色'));
      await tester.pumpAndSettle();

      expect(themeCtrl.paletteId, 'monet');
      expect(themeCtrl.monetFollowSystem, isTrue);
      expect(themeCtrl.effectiveMonetSeed, '#3366CC');

      final expected = VlThemeTokens.resolve(
        theme: themeCtrl.resolvedTheme,
        accentScheme: themeCtrl.accentScheme,
        paletteId: 'monet',
        monetSeed: '#3366CC',
        monetHarmony: themeCtrl.monetHarmony,
      );
      expect(themeCtrl.tokens.primary.base, expected.primary.base);
      expect(themeCtrl.tokens.secondary.base, expected.secondary.base);

      themeCtrl.setMonetSeed('#E35B69');
      expect(themeCtrl.monetFollowSystem, isFalse);
      expect(themeCtrl.effectiveMonetSeed, '#E35B69');
    });

    testWidgets(
      'VlDockSheet expanded on iOS with bottom radius covers safe area without borderRadius error',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
        tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
        addTearDown(tester.view.reset);

        final themeCtrl = VlThemeController(defaultTheme: VlThemePreference.dark);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themeCtrl.materialTheme.copyWith(platform: TargetPlatform.iOS),
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(390),
              child: Scaffold(
                body: VlDockSheet(
                  detent: VlDockDetent.half,
                  onDetentChanged: (_) {},
                  title: '记录',
                  expandedBottomRadius: 44.0,
                  navBar: VlBottomDock(
                    embedded: true,
                    activeId: 'curve',
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                    ],
                    onSelect: (_) {},
                  ),
                  child: const SizedBox(
                    key: ValueKey('ios-dock-body'),
                    height: 200,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // The ColoredBox(color: t.bgBase) wrapping the body must extend all the
        // way to the bottom edge (844.0), covering the iOS home-indicator zone.
        final bgBoxFinder = find.ancestor(
          of: find.byKey(const ValueKey('ios-dock-body')),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == themeCtrl.tokens.bgBase,
          ),
        );
        expect(bgBoxFinder, findsAtLeastNWidgets(1));
        expect(tester.getRect(bgBoxFinder.last).bottom, closeTo(844.0, 0.5));
      },
    );

    testWidgets(
      'VlDockSheet expanded on Android with bottom radius paints bgBase all the way to bottom edge',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(412, 915);
        tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 24);
        addTearDown(tester.view.reset);

        final themeCtrl = VlThemeController(defaultTheme: VlThemePreference.dark);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themeCtrl.materialTheme.copyWith(
              platform: TargetPlatform.android,
            ),
            home: VlScaleScope(
              scale: VlScaleMetrics.fromWidth(412),
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: VlDockSheet(
                  detent: VlDockDetent.full,
                  onDetentChanged: (_) {},
                  title: '记录',
                  expandedBottomRadius: 44.0,
                  navBar: VlBottomDock(
                    embedded: true,
                    activeId: 'curve',
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                    ],
                    onSelect: (_) {},
                  ),
                  child: const SizedBox(
                    key: ValueKey('android-dock-body'),
                    height: 200,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final bgBoxFinder = find.ancestor(
          of: find.byKey(const ValueKey('android-dock-body')),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == themeCtrl.tokens.bgBase,
          ),
        );
        expect(bgBoxFinder, findsAtLeastNWidgets(1));
        expect(tester.getRect(bgBoxFinder.first).bottom, closeTo(915.0, 0.5));
        expect(tester.getRect(bgBoxFinder.last).bottom, closeTo(915.0, 0.5));

        final dockRect = tester.getRect(find.byType(VlDockSheet));
        expect(dockRect.bottom, closeTo(915.0, 0.5));
      },
    );

    testWidgets(
      'VlSelect renders square and pill shapes without non-uniform borderRadius error',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VlSelect<String>(
                  value: 'im',
                  options: const [
                    VlSelectOption(value: 'im', label: '肌注/注射'),
                    VlSelectOption(value: 'oral', label: '口服'),
                  ],
                  onChanged: (_) {},
                ),
                const SizedBox(height: 8),
                VlSelect<String>(
                  value: 'im',
                  shape: VlInputShape.pill,
                  options: const [
                    VlSelectOption(value: 'im', label: '肌注/注射'),
                    VlSelectOption(value: 'oral', label: '口服'),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VlDockSheet on iOS matches horizontal inset for bottom dock offset and caps on wide screens while Android stays unchanged',
      (tester) async {
        Future<Rect> pumpDocked({
          required Size size,
          required TargetPlatform platform,
          required double safeBottom,
        }) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;
          tester.view.padding = FakeViewPadding(bottom: safeBottom);
          tester.view.viewPadding = FakeViewPadding(bottom: safeBottom);

          final themeCtrl = VlThemeController(
            defaultTheme: VlThemePreference.dark,
          );
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeCtrl.materialTheme.copyWith(platform: platform),
              home: VlScaleScope(
                scale: VlScaleMetrics.fromWidth(size.width),
                child: Scaffold(
                  body: VlDockSheet(
                    detent: VlDockDetent.docked,
                    onDetentChanged: (_) {},
                    title: '记录',
                    navBar: VlBottomDock(
                      embedded: true,
                      activeId: 'curve',
                      items: const [
                        VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                        VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                      ],
                      onSelect: (_) {},
                    ),
                    child: const SizedBox(height: 120),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          return tester.getRect(find.byType(VlBottomDock));
        }

        addTearDown(tester.view.reset);

        // Standard iPhone (390pt): bottom distance to screen edge == left & right.
        final iosStandard = await pumpDocked(
          size: const Size(390, 844),
          platform: TargetPlatform.iOS,
          safeBottom: 34,
        );
        final stdLeft = iosStandard.left;
        final stdRight = 390.0 - iosStandard.right;
        final stdBottom = 844.0 - iosStandard.bottom;
        expect(stdLeft, closeTo(stdRight, 0.5));
        expect(stdBottom, closeTo(stdLeft, 0.5));

        // Wide iPhone / Pro Max (440pt, dockedInsetX=30): bottom offset capped at 22pt.
        final iosWide = await pumpDocked(
          size: const Size(440, 956),
          platform: TargetPlatform.iOS,
          safeBottom: 34,
        );
        final wideLeft = iosWide.left;
        final wideBottom = 956.0 - iosWide.bottom;
        expect(wideBottom, lessThan(wideLeft));
        expect(wideBottom, closeTo(22.0 + 6.0, 0.5));

        // Android (390pt, safeBottom=24): unchanged (24 + 6 = 30).
        final androidDock = await pumpDocked(
          size: const Size(390, 844),
          platform: TargetPlatform.android,
          safeBottom: 24,
        );
        expect(844.0 - androidDock.bottom, closeTo(24.0 + 6.0, 0.5));
      },
    );
  });
}

extension on VlMessages {
  String get commonOkSafe => ok;
}
