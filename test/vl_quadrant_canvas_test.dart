import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

void main() {
  group('VlQuadrantMath pure geometry', () {
    test('single point produces exact centroid and zero spread', () {
      final m = computeVlQuadrantMetrics(
        points: const [VlQuadrantPoint(0.6, -0.4)],
      );
      expect(m.valence, closeTo(0.6, 1e-6));
      expect(m.arousal, closeTo(-0.4, 1e-6));
      expect(m.spread, closeTo(0.0, 1e-6));
      expect(m.sampleCount, 1);
      expect(m.zone, VlQuadrantZone.lowPositive);
    });

    test('opposite points produce centered centroid and high spread', () {
      final m = computeVlQuadrantMetrics(
        points: const [
          VlQuadrantPoint(-0.8, 0.8),
          VlQuadrantPoint(0.8, -0.8),
        ],
      );
      expect(m.valence, closeTo(0.0, 1e-6));
      expect(m.arousal, closeTo(0.0, 1e-6));
      expect(m.spread, greaterThan(0.95));
      expect(m.zone, VlQuadrantZone.neutral);
    });

    test('arc-length resampling prevents slow stroke segments from biasing centroid', () {
      // 20 tightly clustered samples near (-0.8, 0) + 1 jump to (+0.8, 0)
      final pts = <VlQuadrantPoint>[
        for (var i = 0; i < 20; i++) VlQuadrantPoint(-0.8 + i * 0.001, 0.0),
        const VlQuadrantPoint(0.8, 0.0),
      ];
      final m = computeVlQuadrantMetrics(
        strokes: [VlQuadrantStroke(pts)],
      );
      // Uniform arc-length resampling puts centroid near 0, not near -0.8
      expect(m.valence.abs(), lessThan(0.1));
      expect(m.spread, greaterThan(0.4));
    });

    test('classifies all four quadrants and neutral center', () {
      expect(classifyVlQuadrantZone(0.05, -0.05), VlQuadrantZone.neutral);
      expect(classifyVlQuadrantZone(0.5, 0.5), VlQuadrantZone.highPositive);
      expect(classifyVlQuadrantZone(0.5, -0.5), VlQuadrantZone.lowPositive);
      expect(classifyVlQuadrantZone(-0.5, 0.5), VlQuadrantZone.highNegative);
      expect(classifyVlQuadrantZone(-0.5, -0.5), VlQuadrantZone.lowNegative);
    });
  });

  group('VlQuadrantCanvas widget & gesture isolation', () {
    testWidgets(
      'tap adds a point, vertical drag draws a stroke, and enclosing ScrollView stays unmoved',
      (tester) async {
        final themeCtrl = VlThemeController();
        final scrollCtrl = ScrollController();
        addTearDown(scrollCtrl.dispose);

        final points = <VlQuadrantPoint>[];
        final strokes = <VlQuadrantStroke>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: themeCtrl.materialTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                controller: scrollCtrl,
                child: Column(
                  children: [
                    const SizedBox(height: 80),
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: StatefulBuilder(
                        builder: (ctx, setState) => VlQuadrantCanvas(
                          points: points,
                          strokes: strokes,
                          labels: const VlQuadrantLabels(
                            topRight: 'Excited',
                            bottomRight: 'Calm',
                            topLeft: 'Anxious',
                            bottomLeft: 'Low',
                          ),
                          onPointAdded: (p) => setState(() => points.add(p)),
                          onStrokeAdded: (s) => setState(() => strokes.add(s)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 1200),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final canvasFinder = find.byType(VlQuadrantCanvas);
        final topLeft = tester.getTopLeft(canvasFinder);

        // 1. Tap top-right quadrant -> registers discrete point
        await tester.tapAt(topLeft + const Offset(210, 70));
        await tester.pump();
        expect(points.length, 1);
        expect(points.first.x, greaterThan(0.3));
        expect(points.first.y, greaterThan(0.3));

        // 2. Vertical drag inside canvas -> registers freehand stroke, ScrollView stays at 0!
        final gesture = await tester.startGesture(topLeft + const Offset(80, 60));
        for (var step = 1; step <= 8; step++) {
          await gesture.moveTo(topLeft + Offset(80.0 + step * 4, 60.0 + step * 18));
          await tester.pump();
        }
        await gesture.up();
        await tester.pump();

        expect(strokes.length, 1);
        expect(strokes.first.points.length, greaterThanOrEqualTo(3));
        expect(scrollCtrl.offset, closeTo(0.0, 1e-6));
      },
    );

    testWidgets('renders trajectory mode with phase arrows cleanly', (tester) async {
      final themeCtrl = VlThemeController();
      await tester.pumpWidget(
        MaterialApp(
          theme: themeCtrl.materialTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: VlQuadrantCanvas(
                  interactive: false,
                  trajectoryNodes: const [
                    VlQuadrantTrajectoryNode(
                      valence: -0.3,
                      arousal: -0.4,
                      spread: 0.1,
                      label: 'Baseline',
                    ),
                    VlQuadrantTrajectoryNode(
                      valence: 0.5,
                      arousal: 0.6,
                      spread: 0.2,
                      label: 'Peak',
                    ),
                    VlQuadrantTrajectoryNode(
                      valence: -0.4,
                      arousal: 0.5,
                      spread: 0.4,
                      label: 'Comedown',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VlQuadrantCanvas), findsOneWidget);
      // Flat borderRadius == 0 still clips painted halos via ClipRect.
      expect(
        find.descendant(
          of: find.byType(VlQuadrantCanvas),
          matching: find.byType(ClipRect),
        ),
        findsOneWidget,
      );
    });
  });

  group('VlAnimatedCollapse, VlIconButton.iconTurns, and icons', () {
    testWidgets('VlAnimatedCollapse keeps child mounted during collapse and unmounts at 0', (tester) async {
      var expanded = true;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                outerSetState = setState;
                return VlAnimatedCollapse(
                  expanded: expanded,
                  duration: const Duration(milliseconds: 240),
                  child: const SizedBox(
                    key: ValueKey('collapse-body'),
                    height: 120,
                    child: Text('Collapsible content'),
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('collapse-body')), findsOneWidget);
      expect(tester.getSize(find.byType(VlAnimatedCollapse)).height, closeTo(120, 1));

      // Trigger collapse: mid-way through, child MUST still be mounted and visibly shrinking!
      outerSetState(() => expanded = false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byKey(const ValueKey('collapse-body')), findsOneWidget);
      final midHeight = tester.getSize(find.byType(VlAnimatedCollapse)).height;
      expect(midHeight, greaterThan(0));
      expect(midHeight, lessThan(120));

      // After settling, child is unmounted cleanly and height is 0.
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('collapse-body')), findsNothing);
      expect(tester.getSize(find.byType(VlAnimatedCollapse)).height, closeTo(0, 0.5));
    });

    testWidgets('VlIconButton.iconTurns rotates only inner icon and icons exist', (tester) async {
      expect(vlIconRegistry.containsKey('undo'), isTrue);
      expect(vlIconRegistry.containsKey('maximize'), isTrue);

      final themeCtrl = VlThemeController();
      await tester.pumpWidget(
        MaterialApp(
          theme: themeCtrl.materialTheme,
          home: Scaffold(
            body: Center(
              child: VlIconButton(
                icon: 'chevron-down',
                iconTurns: 0.5,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AnimatedRotation is INSIDE VlIconButton (not wrapping the button shell).
      expect(
        find.descendant(
          of: find.byType(VlIconButton),
          matching: find.byType(AnimatedRotation),
        ),
        findsOneWidget,
      );
    });
  });
}
