import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../providers/settings_provider.dart';
import '../widgets/app_backdrop.dart';
import 'app_colors.dart';
import 'app_shapes.dart';

class AppTheme {
  static Color getSeedColor(AppPalette palette) {
    switch (palette) {
      case AppPalette.defaultBlue:
        return const Color(0xFF1A56DB);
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

  static ColorScheme _ensureSurfaceLadder(
    ColorScheme scheme,
    Brightness brightness,
  ) {
    final primary = scheme.primary;
    final seeded = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;
    bool containerOutOfBounds(Color c) {
      final lum = c.computeLuminance();
      return isDark ? lum > 0.16 : lum > 0.80;
    }

    final useSeedPrimaryContainer = containerOutOfBounds(
      scheme.primaryContainer,
    );
    final useSeedSecondaryContainer = containerOutOfBounds(
      scheme.secondaryContainer,
    );
    final useSeedTertiaryContainer = containerOutOfBounds(
      scheme.tertiaryContainer,
    );

    final adjusted = scheme.copyWith(
      primaryContainer: useSeedPrimaryContainer
          ? seeded.primaryContainer
          : scheme.primaryContainer,
      onPrimaryContainer: useSeedPrimaryContainer
          ? seeded.onPrimaryContainer
          : scheme.onPrimaryContainer,
      secondaryContainer: useSeedSecondaryContainer
          ? seeded.secondaryContainer
          : scheme.secondaryContainer,
      onSecondaryContainer: useSeedSecondaryContainer
          ? seeded.onSecondaryContainer
          : scheme.onSecondaryContainer,
      tertiaryContainer: useSeedTertiaryContainer
          ? seeded.tertiaryContainer
          : scheme.tertiaryContainer,
      onTertiaryContainer: useSeedTertiaryContainer
          ? seeded.onTertiaryContainer
          : scheme.onTertiaryContainer,
    );
    return AppColors.surfaceLadder(primary, brightness).applyTo(adjusted);
  }

  static ThemeData light({
    ColorScheme? scheme,
    AppPalette palette = AppPalette.defaultBlue,
    AppBackdrop backdrop = AppBackdrop.plain,
  }) {
    final seed = getSeedColor(palette);
    final base =
        scheme ??
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
    final curatedPrimary = palette == AppPalette.defaultBlue
        ? const Color(0xFF1A56DB)
        : base.primary;
    final colors = (scheme == null)
        ? base.copyWith(
            primary: curatedPrimary,
            onPrimary: palette == AppPalette.defaultBlue
                ? Colors.white
                : base.onPrimary,
            primaryContainer: palette == AppPalette.defaultBlue
                ? const Color(0xFFDBE6FE)
                : base.primaryContainer,
            onPrimaryContainer: palette == AppPalette.defaultBlue
                ? const Color(0xFF0B286B)
                : base.onPrimaryContainer,
          )
        : _ensureSurfaceLadder(base, Brightness.light);
    final themed = scheme == null
        ? AppColors.surfaceLadder(
            curatedPrimary,
            Brightness.light,
          ).applyTo(colors)
        : colors;
    return _build(themed, backdrop: backdrop);
  }

  static ThemeData dark({
    ColorScheme? scheme,
    AppPalette palette = AppPalette.defaultBlue,
    AppBackdrop backdrop = AppBackdrop.plain,
  }) {
    final seed = getSeedColor(palette);
    final base =
        scheme ??
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark);
    final isOled = palette == AppPalette.midnightOled && scheme == null;
    final curatedPrimary = palette == AppPalette.defaultBlue
        ? const Color(0xFF4F8FF7)
        : base.primary;
    final colors = isOled
        ? AppColors.surfaceLadder(
            base.primary,
            Brightness.dark,
            oled: true,
          ).applyTo(base)
        : (scheme == null
              ? AppColors.surfaceLadder(
                  curatedPrimary,
                  Brightness.dark,
                ).applyTo(
                  base.copyWith(
                    primary: curatedPrimary,
                    onPrimary: palette == AppPalette.defaultBlue
                        ? const Color(0xFF041E49)
                        : base.onPrimary,
                    primaryContainer: palette == AppPalette.defaultBlue
                        ? const Color(0xFF1E3A6E)
                        : base.primaryContainer,
                    onPrimaryContainer: palette == AppPalette.defaultBlue
                        ? const Color(0xFFD8E6FF)
                        : base.onPrimaryContainer,
                  ),
                )
              : _ensureSurfaceLadder(base, Brightness.dark));
    return _build(colors, backdrop: backdrop, isOled: isOled);
  }

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Headlines w800 / -0.4, titles w700, body w400, labels w600 — all with
  /// tabular figures so numbers never jitter.
  static TextTheme _textTheme(ColorScheme colors) {
    TextStyle style(FontWeight weight, Color color, [double? tracking]) {
      return TextStyle(
        fontWeight: weight,
        letterSpacing: tracking,
        color: color,
        fontFeatures: _tabular,
      );
    }

    final on = colors.onSurface;
    final onVariant = colors.onSurfaceVariant;
    return TextTheme(
      displayLarge: style(FontWeight.w800, on, -0.4),
      displayMedium: style(FontWeight.w800, on, -0.4),
      displaySmall: style(FontWeight.w800, on, -0.4),
      headlineLarge: style(FontWeight.w800, on, -0.4),
      headlineMedium: style(FontWeight.w800, on, -0.4),
      headlineSmall: style(FontWeight.w800, on, -0.4),
      titleLarge: style(FontWeight.w700, on, -0.3),
      titleMedium: style(FontWeight.w700, on, -0.15),
      titleSmall: style(FontWeight.w700, on),
      bodyLarge: style(FontWeight.w400, on),
      bodyMedium: style(FontWeight.w400, on),
      bodySmall: style(FontWeight.w400, onVariant),
      labelLarge: style(FontWeight.w600, on),
      labelMedium: style(FontWeight.w600, onVariant),
      labelSmall: style(FontWeight.w600, onVariant),
    );
  }

  static ThemeData _build(
    ColorScheme colors, {
    required AppBackdrop backdrop,
    bool isOled = false,
  }) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Outfit',
      colorScheme: colors,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: <ThemeExtension<dynamic>>[
        AppBackdropTheme(backdrop: backdrop, isOled: isOled),
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _BackdropPageTransitionsBuilder(
            delegate: FadeForwardsPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: _BackdropPageTransitionsBuilder(
            delegate: CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.macOS: _BackdropPageTransitionsBuilder(
            delegate: CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.linux: _BackdropPageTransitionsBuilder(
            delegate: FadeForwardsPageTransitionsBuilder(),
          ),
          TargetPlatform.windows: _BackdropPageTransitionsBuilder(
            delegate: FadeForwardsPageTransitionsBuilder(),
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colors.onSurface,
          fontFeatures: _tabular,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.card),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.fab),
        ),
      ),
      textTheme: _textTheme(colors),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: colors.surfaceContainerHighest,
          foregroundColor: colors.primary,
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: colors.surfaceContainerHighest,
          foregroundColor: colors.onSurfaceVariant,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(44, 40),
        ),
      ),
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surfaceContainerHighest,
        selectedColor: colors.secondaryContainer,
        labelStyle: TextStyle(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: colors.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
        side: BorderSide.none,
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 0,
        color: colors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.menu),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          side: BorderSide.none,
          backgroundColor: colors.surfaceContainerHighest,
          foregroundColor: colors.onSurfaceVariant,
          selectedBackgroundColor: colors.secondaryContainer,
          selectedForegroundColor: colors.onSecondaryContainer,
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.dialog),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: AppShapes.sheetRadius,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.input),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.input),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        isDense: true,
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: 'Outfit',
          color: colors.onInverseSurface,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: colors.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.snackBar),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colors.primary;
          }
          return colors.surfaceContainerHighest;
        }),
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colors.onPrimary;
          }
          return colors.onSurfaceVariant;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: Color.alphaBlend(
          colors.onSurface.withValues(alpha: 0.06),
          colors.surfaceContainerHighest,
        ),
        linearMinHeight: 8,
        borderRadius: BorderRadius.circular(AppShapes.pill),
        stopIndicatorColor: Colors.transparent,
        strokeCap: StrokeCap.round,
      ),
      scrollbarTheme: ScrollbarThemeData(
        radius: const Radius.circular(AppShapes.pill),
        thickness: const WidgetStatePropertyAll<double>(4),
        thumbColor: WidgetStatePropertyAll<Color>(
          colors.onSurfaceVariant.withValues(alpha: 0.35),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(AppShapes.tooltip),
        ),
        textStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colors.onInverseSurface,
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.surfaceContainerHighest),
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
