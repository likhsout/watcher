/// Type-size scale. Screens pick a step from here instead of writing a raw
/// number; weights, tracking and tabular figures come from the TextTheme in
/// app_theme.dart.
///
/// 1px steps up to 14 (dense chips, badges and metadata), 2px steps above.
abstract final class AppTextSize {
  /// Badges and the densest metadata. Nothing in the app goes smaller.
  static const double micro = 10;
  static const double caption = 11;
  static const double small = 12;
  static const double compact = 13;
  static const double body = 14;
  static const double bodyLarge = 16;
  static const double subtitle = 18;
  static const double title = 20;
  static const double titleLarge = 22;
  static const double headline = 24;
  static const double headlineLarge = 28;
  static const double display = 32;
  static const double displayLarge = 36;

  static const List<double> scale = <double>[
    micro,
    caption,
    small,
    compact,
    body,
    bodyLarge,
    subtitle,
    title,
    titleLarge,
    headline,
    headlineLarge,
    display,
    displayLarge,
  ];
}
