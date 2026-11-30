import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:valance_ui/valance_ui.dart';

Widget _host(Widget child) {
  final theme = VlThemeController(defaultTheme: VlThemePreference.light);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme.materialTheme,
    home: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(900),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('shared flat layout standards render cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VlPanelHeader(
              title: 'PanelHeader',
              meta: '44 px',
              badge: 'SYNCED',
              action: VlIconButton(icon: 'more-horizontal', onPressed: () {}),
            ),
            const VlDivider(),
            const VlWorkspaceHeader(title: 'WorkspaceViewHeader', badge: 'NEW'),
            const VlGroupSectionBar(title: 'GroupSectionBar', count: 6),
            const VlSectionHeader(title: 'SectionHeader', meta: 'meta'),
            const VlSubHeader(title: 'SubHeader'),
            const VlSectionDivider(top: 0, bottom: 0),
            const VlContextBar(label: 'ContextBar', meta: 'right meta'),
            const VlTimelineDateRow(
              date: '2026-12-01',
              count: 1,
              isFirst: true,
              isLast: true,
            ),
            VlTimelineEntryRow(
              timeText: '08:00',
              dotColor: const Color(0xFFF9841A),
              title: 'TimelineEntryRow',
              subtitle: 'Shared flat timeline standard',
              isLast: true,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('PanelHeader'), findsOneWidget);
    expect(find.text('WorkspaceViewHeader'), findsOneWidget);
    expect(find.text('TimelineEntryRow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
