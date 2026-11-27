import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _harness({
  required ValueChanged<String> onSelected,
  required VoidCallback onConfirm,
  required VoidCallback onCancel,
}) {
  final ctrl = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ctrl.materialTheme,
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(1000),
      child: Scaffold(
        body: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VlDropdown(
                items: const [
                  VlMenuAction(id: 'csv', label: 'Export CSV'),
                  VlMenuAction(id: 'json', label: 'Export JSON'),
                ],
                onSelected: onSelected,
                child: VlButton(
                  variant: VlButtonVariant.primary,
                  onPressed: () {},
                  child: const Text('Open menu'),
                ),
              ),
              const SizedBox(width: 40),
              VlPopover(
                title: 'Anchored popover',
                closable: true,
                content: const Text('Popover body'),
                child: VlButton(
                  variant: VlButtonVariant.secondary,
                  onPressed: () {},
                  child: const Text('Open popover'),
                ),
              ),
              const SizedBox(width: 40),
              VlPopconfirm(
                title: 'Delete this?',
                description: 'Permanent action',
                confirmLabel: 'Confirm',
                cancelLabel: 'Cancel',
                onConfirm: onConfirm,
                onCancel: onCancel,
                child: VlButton(
                  variant: VlButtonVariant.danger,
                  onPressed: () {},
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('dropdown, popover and popconfirm anchor and dismiss',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? selected;
    var confirmed = false;
    var cancelled = false;

    await tester.pumpWidget(
      _harness(
        onSelected: (id) => selected = id,
        onConfirm: () => confirmed = true,
        onCancel: () => cancelled = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    expect(find.text('Export CSV'), findsOneWidget);
    await tester.tap(find.text('Export JSON'));
    await tester.pumpAndSettle();
    expect(selected, 'json');
    expect(find.text('Export CSV'), findsNothing);

    await tester.tap(find.text('Open popover'));
    await tester.pumpAndSettle();
    expect(find.text('Popover body'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Popover body'), findsNothing);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    expect(find.text('Delete this?'), findsNothing);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
    expect(find.text('Delete this?'), findsNothing);
  });
}
