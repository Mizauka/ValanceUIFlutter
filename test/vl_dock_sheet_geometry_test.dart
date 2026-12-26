import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

class _DeviceProfile {
  const _DeviceProfile({
    required this.name,
    required this.platform,
    required this.width,
    required this.height,
    required this.top,
    required this.bottom,
    this.imeHeights = const [0.0, 300.0, 336.0, 376.0],
  });

  final String name;
  final TargetPlatform platform;
  final double width;
  final double height;
  final double top;
  final double bottom;
  final List<double> imeHeights;
}

void main() {
  const profiles = <_DeviceProfile>[
    _DeviceProfile(
      name: 'iPhone SE (3rd gen)',
      platform: TargetPlatform.iOS,
      width: 375,
      height: 667,
      top: 20,
      bottom: 0,
      imeHeights: [0.0, 260.0, 300.0],
    ),
    _DeviceProfile(
      name: 'iPhone 15 Pro',
      platform: TargetPlatform.iOS,
      width: 393,
      height: 852,
      top: 59,
      bottom: 34,
      imeHeights: [0.0, 336.0, 376.0],
    ),
    _DeviceProfile(
      name: 'iPhone 16 Pro Max',
      platform: TargetPlatform.iOS,
      width: 440,
      height: 956,
      top: 62,
      bottom: 34,
      imeHeights: [0.0, 346.0, 386.0],
    ),
    _DeviceProfile(
      name: 'iPhone 15 Pro landscape',
      platform: TargetPlatform.iOS,
      width: 852,
      height: 393,
      top: 0,
      bottom: 21,
      imeHeights: [0.0, 210.0, 250.0],
    ),
    _DeviceProfile(
      name: 'Android gesture bar',
      platform: TargetPlatform.android,
      width: 412,
      height: 915,
      top: 32,
      bottom: 24,
      imeHeights: [0.0, 320.0],
    ),
    _DeviceProfile(
      name: 'Android 3-button nav',
      platform: TargetPlatform.android,
      width: 412,
      height: 915,
      top: 32,
      bottom: 48,
      imeHeights: [0.0, 320.0],
    ),
    _DeviceProfile(
      name: 'Windows compact phone width',
      platform: TargetPlatform.windows,
      width: 420,
      height: 820,
      top: 0,
      bottom: 0,
      imeHeights: [0.0],
    ),
  ];

  group('VlDockSheetMetrics cross-platform geometry matrix', () {
    test(
      'satisfies hard non-overlap, top safe-area, and keyboard clearance invariants across every device x detent x keyboard combination',
      () {
        var casesChecked = 0;

        for (final dev in profiles) {
          final scale = VlScaleMetrics.fromWidth(dev.width);
          for (final hasNav in const [true, false]) {
            for (final ime in dev.imeHeights) {
              // Simulate Flutter MediaQuery when IME opens: padding.bottom zeroes,
              // viewPadding.bottom retains the hardware bottom inset.
              final padBottom = ime > 0 ? 0.0 : dev.bottom;
              final metrics = VlDockSheetMetrics.compute(
                platform: dev.platform,
                hostWidth: dev.width,
                hostHeight: dev.height,
                paddingTop: dev.top,
                viewPaddingTop: dev.top,
                paddingBottom: padBottom,
                viewPaddingBottom: dev.bottom,
                imeBottom: ime,
                hasNav: hasNav,
                dockCapsuleHeight: scale.dockCapsuleHeight,
                dockFloatingInset: scale.dockFloatingInset,
              );

              // Basic finite & monotonic detent invariants
              expect(
                metrics.dockedHeight,
                greaterThan(0.0),
                reason: '${dev.name} nav=$hasNav ime=$ime',
              );
              expect(
                metrics.halfHeight,
                greaterThanOrEqualTo(metrics.dockedHeight),
                reason: '${dev.name} nav=$hasNav ime=$ime',
              );
              expect(
                metrics.fullHeight,
                greaterThanOrEqualTo(metrics.halfHeight),
                reason: '${dev.name} nav=$hasNav ime=$ime',
              );

              // Safe bottom must never collapse to 0 when IME opens
              expect(
                metrics.safeBottom,
                closeTo(dev.bottom, 0.01),
                reason: '${dev.name} safeBottom stability under ime=$ime',
              );

              for (final detent in VlDockDetent.values) {
                final h = metrics.targetHeightFor(detent);
                final frame = metrics.frameForHeight(h);
                casesChecked++;

                // All computed coordinates must be finite & non-negative
                expect(frame.positionedHeight.isFinite, isTrue);
                expect(frame.bodyBottomPadding.isFinite, isTrue);
                expect(frame.bodyTargetHeight.isFinite, isTrue);
                expect(frame.insetX, greaterThanOrEqualTo(0.0));
                expect(frame.bottomOffset, greaterThanOrEqualTo(0.0));
                expect(frame.bodyBottomPadding, greaterThanOrEqualTo(0.0));
                expect(
                  frame.bodyTargetHeight,
                  greaterThanOrEqualTo(
                    VlDockSheetMetrics.minBodyViewportHeight,
                  ),
                );

                // iOS expanded sheet MUST stay below Dynamic Island / status bar
                if (dev.platform == TargetPlatform.iOS &&
                    detent != VlDockDetent.docked) {
                  expect(
                    frame.sheetTop,
                    greaterThanOrEqualTo(dev.top - 0.5),
                    reason:
                        '${dev.name} detent=$detent ime=$ime overlapped iOS status bar (sheetTop=${frame.sheetTop}, top=${dev.top})',
                  );
                }

                // Expanded sheet body MUST clear the full keyboard + accessory bar
                // whenever at least `minBodyViewportHeight` fits above the keyboard.
                final physicalRoomAboveKeyboard =
                    (dev.height - ime) -
                    (frame.sheetTop + frame.headerHeight);
                if (detent != VlDockDetent.docked &&
                    ime > 0 &&
                    physicalRoomAboveKeyboard >=
                        VlDockSheetMetrics.minBodyViewportHeight) {
                  expect(
                    frame.bodyBottomY,
                    lessThanOrEqualTo(dev.height - ime + 0.5),
                    reason:
                        '${dev.name} detent=$detent nav=$hasNav ime=$ime buried body behind keyboard (bodyBottomY=${frame.bodyBottomY}, kbTop=${dev.height - ime})',
                  );
                }
              }

              // Downward rubber-band past docked floor must never produce NaN/negatives
              final rubber = metrics.frameForHeight(metrics.dockedHeight - 36.0);
              expect(rubber.rubberDownOffset, closeTo(36.0, 0.01));
              expect(rubber.boxHeight, closeTo(metrics.dockedHeight, 0.01));
              expect(rubber.bodyTargetHeight, greaterThanOrEqualTo(120.0));
            }
          }
        }

        expect(casesChecked, greaterThanOrEqualTo(100));
      },
    );

    test(
      'iOS enforces 20pt minimum horizontal & bottom margin (capped at 22dp), iOS < 26 clears home bar, and Android 3-button lifts full safeBottom',
      () {
        // iOS 26+ iPhone 15 Pro (393w): min iOS inset=20 -> insetX=20 -> bottomOffset=20
        final ios26_393 = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 393,
          hostHeight: 852,
          paddingTop: 59,
          viewPaddingTop: 59,
          paddingBottom: 34,
          viewPaddingBottom: 34,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
          iosMajorVersion: 26,
        );
        expect(
          ios26_393.dockedInsetX,
          closeTo(VlDockSheetMetrics.iosMinDockedInset, 0.01),
        );
        expect(
          ios26_393.dockedBottomOffset,
          closeTo(ios26_393.dockedInsetX, 0.01),
        );

        // iOS 26+ wider iPhone 16 Pro Max (440w): insetX=30 -> capped at 22dp
        final ios26_440 = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 440,
          hostHeight: 956,
          paddingTop: 62,
          viewPaddingTop: 62,
          paddingBottom: 34,
          viewPaddingBottom: 34,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
          iosMajorVersion: 26,
        );
        expect(
          ios26_440.dockedBottomOffset,
          closeTo(VlDockSheetMetrics.maxHorizontalMatchedBottomOffset, 0.01),
        );

        // iOS < 26 (e.g. iOS 18, 393w, safeBottom=34 >= insetX=20): clears 34pt home bar
        final ios18_393 = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 393,
          hostHeight: 852,
          paddingTop: 59,
          viewPaddingTop: 59,
          paddingBottom: 34,
          viewPaddingBottom: 34,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
          iosMajorVersion: 18,
        );
        expect(
          ios18_393.dockedInsetX,
          closeTo(VlDockSheetMetrics.iosMinDockedInset, 0.01),
        );
        expect(ios18_393.dockedBottomOffset, closeTo(34.0, 0.01));

        // iOS < 26 without home bar (iPhone SE, 375w, safeBottom=0 < insetX=20): matches iOS min inset=20
        final ios18Se = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 375,
          hostHeight: 667,
          paddingTop: 20,
          viewPaddingTop: 20,
          paddingBottom: 0,
          viewPaddingBottom: 0,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
          iosMajorVersion: 18,
        );
        expect(
          ios18Se.dockedInsetX,
          closeTo(VlDockSheetMetrics.iosMinDockedInset, 0.01),
        );
        expect(
          ios18Se.dockedBottomOffset,
          closeTo(VlDockSheetMetrics.iosMinDockedInset, 0.01),
        );

        // Android 3-button nav (48dp > 36dp): full 12 + 48 = 60dp lift
        final android3Btn = VlDockSheetMetrics.compute(
          platform: TargetPlatform.android,
          hostWidth: 412,
          hostHeight: 915,
          paddingTop: 32,
          viewPaddingTop: 32,
          paddingBottom: 48,
          viewPaddingBottom: 48,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
        );
        expect(android3Btn.dockedBottomOffset, closeTo(60.0, 0.01));
      },
    );

    test(
      'half detent rises significantly when keyboard opens on iPhone 15 Pro so form workspace stays usable',
      () {
        final closed = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 393,
          hostHeight: 852,
          paddingTop: 59,
          viewPaddingTop: 59,
          paddingBottom: 34,
          viewPaddingBottom: 34,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
        );
        final open = VlDockSheetMetrics.compute(
          platform: TargetPlatform.iOS,
          hostWidth: 393,
          hostHeight: 852,
          paddingTop: 59,
          viewPaddingTop: 59,
          paddingBottom: 0,
          viewPaddingBottom: 34,
          imeBottom: 376,
          hasNav: true,
          dockCapsuleHeight: 60,
          dockFloatingInset: 12,
        );
        expect(open.halfHeight, greaterThan(closed.halfHeight + 200.0));
        final openFrame = open.frameForHeight(open.halfHeight);
        expect(openFrame.bodyTargetHeight, greaterThan(280.0));
        expect(openFrame.bodyBottomY, closeTo(852.0 - 376.0, 0.5));
      },
    );

    test(
      'expanded floating sheet top corners are concentric with header buttons (independent of device corner radius) and aligned at 16px with body content',
      () {
        for (final devR in const [0.0, 28.0, 32.0, 36.0, 40.0, 44.0, 55.0]) {
          final metrics = VlDockSheetMetrics.compute(
            platform: TargetPlatform.android,
            hostWidth: 390,
            hostHeight: 844,
            paddingTop: 32,
            viewPaddingTop: 32,
            paddingBottom: 24,
            viewPaddingBottom: 24,
            imeBottom: 0,
            hasNav: true,
            dockCapsuleHeight: 60,
            dockFloatingInset: 12,
            expandedBottomRadius: devR,
          );
          final expanded = metrics.frameForHeight(metrics.fullHeight);
          // Uniform 16px left/right/top padding aligns header icons flush with 16px sheet body content
          expect(expanded.headerPadX, closeTo(16.0, 0.01));
          expect(expanded.headerPadTop, closeTo(16.0, 0.01));
          expect(
            expanded.headerButtonSize,
            closeTo(VlDockSheetMetrics.defaultExpandedButtonSize, 0.01),
          );
          // Expanded top corner radius is strictly concentric with left/right
          // circular header buttons (`pad + buttonSize / 2 == 36.0`), NOT `devR`.
          expect(
            expanded.topRadius,
            closeTo(
              expanded.headerPadX + expanded.headerButtonSize / 2.0,
              0.01,
            ),
          );
          expect(
            expanded.topRadius,
            closeTo(
              expanded.headerPadTop + expanded.headerButtonSize / 2.0,
              0.01,
            ),
          );
          expect(expanded.bottomRadius, closeTo(devR, 0.01));
          // Tightened bottom header padding keeps expanded body close to header
          expect(expanded.headerPadBottom, closeTo(8.0, 0.01));

          // Docked floating split bar places a detached 1:1 circular `+` trigger
          // of exact `dockCapsuleHeight` beside the left floating nav capsule.
          final docked = metrics.frameForHeight(metrics.dockedHeight);
          expect(metrics.dockedHeight, closeTo(60.0, 0.01));
          expect(metrics.actionTriggerSize, closeTo(60.0, 0.01));
          expect(metrics.dockRadius, closeTo(30.0, 0.01));
          expect(docked.topRadius, closeTo(30.0, 0.01));
          expect(docked.bottomRadius, closeTo(30.0, 0.01));
          expect(docked.sheetLeft, closeTo(metrics.dockedActionLeft, 0.01));
          expect(docked.sheetRight, closeTo(metrics.dockedActionRight, 0.01));
          expect(
            metrics.hostWidth - docked.sheetLeft - docked.sheetRight,
            closeTo(metrics.actionTriggerSize, 0.01),
          );
          expect(
            metrics.dockedInsetX +
                metrics.dockedNavWidth +
                metrics.splitGap +
                metrics.actionTriggerSize +
                metrics.dockedInsetX,
            closeTo(metrics.hostWidth, 0.01),
          );
          expect(expanded.sheetLeft, closeTo(0.0, 0.01));
          expect(expanded.sheetRight, closeTo(0.0, 0.01));
        }
      },
    );

    test(
      'flush non-floating style stays edge-to-edge with 0px corners and safe keyboard/status clearance across all devices',
      () {
        for (final dev in profiles) {
          final scale = VlScaleMetrics.fromWidth(dev.width);
          for (final ime in dev.imeHeights) {
            final padBottom = ime > 0 ? 0.0 : dev.bottom;
            final metrics = VlDockSheetMetrics.compute(
              style: VlDockStyle.flush,
              platform: dev.platform,
              hostWidth: dev.width,
              hostHeight: dev.height,
              paddingTop: dev.top,
              viewPaddingTop: dev.top,
              paddingBottom: padBottom,
              viewPaddingBottom: dev.bottom,
              imeBottom: ime,
              hasNav: true,
              dockCapsuleHeight: scale.dockCapsuleHeight,
              dockFloatingInset: scale.dockFloatingInset,
              expandedBottomRadius: 44.0,
            );
            expect(metrics.dockedInsetX, 0.0);
            expect(metrics.dockedBottomOffset, 0.0);
            expect(metrics.dockRadius, 0.0);
            expect(metrics.expandedTopRadius, 0.0);
            expect(metrics.expandedBottomRadius, 0.0);

            for (final detent in VlDockDetent.values) {
              final frame = metrics.frameForHeight(
                metrics.targetHeightFor(detent),
              );
              expect(frame.insetX, 0.0);
              expect(frame.bottomOffset, 0.0);
              if (detent == VlDockDetent.docked) {
                expect(
                  frame.topRadius,
                  closeTo(VlDockSheetMetrics.flushFabSize / 2.0, 0.01),
                );
                expect(
                  frame.bottomRadius,
                  closeTo(VlDockSheetMetrics.flushFabSize / 2.0, 0.01),
                );
              } else {
                expect(frame.topRadius, 0.0);
                expect(frame.bottomRadius, 0.0);
              }
              expect(frame.navPadX, 0.0);
              expect(frame.safePadBottom, closeTo(dev.bottom, 0.01));
              if (dev.platform == TargetPlatform.iOS &&
                  detent != VlDockDetent.docked) {
                expect(frame.sheetTop, greaterThanOrEqualTo(dev.top - 0.5));
              }
            }
          }
        }
      },
    );
    test(
      'expanded sheet header padding aligns uniformly at 16px across corner radii and flush clearance honors extraGap: 0',
      () {
        for (final cornerR in const [0.0, 28.0, 42.0, 55.0]) {
          final metrics = VlDockSheetMetrics.compute(
            style: VlDockStyle.floating,
            platform: TargetPlatform.iOS,
            hostWidth: 393,
            hostHeight: 852,
            paddingTop: 59,
            viewPaddingTop: 59,
            paddingBottom: 34,
            viewPaddingBottom: 34,
            imeBottom: 0,
            hasNav: true,
            dockCapsuleHeight: 72,
            dockFloatingInset: 12,
            expandedBottomRadius: cornerR,
          );
          expect(metrics.expandedHeaderPad, closeTo(16.0, 0.01));
          final halfFrame = metrics.frameForHeight(metrics.halfHeight);
          expect(halfFrame.headerPadX, closeTo(16.0, 0.01));
        }

        final flushMetrics = VlDockSheetMetrics.compute(
          style: VlDockStyle.flush,
          platform: TargetPlatform.android,
          hostWidth: 412,
          hostHeight: 915,
          paddingTop: 32,
          viewPaddingTop: 32,
          paddingBottom: 24,
          viewPaddingBottom: 24,
          imeBottom: 0,
          hasNav: true,
          dockCapsuleHeight: 72,
          dockFloatingInset: 12,
        );
        final flushZeroGapClearance = VlDockSheetMetrics.computeDockedClearance(
          style: VlDockStyle.flush,
          platform: TargetPlatform.android,
          viewportWidth: 412,
          dockCapsuleHeight: 72,
          dockFloatingInset: 12,
          paddingBottom: 24,
          viewPaddingBottom: 24,
          imeBottom: 0,
          extraGap: 0.0,
        );
        expect(
          flushZeroGapClearance,
          closeTo(flushMetrics.dockedHeight + 24.0, 0.01),
        );
      },
    );
  });

  group('VlDockSheet split dock-to-sheet widget interaction', () {
    Widget buildHarness({
      required VlDockDetent detent,
      required ValueChanged<VlDockDetent> onDetentChanged,
      required VlDockStyle style,
    }) {
      final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ctrl.materialTheme,
        home: VlScaleScope(
          scale: VlScaleMetrics.fromWidth(390),
          child: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFFFDFCF9)),
                VlDockSheet(
                  detent: detent,
                  style: style,
                  onDetentChanged: onDetentChanged,
                  title: '记录',
                  navBar: VlBottomDock(
                    embedded: true,
                    style: style,
                    items: const [
                      VlDockItem(id: 'curve', icon: 'curve', label: '曲线'),
                      VlDockItem(id: 'records', icon: 'clock', label: '记录'),
                      VlDockItem(id: 'lab', icon: 'sparkles', label: '洞察'),
                      VlDockItem(id: 'plan', icon: 'calendar', label: '规划'),
                    ],
                    activeId: 'curve',
                    onSelect: (_) {},
                  ),
                  child: const Center(child: Text('Sheet Body')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    testWidgets(
      'floating split dock renders separate nav pill + circular + trigger and morphs cleanly into sheet on tap and vertical drag',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        var detent = VlDockDetent.docked;
        late StateSetter setHostState;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return buildHarness(
                detent: detent,
                style: VlDockStyle.floating,
                onDetentChanged: (next) => setState(() => detent = next),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final navRect = tester.getRect(find.byType(VlBottomDock));
        final triggerRect = tester.getRect(
          find.byKey(const ValueKey('vl-dock-trigger-btn')),
        );
        // Same single-row height, perfect 1:1 circle on right, clear horizontal gap
        expect(triggerRect.width, closeTo(triggerRect.height, 0.5));
        expect(triggerRect.height, closeTo(navRect.height, 0.5));
        expect(triggerRect.top, closeTo(navRect.top, 0.5));
        expect(triggerRect.left - navRect.right, closeTo(12.0, 0.5));

        // Tap the circular `+` trigger -> morphs smoothly to half sheet with zero overflow
        await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.pumpAndSettle();
        expect(detent, VlDockDetent.half);
        expect(find.text('Sheet Body'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Collapse via detent cycle half -> full -> docked
        await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
        await tester.pumpAndSettle();
        expect(detent, VlDockDetent.full);

        await tester.tap(find.byKey(const ValueKey('vl-dock-detent-btn')));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pumpAndSettle();
        expect(detent, VlDockDetent.docked);
        expect(tester.takeException(), isNull);

        // Drag upward directly from circular `+` trigger -> expands to half/full
        await tester.drag(
          find.byKey(const ValueKey('vl-dock-trigger-btn')),
          const Offset(0, -260),
        );
        await tester.pumpAndSettle();
        expect(detent, isNot(VlDockDetent.docked));
        expect(tester.takeException(), isNull);

        setHostState(() => detent = VlDockDetent.docked);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'flush mode renders full-width edge-to-edge bottom nav and detached floating FAB above it',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.padding = const FakeViewPadding(bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(bottom: 24);
        addTearDown(tester.view.reset);

        var detent = VlDockDetent.docked;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => buildHarness(
              detent: detent,
              style: VlDockStyle.flush,
              onDetentChanged: (next) => setState(() => detent = next),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final navRect = tester.getRect(find.byType(VlBottomDock));
        final triggerRect = tester.getRect(
          find.byKey(const ValueKey('vl-dock-trigger-btn')),
        );
        // Flush nav spans full 0..390 width at bottom edge
        expect(navRect.left, closeTo(0.0, 0.5));
        expect(navRect.right, closeTo(390.0, 0.5));
        expect(navRect.bottom, closeTo(844.0, 0.5));
        // Detached circular FAB floats 16dp above flush nav and 16dp from right edge
        expect(triggerRect.width, closeTo(56.0, 0.5));
        expect(triggerRect.height, closeTo(56.0, 0.5));
        expect(triggerRect.right, closeTo(390.0 - 16.0, 0.5));
        expect(navRect.top - triggerRect.bottom, closeTo(16.0, 0.5));

        await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
        await tester.pumpAndSettle();
        expect(detent, VlDockDetent.half);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'XY-Z coupled elastic morph: sudden sideways flick drags expanding sheet out along XY then springs back home (floating & flush)',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        for (final style in const [VlDockStyle.floating, VlDockStyle.flush]) {
          var detent = VlDockDetent.docked;
          late StateSetter setHostState;
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return buildHarness(
                  detent: detent,
                  style: style,
                  onDetentChanged: (next) => setState(() => detent = next),
                );
              },
            ),
          );
          await tester.pumpAndSettle();

          final restTriggerRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
          );

          // 1. Gentle sub-threshold sideways tug pulls orb slightly left then
          //    rebounds cleanly to docked without falsely expanding.
          final slowDrag = await tester.startGesture(restTriggerRect.center);
          await slowDrag.moveBy(
            const Offset(-10, 0),
            timeStamp: const Duration(milliseconds: 80),
          );
          await tester.pump(const Duration(milliseconds: 80));
          await slowDrag.moveBy(
            const Offset(-10, 0),
            timeStamp: const Duration(milliseconds: 160),
          );
          await tester.pump(const Duration(milliseconds: 80));
          final pulledRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(
            pulledRect.center.dx,
            lessThan(restTriggerRect.center.dx - 4.0),
            reason: '$style orb must follow 2D XY pull elastically',
          );
          await slowDrag.up(timeStamp: const Duration(milliseconds: 240));
          await tester.pumpAndSettle();
          expect(detent, VlDockDetent.docked);
          expect(
            tester
                .getRect(find.byKey(const ValueKey('vl-dock-sheet-surface')))
                .center
                .dx,
            closeTo(restTriggerRect.center.dx, 0.8),
          );

          // 2. Sudden sideways acceleration (leftward flick) excites Z open,
          //    pulls the expanding sheet leftward with momentum, then returns
          //    XY back to centered 0..390 as Z settles.
          await tester.fling(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
            const Offset(-72, -6),
            1200.0,
          );
          await tester.pump(const Duration(milliseconds: 32));
          expect(
            detent,
            VlDockDetent.half,
            reason: '$style sideways acceleration must excite Z open',
          );
          final midRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          // During mid-expand, sheet carries leftward XY momentum (right edge < 390)
          expect(
            midRect.right,
            lessThan(386.0),
            reason:
                '$style expanding sheet must carry visible leftward XY throw before homing',
          );

          await tester.pumpAndSettle();
          final settledRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(settledRect.left, closeTo(0.0, 0.8));
          expect(settledRect.right, closeTo(390.0, 0.8));
          expect(tester.takeException(), isNull);

          setHostState(() => detent = VlDockDetent.docked);
          await tester.pumpAndSettle();
        }
      },
    );
  });
}
