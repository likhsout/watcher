import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/expressive_shapes.dart';

void main() {
  test('groupedCornerShape handles single, first, middle, and last items', () {
    expect(groupedCornerShape(0, 1), BorderRadius.circular(24));

    expect(
      groupedCornerShape(0, 3),
      const BorderRadius.vertical(
        top: Radius.circular(24),
        bottom: Radius.circular(6),
      ),
    );

    expect(groupedCornerShape(1, 3), BorderRadius.circular(6));

    expect(
      groupedCornerShape(2, 3),
      const BorderRadius.vertical(
        top: Radius.circular(6),
        bottom: Radius.circular(24),
      ),
    );
  });

  testWidgets(
    'ExpressivePolygonBadge and ExpressiveWatermark render all 5 polygons',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                const ExpressiveWatermark(
                  polygon: ExpressivePolygon.sunny,
                  color: Colors.blue,
                ),
                Wrap(
                  children: ExpressivePolygon.values
                      .map(
                        (polygon) => ExpressivePolygonBadge(
                          icon: Icons.star_rounded,
                          color: Colors.blue,
                          polygon: polygon,
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.byIcon(Icons.star_rounded),
        findsNWidgets(ExpressivePolygon.values.length),
      );
      expect(find.byType(ExpressiveWatermark), findsOneWidget);
    },
  );
}
