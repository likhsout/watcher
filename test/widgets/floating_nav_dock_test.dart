import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/floating_nav_dock.dart';

void main() {
  testWidgets('FloatingNavDock renders items, updates selection, and emits tap', (
    WidgetTester tester,
  ) async {
    int selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              bottomNavigationBar: FloatingNavDock(
                selectedIndex: selected,
                onSelected: (index) => setState(() => selected = index),
                items: const <FloatingNavDockItem>[
                  FloatingNavDockItem(
                    icon: Icons.movie_creation_outlined,
                    selectedIcon: Icons.movie_creation_rounded,
                    label: 'Home',
                  ),
                  FloatingNavDockItem(
                    icon: Icons.explore_outlined,
                    selectedIcon: Icons.explore_rounded,
                    label: 'Discover',
                  ),
                  FloatingNavDockItem(
                    icon: Icons.bar_chart_outlined,
                    selectedIcon: Icons.bar_chart_rounded,
                    label: 'Stats',
                  ),
                  FloatingNavDockItem(
                    icon: Icons.settings_outlined,
                    selectedIcon: Icons.settings_rounded,
                    label: 'Settings',
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();

    expect(selected, 1);
    expect(find.byIcon(Icons.explore_rounded), findsOneWidget);
  });
}
