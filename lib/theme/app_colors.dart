import 'package:flutter/material.dart';

/// The six tonal surface steps (plus the hairline/outline tone) every screen
/// styles from. `page` maps to `ColorScheme.surface`, `card` to
/// `surfaceContainerLowest`, and the remaining steps to the matching
/// `surfaceContainer*` roles.
@immutable
class AppSurfaceLadder {
  final Color page;
  final Color card;
  final Color low;
  final Color container;
  final Color high;
  final Color highest;
  final Color outlineVariant;

  const AppSurfaceLadder({
    required this.page,
    required this.card,
    required this.low,
    required this.container,
    required this.high,
    required this.highest,
    required this.outlineVariant,
  });

  ColorScheme applyTo(ColorScheme scheme) {
    return scheme.copyWith(
      surface: page,
      surfaceContainerLowest: card,
      surfaceContainerLow: low,
      surfaceContainer: container,
      surfaceContainerHigh: high,
      surfaceContainerHighest: highest,
      outlineVariant: outlineVariant,
    );
  }
}

/// Colour tokens. Screens read surfaces from the [ColorScheme] and semantic
/// colours from here; they never hard-code hex values.
abstract final class AppColors {
  /// Ink used for shadows, hairlines and dark text on light fills.
  static const Color ink = Color(0xFF0F172A);

  /// Decorative rating star (a graphic, not text).
  static const Color ratingStar = Color(0xFFFFC400);

  static const Color _lightPageBase = Color(0xFFF0F2F6);
  static const Color _darkPageBase = Color(0xFF171A21);
  static const Color _darkCardBase = Color(0xFF323846);

  static Color _tint(Color primary, Color base, double alpha) {
    if (alpha <= 0) return base;
    return Color.alphaBlend(primary.withValues(alpha: alpha), base);
  }

  /// Light: soft tinted grey page with WHITE cards.
  /// Dark: #171A21 page with tinted #323846 cards.
  /// OLED: pure black page with #141824 cards.
  static AppSurfaceLadder surfaceLadder(
    Color primary,
    Brightness brightness, {
    bool oled = false,
  }) {
    if (brightness == Brightness.light) {
      return AppSurfaceLadder(
        page: _tint(primary, _lightPageBase, 0.05),
        card: const Color(0xFFFFFFFF),
        low: _tint(primary, const Color(0xFFF7F8FB), 0.03),
        container: _tint(primary, const Color(0xFFE8ECF3), 0.06),
        high: _tint(primary, const Color(0xFFE1E6EE), 0.08),
        highest: _tint(primary, const Color(0xFFD8DEEA), 0.10),
        outlineVariant: _tint(primary, const Color(0xFFC8CFD9), 0.10),
      );
    }
    if (oled) {
      return const AppSurfaceLadder(
        page: Color(0xFF000000),
        card: Color(0xFF141824),
        low: Color(0xFF0D1017),
        container: Color(0xFF181D2A),
        high: Color(0xFF1F2636),
        highest: Color(0xFF2A3348),
        outlineVariant: Color(0xFF364058),
      );
    }
    return AppSurfaceLadder(
      page: _tint(primary, _darkPageBase, 0.03),
      card: _tint(primary, _darkCardBase, 0.05),
      low: _tint(primary, const Color(0xFF232833), 0.04),
      container: _tint(primary, const Color(0xFF2B313E), 0.05),
      high: _tint(primary, const Color(0xFF3A4252), 0.07),
      highest: _tint(primary, const Color(0xFF465064), 0.09),
      outlineVariant: _tint(primary, const Color(0xFF566178), 0.10),
    );
  }

  /// Semantic colours. Each passes WCAG AA (4.5:1) on both the page and the
  /// card surface in light, dark and OLED.
  static Color success(Brightness brightness) => brightness == Brightness.light
      ? const Color(0xFF047857)
      : const Color(0xFF34D399);

  static Color warning(Brightness brightness) => brightness == Brightness.light
      ? const Color(0xFF92400E)
      : const Color(0xFFFBBF24);

  static Color danger(Brightness brightness) => brightness == Brightness.light
      ? const Color(0xFFB91C1C)
      : const Color(0xFFFCA5A5);

  static Color info(Brightness brightness) => brightness == Brightness.light
      ? const Color(0xFF1D4ED8)
      : const Color(0xFF93C5FD);

