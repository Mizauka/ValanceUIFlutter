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

      final idleIconBottom = tester
          .getBottomLeft(find.byType(VlIcon).first)
          .dy;
      final idleLabelTop = tester.getTopLeft(find.text('曲线').first).dy;
      final idleGap = idleLabelTop - idleIconBottom;

      // Press and hold the active dock tab to promote labels to VlMotionOverlay.
      final pressPos = tester.getCenter(find.text('曲线').first);
      final gesture = await tester.startGesture(pressPos);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));

      final icons = find.byType(VlIcon).evaluate().toList();
      final labels = find.text('曲线').evaluate().toList();
      expect(labels.length, greaterThanOrEqualTo(2));

      // The overlay copy is the last rendered pair in VlMotionOverlay.
      final overlayIconRect = tester.getRect(
        find.byElementPredicate((e) => e == icons[icons.length - 2]),
      );
      final overlayLabelRect = tester.getRect(
        find.byElementPredicate((e) => e == labels.last),
      );
      final pressedGap = overlayLabelRect.top - overlayIconRect.bottom;

      expect(
        pressedGap,
        closeTo(idleGap, 0.05),
        reason:
            'Icon-to-label vertical gap shifted on press: idle=$idleGap, pressed=$pressedGap',
      );
      expect(
        overlayLabelRect.height,
        closeTo(tester.getRect(find.text('曲线').first).height, 0.05),
        reason: 'Dock label line-box height changed when lifted to overlay',
      );

      await gesture.up();
      await tester.pumpAndSettle();
    },
  );
}
