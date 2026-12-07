import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/scallop_badge.dart';

void main() {
  testWidgets('ScallopBadge renders clipped icon at requested size', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ScallopBadge(
              icon: Icons.star_rounded,
              color: Colors.amber,
              size: 48,
              iconSize: 22,
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.byType(ClipPath), findsOneWidget);
    final box = tester.getSize(find.byType(ScallopBadge));
    expect(box, const Size(48, 48));
  });
}
