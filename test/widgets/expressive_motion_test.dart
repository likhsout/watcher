import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/expressive_motion.dart';

void main() {
  testWidgets('ExpressivePressable animates without blocking InkWell taps', (
    WidgetTester tester,
  ) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ExpressivePressable(
              child: Material(
                child: InkWell(
                  onTap: () => tapped = true,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tap Me'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tap Me'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets('ExpressiveEntrance renders child and respects disableAnimations', (
    WidgetTester tester,
  ) async {
    Duration? computed;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              computed = ExpressiveMotion.duration(
                context,
                const Duration(milliseconds: 250),
              );
              return const Scaffold(
                body: ExpressiveEntrance(child: Text('Hello Expressive')),
              );
            },
          ),
        ),
      ),
    );

    expect(computed, Duration.zero);
    expect(find.text('Hello Expressive'), findsOneWidget);
  });
}
