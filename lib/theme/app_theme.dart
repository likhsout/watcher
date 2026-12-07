import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../providers/settings_provider.dart';
import '../widgets/app_backdrop.dart';

class AppTheme {
  static Color getSeedColor(AppPalette palette) {
    switch (palette) {
      case AppPalette.defaultBlue:
        return const Color(0xFF2563EB);
      case AppPalette.skyBlue:
        return const Color(0xFF0284C7);
      case AppPalette.teal:
        return const Color(0xFF0D9488);
      case AppPalette.green:
        return const Color(0xFF16A34A);
      case AppPalette.purple:
        return const Color(0xFF7C3AED);
      case AppPalette.indigo:
        return const Color(0xFF4F46E5);
      case AppPalette.rose:
        return const Color(0xFFE11D48);
      case AppPalette.amber:
        return const Color(0xFFD97706);
      case AppPalette.orange:
        return const Color(0xFFEA580C);
      case AppPalette.cyberpunk:
        return const Color(0xFF06B6D4);
      case AppPalette.midnightOled:
        return const Color(0xFF6366F1);
      case AppPalette.sunsetAurora:
        return const Color(0xFFF43F5E);
      case AppPalette.oceanAbyss:
        return const Color(0xFF0284C7);
    }
  }

  static List<Color> getPaletteDots(AppPalette palette) {
    switch (palette) {
      case AppPalette.defaultBlue:
        return const [Color(0xFF2563EB), Color(0xFF93C5FD), Color(0xFFE0E7FF)];
      case AppPalette.skyBlue:
        return const [Color(0xFF38BDF8), Color(0xFF7DD3FC), Color(0xFFBAE6FD)];
      case AppPalette.teal:
        return const [Color(0xFF14B8A6), Color(0xFF5EEAD4), Color(0xFFCCFBF1)];
      case AppPalette.green:
        return const [Color(0xFF22C55E), Color(0xFF86EFAC), Color(0xFFDCFCE7)];
      case AppPalette.purple:
        return const [Color(0xFF8B5CF6), Color(0xFFC4B5FD), Color(0xFFEDE9FE)];
      case AppPalette.indigo:
        return const [Color(0xFF6366F1), Color(0xFFA5B4FC), Color(0xFFE0E7FF)];
      case AppPalette.rose:
        return const [Color(0xFFF43F5E), Color(0xFFFDA4AF), Color(0xFFFFE4E6)];
      case AppPalette.amber:
        return const [Color(0xFFF59E0B), Color(0xFFFCD34D), Color(0xFFFEF3C7)];
      case AppPalette.orange:
        return const [Color(0xFFF97316), Color(0xFFFDBA74), Color(0xFFFFEDD5)];
      case AppPalette.cyberpunk:
        return const [Color(0xFF06B6D4), Color(0xFFEC4899), Color(0xFFA855F7)];
      case AppPalette.midnightOled:
        return const [Color(0xFF6366F1), Color(0xFF312E81), Color(0xFF1E1B4B)];
      case AppPalette.sunsetAurora:
        return const [Color(0xFFF43F5E), Color(0xFFFB923C), Color(0xFFFBBF24)];
      case AppPalette.oceanAbyss:
        return const [Color(0xFF0284C7), Color(0xFF0D9488), Color(0xFF1E3A8A)];
    }
  }

  static String getPaletteName(AppPalette palette) {
    switch (palette) {
      case AppPalette.defaultBlue:
        return 'Default Blue';
      case AppPalette.skyBlue:
        return 'Sky Blue';
      case AppPalette.teal:
        return 'Teal';
      case AppPalette.green:
        return 'Green';
      case AppPalette.purple:
        return 'Purple';
      case AppPalette.indigo:
        return 'Indigo';
      case AppPalette.rose:
        return 'Rose';
      case AppPalette.amber:
        return 'Amber';
      case AppPalette.orange:
        return 'Orange';
      case AppPalette.cyberpunk:
        return 'Cyberpunk';
      case AppPalette.midnightOled:
        return 'Midnight OLED';
      case AppPalette.sunsetAurora:
        return 'Sunset Aurora';
      case AppPalette.oceanAbyss:
        return 'Ocean Abyss';
    }
  }

  static ThemeData light({
    ColorScheme? scheme,
    AppPalette palette = AppPalette.defaultBlue,
    AppBackdrop backdrop = AppBackdrop.mist,
  }) {
    final seed = getSeedColor(palette);
    final colors =
        scheme ??
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
    return _build(colors, backdrop: backdrop);
  }

  static ThemeData dark({
    ColorScheme? scheme,
    AppPalette palette = AppPalette.defaultBlue,
    AppBackdrop backdrop = AppBackdrop.mist,
  }) {
    final seed = getSeedColor(palette);
    final colors =
        scheme ??
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark);
    final isOled = palette == AppPalette.midnightOled && scheme == null;
    return _build(colors, backdrop: backdrop, isOled: isOled);
  }

  static ThemeData _build(
    ColorScheme colors, {
    required AppBackdrop backdrop,
    bool isOled = false,
  }) {
    final isDark = colors.brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF151C2C) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: <ThemeExtension<dynamic>>[
        AppBackdropTheme(backdrop: backdrop, isOled: isOled),
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _BackdropPageTransitionsBuilder(
            delegate: ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: _BackdropPageTransitionsBuilder(
            delegate: CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.macOS: _BackdropPageTransitionsBuilder(
            delegate: CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.linux: _BackdropPageTransitionsBuilder(
            delegate: ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.windows: _BackdropPageTransitionsBuilder(
            delegate: ZoomPageTransitionsBuilder(),
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: colors.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: colors.onSurface,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: colors.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.30),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheetBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHighest.withValues(alpha: .45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        isDense: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant.withValues(alpha: .3),
      ),
    );
  }
}

class _BackdropPageTransitionsBuilder extends PageTransitionsBuilder {
  final PageTransitionsBuilder delegate;

  const _BackdropPageTransitionsBuilder({required this.delegate});

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return delegate.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      AppBackdropBackground(child: child),
    );
  }
}