  // ---------------------------------------------------------------------
  // Neutrals for content drawn over images, scrims and the OLED page.
  // ---------------------------------------------------------------------
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color white70 = Color(0xB3FFFFFF);
  static const Color white24 = Color(0x3DFFFFFF);

  // ---------------------------------------------------------------------
  // Identity accents. These label a category (a badge, a stat, a calendar
  // source); they are graphics, not status text, and keep one value in
  // every theme.
  // ---------------------------------------------------------------------
  static const Color brandBlue = Color(0xFF1A56DB);
  static const Color accentYellow = Color(0xFFEAB308);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentAmberDeep = Color(0xFFD97706);
  static const Color accentOrange = Color(0xFFF97316);
  static const Color accentRed = Color(0xFFEF4444);
  static const Color accentPink = Color(0xFFEC4899);
  static const Color accentMagenta = Color(0xFFFF007A);
  static const Color accentPurple = Color(0xFFA855F7);
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentIndigo = Color(0xFF6366F1);
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentSky = Color(0xFF0284C7);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentTeal = Color(0xFF14B8A6);
  static const Color accentDeepTeal = Color(0xFF0D9488);
  static const Color accentEmerald = Color(0xFF10B981);

  /// Tag accents for info tiles (show details, GitHub info).
  static const Color tagIndigo = Color(0xFF3F51B5);
  static const Color tagIndigoBright = Color(0xFF536DFE);
  static const Color tagBlue = Color(0xFF448AFF);
  static const Color tagTeal = Color(0xFF009688);
  static const Color tagGreen = Color(0xFF4CAF50);
  static const Color tagGold = Color(0xFFFFC107);
  static const Color tagAmber = Color(0xFFFF8F00);
  static const Color tagOrange = Color(0xFFFF9800);
  static const Color tagDeepOrange = Color(0xFFFF6E40);
  static const Color tagRed = Color(0xFFFF5252);
  static const Color tagPink = Color(0xFFFF4081);
  static const Color tagPurple = Color(0xFFE040FB);
  static const Color tagDeepPurple = Color(0xFF673AB7);
  static const Color tagNeutral = Color(0xFF9E9E9E);

  /// Release-calendar source and format colours.
  static const Color calendarLibrary = Color(0xFF2499E8);
  static const Color calendarDiscover = Color(0xFFA824B7);
  static const Color calendarAll = Color(0xFF6E54A5);
  static const Color calendarSeries = Color(0xFF269CDE);
  static const Color calendarMovie = Color(0xFF9C28B4);

  /// Discover: the "trending" filter and the movie / series media tints.
  static Color discoverTrending(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFB923C)
      : const Color(0xFFC2410C);

  static Color mediaMovie(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFB923C)
      : const Color(0xFF9A3412);

  static Color mediaSeries(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFC4B5FD)
      : const Color(0xFF5B21B6);

  /// Watch-status colours (text and icons on status pills).
  static Color status(String status, Brightness brightness) {
    if (brightness == Brightness.dark) {
      switch (status) {
        case 'Watching':
          return const Color(0xFFA5D8FF);
        case 'Completed':
          return const Color(0xFF74F0C3);
        case 'On Hold':
          return const Color(0xFFFDE073);
        case 'Dropped':
          return const Color(0xFFFFB4B4);
        case 'Plan to Watch':
          return const Color(0xFFE4C6FF);
        default:
          return const Color(0xFFD1DAFF);
      }
    }
    switch (status) {
      case 'Watching':
        return const Color(0xFF0C4A6E);
      case 'Completed':
        return const Color(0xFF064E3B);
      case 'On Hold':
        return const Color(0xFF78350F);
      case 'Dropped':
        return const Color(0xFF7F1D1D);
      case 'Plan to Watch':
        return const Color(0xFF581C87);
      default:
        return const Color(0xFF312E81);
    }
  }

  /// WCAG contrast ratio between two opaque colours (1.0 – 21.0).
  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Text/icon colour for content placed on [fill], chosen by contrast ratio
  /// rather than by a brightness guess.
  static Color onColor(Color fill) {
    const light = Color(0xFFFFFFFF);
    return contrastRatio(fill, light) >= contrastRatio(fill, ink) ? light : ink;
  }
}
