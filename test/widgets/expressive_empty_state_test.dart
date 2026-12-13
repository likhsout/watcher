import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/widgets/expressive_empty_state.dart';
import 'package:watcher/widgets/expressive_shapes.dart';

void main() {
  testWidgets('renders badge, title, message and fires the action', (
    tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ExpressiveEmptyState(
            icon: Icons.movie_outlined,
            title: 'Nothing here yet',
            message: 'Add a show to get started.',
            actionLabel: 'Add show',
            onAction: () => taps++,
          ),
        ),
      ),
    );

    expect(find.byType(ExpressivePolygonBadge), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Add a show to get started.'), findsOneWidget);

    await tester.tap(find.text('Add show'));
    expect(taps, 1);
  });

  testWidgets('omits message and action when not provided', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: ExpressiveEmptyState(
            icon: Icons.search_off_rounded,
            title: 'No results',
            actionLabel: 'Retry',
          ),
        ),
      ),
    );

    expect(find.text('No results'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
