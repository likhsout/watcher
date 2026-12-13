import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/providers/settings_provider.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/utils/status_style.dart';
import 'package:watcher/widgets/app_backdrop.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'SettingsProvider defaults to plain backdrop and persists selection',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final provider = SettingsProvider();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(provider.selectedBackdrop, AppBackdrop.plain);

      await provider.setAppBackdrop(AppBackdrop.lavender);
      expect(provider.selectedBackdrop, AppBackdrop.lavender);

      final reloaded = SettingsProvider();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(reloaded.selectedBackdrop, AppBackdrop.lavender);
    },
  );

  test(
    'SettingsProvider falls back to plain when stored backdrop is invalid',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_backdrop': 'unknown_backdrop_value',
      });
      final provider = SettingsProvider();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(provider.selectedBackdrop, AppBackdrop.plain);
    },
  );

  test(
    'AppTheme populates tonal surface ladder for flat dynamic ColorSchemes',
    () {
      const flatLightDynamic = ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF6750A4),
        onPrimary: Colors.white,
        secondary: Color(0xFF625B71),
        onSecondary: Colors.white,
        error: Color(0xFFB3261E),
        onError: Colors.white,
        surface: Color(0xFFFFFBFE),
        onSurface: Color(0xFF1C1B1F),
      );

      const flatDarkDynamic = ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFD0BCFF),
        onPrimary: Color(0xFF381E72),
        secondary: Color(0xFFCCC2DC),
        onSecondary: Color(0xFF332D41),
        error: Color(0xFFF2B8B5),
        onError: Color(0xFF601410),
        surface: Color(0xFF1C1B1F),
        onSurface: Color(0xFFE6E1E5),
      );

      final lightTheme = AppTheme.light(scheme: flatLightDynamic);
      final lightColors = lightTheme.colorScheme;
      expect(lightColors.surfaceContainer, isNot(lightColors.surface));
      expect(
        lightColors.surfaceContainerHigh,
        isNot(lightColors.surfaceContainer),
      );
      expect(
        (lightColors.surfaceContainer.computeLuminance() -
                lightColors.surfaceContainerHighest.computeLuminance())
            .abs(),
        greaterThan(0.08),
      );

      final darkTheme = AppTheme.dark(scheme: flatDarkDynamic);
      final darkColors = darkTheme.colorScheme;
      expect(darkColors.surfaceContainer, isNot(darkColors.surface));
      expect(
        darkColors.surfaceContainerHigh,
        isNot(darkColors.surfaceContainer),
      );
      expect(
        (darkColors.surfaceContainerHighest.computeLuminance() -
                darkColors.surfaceContainer.computeLuminance())
            .abs(),
        greaterThan(0.02),
      );
    },
  );

  test(
    'AppTheme dark defaultBlue, OLED ladder, SwitchTheme, and StatusStyle meet M3 contrast',
    () {
      double contrastRatio(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        final lighter = la > lb ? la : lb;
        final darker = la > lb ? lb : la;
        return (lighter + 0.05) / (darker + 0.05);
      }

      final defaultDark = AppTheme.dark();
      expect(
        contrastRatio(
          defaultDark.colorScheme.primary,
          defaultDark.colorScheme.onPrimary,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        defaultDark.switchTheme.trackOutlineColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );

      final oledTheme = AppTheme.dark(palette: AppPalette.midnightOled);
      expect(oledTheme.colorScheme.surface, Colors.black);
      expect(oledTheme.colorScheme.surfaceContainer, isNot(Colors.black));
      expect(
        oledTheme.colorScheme.surfaceContainerHighest,
        isNot(oledTheme.colorScheme.surfaceContainer),
      );

      final lightScheme = AppTheme.light().colorScheme;
      final darkScheme = AppTheme.dark().colorScheme;
      for (final status in StatusStyle.statuses) {
        final lightFg = StatusStyle.color(status, Brightness.light);
        final lightBg = StatusStyle.pillBackground(
          status,
          lightScheme,
          Brightness.light,
        );
        expect(
          contrastRatio(lightFg, lightBg),
          greaterThanOrEqualTo(4.5),
          reason: 'Light status "$status" contrast below 4.5:1',
        );

        final darkFg = StatusStyle.color(status, Brightness.dark);
        final darkBg = StatusStyle.pillBackground(
          status,
          darkScheme,
          Brightness.dark,
        );
        expect(
          contrastRatio(darkFg, darkBg),
          greaterThanOrEqualTo(4.5),
          reason: 'Dark status "$status" contrast below 4.5:1',
        );
      }
      final brightDarkDynamic = darkScheme.copyWith(
        primaryContainer: const Color(0xFFEADDFF),
        secondaryContainer: const Color(0xFFE8DEF8),
      );
      final normalizedDark = AppTheme.dark(
        scheme: brightDarkDynamic,
      ).colorScheme;
      expect(
        normalizedDark.primaryContainer.computeLuminance(),
        lessThanOrEqualTo(0.16),
      );
      expect(
        normalizedDark.secondaryContainer.computeLuminance(),
        lessThanOrEqualTo(0.16),
      );

      final brightLightDynamic = lightScheme.copyWith(
        secondaryContainer: const Color(0xFFFFFFFF),
      );
      final normalizedLight = AppTheme.light(
        scheme: brightLightDynamic,
      ).colorScheme;
      expect(
        normalizedLight.secondaryContainer.computeLuminance(),
        lessThanOrEqualTo(0.80),
      );
    },
  );
}
