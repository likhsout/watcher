import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/theme/app_shapes.dart';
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

  testWidgets(
    'ExpressiveEntrance renders child and respects disableAnimations',
    (WidgetTester tester) async {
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
    },
  );

  testWidgets('ExpressivePressable with onTap fires one tap, ONE haptic and '
      'exposes merged button semantics', (WidgetTester tester) async {
    final haptics = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final semantics = tester.ensureSemantics();

    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ExpressivePressable(
              onTap: () => taps++,
              borderRadius: BorderRadius.circular(20),
              semanticLabel: 'Open show',
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Row'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();

    expect(taps, 1);
    expect(haptics, hasLength(1));
    expect(
      tester.getSemantics(find.byType(ExpressivePressable)),
      matchesSemantics(
        label: 'Open show\nRow',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('ExpressivePressable elevated draws the card shadow, except '
      'inside a flat depth scope', (WidgetTester tester) async {
    Finder shadowBox() => find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          ((w.decoration as BoxDecoration).boxShadow?.isNotEmpty ?? false),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpressivePressable(
            elevated: true,
            borderRadius: BorderRadius.circular(20),
            child: const Text('Card'),
          ),
        ),
      ),
    );
    expect(shadowBox(), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppDepthScope.flat(
            child: ExpressivePressable(
              elevated: true,
              borderRadius: BorderRadius.circular(20),
              child: const Text('Card'),
            ),
          ),
        ),
      ),
    );
    expect(shadowBox(), findsNothing);
  });
}
