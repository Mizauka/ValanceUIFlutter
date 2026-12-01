import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui_demo/main.dart';

void main() {
  testWidgets(
    'ValanceDemoApp renders desktop workbench and switches modules without errors',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const ValanceDemoApp());
      await tester.pumpAndSettle();

      expect(find.text('Valance Flat Geometric Design System'), findsOneWidget);

      for (final label in const [
        '色彩系统与主题切换',
        'M3E 35 种几何图形',
        '几何图标系统',
        '表单与输入控件',
        '工作台扁平标准组件',
      ]) {
        final finder = find.textContaining(label, findRichText: true).first;
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('ValanceDemoApp renders mobile workbench shell cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ValanceDemoApp());
    await tester.pumpAndSettle();

    expect(find.text('Valance Flat Geometric Design System'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
