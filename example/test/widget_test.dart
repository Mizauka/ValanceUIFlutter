import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui_demo/main.dart';

void main() {
  testWidgets('demo shell renders its pages', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ValanceDemoApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('VALENCE UI'), findsOneWidget);
    expect(find.text('Valance UI'), findsWidgets);
    expect(find.text('Forms'), findsWidgets);
    expect(find.text('Data'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo shell adapts to a phone layout', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ValanceDemoApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Palette'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
