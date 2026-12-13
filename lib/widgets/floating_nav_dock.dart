import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_motion.dart';
import '../theme/app_shapes.dart';
import 'expressive_motion.dart';
import '../theme/app_text.dart';

class FloatingNavDockItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const FloatingNavDockItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class FloatingNavDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<FloatingNavDockItem> items;

  const FloatingNavDock({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = Color.alphaBlend(
      scheme.primary.withValues(alpha: isDark ? 0.16 : 0.14),
      scheme.surfaceContainerHighest,
    );
    final activeFg = Color.lerp(
      scheme.primary,
      scheme.onSurface,
      isDark ? 0.58 : 0.35,
    )!;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppShapes.dock),
            border: Border.fromBorderSide(
              AppDepth.hairlineSide(theme.brightness),
            ),
            boxShadow: AppDepth.floating(theme.brightness),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: List<Widget>.generate(items.length, (index) {
                final item = items[index];
                final selected = index == selectedIndex;

                return Expanded(
                  child: Semantics(
                    selected: selected,
                    button: true,
                    label: item.label,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelected(index);
                        },
                        borderRadius: BorderRadius.circular(AppShapes.dockItem),
                        child: AnimatedContainer(
                          duration: ExpressiveMotion.duration(
                            context,
                            AppMotion.fast,
                          ),
                          curve: ExpressiveMotion.standardCurve,
                          constraints: const BoxConstraints(minHeight: 54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? activeBg : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppShapes.dockItem,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              AnimatedScale(
                                scale: selected ? 1.08 : 1.0,
                                duration: ExpressiveMotion.duration(
                                  context,
                                  AppMotion.fast,
                                ),
                                curve: ExpressiveMotion.standardCurve,
                                child: Icon(
                                  selected ? item.selectedIcon : item.icon,
                                  size: 22,
                                  color: selected
                                      ? activeFg
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: AppTextSize.caption,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? activeFg
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
