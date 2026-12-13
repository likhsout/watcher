import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Corner-radius tokens.
abstract final class AppShapes {
  static const double groupOuter = 24;
  static const double groupInner = 6;
  static const double groupGap = 4;
  static const double row = 20;
  static const double featureTile = 22;
  static const double hero = 24;
  static const double chartCard = 28;
  static const double sheetTop = 36;
  static const double dialog = 28;
  static const double fab = 16;
  static const double card = 24;
  static const double menu = 20;
  static const double input = 18;
  static const double snackBar = 16;
  static const double banner = 16;
  static const double tooltip = 12;
  static const double pill = 100;

  /// Generic small steps for thumbnails, inner chips and icon wells.
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;

  /// Floating nav dock and the selected item inside it.
  static const double dock = 32;
  static const double dockItem = 26;

  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(sheetTop),
  );

  /// Corners for item [index] of a grouped list with [count] items: 24dp on
  /// the outer edges of the group, 6dp between neighbours. Separate the items
  /// with [groupGap].
  static BorderRadius grouped(int index, int count) {
    const outer = Radius.circular(groupOuter);
    const inner = Radius.circular(groupInner);
    final isFirst = index <= 0;
    final isLast = index >= count - 1;
    return BorderRadius.vertical(
      top: isFirst ? outer : inner,
      bottom: isLast ? outer : inner,
    );
  }
}

/// Depth tokens. Use these with a `DecoratedBox` + shaped border; never use
/// Material `elevation` on rounded tiles (it draws a hard ring).
abstract final class AppDepth {
  /// Cards inside bottom sheets and dialogs stay flat.
  static const List<BoxShadow> flat = <BoxShadow>[];

  /// Content cards: two-layer soft shadow in light, one deep layer in dark.
  static List<BoxShadow> card(Brightness brightness) {
    if (brightness == Brightness.light) {
      return <BoxShadow>[
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.05),
          offset: const Offset(0, 1),
          blurRadius: 2,
        ),
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.10),
          offset: const Offset(0, 8),
          blurRadius: 20,
          spreadRadius: -6,
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.32),
        offset: const Offset(0, 6),
        blurRadius: 14,
        spreadRadius: -4,
      ),
    ];
  }

  /// Hero cards: a glow tinted with the card's own colour.
  static List<BoxShadow> hero(Color color, Brightness brightness) {
    return <BoxShadow>[
      BoxShadow(
        color: color.withValues(
          alpha: brightness == Brightness.light ? 0.28 : 0.36,
        ),
        offset: const Offset(0, 10),
        blurRadius: 28,
        spreadRadius: -8,
      ),
    ];
  }

  /// Floating nav dock / FAB: a stronger shadow than content cards.
  static List<BoxShadow> floating(Brightness brightness) {
    if (brightness == Brightness.light) {
      return <BoxShadow>[
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.08),
          offset: const Offset(0, 2),
          blurRadius: 6,
        ),
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.18),
          offset: const Offset(0, 14),
          blurRadius: 32,
          spreadRadius: -8,
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.50),
        offset: const Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -6,
      ),
    ];
  }

  /// Hairline edge colour: 5% ink in light, 7% white in dark.
  static Color hairline(Brightness brightness) {
    return brightness == Brightness.light
        ? AppColors.ink.withValues(alpha: 0.05)
        : Colors.white.withValues(alpha: 0.07);
  }

  /// Fill + hairline edge + card shadow for a content card. Pass
  /// `elevated: false` (or build under an [AppDepthScope.flat]) for a flat
  /// card.
  static BoxDecoration cardDecoration({
    required Color color,
    required BorderRadiusGeometry borderRadius,
    required Brightness brightness,
    bool elevated = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: borderRadius,
      border: elevated ? Border.fromBorderSide(hairlineSide(brightness)) : null,
      boxShadow: elevated ? card(brightness) : flat,
    );
  }

  static BorderSide hairlineSide(Brightness brightness) {
    return BorderSide(color: hairline(brightness), width: 1);
  }
}

/// Marks a subtree (bottom sheets, dialogs) whose cards must stay flat.
/// Depth-aware widgets check [AppDepthScope.isFlat] before drawing a shadow.
class AppDepthScope extends InheritedWidget {
  final bool flat;

  const AppDepthScope.flat({super.key, required super.child}) : flat = true;

  static bool isFlat(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppDepthScope>()?.flat ??
        false;
  }

  @override
  bool updateShouldNotify(AppDepthScope oldWidget) => flat != oldWidget.flat;
}
