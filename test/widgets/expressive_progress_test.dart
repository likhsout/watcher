import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/expressive_progress.dart';

void main() {
  testWidgets(
    'ExpressiveLinearProgress, HeroMetricText, and ExpressiveStatusChart render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  HeroMetricText(value: '72', suffix: '%'),
                  SizedBox(height: 12),
                  ExpressiveLinearProgress(value: 0.72, color: Colors.blue),
                  SizedBox(height: 12),
                  ExpressiveStatusChart(
                    total: 10,
                    items: <StatusChartEntry>[
                      StatusChartEntry(
                        label: 'Watching',
                        count: 4,
                        color: Colors.blue,
                      ),
                      StatusChartEntry(
                        label: 'Completed',
                        count: 6,
                        color: Colors.green,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final progressFinder = find.byType(ExpressiveLinearProgress);
      expect(progressFinder, findsOneWidget);
      final progressSize = tester.getSize(progressFinder);
      expect(progressSize.width, greaterThan(100));
      expect(progressSize.height, 8);

      final fillFinder = find.descendant(
        of: progressFinder,
        matching: find.byType(DecoratedBox),
      );
      expect(fillFinder, findsOneWidget);
      final fillSize = tester.getSize(fillFinder);
      expect(fillSize.width, greaterThan(50));
      expect(fillSize.height, 8);

      expect(find.byType(HeroMetricText), findsOneWidget);
      expect(find.byType(ExpressiveStatusChart), findsOneWidget);
    },
  );
}
