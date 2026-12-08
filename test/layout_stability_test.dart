import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _host(Widget child, {Size size = const Size(900, 700)}) {
  final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ctrl.materialTheme,
    home: Scaffold(
      body: Center(
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('palette grid keeps two columns for a one-pixel resize', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final theme = VlThemeController(defaultTheme: VlThemePreference.light);

    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 500,
          child: VlPalettePicker(themeController: theme, compact: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final first = find.byKey(
      ValueKey<String>('palette-${kStandardPalettes[0].id}'),
    );
    final second = find.byKey(
      ValueKey<String>('palette-${kStandardPalettes[1].id}'),
    );
    final p0 = tester.getTopLeft(first);
    final p1 = tester.getTopLeft(second);
    expect(p1.dy, closeTo(p0.dy, 0.5));
    expect(p1.dx, greaterThan(p0.dx + 20));
  });

  testWidgets('drawer width is frozen while open before back progress', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        VlPushDrawer(
          open: true,
          onOpenChanged: (_) {},
          drawer: LayoutBuilder(
            builder: (context, constraints) => Text(
              constraints.maxWidth.toStringAsFixed(1),
              key: const ValueKey<String>('drawer-width'),
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialWidth = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-width')))
        .data;

    await tester.binding.setSurfaceSize(const Size(901, 700));
    await tester.pump();
    final afterResize = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-width')))
        .data;
    expect(afterResize, initialWidth);
  });

  testWidgets('drawer border does not resize content at full open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier<double>(0.0);
    addTearDown(progress.dispose);

    await tester.pumpWidget(
      _host(
        VlPushDrawer(
          open: true,
          backProgress: progress,
          onOpenChanged: (_) {},
          drawer: LayoutBuilder(
            builder: (context, constraints) => Text(
              constraints.maxWidth.toStringAsFixed(1),
              key: const ValueKey<String>('drawer-border-width'),
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // p = 0.99: the rounded-edge border is transparent.
    progress.value = 0.01;
    await tester.pump();
    final nearlyOpen = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-border-width')))
        .data;

    // p = 1.0: the border becomes visible. Its width must not consume a
    // layout pixel from the drawer content.
    progress.value = 0.0;
    await tester.pump();
    final fullyOpen = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-border-width')))
        .data;
    expect(fullyOpen, nearlyOpen);
  });

  testWidgets('drawer width is frozen while predictive progress is active', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier<double>(0.0);
    addTearDown(progress.dispose);

    await tester.pumpWidget(
      _host(
        VlPushDrawer(
          open: true,
          backProgress: progress,
          onOpenChanged: (_) {},
          drawer: LayoutBuilder(
            builder: (context, constraints) => Text(
              constraints.maxWidth.toStringAsFixed(1),
              key: const ValueKey<String>('drawer-width'),
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialWidth = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-width')))
        .data;

    progress.value = 0.5;
    await tester.pump();

    // A sub-pixel viewport change must not relayout the open drawer.
    await tester.binding.setSurfaceSize(const Size(901, 700));
    await tester.pump();
    final duringBack = tester
        .widget<Text>(find.byKey(const ValueKey<String>('drawer-width')))
        .data;
    expect(duringBack, initialWidth);
  });

  testWidgets(
    'VlInput focus border change keeps inline text and icon coordinates pixel-identical and pill search input supports elastic drag',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _host(
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VlInput(
                  key: ValueKey('pill-search'),
                  shape: VlInputShape.pill,
                  prefixIcon: 'search',
                  placeholder: 'Search drugs',
                  clearable: true,
                ),
                SizedBox(height: 16),
                VlInput(
                  key: ValueKey('rect-input'),
                  placeholder: 'Dose amount',
                ),
              ],
            ),
          ),
          size: const Size(390, 300),
        ),
      );
      await tester.pumpAndSettle();

      for (final inputKey in const ['pill-search', 'rect-input']) {
        final inputFinder = find.byKey(ValueKey(inputKey));
        final editableFinder = find.descendant(
          of: inputFinder,
          matching: find.byType(EditableText),
        );
        final beforeRect = tester.getRect(editableFinder);
        final iconFinder = find.descendant(
          of: inputFinder,
          matching: find.byType(VlIcon),
        );
        final iconBefore = iconFinder.evaluate().isNotEmpty
            ? tester.getTopLeft(iconFinder.first)
            : null;

        // Focus via tap -> border width changes from 1.0 to 1.5.
        await tester.tap(inputFinder);
        await tester.pumpAndSettle();

        final afterRect = tester.getRect(editableFinder);
        expect(
          afterRect.left,
          closeTo(beforeRect.left, 0.001),
          reason: '$inputKey inline text left coordinate shifted on focus',
        );
        expect(
          afterRect.top,
          closeTo(beforeRect.top, 0.001),
          reason: '$inputKey inline text top coordinate shifted on focus',
        );
        if (iconBefore != null) {
          final iconAfter = tester.getTopLeft(iconFinder.first);
          expect(iconAfter.dx, closeTo(iconBefore.dx, 0.001));
          expect(iconAfter.dy, closeTo(iconBefore.dy, 0.001));
        }
      }

      // Pill search input wraps in VlElasticPress and responds to press+drag.
      final pillFinder = find.byKey(const ValueKey('pill-search'));
      expect(
        find.descendant(
          of: pillFinder,
          matching: find.byType(VlElasticPress),
        ),
        findsOneWidget,
      );
      final pillCenter = tester.getCenter(pillFinder);
      final gesture = await tester.startGesture(pillCenter);
      await tester.pump(const Duration(milliseconds: 140));
      await gesture.moveTo(pillCenter + const Offset(28, 12));
      await tester.pump(const Duration(milliseconds: 120));

      final transformFinder = find.descendant(
        of: pillFinder,
        matching: find.byType(Transform),
      );
      expect(transformFinder, findsWidgets);
      final hasNonIdentity = transformFinder
          .evaluate()
          .map((e) => (e.widget as Transform).transform)
          .any((m) => m != Matrix4.identity());
      expect(
        hasNonIdentity,
        isTrue,
        reason: 'Search pill VlInput should apply elastic drag/swell transform',
      );

      await gesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Pill search VlInput preserves EditableTextState, focus, and soft keyboard across multi-frame touch taps, prefix icon taps, and elastic rebound',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final focusNode = FocusNode();
      final ctrl = TextEditingController();
      addTearDown(focusNode.dispose);
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        _host(
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: VlInput(
                key: const ValueKey('search-pill-kb'),
                controller: ctrl,
                focusNode: focusNode,
                shape: VlInputShape.pill,
                prefixIcon: 'search',
                placeholder: 'Search drugs',
                clearable: true,
              ),
            ),
          ),
          size: const Size(390, 300),
        ),
      );
      await tester.pumpAndSettle();

      final pillFinder = find.byKey(const ValueKey('search-pill-kb'));
      final editableFinder = find.descendant(
        of: pillFinder,
        matching: find.byType(EditableText),
      );
      final initialEditableState = tester.state<EditableTextState>(
        editableFinder,
      );

      // 1. Realistic human touch tap (pointer held across several frames so
      //    VlElasticPress swell animates mid-tap) must NOT unmount TextField,
      //    must open the soft keyboard, and must stay open after rebound settles.
      final tap = await tester.startGesture(tester.getCenter(pillFinder));
      await tester.pump(const Duration(milliseconds: 64));
      await tap.up();
      await tester.pump(const Duration(milliseconds: 16));

      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        identical(
          tester.state<EditableTextState>(editableFinder),
          initialEditableState,
        ),
        isTrue,
      );

      // Wait for full elastic rebound (>400ms) -> EditableTextState & keyboard
      // MUST remain mounted and visible (never retracted on rebound finish).
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        identical(
          tester.state<EditableTextState>(editableFinder),
          initialEditableState,
        ),
        isTrue,
      );

      tester.testTextInput.enterText('fluvoxamine');
      await tester.pump();
      expect(ctrl.text, 'fluvoxamine');

      // 2. Unfocus and tap directly on the prefix search icon -> must also focus
      //    and show the soft keyboard cleanly.
      focusNode.unfocus();
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isFalse);

      final iconFinder = find.descendant(
        of: pillFinder,
        matching: find.byType(VlIcon),
      );
      final iconTap = await tester.startGesture(
        tester.getCenter(iconFinder.first),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await iconTap.up();
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    },
  );

  testWidgets(
    'VlIosKeyboardAccessoryHost toggles Done bar on iOS without reparenting EditableTextState or dropping keyboard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var imeBottom = 0.0;
      late StateSetter setHostState;

      final themeCtrl = VlThemeController(
        defaultTheme: VlThemePreference.light,
      );
      addTearDown(themeCtrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeCtrl.materialTheme.copyWith(platform: TargetPlatform.iOS),
          home: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  viewInsets: EdgeInsets.only(bottom: imeBottom),
                ),
                child: VlIosKeyboardAccessoryHost(
                  doneLabel: '完成',
                  child: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.all(24),
                      child: VlInput(
                        key: const ValueKey('ios-num-input'),
                        focusNode: focusNode,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        placeholder: 'Dose',
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final editableFinder = find.descendant(
        of: find.byKey(const ValueKey('ios-num-input')),
        matching: find.byType(EditableText),
      );
      final initialState = tester.state<EditableTextState>(editableFinder);

      await tester.tap(find.byKey(const ValueKey('ios-num-input')));
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.byKey(const ValueKey('vl-ios-keyboard-done-btn')), findsNothing);

      // Simulate iOS keyboard rising -> Done bar appears without unmounting EditableTextState.
      setHostState(() => imeBottom = 300.0);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('vl-ios-keyboard-done-btn')),
        findsOneWidget,
      );
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        identical(tester.state<EditableTextState>(editableFinder), initialState),
        isTrue,
      );
    },
  );

  testWidgets(
    'VlBottomDock preserves exact icon-to-label vertical gap between idle and pressed overlay under mismatched parent text height',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _host(
          // Mimics ValenceShell wrapping VlDockSheet in height: 1.0 + even
          // leading distribution while resetting DefaultTextStyle around navBar.
          DefaultTextHeightBehavior(
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: true,
              applyHeightToLastDescent: true,
              leadingDistribution: TextLeadingDistribution.even,
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(height: 1.0),
              child: VlMotionOverlay(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: DefaultTextHeightBehavior(
                      textHeightBehavior: const TextHeightBehavior(),
                      child: DefaultTextStyle(
                        style: const TextStyle(fontSize: 14),
                        child: VlBottomDock(
                          embedded: true,
                          activeId: 'curve',
                          onSelect: (_) {},
                          items: const [
                            VlDockItem(
                              id: 'curve',
                              icon: 'curve',
                              label: '曲线',
                            ),
                            VlDockItem(
                              id: 'records',
                              icon: 'clock',
                              label: '记录',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          size: const Size(390, 300),
        ),
      );
      await tester.pumpAndSettle();

      final idleIconFinder = find.byType(VlIcon).first;
      final idleLabelFinder = find.text('曲线');
      final idleIconRo = tester.renderObject<RenderBox>(idleIconFinder);
      final idleLabelRo = tester.renderObject<RenderBox>(idleLabelFinder);
      final idleIconBottom = tester.getBottomLeft(idleIconFinder).dy;
      final idleLabelTop = tester.getTopLeft(idleLabelFinder).dy;
      final idleGap = idleLabelTop - idleIconBottom;

      // Press and hold the active dock tab to redirect paint into VlMotionOverlay.
      final pressPos = tester.getCenter(idleLabelFinder);
      final gesture = await tester.startGesture(pressPos);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));

      // Single-RenderObject paint redirection must NEVER duplicate labels or
      // icons into a second widget tree while lifted to VlMotionOverlay.
      expect(find.text('曲线'), findsOneWidget);
      expect(find.byType(CompositedTransformFollower), findsOneWidget);

      final pressedIconRo = tester.renderObject<RenderBox>(idleIconFinder);
      final pressedLabelRo = tester.renderObject<RenderBox>(idleLabelFinder);
      expect(identical(pressedIconRo, idleIconRo), isTrue);
      expect(identical(pressedLabelRo, idleLabelRo), isTrue);

      final pressedGap =
          tester.getTopLeft(idleLabelFinder).dy -
          tester.getBottomLeft(idleIconFinder).dy;

      expect(
        pressedGap,
        closeTo(idleGap, 0.001),
        reason:
            'Icon-to-label vertical gap shifted on press: idle=$idleGap, pressed=$pressedGap',
      );
      expect(
        pressedLabelRo.size.height,
        closeTo(idleLabelRo.size.height, 0.001),
        reason: 'Dock label line-box height changed when lifted to overlay',
      );

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(CompositedTransformFollower), findsNothing);
    },
  );

  testWidgets(
    'VlCollapsibleMobileBar uses solid pure color + scroll hairline divider and VlWorkbenchShell has no bottom scrim',
    (tester) async {
      final headerCtrl = VlExpandableHeaderController();
      addTearDown(headerCtrl.dispose);

      await tester.pumpWidget(
        _host(
          VlWorkbenchShell(
            isMobile: true,
            mobileHeaderController: headerCtrl,
            titlebar: VlCollapsibleMobileBar(
              title: 'Settings',
              controller: headerCtrl,
              leading: const SizedBox(width: 32, height: 32),
            ),
            mobileDock: const Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(height: 64),
            ),
            center: VlExpandableHeaderScrollObserver(
              controller: headerCtrl,
              child: ListView.builder(
                itemCount: 30,
                itemBuilder: (_, i) => SizedBox(
                  height: 48,
                  child: Text('Row $i'),
                ),
              ),
            ),
          ),
          size: const Size(390, 700),
        ),
      );
      await tester.pumpAndSettle();

      // Zero Gaussian edge scrims anywhere in mobile shell or top bar.
      expect(find.byType(VlBlurredEdgeScrim), findsNothing);

      // Content starts cleanly below the solid bar (never bleeding behind it).
      final barRect = tester.getRect(find.byType(VlCollapsibleMobileBar));
      final firstRowTop = tester.getTopLeft(find.text('Row 0')).dy;
      expect(firstRowTop, greaterThanOrEqualTo(barRect.bottom - 0.5));

      // Divider starts hidden at top (opacity 0), then appears once scrolled.
      AnimatedOpacity dividerOpacity() => tester
          .widgetList<AnimatedOpacity>(
            find.descendant(
              of: find.byType(VlCollapsibleMobileBar),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .first;

      expect(dividerOpacity().opacity, 0.0);
      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(headerCtrl.scrolled, isTrue);
      expect(dividerOpacity().opacity, 1.0);
    },
  );
}
