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
}
