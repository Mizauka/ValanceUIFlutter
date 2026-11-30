import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

void main() {
  testWidgets('VlDialog follows and commits predictive back', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VlThemeController(defaultTheme: VlThemePreference.light)
            .materialTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: VlButton(
                onPressed: () => showVlDialog<void>(
                  context: context,
                  title: 'Predictive dialog',
                  builder: (_) => const Text('body'),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('Predictive dialog'));

    const codec = StandardMethodCodec();
    Future<void> send(String method, [Map<String, Object?>? args]) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.backGesture.name,
        codec.encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );
    }

    final event = <String, Object?>{
      'progress': 0.0,
      'touchOffset': <double>[100, 500],
      'swipeEdge': 1,
    };
    await send('startBackGesture', event);
    await send('updateBackGestureProgress', {...event, 'progress': 0.5});
    await tester.pump();
    final moving = tester.getTopLeft(find.text('Predictive dialog'));
    expect(moving.dy, greaterThan(before.dy + 2));
    expect(find.text('Predictive dialog'), findsOneWidget);

    await send('cancelBackGesture');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester.getTopLeft(find.text('Predictive dialog')).dy,
      closeTo(before.dy, 0.5),
    );

    await send('startBackGesture', event);
    await send('commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Predictive dialog'), findsNothing);
  });
}
