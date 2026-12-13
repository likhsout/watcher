import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/theme/app_shapes.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/widgets/glass_container.dart';

BoxDecoration _decorationOf(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(GlassContainer),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return container.decoration! as BoxDecoration;
}

Future<void> _pump(WidgetTester tester, Widget child, {ThemeData? theme}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('defaults to a white, shadowed card with a hairline edge', (
    tester,
  ) async {
    await _pump(tester, const GlassContainer(child: Text('Card')));

    final decoration = _decorationOf(tester);
    expect(decoration.color, const Color(0xFFFFFFFF));
    expect(decoration.boxShadow, AppDepth.card(Brightness.light));
    expect(decoration.border, isNotNull);
  });

  testWidgets('uses the dark card step and dark shadow in dark mode', (
    tester,
  ) async {
    final theme = AppTheme.dark();
    await _pump(
      tester,
      const GlassContainer(child: Text('Card')),
      theme: theme,
    );

    final decoration = _decorationOf(tester);
    expect(decoration.color, theme.colorScheme.surfaceContainerLowest);
    expect(decoration.boxShadow, AppDepth.card(Brightness.dark));
  });

  testWidgets('is flat when elevated is false or inside AppDepthScope.flat', (
    tester,
  ) async {
    await _pump(
      tester,
      const GlassContainer(elevated: false, child: Text('Card')),
    );
    expect(_decorationOf(tester).boxShadow, isEmpty);
    expect(_decorationOf(tester).border, isNull);

    await _pump(
      tester,
      const AppDepthScope.flat(child: GlassContainer(child: Text('Card'))),
    );
    expect(_decorationOf(tester).boxShadow, isEmpty);
    expect(_decorationOf(tester).border, isNull);
  });

  testWidgets('a caller-supplied backgroundColor still wins', (tester) async {
    const custom = Color(0xFF123456);
    await _pump(
      tester,
      const GlassContainer(backgroundColor: custom, child: Text('Card')),
    );
    expect(_decorationOf(tester).color, custom);
  });

  testWidgets('tappable card fires onTap once and keeps its padding', (
    tester,
  ) async {
    int taps = 0;
    await _pump(
      tester,
      GlassContainer(
        padding: const EdgeInsets.all(16),
        onTap: () => taps++,
        child: const Text('Tap card'),
      ),
    );

    await tester.tap(find.text('Tap card'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    final card = tester.getSize(find.byType(AnimatedContainer));
    final text = tester.getSize(find.text('Tap card'));
    // 16dp padding + 1dp hairline on each side.
    expect(card.width, text.width + 34);
  });
}
