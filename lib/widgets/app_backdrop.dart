import 'package:flutter/material.dart';

enum AppBackdrop { plain, mist, skyMist, lavender, oceanDusk }

extension AppBackdropX on AppBackdrop {
  String get label {
    switch (this) {
      case AppBackdrop.plain:
        return 'Plain';
      case AppBackdrop.mist:
        return 'Mist';
      case AppBackdrop.skyMist:
        return 'Sky Mist';
      case AppBackdrop.lavender:
        return 'Lavender';
      case AppBackdrop.oceanDusk:
        return 'Ocean Dusk';
    }
  }

  List<Color> gradientColors(Brightness brightness, {bool isOled = false}) {
    final isDark = brightness == Brightness.dark;
    switch (this) {
      case AppBackdrop.plain:
        if (isDark) {
          final bg = isOled ? Colors.black : const Color(0xFF1E222B);
          return <Color>[bg, bg];
        }
        return const <Color>[Color(0xFFFFFFFF), Color(0xFFFFFFFF)];
      case AppBackdrop.mist:
        return isDark
            ? const <Color>[
                Color(0xFF0A110F),
                Color(0xFF0F1B18),
                Color(0xFF0A0F13),
              ]
            : const <Color>[
                Color(0xFFF3F8F6),
                Color(0xFFE4F0EB),
                Color(0xFFECF3F7),
              ];
      case AppBackdrop.skyMist:
        return isDark
            ? const <Color>[
                Color(0xFF09101B),
                Color(0xFF0D1A2B),
                Color(0xFF090F18),
              ]
            : const <Color>[
                Color(0xFFF0F6FF),
                Color(0xFFDCEBFF),
                Color(0xFFE9F2FF),
              ];
      case AppBackdrop.lavender:
        return isDark
            ? const <Color>[
                Color(0xFF100D1B),
                Color(0xFF181329),
                Color(0xFF0D0B14),
              ]
            : const <Color>[
                Color(0xFFF4F1FC),
                Color(0xFFE6DDFB),
                Color(0xFFDCD3F8),
              ];
      case AppBackdrop.oceanDusk:
        return isDark
            ? const <Color>[
                Color(0xFF08141E),
                Color(0xFF0D2030),
                Color(0xFF111827),
              ]
            : const <Color>[
                Color(0xFFECF6FB),
                Color(0xFFD8ECF8),
                Color(0xFFE4E9FA),
              ];
    }
  }
}

class AppBackdropTheme extends ThemeExtension<AppBackdropTheme> {
  final AppBackdrop backdrop;
  final bool isOled;

  const AppBackdropTheme({required this.backdrop, this.isOled = false});

  @override
  AppBackdropTheme copyWith({AppBackdrop? backdrop, bool? isOled}) {
    return AppBackdropTheme(
      backdrop: backdrop ?? this.backdrop,
      isOled: isOled ?? this.isOled,
    );
  }

  @override
  AppBackdropTheme lerp(ThemeExtension<AppBackdropTheme>? other, double t) {
    if (other is! AppBackdropTheme) return this;
    return t < 0.5 ? this : other;
  }
}

class AppBackdropBackground extends StatelessWidget {
  final Widget child;
  final AppBackdrop? backdrop;

  const AppBackdropBackground({
    super.key,
    required this.child,
    this.backdrop,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppBackdropTheme>();
    final active = backdrop ?? ext?.backdrop ?? AppBackdrop.plain;
    final isOled = ext?.isOled ?? false;
    final colors = active.gradientColors(theme.brightness, isOled: isOled);

    if (active == AppBackdrop.plain) {
      final plainColor = isOled ? Colors.black : theme.colorScheme.surface;
      return ColoredBox(color: plainColor, child: child);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: child,
    );
  }
}
