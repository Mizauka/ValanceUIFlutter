import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

void main() {
  testWidgets(
    'VlScrollBehavior uses elastic VlBouncingScrollPhysics on iOS and clamps on desktop',
    (tester) async {
      late ScrollPhysics iosPhysics;
      late ScrollPhysics winPhysics;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          scrollBehavior: const VlScrollBehavior(),
          home: Builder(
            builder: (context) {
              iosPhysics = ScrollConfiguration.of(
                context,
              ).getScrollPhysics(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(iosPhysics, isA<VlBouncingScrollPhysics>());
      expect(iosPhysics.carriedMomentum(500.0), 0.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.windows),
          themeAnimationDuration: Duration.zero,
          scrollBehavior: const VlScrollBehavior(),
          home: Builder(
            builder: (context) {
              winPhysics = ScrollConfiguration.of(
                context,
              ).getScrollPhysics(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(winPhysics, isA<VlClampingScrollPhysics>());
      expect(winPhysics.carriedMomentum(500.0), 0.0);
    },
  );

  testWidgets(
    'VlScrollArea elastically compresses scrollbar thumb during iOS overscroll and springs back',
    (tester) async {
      final ctrl = ScrollController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildValanceMaterialTheme(
            VlThemeTokens.resolve(
              theme: VlResolvedTheme.light,
              accentScheme: VlAccentScheme.standard,
              paletteId: 'valance',
            ),
          ).copyWith(platform: TargetPlatform.iOS),
          scrollBehavior: const VlScrollBehavior(),
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: VlScrollArea(
                controller: ctrl,
                child: Column(
                  children: [
                    for (var i = 0; i < 30; i++)
                      SizedBox(height: 40, child: Text('Row $i')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final thumbFinder = find.descendant(
        of: find.byType(VlScrollArea),
        matching: find.byType(AnimatedContainer),
      );
      expect(thumbFinder, findsOneWidget);
      final restHeight = tester.getSize(thumbFinder).height;
      expect(restHeight, greaterThan(20.0));

      // Overscroll past the top boundary (pixels < 0) on iOS.
      final gesture = await tester.startGesture(const Offset(150, 100));
      await gesture.moveBy(const Offset(0, 180));
      await tester.pump();

      expect(ctrl.position.pixels, lessThan(0.0));
      final compressedHeight = tester.getSize(thumbFinder).height;
      expect(compressedHeight, lessThan(restHeight));

      // Release and let iOS BouncingScrollPhysics spring back to 0.
      await gesture.up();
      await tester.pumpAndSettle();

      expect(ctrl.position.pixels, closeTo(0.0, 0.5));
      expect(tester.getSize(thumbFinder).height, closeTo(restHeight, 1.0));
    },
  );

  test('VlIconNode caches parsed SVG paths and VlThemeController caches tokens', () {
    const node = VlIconNode.path('M1.5 3H6.2L7.7 4.8H14.5V13H1.5V3Z');
    expect(identical(node.buildPath(), node.buildPath()), isTrue);

    const dashed = VlIconNode.circle(8, 8, 5.1, dashArray: [2.4, 1.6]);
    expect(identical(dashed.buildStrokePath(), dashed.buildStrokePath()), isTrue);

    final themeCtrl = VlThemeController();
    addTearDown(themeCtrl.dispose);
    final t1 = themeCtrl.tokens;
    final t2 = themeCtrl.tokens;
    expect(identical(t1, t2), isTrue);

    final m1 = themeCtrl.materialTheme;
    final m2 = themeCtrl.materialTheme;
    expect(identical(m1, m2), isTrue);

    themeCtrl.setThemePreference(VlThemePreference.dark);
    final t3 = themeCtrl.tokens;
    expect(identical(t1, t3), isFalse);
    expect(t3.isDark, isTrue);
  });

  testWidgets(
    'VlCollapse close animation starts with initial velocity and decelerates cleanly',
    (tester) async {
      bool open = true;
      late StateSetter setOuterState;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildValanceMaterialTheme(
            VlThemeTokens.resolve(
              theme: VlResolvedTheme.light,
              accentScheme: VlAccentScheme.standard,
              paletteId: 'valance',
            ),
          ),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setOuterState = setState;
                return VlCollapse(
                  open: open,
                  duration: const Duration(milliseconds: 300),
                  child: const SizedBox(height: 400, width: 200),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boxFinder = find.byType(VlCollapse);
      expect(tester.getSize(boxFinder).height, closeTo(400.0, 0.5));

      // Trigger collapse and advance only 20% of the duration (60ms of 300ms).
      setOuterState(() => open = false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      // With a decelerating close curve (initial velocity > 0), height drops
      // rapidly right away (more than 45% closed in the first 20% of time).
      final earlyHeight = tester.getSize(boxFinder).height;
      expect(earlyHeight, lessThan(220.0));
      expect(earlyHeight, greaterThan(0.0));

      await tester.pumpAndSettle();
      expect(tester.getSize(boxFinder).height, closeTo(0.0, 0.5));
    },
  );

  testWidgets(
    'Promoted VlFolderSection, VlTreeFileRow, and VlSeverityDots render and toggle cleanly',
    (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildValanceMaterialTheme(
            VlThemeTokens.resolve(
              theme: VlResolvedTheme.light,
              accentScheme: VlAccentScheme.standard,
              paletteId: 'valance',
            ),
          ),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VlFieldLabel('Category'),
                VlFolderSection(
                  label: 'Hormones',
                  count: 1,
                  defaultOpen: true,
                  child: VlTreeFileRow(
                    title: 'Estradiol Valerate',
                    subtitle: 'EV',
                    icon: 'pill',
                    active: true,
                    trailing: const [VlPillBadge(label: 'HRT')],
                    onTap: () => tapped = true,
                  ),
                ),
                const VlSeverityDots(
                  dots: 4,
                  overflowDots: 1,
                  color: Color(0xFF16A34A),
                  label: 'Common',
                  trailingText: '4 mg',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Estradiol Valerate', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Common'), findsOneWidget);

      await tester.tap(find.byType(VlTreeFileRow));
      expect(tapped, isTrue);

      await tester.tap(find.text('Hormones'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Estradiol Valerate', findRichText: true),
        findsNothing,
      );
    },
  );
}
