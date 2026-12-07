import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import 'app_backdrop.dart';
import 'expressive_motion.dart';
import 'scallop_badge.dart';

Future<void> showPersonalizeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final scheme = theme.colorScheme;
      final isDark = theme.brightness == Brightness.dark;
      final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.85;

      return SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          decoration: BoxDecoration(
            color: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: scheme.outlineVariant.withValues(
                alpha: isDark ? 0.25 : 0.35,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 14, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Personalize App',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Choose your vibe, colors & backgrounds',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(sheetContext),
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              const Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, 10, 20, 24),
                  child: PersonalizePanel(),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class PersonalizePanel extends StatelessWidget {
  const PersonalizePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = scheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionLabel('Theme Mode', color: primary),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _ModePill(
                label: 'System',
                icon: Icons.auto_awesome_rounded,
                selected: settings.themeMode == ThemeMode.system,
                onTap: () => settings.setThemeMode(ThemeMode.system),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModePill(
                label: 'Light',
                icon: Icons.light_mode_outlined,
                selected: settings.themeMode == ThemeMode.light,
                onTap: () => settings.setThemeMode(ThemeMode.light),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModePill(
                label: 'Dark',
                icon: Icons.nightlight_outlined,
                selected: settings.themeMode == ThemeMode.dark,
                onTap: () => settings.setThemeMode(ThemeMode.dark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        _SectionLabel('Dynamic Color', color: primary),
        const SizedBox(height: 8),
        _PanelCard(
          child: Row(
            children: <Widget>[
              ScallopBadge(
                icon: Icons.palette_rounded,
                color: primary,
                size: 42,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Dynamic Color',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Match app colors to wallpaper',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: settings.dynamicColorEnabled,
                onChanged: settings.setDynamicColorEnabled,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _SectionLabel('Accent Palette', color: primary),
        const SizedBox(height: 4),
        Text(
          settings.dynamicColorEnabled
              ? 'Dynamic Color is active. Tap any palette or disable Dynamic Color to customize.'
              : 'Select a custom accent theme (${AppTheme.getPaletteName(settings.selectedPalette)})',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        AnimatedOpacity(
          opacity: settings.dynamicColorEnabled ? 0.56 : 1.0,
          duration: ExpressiveMotion.duration(
            context,
            const Duration(milliseconds: 200),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: AppPalette.values.map((palette) {
              final selected = settings.selectedPalette == palette;
              final seed = AppTheme.getSeedColor(palette);
              final label = AppTheme.getPaletteName(palette);
              return Tooltip(
                message: label,
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: label,
                  child: ExpressivePressable(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        if (settings.dynamicColorEnabled) {
                          await settings.setDynamicColorEnabled(false);
                        }
                        await settings.setAppPalette(palette);
                      },
                      child: AnimatedScale(
                        scale: selected ? 1.08 : 1.0,
                        duration: ExpressiveMotion.duration(
                          context,
                          const Duration(milliseconds: 220),
                        ),
                        curve: ExpressiveMotion.springCurve,
                        child: AnimatedContainer(
                          duration: ExpressiveMotion.duration(
                            context,
                            const Duration(milliseconds: 180),
                          ),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: seed,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? (isDark ? Colors.white : Colors.black87)
                                  : Colors.white.withValues(alpha: 0.45),
                              width: selected ? 2.5 : 1.5,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: seed.withValues(
                                  alpha: selected ? 0.38 : 0.16,
                                ),
                                blurRadius: selected ? 10 : 4,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 22),

        _SectionLabel('Background Style', color: primary),
        const SizedBox(height: 10),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: AppBackdrop.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final backdrop = AppBackdrop.values[index];
              final selected = settings.selectedBackdrop == backdrop;
              final previewColors = backdrop.gradientColors(theme.brightness);

              return Semantics(
                button: true,
                selected: selected,
                label: '${backdrop.label} background',
                child: ExpressivePressable(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      settings.setAppBackdrop(backdrop);
                    },
                    child: AnimatedContainer(
                      duration: ExpressiveMotion.duration(
                        context,
                        const Duration(milliseconds: 180),
                      ),
                      width: 92,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? primary
                              : scheme.outlineVariant.withValues(alpha: 0.40),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: previewColors,
                                ),
                                border: Border.all(
                                  color: scheme.outlineVariant.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: selected
                                  ? Center(
                                      child: CircleAvatar(
                                        radius: 12,
                                        backgroundColor: primary,
                                        child: const Icon(
                                          Icons.check_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            backdrop.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected ? primary : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel(this.text, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: 0.1,
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final double radius = selected ? 100 : 16;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExpressivePressable(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: AnimatedContainer(
                duration: ExpressiveMotion.duration(
                  context,
                  const Duration(milliseconds: 200),
                ),
                curve: ExpressiveMotion.standardCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: selected
                        ? scheme.primary
                        : scheme.outlineVariant.withValues(alpha: 0.35),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      icon,
                      size: 16,
                      color: selected
                          ? scheme.onSecondaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected
                              ? scheme.onSecondaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  final Widget child;

  const _PanelCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.28),
        ),
      ),
      child: child,
    );
  }
}
