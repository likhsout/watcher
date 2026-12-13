import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/theme/app_shapes.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/widgets/expressive_sheet.dart';
import 'package:watcher/widgets/glass_container.dart';

void main() {
  testWidgets('sheet has 36dp top corners and keeps cards inside it flat', (
    tester,
  ) async {
    final theme = AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: <Widget>[
                const GlassContainer(child: Text('Page card')),
                TextButton(
                  onPressed: () => showExpressiveModalSheet<void>(
                    context: context,
                    title: 'Sheet title',
                    body: const GlassContainer(child: Text('Sheet card')),
                    footer: const Text('Footer'),
                  ),
                  child: const Text('Open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Sheet title'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);

    BoxDecoration cardDecoration(String label) {
      final container = tester.widget<AnimatedContainer>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(AnimatedContainer),
        ),
      );
      return container.decoration! as BoxDecoration;
    }

    expect(cardDecoration('Sheet card').boxShadow, isEmpty);
    expect(cardDecoration('Page card').boxShadow, isNotEmpty);

    final sheet = tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.borderRadius == AppShapes.sheetRadius);
    expect(sheet.color, theme.colorScheme.surfaceContainerLow);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Sheet title'), findsNothing);
  });
}
