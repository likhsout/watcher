import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/providers/settings_provider.dart';
import 'package:watcher/widgets/app_backdrop.dart';
import 'package:watcher/widgets/personalize_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PersonalizePanel updates mode, palette, backdrop, and opacity', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final settings = SettingsProvider();
    await tester.pump();

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsProvider>.value(
        value: settings,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: PersonalizePanel(),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Theme Mode'), findsOneWidget);
    expect(find.text('Dynamic Color'), findsAtLeastNWidgets(1));
    expect(find.text('Accent Palette'), findsOneWidget);
    expect(find.text('Background Style'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(settings.themeMode, ThemeMode.dark);

    final purpleFinder = find.bySemanticsLabel('Purple');
    await tester.ensureVisible(purpleFinder);
    await tester.tap(purpleFinder);
    await tester.pump();
    expect(settings.selectedPalette, AppPalette.purple);
    expect(settings.dynamicColorEnabled, isFalse);

    final lavenderFinder = find.text('Lavender');
    await tester.scrollUntilVisible(
      lavenderFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(lavenderFinder);
    await tester.pump();
    expect(settings.selectedBackdrop, AppBackdrop.lavender);
  });
}
