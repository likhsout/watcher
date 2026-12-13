import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class StatusStyle {
  static const statuses = <String>[
    'Watching',
    'Completed',
    'On Hold',
    'Dropped',
    'Plan to Watch',
  ];

  static Color color(
    String status, [
    Brightness brightness = Brightness.light,
  ]) {
    return AppColors.status(status, brightness);
  }

  static Color pillBackground(
    String status,
    ColorScheme scheme,
    Brightness brightness,
  ) {
    final fg = color(status, brightness);
    final isDark = brightness == Brightness.dark;
    return Color.alphaBlend(
      fg.withValues(alpha: isDark ? 0.14 : 0.12),
      isDark ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
    );
  }

  static IconData icon(String status) {
    switch (status) {
      case 'Watching':
        return Icons.play_arrow_rounded;
      case 'Completed':
        return Icons.check_rounded;
      case 'On Hold':
        return Icons.pause_rounded;
      case 'Dropped':
        return Icons.close_rounded;
      case 'Plan to Watch':
        return Icons.bookmark_rounded;
      default:
        return Icons.apps_rounded;
    }
  }
}
