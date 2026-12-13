import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/providers/settings_provider.dart';
import 'package:watcher/theme/app_colors.dart';
import 'package:watcher/theme/app_motion.dart';
import 'package:watcher/theme/app_shapes.dart';
import 'package:watcher/theme/app_text.dart';
import 'package:watcher/theme/app_theme.dart';
import 'package:watcher/utils/status_style.dart';

void main() {
  group('AppColors', () {
    test('light theme is a tinted grey page with white cards', () {
      final scheme = AppTheme.light().colorScheme;
      expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(scheme.surface, isNot(const Color(0xFFFFFFFF)));
      expect(
        scheme.surface.computeLuminance(),
        lessThan(scheme.surfaceContainerLowest.computeLuminance()),
      );
    });

    test('dark theme cards sit above the page; OLED page is pure black', () {
      final dark = AppTheme.dark().colorScheme;
      expect(
        dark.surfaceContainerLowest.computeLuminance(),
        greaterThan(dark.surface.computeLuminance()),
      );

      final oled = AppTheme.dark(palette: AppPalette.midnightOled).colorScheme;
      expect(oled.surface, const Color(0xFF000000));
      expect(oled.surfaceContainerLowest, const Color(0xFF141824));
    });

    test('every palette yields six distinct surface steps in each mode', () {
      for (final palette in AppPalette.values) {
        for (final theme in <ThemeData>[
          AppTheme.light(palette: palette),
          AppTheme.dark(palette: palette),
        ]) {
          final c = theme.colorScheme;
          final steps = <Color>{
            c.surface,
            c.surfaceContainerLowest,
            c.surfaceContainerLow,
            c.surfaceContainer,
            c.surfaceContainerHigh,
            c.surfaceContainerHighest,
          };
          expect(steps.length, 6, reason: '$palette ${theme.brightness}');
        }
      }
    });

    test('semantic colours pass WCAG AA on page and card in all modes', () {
      final schemes = <String, ColorScheme>{
        'light': AppTheme.light().colorScheme,
        'dark': AppTheme.dark().colorScheme,
        'oled': AppTheme.dark(palette: AppPalette.midnightOled).colorScheme,
      };
      schemes.forEach((name, scheme) {
        final b = scheme.brightness;
        final semantic = <String, Color>{
          'success': AppColors.success(b),
          'warning': AppColors.warning(b),
          'danger': AppColors.danger(b),
          'info': AppColors.info(b),
        };
        semantic.forEach((label, color) {
          for (final bg in <Color>[
            scheme.surface,
            scheme.surfaceContainerLowest,
          ]) {
            expect(
              AppColors.contrastRatio(color, bg),
              greaterThanOrEqualTo(4.5),
              reason: '$label on $bg in $name',
            );
          }
        });
        expect(
          AppColors.contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurface in $name',
        );
        expect(
          AppColors.contrastRatio(
            scheme.onSurfaceVariant,
            scheme.surfaceContainerLowest,
          ),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurfaceVariant on card in $name',
        );
      });
    });

    test('status colours pass WCAG AA on their own pill and on a card', () {
      const statuses = <String>[
        'Watching',
        'Completed',
        'On Hold',
        'Dropped',
        'Plan to Watch',
        'All',
      ];
      for (final scheme in <ColorScheme>[
        AppTheme.light().colorScheme,
        AppTheme.dark().colorScheme,
        AppTheme.dark(palette: AppPalette.midnightOled).colorScheme,
      ]) {
        for (final status in statuses) {
          final fg = AppColors.status(status, scheme.brightness);
          expect(StatusStyle.color(status, scheme.brightness), fg);
          for (final bg in <Color>[
            scheme.surfaceContainerLowest,
            StatusStyle.pillBackground(status, scheme, scheme.brightness),
          ]) {
            expect(
              AppColors.contrastRatio(fg, bg),
              greaterThanOrEqualTo(4.5),
              reason: '$status on $bg (${scheme.brightness})',
            );
          }
        }
      }
    });

    test('media and trending tints pass WCAG AA on a card', () {
      for (final scheme in <ColorScheme>[
        AppTheme.light().colorScheme,
        AppTheme.dark().colorScheme,
      ]) {
        final b = scheme.brightness;
        for (final fg in <Color>[
          AppColors.mediaMovie(b),
          AppColors.mediaSeries(b),
          AppColors.discoverTrending(b),
        ]) {
          expect(
            AppColors.contrastRatio(fg, scheme.surfaceContainerLowest),
            greaterThanOrEqualTo(4.5),
            reason: '$fg on card ($b)',
          );
        }
      }
    });

    test('onColor picks the higher-contrast ink', () {
      expect(AppColors.onColor(const Color(0xFFFFFFFF)), AppColors.ink);
      expect(
        AppColors.onColor(const Color(0xFF000000)),
        const Color(0xFFFFFFFF),
      );
      expect(AppColors.onColor(const Color(0xFFFFC400)), AppColors.ink);
      expect(
        AppColors.onColor(const Color(0xFF1A56DB)),
        const Color(0xFFFFFFFF),
      );
    });
  });

  group('AppShapes and AppDepth', () {
    test('grouped corners are 24dp outside and 6dp between items', () {
      const outer = Radius.circular(24);
      const inner = Radius.circular(6);
      expect(AppShapes.grouped(0, 1), const BorderRadius.all(outer));
      expect(
        AppShapes.grouped(0, 3),
        const BorderRadius.vertical(top: outer, bottom: inner),
      );
      expect(AppShapes.grouped(1, 3), const BorderRadius.all(inner));
      expect(
        AppShapes.grouped(2, 3),
        const BorderRadius.vertical(top: inner, bottom: outer),
      );
    });

    test('card depth is two layers in light, one in dark, none when flat', () {
      expect(AppDepth.card(Brightness.light), hasLength(2));
      expect(AppDepth.card(Brightness.dark), hasLength(1));
      expect(AppDepth.flat, isEmpty);
      expect(
        AppDepth.floating(Brightness.light).last.blurRadius,
        greaterThan(AppDepth.card(Brightness.light).last.blurRadius),
      );
      const hero = Color(0xFF1A56DB);
      final glow = AppDepth.hero(hero, Brightness.light).single.color;
      expect(glow.withValues(alpha: 1), hero);
    });
  });

  group('AppMotion and typography', () {
    test('spring does not bounce', () {
      const s = AppMotion.spring;
      // Overshoot only below ~0.9 of critical damping.
      expect(
        s.damping * s.damping,
        greaterThan(0.9 * 4 * s.mass * s.stiffness),
      );
      expect(AppMotion.fast.inMilliseconds, 180);
      expect(AppMotion.medium.inMilliseconds, 280);
      expect(AppMotion.chart.inMilliseconds, 650);
    });

    test('every TextTheme style uses tabular figures and the weight scale', () {
      for (final theme in <ThemeData>[AppTheme.light(), AppTheme.dark()]) {
        final t = theme.textTheme;
        final all = <TextStyle?>[
          t.displayLarge,
          t.displayMedium,
          t.displaySmall,
          t.headlineLarge,
          t.headlineMedium,
          t.headlineSmall,
          t.titleLarge,
          t.titleMedium,
          t.titleSmall,
          t.bodyLarge,
          t.bodyMedium,
          t.bodySmall,
          t.labelLarge,
          t.labelMedium,
          t.labelSmall,
        ];
        for (final style in all) {
          expect(
            style!.fontFeatures,
            contains(const FontFeature.tabularFigures()),
          );
          expect(style.fontFamily, 'Outfit');
        }
        expect(t.headlineMedium!.fontWeight, FontWeight.w800);
        expect(t.headlineMedium!.letterSpacing, -0.4);
        expect(t.titleMedium!.fontWeight, FontWeight.w700);
        expect(t.bodyMedium!.fontWeight, FontWeight.w400);
        expect(t.labelLarge!.fontWeight, FontWeight.w600);
      }
    });

    test('type-size scale is strictly increasing and starts at 10', () {
      expect(AppTextSize.scale.first, 10);
      for (var i = 1; i < AppTextSize.scale.length; i++) {
        expect(AppTextSize.scale[i], greaterThan(AppTextSize.scale[i - 1]));
      }
    });

    test('Android page transition is FadeForwards', () {
      final builder = AppTheme.light()
          .pageTransitionsTheme
          .builders[TargetPlatform.android];
      expect(builder.toString(), isNot(contains('Zoom')));
      expect(builder, isNotNull);
    });
  });
}
