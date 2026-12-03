import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _wrap(Widget child, {Size size = const Size(900, 700)}) {
  final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    theme: ctrl.materialTheme,
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(size.width),
      child: Scaffold(
        body: Center(
          child: SizedBox(width: size.width, height: size.height, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'VlMasonryGrid tucks shorter heterogeneous spans into lowest skyline slot',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: VlMasonryGrid(
              totalCols: 6,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: const [
                VlMasonryItem(
                  colSpan: 3,
                  child: SizedBox(key: ValueKey('a'), height: 220),
                ),
                VlMasonryItem(
                  colSpan: 3,
                  child: SizedBox(key: ValueKey('b'), height: 80),
                ),
                VlMasonryItem(
                  colSpan: 3,
                  child: SizedBox(key: ValueKey('c'), height: 90),
                ),
                VlMasonryItem(
                  colSpan: 6,
                  child: SizedBox(key: ValueKey('full'), height: 60),
                ),
              ],
            ),
          ),
          size: const Size(612, 600),
        ),
      );
      await tester.pumpAndSettle();

      final rectA = tester.getRect(find.byKey(const ValueKey('a')));
      final rectB = tester.getRect(find.byKey(const ValueKey('b')));
      final rectC = tester.getRect(find.byKey(const ValueKey('c')));
      final rectFull = tester.getRect(find.byKey(const ValueKey('full')));

      // Card C must tuck directly under shorter card B in the right column
      expect(rectC.left, closeTo(rectB.left, 0.5));
      expect(rectC.top, closeTo(rectB.bottom + 12, 0.5));
      expect(rectC.top, lessThan(rectA.bottom));
      // Full-width card starts below the taller of the two columns (card A)
      expect(rectFull.top, closeTo(rectA.bottom + 12, 0.5));
      expect(rectFull.width, closeTo(612, 0.5));
    },
  );

  testWidgets(
    'VlDashboardEditBar & VlEditableDashboardTile wire reorder/span/hide/add actions',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        _wrap(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VlDashboardEditBar<String>(
                title: 'Customize',
                breakpointLabel: 'Wide',
                resetLabel: 'Reset',
                doneLabel: 'Done',
                addCardsLabel: 'Add:',
                hiddenItems: const ['hidden_a'],
                itemTitle: (id) => 'Card $id',
                onAddItem: (id) => events.add('add:$id'),
                onReset: () => events.add('reset'),
                onDone: () => events.add('done'),
              ),
              const SizedBox(height: 12),
              VlEditableDashboardTile<String>(
                id: 'tile_1',
                title: 'Tile One',
                editing: true,
                isDesktopDrag: true,
                isMultiCol: true,
                canMovePrev: false,
                canMoveNext: true,
                canResize: true,
                canHide: true,
                spanLabel: '1/2',
                nextButtonKey: const ValueKey('next-btn'),
                spanButtonKey: const ValueKey('span-btn'),
                hideButtonKey: const ValueKey('hide-btn'),
                onMovePrev: () => events.add('prev'),
                onMoveNext: () => events.add('next'),
                onCycleSpan: () => events.add('span'),
                onHide: () => events.add('hide'),
                onDropReorder: (d) => events.add('drop:$d'),
                child: const SizedBox(height: 60),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Card hidden_a'));
      await tester.tap(find.text('Reset'));
      await tester.tap(find.text('Done'));
      await tester.tap(find.byKey(const ValueKey('next-btn')));
      await tester.tap(find.byKey(const ValueKey('span-btn')));
      await tester.tap(find.byKey(const ValueKey('hide-btn')));
      await tester.pumpAndSettle();

      expect(events, ['add:hidden_a', 'reset', 'done', 'next', 'span', 'hide']);
    },
  );

  testWidgets(
    'VlMetricGrid, VlStripeMetricTile, VlCalloutBanner, and VlDayTimelineGroup render cleanly',
    (tester) async {
      String? tappedDay;
      String? editedEntry;
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VlCalloutBanner(
                  accentColor: Color(0xFFDC2626),
                  icon: 'warning',
                  title: 'Interaction Warning',
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(11, 0, 11, 9),
                      child: Text('Sample callout body'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const VlMetricGrid(
                  children: [
                    VlStripeMetricTile(
                      stripeColor: Color(0xFF0D9488),
                      title: 'Metric A',
                      badgeLabel: 'In range',
                      badgeTone: VlTone.secondary,
                      secondaryBadgeLabel: 'NE 25%',
                      valueText: '82%',
                      subText: 'Peak 85% · Steady',
                    ),
                    VlStripeMetricTile(
                      stripeColor: Color(0xFFEA580C),
                      title: 'Metric B',
                      badgeLabel: 'Peak',
                      badgeTone: VlTone.primary,
                      valueText: '51 ng/mL',
                      subText: 'Peak 54 ng/mL',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                VlDayTimelineGroup<String>(
                  dateLabel: '2026/12/04',
                  onTapGroup: () => tappedDay = '2026/12/04',
                  onEntryAction: (id) => editedEntry = id,
                  entries: const [
                    VlDayTimelineEntry<String>(
                      item: 'entry-1',
                      timeText: '09:00',
                      dotColor: Color(0xFF0D9488),
                      title: 'Morning Entry',
                      subtitle: '10 mg · Oral',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Interaction Warning'), findsOneWidget);
      expect(find.text('Metric A'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.text('Morning Entry'), findsOneWidget);

      await tester.tap(find.text('2026/12/04'));
      await tester.pumpAndSettle();
      expect(tappedDay, '2026/12/04');

      await tester.tap(find.byType(VlIconButton));
      await tester.pumpAndSettle();
      expect(editedEntry, 'entry-1');
    },
  );

  test('vlBuildTimeAxisTicks, vlDecimateVisibleIndices, and vlNiceCeil invariants', () {
    final ticks = vlBuildTimeAxisTicks(
      490000.0,
      490072.0,
      48.0,
      500.0,
      false,
      (m) => 'M$m',
    );
    expect(ticks, isNotEmpty);
    for (final tk in ticks) {
      expect(tk.x, inInclusiveRange(46.0, 550.0));
    }

    final xs = List<double>.generate(2000, (i) => i.toDouble());
    final ys = List<double>.generate(2000, (i) => (i == 999) ? 999.0 : 1.0);
    final decimated = vlDecimateVisibleIndices(xs, ys, 0, 1999, 300);
    expect(decimated.length, lessThan(2000));
    expect(decimated.contains(999), isTrue);

    expect(vlNiceCeil(87.0), 100.0);
    expect(vlNiceCeil(11.0), 12.0);
    expect(vlFormatChartValue(1250.4), '1250');
  });
}
