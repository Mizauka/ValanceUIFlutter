import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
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
      'predictive-back 3-stage physics: strict 1:1 orb pre-detach, partial burst + XY homing + live finger tracking post-detach, and commit/cancel on release (floating & flush)',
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

          final restNavRect = tester.getRect(find.byType(VlBottomDock));
          final restTriggerRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
          );

          // 1. Pre-detach sub-threshold 2D pull: ONLY the `+` orb moves in XY
          //    and grows strictly 1:1 (width == height) along Z; pulling back
          //    shrinks it smoothly; releasing rebounds cleanly to docked.
          final slowDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 4; i++) {
            await slowDrag.moveBy(
              const Offset(-5, -7),
              timeStamp: Duration(milliseconds: i * 80),
            );
            await tester.pump(const Duration(milliseconds: 80));
          }
          await tester.pump(const Duration(milliseconds: 120));
          expect(detent, VlDockDetent.docked);
          final pulledRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(
            pulledRect.center.dx,
            lessThan(restTriggerRect.center.dx - 6.0),
            reason: '$style orb must track 2D XY pull elastically',
          );
          expect(
            pulledRect.center.dy,
            lessThan(restTriggerRect.center.dy - 6.0),
          );
          expect(
            pulledRect.width,
            greaterThan(restTriggerRect.width + 10.0),
            reason: '$style pre-detach Z must grow continuously with finger',
          );
          expect(
            (pulledRect.width - pulledRect.height).abs(),
            lessThan(0.5),
            reason: '$style orb must stay strictly 1:1 before detach',
          );
          // Left navigation bar remains anchored while only `+` is dragged
          expect(
            tester.getRect(find.byType(VlBottomDock)).center,
            restNavRect.center,
          );

          // Pulling back toward origin shrinks the 1:1 orb smoothly
          await slowDrag.moveBy(
            const Offset(12, 16),
            timeStamp: const Duration(milliseconds: 520),
          );
          await tester.pump(const Duration(milliseconds: 180));
          final retractedRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(retractedRect.width, lessThan(pulledRect.width - 3.0));
          expect((retractedRect.width - retractedRect.height).abs(), lessThan(0.5));

          await slowDrag.up(timeStamp: const Duration(milliseconds: 700));
          await tester.pumpAndSettle();
          expect(detent, VlDockDetent.docked);
          expect(
            tester
                .getRect(find.byKey(const ValueKey('vl-dock-sheet-surface')))
                .center
                .dx,
            closeTo(restTriggerRect.center.dx, 0.8),
          );

          // 2. Crossing detach threshold while HOLDING pointer down:
          //    - Morphs 1:1 orb -> full-width sheet
          //    - Bursts partway up (NOT full height!)
          //    - Homes XY cleanly back to centered 0..390 while STILL held
          //    - Continues tracking live finger movement further up to full
          final holdDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 6; i++) {
            await holdDrag.moveBy(
              const Offset(-8, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          // Keep pointer down and allow burst + XY homing to settle
          await tester.pump(const Duration(milliseconds: 420));
          final burstRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(
            burstRect.width,
            greaterThan(360.0),
            reason: '$style must morph from 1:1 orb into full-width sheet on detach',
          );
          expect(
            burstRect.height,
            greaterThan(restTriggerRect.height + 120.0),
            reason: '$style detach must trigger a sudden Z burst upward',
          );
          expect(
            burstRect.height,
            lessThan(440.0),
            reason: '$style detach burst must open partway, not jump to full height',
          );
          expect(
            burstRect.left,
            closeTo(0.0, 4.0),
            reason: '$style XY must home back to center even while finger stays down',
          );
          expect(
            burstRect.right,
            closeTo(390.0, 4.0),
            reason: '$style XY must not remain stuck off-edge while finger stays down',
          );

          // Continue dragging UP while still holding -> live finger tracking
          for (var i = 1; i <= 5; i++) {
            await holdDrag.moveBy(
              const Offset(0, -64),
              timeStamp: Duration(milliseconds: 780 + i * 50),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pump(const Duration(milliseconds: 200));
          final higherRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-sheet-surface')),
          );
          expect(
            higherRect.height,
            greaterThan(burstRect.height + 220.0),
            reason: '$style post-detach sheet must continue tracking finger live',
          );
          await holdDrag.up(timeStamp: const Duration(milliseconds: 1300));
          await tester.pumpAndSettle();
          expect(detent, VlDockDetent.full);

          setHostState(() => detent = VlDockDetent.docked);
          await tester.pumpAndSettle();

          // 3. Detach then pull back down to origin before release -> cancels to docked
          final cancelDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 6; i++) {
            await cancelDrag.moveBy(
              const Offset(-8, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 240));
          // Pull all the way back to starting origin
          for (var i = 1; i <= 6; i++) {
            await cancelDrag.moveBy(
              const Offset(8, 7),
              timeStamp: Duration(milliseconds: 600 + i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 120));
          await cancelDrag.up(timeStamp: const Duration(milliseconds: 1120));
          await tester.pumpAndSettle();
          expect(
            detent,
            VlDockDetent.docked,
            reason: '$style pulling back to origin after detach must cancel cleanly',
          );

          // 4. Sudden sideways acceleration (leftward flick) detaches, carries
          //    brief visible leftward XY throw, commits to half, and homes to 0..390.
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

    testWidgets(
      'page-trigger mode (onActionTrigger): tap, continuous interactive drag-scrub + commit/cancel, mutual-exclusion handoff, and offset-host zero-jump alignment (floating & flush)',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        for (final style in const [VlDockStyle.floating, VlDockStyle.flush]) {
          final launches = <VlDockTriggerLaunch>[];
          var pageOpen = false;
          VlDockTriggerLaunch? activeLaunch;
          ValueListenable<double>? activeOpenProgress;
          final pageVisibility = ValueNotifier<double>(0.0);
          addTearDown(pageVisibility.dispose);
          var detentChangedCalls = 0;

          final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (context, setState) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ctrl.materialTheme,
                home: VlScaleScope(
                  scale: VlScaleMetrics.fromWidth(390),
                  child: Scaffold(
                    // Simulate Windows 42px title bar above shell to guard
                    // against frame-0 global-vs-local coordinate jumps.
                    body: Column(
                      children: [
                        const SizedBox(height: 42),
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const ColoredBox(color: Color(0xFFFDFCF9)),
                              VlDockSheet(
                                detent: VlDockDetent.docked,
                                style: style,
                                onDetentChanged: (_) => detentChangedCalls++,
                                hideTriggerProgress: pageVisibility,
                                onActionTrigger: (launch) {
                                  launches.add(launch);
                                  setState(() {
                                    activeLaunch = launch;
                                    activeOpenProgress =
                                        launch.interactiveProgress;
                                    pageOpen = true;
                                  });
                                },
                                onActionTriggerEnd: (commit) {
                                  setState(() {
                                    activeOpenProgress = null;
                                    if (!commit) {
                                      pageOpen = false;
                                    }
                                  });
                                },
                                title: '记录',
                                navBar: VlBottomDock(
                                  embedded: true,
                                  style: style,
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
                                  activeId: 'curve',
                                  onSelect: (_) {},
                                ),
                              ),
                              VlPushPage(
                                open: pageOpen,
                                title: '记录',
                                sourceRect: activeLaunch?.liveRect,
                                closeSourceRect: activeLaunch?.restRect,
                                sourceRadius: activeLaunch?.liveRadius,
                                closeSourceRadius: activeLaunch?.restRadius,
                                sourceColor: activeLaunch?.surfaceColor,
                                sourceBorderColor: activeLaunch?.borderColor,
                                sourceIcon: activeLaunch?.icon,
                                sourceIconColor: activeLaunch?.iconColor,
                                sourceIconSize: activeLaunch?.iconSize ?? 22.0,
                                openProgress: activeOpenProgress,
                                visibilityNotifier: pageVisibility,
                                onClose: () =>
                                    setState(() => pageOpen = false),
                                child: const Center(
                                  child: Text('Record Push Page'),
                                ),
                              ),
                            ],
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

          final restTriggerRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
          );

          // 1. Tap `+` opens VlPushPage directly (no sheet) following the exact
          //    ODE x(z) = x0*(1-z)^(5/3), y(z) = y0*(1-z)^(5/3): at mid-open
          //    center advances smoothly faster than z without early teleport.
          await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 100));
          final zSample = pageVisibility.value;
          expect(zSample, greaterThan(0.35));
          expect(zSample, lessThan(0.92));
          final morphRect = tester.getRect(
            find.byKey(const ValueKey('vl-push-page-morph-card')),
          );
          final expectedXyT =
              1.0 - math.pow(1.0 - zSample, 5.0 / 3.0).toDouble();
          const screenCenterX = 195.0;
          const screenCenterY = 42.0 + (844.0 - 42.0) * 0.5;
          expect(
            morphRect.center.dx,
            closeTo(
              restTriggerRect.center.dx +
                  (screenCenterX - restTriggerRect.center.dx) * expectedXyT,
              2.5,
            ),
            reason: '$style x must follow exact (1-z)^(5/3) rate ratio',
          );
          expect(
            morphRect.center.dy,
            closeTo(
              restTriggerRect.center.dy +
                  (screenCenterY - restTriggerRect.center.dy) * expectedXyT,
              2.5,
            ),
            reason: '$style y must follow exact (1-z)^(5/3) rate ratio',
          );
          await tester.pumpAndSettle();
          expect(launches.length, 1);
          expect(pageOpen, isTrue);
          expect(pageVisibility.value, closeTo(1.0, 0.01));
          expect(detentChangedCalls, 0);
          expect(find.text('Record Push Page'), findsOneWidget);
          expect(
            launches.last.liveRect.center.dx,
            closeTo(restTriggerRect.center.dx, 1.0),
          );
          expect(
            launches.last.restRect.center.dy,
            closeTo(restTriggerRect.center.dy, 1.0),
          );

          // Close via push page back button -> shrinks back to restRect and
          // restores visibilityNotifier to 0.0 cleanly.
          await tester.tap(find.byKey(const ValueKey('vl-push-page-back-btn')));
          await tester.pumpAndSettle();
          expect(pageOpen, isFalse);
          expect(pageVisibility.value, closeTo(0.0, 0.01));

          // 2. Short gentle drag (30px) tracks continuously from z=0 WITHOUT
          //    any burst jump (z stays proportional ~0.09) and cancels cleanly
          //    back to docked when released early!
          final shortDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 3; i++) {
            await shortDrag.moveBy(
              const Offset(-7, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 120));
          expect(pageOpen, isTrue);
          expect(
            pageVisibility.value,
            lessThan(0.16),
            reason: '$style gentle drag must stay smooth with ZERO burst jump',
          );
          expect(pageVisibility.value, greaterThan(0.04));
          await shortDrag.up(timeStamp: const Duration(milliseconds: 300));
          await tester.pumpAndSettle();
          expect(
            pageOpen,
            isFalse,
            reason: '$style releasing short gentle drag must cancel cleanly',
          );
          expect(pageVisibility.value, closeTo(0.0, 0.01));

          // 3. Continuous drag up-left smoothly scrubs z 0 -> 0.8+ live with
          //    the finger (zero burst!) and commits smoothly to 1.0 on release.
          final interactiveDrag = await tester.startGesture(
            restTriggerRect.center,
          );
          for (var i = 1; i <= 6; i++) {
            await interactiveDrag.moveBy(
              const Offset(-8, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 180));
          expect(pageOpen, isTrue);
          expect(activeOpenProgress, isNotNull);
          final midVis = pageVisibility.value;
          expect(
            midVis,
            closeTo(63.8 / 320.0, 0.08),
            reason:
                '$style continuous drag tracks pull/320 smoothly without burst',
          );

          // Continue dragging UP while still holding -> visibility tracks higher live
          for (var i = 1; i <= 4; i++) {
            await interactiveDrag.moveBy(
              const Offset(0, -45),
              timeStamp: Duration(milliseconds: 540 + i * 50),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pump(const Duration(milliseconds: 160));
          expect(
            pageVisibility.value,
            greaterThan(midVis + 0.40),
            reason: '$style pulling further up must advance z live',
          );
          await interactiveDrag.up(
            timeStamp: const Duration(milliseconds: 940),
          );
          await tester.pumpAndSettle();
          expect(pageOpen, isTrue);
          expect(activeOpenProgress, isNull);
          expect(pageVisibility.value, closeTo(1.0, 0.01));

          // Close back to home
          await tester.tap(find.byKey(const ValueKey('vl-push-page-back-btn')));
          await tester.pumpAndSettle();
          expect(pageOpen, isFalse);
          expect(pageVisibility.value, closeTo(0.0, 0.01));

          // 4. Drag out then pull BACK DOWN to origin before release ->
          //    smoothly returns to z=0.002 and cancels cleanly back to docked!
          final cancelDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 6; i++) {
            await cancelDrag.moveBy(
              const Offset(-8, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 160));
          expect(pageOpen, isTrue);
          for (var i = 1; i <= 6; i++) {
            await cancelDrag.moveBy(
              const Offset(8, 7),
              timeStamp: Duration(milliseconds: 520 + i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await tester.pump(const Duration(milliseconds: 140));
          expect(pageVisibility.value, lessThan(0.05));
          await cancelDrag.up(timeStamp: const Duration(milliseconds: 1060));
          await tester.pumpAndSettle();
          expect(
            pageOpen,
            isFalse,
            reason: '$style pulling back to origin must cancel cleanly',
          );
          expect(pageVisibility.value, closeTo(0.0, 0.01));

          // 5. Drag ~64px up-left and release immediately -> commits cleanly to 1.0!
          final quickDrag = await tester.startGesture(restTriggerRect.center);
          for (var i = 1; i <= 6; i++) {
            await quickDrag.moveBy(
              const Offset(-8, -7),
              timeStamp: Duration(milliseconds: i * 60),
            );
            await tester.pump(const Duration(milliseconds: 60));
          }
          await quickDrag.up(timeStamp: const Duration(milliseconds: 420));
          await tester.pumpAndSettle();
          expect(
            pageOpen,
            isTrue,
            reason: '$style releasing after deliberate pull must commit open',
          );
          expect(pageVisibility.value, closeTo(1.0, 0.01));

          // 6. Left-edge swipe back crossing z = 0.40 (where morph border
          //    fades back in) must NEVER drop the active GestureDetector or
          //    freeze mid-screen!
          final edgeSwipe = await tester.startGesture(const Offset(10, 420));
          for (var i = 1; i <= 12; i++) {
            await edgeSwipe.moveBy(
              const Offset(26, 0),
              timeStamp: Duration(milliseconds: i * 40),
            );
            await tester.pump(const Duration(milliseconds: 40));
          }
          // Well past z = 0.40 (after 1st step slop, ~286px on 390w => z ~= 0.27)
          expect(pageVisibility.value, lessThan(0.35));
          await edgeSwipe.up(timeStamp: const Duration(milliseconds: 520));
          await tester.pumpAndSettle();
          expect(
            pageOpen,
            isFalse,
            reason:
                '$style left-edge swipe back past z=0.40 must commit close cleanly',
          );
          expect(pageVisibility.value, closeTo(0.0, 0.01));
          expect(detentChangedCalls, 0);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Android predictive back couples ENTRY <-> ACTIVE across every pull: ENTRY peels to ~82% floating card, ACTIVE smoothly folds into resting + button, and cancel/commit stay smooth',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        for (final style in const [VlDockStyle.floating, VlDockStyle.flush]) {
          var pageOpen = false;
          var closedCount = 0;
          VlDockTriggerLaunch? activeLaunch;
          final backProgress = ValueNotifier<double>(0.0);
          final backActive = ValueNotifier<bool>(false);
          final pageVisibility = ValueNotifier<double>(0.0);
          addTearDown(() {
            backProgress.dispose();
            backActive.dispose();
            pageVisibility.dispose();
          });

          late StateSetter setHostState;
          final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: ctrl.materialTheme.copyWith(
                    platform: TargetPlatform.android,
                  ),
                  home: VlScaleScope(
                    scale: VlScaleMetrics.fromWidth(412),
                    child: Scaffold(
                      body: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Color(0xFFFDFCF9)),
                          VlDockSheet(
                            detent: VlDockDetent.docked,
                            style: style,
                            onDetentChanged: (_) {},
                            hideTriggerProgress: pageVisibility,
                            onActionTrigger: (launch) {
                              setState(() {
                                activeLaunch = launch;
                                pageOpen = true;
                              });
                            },
                            title: '记录',
                            navBar: VlBottomDock(
                              embedded: true,
                              style: style,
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
                              activeId: 'curve',
                              onSelect: (_) {},
                            ),
                          ),
                          VlPushPage(
                            open: pageOpen,
                            title: '记录',
                            backProgress: backProgress,
                            backActive: backActive,
                            sourceRect: activeLaunch?.liveRect,
                            closeSourceRect: activeLaunch?.restRect,
                            sourceRadius: activeLaunch?.liveRadius,
                            closeSourceRadius: activeLaunch?.restRadius,
                            sourceColor: activeLaunch?.surfaceColor,
                            sourceBorderColor: activeLaunch?.borderColor,
                            sourceIcon: activeLaunch?.icon,
                            sourceIconColor: activeLaunch?.iconColor,
                            sourceIconSize: activeLaunch?.iconSize ?? 22.0,
                            visibilityNotifier: pageVisibility,
                            onClose: () => setState(() => pageOpen = false),
                            onClosed: () => setState(() => closedCount++),
                            child: const Center(
                              child: Text('Android Morph Page'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
          await tester.pumpAndSettle();

          final restTriggerRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
          );

          // Open page via tap.
          await tester.tap(find.byKey(const ValueKey('vl-dock-trigger-btn')));
          await tester.pumpAndSettle();
          expect(pageOpen, isTrue);
          expect(pageVisibility.value, closeTo(1.0, 0.01));

          // 1. Pull #1 ENTRY (not armed yet): taut peel (~88-97%) without
          //    triggering the burst yet.
          backProgress.value = 0.04;
          await tester.pumpAndSettle();
          expect(pageVisibility.value, greaterThan(0.92));
          expect(pageVisibility.value, lessThan(0.99));
          backProgress.value = 0.20;
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.88, 0.02));
          expect(
            find.byKey(const ValueKey('vl-push-page-morph-card')),
            findsOneWidget,
          );

          // 2. Pull #1 ENTRY -> ACTIVE at low progress (0.06): fires partial
          //    burst (~64%) WITHOUT collapsing all the way to 0%, then keeps
          //    tracking progress live across the rest of the screen to z = 0!
          backActive.value = true;
          backProgress.value = 0.06;
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.64, 0.03));

          // Dragging halfway while ACTIVE tracks live under the finger (~33%).
          backProgress.value = 0.50;
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.33, 0.03));

          // Pulling all the way to asymptotic Android max (0.97..1.0) reaches
          // exact z = 0.0 resting + button aligned flush with dock!
          for (final maxP in const [0.97, 0.989, 1.0]) {
            backProgress.value = maxP;
            await tester.pumpAndSettle();
            expect(pageVisibility.value, closeTo(0.0, 1e-4));
          }
          final morphCardOpacity = tester.widget<Opacity>(
            find.descendant(
              of: find.byKey(const ValueKey('vl-push-page-morph-card')),
              matching: find.byType(Opacity),
            ),
          );
          expect(morphCardOpacity.opacity, 0.0);
          final dockedRect = tester.getRect(
            find.byKey(const ValueKey('vl-dock-trigger-btn')),
          );
          expect(dockedRect.top, closeTo(restTriggerRect.top, 0.5));
          expect(dockedRect.height, closeTo(restTriggerRect.height, 0.5));
          expect(dockedRect.width, closeTo(restTriggerRect.width, 0.5));

          // 3. ACTIVE -> ENTRY (user pulls back left to un-pop `<`): smoothly
          //    blooms back out into the ~88% floating preview card!
          backActive.value = false;
          backProgress.value = 0.18;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 48));
          expect(pageVisibility.value, greaterThan(0.15));
          expect(pageVisibility.value, lessThan(0.75));
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.89, 0.03));

          // 4. Pull #2 ENTRY -> ACTIVE with Android's large progress jump
          //    (0.18 -> 0.989): glides smoothly instead of teleporting and
          //    lands at exact z = 0.0.
          backActive.value = true;
          backProgress.value = 0.989;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 32));
          expect(pageVisibility.value, greaterThan(0.45));
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.0, 1e-4));

          // 5. Full cancel back to 0.0 smoothly recovers to 1.0 full screen.
          backActive.value = false;
          backProgress.value = 0.0;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 48));
          expect(pageVisibility.value, greaterThan(0.15));
          expect(pageVisibility.value, lessThan(0.65));
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(1.0, 0.01));
          expect(closedCount, 0);

          // 6. Commit while ACTIVE & settled at z = 0.0 unmounts cleanly
          //    without throwing "setState() called during build".
          backActive.value = true;
          backProgress.value = 0.98;
          await tester.pumpAndSettle();
          expect(pageVisibility.value, closeTo(0.0, 1e-4));
          setHostState(() => pageOpen = false);
          await tester.pumpAndSettle();
          expect(closedCount, 1);
          expect(pageVisibility.value, closeTo(0.0, 1e-4));
          expect(find.text('Android Morph Page'), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
