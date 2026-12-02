import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

void main() {
  testWidgets('VlSheet seeks the normal close track on predictive back', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier<double>(0.0);
    addTearDown(progress.dispose);

    await tester.pumpWidget(
      _host(
        Stack(
          fit: StackFit.expand,
          children: [
            VlSheet(
              open: true,
              backProgress: progress,
              title: 'Predictive sheet',
              onClose: () {},
              child: const Text('sheet body'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('sheet body'));

    progress.value = 0.5;
    await tester.pump();
    final halfway = tester.getTopLeft(find.text('sheet body'));
    expect(halfway.dy, greaterThan(before.dy + 80));

    progress.value = 0.0;
    await tester.pump();
    expect(tester.getTopLeft(find.text('sheet body')).dy, closeTo(before.dy, 1));
  });

  testWidgets('VlDockSheet seeks the normal docked track on predictive back', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier<double>(0.0);
    addTearDown(progress.dispose);

    await tester.pumpWidget(
      _host(
        Stack(
          fit: StackFit.expand,
          children: [
            VlDockSheet(
              detent: VlDockDetent.half,
              backProgress: progress,
              onDetentChanged: (_) {},
              title: 'Predictive dock',
              child: const Text('dock body'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('dock body'));

    progress.value = 0.5;
    await tester.pump();
    final halfway = tester.getTopLeft(find.text('dock body'));
    expect(halfway.dy, greaterThan(before.dy + 40));

    progress.value = 0.0;
    await tester.pump();
    expect(tester.getTopLeft(find.text('dock body')).dy, closeTo(before.dy, 1));
  });

  testWidgets('VlPushDrawer seeks the normal drawer-closing track', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier<double>(0.0);
    addTearDown(progress.dispose);

    await tester.pumpWidget(
      _host(
        VlPushDrawer(
          open: true,
          backProgress: progress,
          onOpenChanged: (_) {},
          drawer: const ColoredBox(color: Color(0xFFEAE7E0)),
          child: const Center(child: Text('main content')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('main content'));

    progress.value = 0.5;
    await tester.pump();
    final halfway = tester.getTopLeft(find.text('main content'));
    expect(halfway.dx, lessThan(before.dx - 40));

    progress.value = 0.0;
    await tester.pump();
    expect(tester.getTopLeft(find.text('main content')).dx, closeTo(before.dx, 1));
  });

  testWidgets(
    'VlPushPage slides in/out with device corner radius and tracks predictive back',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final progress = ValueNotifier<double>(0.0);
      addTearDown(progress.dispose);

      var open = true;
      var closedCount = 0;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            outerSetState = setState;
            return _host(
              Stack(
                fit: StackFit.expand,
                children: [
                  const Center(child: Text('underlying page')),
                  VlPushPage(
                    open: open,
                    backProgress: progress,
                    cornerRadius: 44.0,
                    title: 'Secondary Page',
                    onClose: () => outerSetState(() => open = false),
                    onClosed: () => closedCount++,
                    child: const Align(
                      alignment: Alignment.topLeft,
                      child: Text('secondary body'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Starts off-screen right and begins sliding in smoothly on the first frame.
      expect(tester.getTopLeft(find.text('secondary body')).dx, closeTo(390, 1));
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('secondary body')).dx,
        allOf(lessThan(390), greaterThan(300)),
      );

      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(find.text('secondary body'));
      expect(settled.dx, closeTo(0, 1));

      // Verify device corner radius clip is applied.
      final clip = tester.widget<ClipRRect>(
        find.descendant(
          of: find.byType(VlPushPage),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.circular(44.0));

      // Predictive back drags page horizontally to the right.
      progress.value = 0.5;
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('secondary body')).dx,
        closeTo(195, 1),
      );

      // Cancel settles smoothly back to 0.
      progress.value = 0.0;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('secondary body')).dx, closeTo(0, 1));

      // Commit from mid-back slides all the way out and invokes onClosed.
      progress.value = 0.4;
      await tester.pump();
      outerSetState(() => open = false);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(closedCount, 1);
      expect(find.text('secondary body'), findsNothing);
    },
  );

  testWidgets(
    'VlPushPage drives 0.5x parallax displacement on underlying VlPushDrawer content',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final backProgress = ValueNotifier<double>(0.0);
      final overlayProgress = ValueNotifier<double>(0.0);
      addTearDown(() {
        backProgress.dispose();
        overlayProgress.dispose();
      });

      var open = true;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            outerSetState = setState;
            return _host(
              VlPushDrawer(
                open: false,
                onOpenChanged: (_) {},
                drawer: const SizedBox.shrink(),
                overlayParallaxProgress: overlayProgress,
                overlay: VlPushPage(
                  open: open,
                  backProgress: backProgress,
                  progressNotifier: overlayProgress,
                  cornerRadius: 40.0,
                  title: 'Detail',
                  onClose: () => outerSetState(() => open = false),
                  child: const Align(
                    alignment: Alignment.topLeft,
                    child: Text('detail body'),
                  ),
                ),
                child: const Align(
                  alignment: Alignment.topLeft,
                  child: Text('primary page'),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Fully pushed in: underlying page shifted left by 0.5 * 400 = -200.
      expect(overlayProgress.value, closeTo(1.0, 0.01));
      expect(tester.getTopLeft(find.text('primary page')).dx, closeTo(-200, 1));

      // Predictive back halfway (0.5): secondary at +200, underlying at -100.
      backProgress.value = 0.5;
      await tester.pump();
      expect(tester.getTopLeft(find.text('detail body')).dx, closeTo(200, 1));
      expect(tester.getTopLeft(find.text('primary page')).dx, closeTo(-100, 1));

      // Close completely: underlying page returns cleanly to 0.
      outerSetState(() => open = false);
      await tester.pumpAndSettle();
      expect(overlayProgress.value, closeTo(0.0, 0.01));
      expect(tester.getTopLeft(find.text('primary page')).dx, closeTo(0, 1));
    },
  );

  testWidgets(
    'VlPushPage disables competing left-edge drag on Android predictive back and recovers cleanly if interrupted mid-open',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final ctrl = VlThemeController(defaultTheme: VlThemePreference.dark);
      final backProgress = ValueNotifier<double>(0.0);
      addTearDown(backProgress.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ctrl.materialTheme.copyWith(platform: TargetPlatform.android),
          home: VlScaleScope(
            scale: VlScaleMetrics.fromWidth(400),
            child: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  VlPushPage(
                    open: true,
                    backProgress: backProgress,
                    cornerRadius: 40.0,
                    title: 'Android Page',
                    onClose: () {},
                    child: const Align(
                      alignment: Alignment.topLeft,
                      child: Text('android body'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Interrupt mid-open animation with predictive back, then cancel.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(find.text('android body')).dx, greaterThan(10));
      backProgress.value = 0.25;
      await tester.pump();
      backProgress.value = 0.0;
      await tester.pumpAndSettle();
      // Must settle all the way back to 0.0, never stuck at mid-open offset.
      expect(tester.getTopLeft(find.text('android body')).dx, closeTo(0, 1));

      // Left-edge drag on Android must NOT compete with system back gesture.
      final gesture = await tester.startGesture(const Offset(6, 300));
      await gesture.moveBy(const Offset(80, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('android body')).dx, closeTo(0, 1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('android body')).dx, closeTo(0, 1));
    },
  );

  testWidgets(
    'VlPushDrawer keeps constant device corner radius when open and stacked VlPushPage applies 0.5x parallax to level 2',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final p0 = ValueNotifier<double>(0.0);
      final p1 = ValueNotifier<double>(0.0);
      final back1 = ValueNotifier<double>(0.0);
      addTearDown(() {
        p0.dispose();
        p1.dispose();
        back1.dispose();
      });

      var level3Open = true;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            outerSetState = setState;
            return _host(
              VlPushDrawer(
                open: true,
                contentCornerRadius: 42.0,
                onOpenChanged: (_) {},
                drawer: const SizedBox.shrink(),
                overlayParallaxProgress: p0,
                overlay: Positioned.fill(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VlPushPage(
                        open: true,
                        progressNotifier: p0,
                        parallaxProgress: p1,
                        cornerRadius: 42.0,
                        title: 'Settings',
                        onClose: () {},
                        child: const Align(
                          alignment: Alignment.topLeft,
                          child: Text('settings level 2'),
                        ),
                      ),
                      VlPushPage(
                        open: level3Open,
                        backProgress: back1,
                        progressNotifier: p1,
                        cornerRadius: 42.0,
                        title: 'Credits',
                        onClose: () => outerSetState(() => level3Open = false),
                        child: const Align(
                          alignment: Alignment.topLeft,
                          child: Text('credits level 3'),
                        ),
                      ),
                    ],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Drawer open at p=1.0 still keeps constant contentCornerRadius (42.0).
      final drawerClip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(VlPushDrawer),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(
        drawerClip.borderRadius,
        const BorderRadius.horizontal(left: Radius.circular(42.0)),
      );

      // Level 3 is at 0, Level 2 is shifted left by 0.5 * 400 = -200.
      expect(tester.getTopLeft(find.text('credits level 3')).dx, closeTo(0, 1));
      expect(
        tester.getTopLeft(find.text('settings level 2')).dx,
        closeTo(-200, 1),
      );

      // Predictive back on Level 3 (0.5): Level 3 at +200, Level 2 at -100.
      back1.value = 0.5;
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('credits level 3')).dx,
        closeTo(200, 1),
      );
      expect(
        tester.getTopLeft(find.text('settings level 2')).dx,
        closeTo(-100, 1),
      );

      // Pop Level 3: Level 2 returns cleanly to 0.
      outerSetState(() => level3Open = false);
      await tester.pumpAndSettle();
      expect(find.text('credits level 3'), findsNothing);
      expect(tester.getTopLeft(find.text('settings level 2')).dx, closeTo(0, 1));
    },
  );
}
