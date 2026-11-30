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
}
