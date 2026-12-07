import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'expressive_motion.dart';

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
    final dockColor = isDark
        ? scheme.surfaceContainerHigh.withValues(alpha: 0.96)
        : scheme.surfaceContainerLowest.withValues(alpha: 0.96);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dockColor,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: isDark ? 0.24 : 0.30),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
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
                        borderRadius: BorderRadius.circular(26),
                        child: AnimatedContainer(
                          duration: ExpressiveMotion.duration(
                            context,
                            const Duration(milliseconds: 240),
                          ),
                          curve: ExpressiveMotion.standardCurve,
                          constraints: const BoxConstraints(minHeight: 54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? scheme.secondaryContainer
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              AnimatedScale(
                                scale: selected ? 1.12 : 1.0,
                                duration: ExpressiveMotion.duration(
                                  context,
                                  const Duration(milliseconds: 220),
                                ),
                                curve: ExpressiveMotion.springCurve,
                                child: Icon(
                                  selected ? item.selectedIcon : item.icon,
                                  size: 22,
                                  color: selected
                                      ? scheme.onSecondaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: selected
                                        ? scheme.onSecondaryContainer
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
