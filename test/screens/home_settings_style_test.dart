import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/providers/cloud_backup_provider.dart';
import 'package:watcher/providers/settings_provider.dart';
import 'package:watcher/providers/show_provider.dart';
import 'package:watcher/screens/home_screen.dart';
import 'package:watcher/screens/settings_screen.dart';
import 'package:watcher/theme/app_shapes.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/widgets/expressive_empty_state.dart';
import 'package:watcher/widgets/expressive_motion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Watcher',
      packageName: 'com.likhs.watcher',
      version: '4.4.0',
      buildNumber: '29',
      buildSignature: '',
    );
  });

  Widget buildTestApp(Widget child, ThemeData theme) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ShowProvider>(create: (_) => ShowProvider()),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider<CloudBackupProvider>(
          create: (_) => CloudBackupProvider(),
        ),
      ],
      child: MaterialApp(
        theme: theme,
        home: Scaffold(body: child),
      ),
    );
  }

  for (final theme in <ThemeData>[AppTheme.light(), AppTheme.dark()]) {
    final mode = theme.brightness.name;
    final card = theme.colorScheme.surfaceContainerLowest;

    testWidgets('Home ($mode): search bar and pills sit on the card step, '
        'empty library uses the shared empty state', (tester) async {
      await tester.pumpWidget(buildTestApp(const HomeScreen(), theme));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Search bar: card fill + card shadow.
      final searchBar = tester.widget<AnimatedContainer>(
        find
            .ancestor(
              of: find.byType(TextField),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final searchDecoration = searchBar.decoration! as ShapeDecoration;
      expect(searchDecoration.color, card);
      expect(searchDecoration.shadows, AppDepth.card(theme.brightness));

      // Unselected category pill: card fill with a hairline.
      final pill = tester.widget<AnimatedContainer>(
        find
            .ancestor(
              of: find.text('Completed'),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final pillDecoration = pill.decoration! as ShapeDecoration;
      expect(pillDecoration.color, card);
      expect(
        (pillDecoration.shape as StadiumBorder).side,
        AppDepth.hairlineSide(theme.brightness),
      );

      expect(find.byType(ExpressiveEmptyState), findsWidgets);
      expect(find.text('Your Watchlist is Empty'), findsOneWidget);

      // Flush HomeScreen's background timers before teardown.
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('Settings ($mode): navigation rows are elevated cards on the '
        'card step', (tester) async {
      await tester.pumpWidget(buildTestApp(const SettingsScreen(), theme));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.scrollUntilVisible(
        find.text('Data & Backup').last,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));

      final rowText = find.text('Theme & Appearance');
      expect(rowText, findsOneWidget);

      final material = tester.widget<Material>(
        find.ancestor(of: rowText, matching: find.byType(Material)).first,
      );
      expect(material.color, card);
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(AppShapes.row));
      expect(shape.side, AppDepth.hairlineSide(theme.brightness));

      final pressable = tester.widget<ExpressivePressable>(
        find
            .ancestor(of: rowText, matching: find.byType(ExpressivePressable))
            .first,
      );
      expect(pressable.elevated, isTrue);
      expect(pressable.borderRadius, BorderRadius.circular(AppShapes.row));
    });
  }
}
