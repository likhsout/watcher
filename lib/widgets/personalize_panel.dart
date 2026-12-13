import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import 'app_backdrop.dart';
import 'expressive_motion.dart';
import 'expressive_shapes.dart';
import 'expressive_sheet.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_motion.dart';
import '../theme/app_colors.dart';

Future<void> showPersonalizeSheet(BuildContext context) {
  return showExpressiveModalSheet<void>(
    context: context,
    title: 'Personalize App',
    subtitle: 'Choose your vibe, colors & backgrounds',
    body: const PersonalizePanel(),
    maxHeightFraction: 0.84,
  );
}

class PersonalizePanel extends StatelessWidget {
  const PersonalizePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final primary = scheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionLabel('THEME MODE', color: primary),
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

        _SectionLabel('DYNAMIC COLOR', color: primary),
        const SizedBox(height: 8),
        _PanelCard(
          child: Row(
            children: <Widget>[
              ExpressivePolygonBadge(
                icon: Icons.palette_rounded,
                color: scheme.onPrimaryContainer,
                backgroundColor: scheme.primaryContainer,
                polygon: ExpressivePolygon.cookie9,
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
                        fontSize: AppTextSize.body,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Match app colors to wallpaper',
                      style: TextStyle(
                        fontSize: AppTextSize.small,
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

        _SectionLabel('ACCENT PALETTE', color: primary),
        const SizedBox(height: 4),
        Text(
          settings.dynamicColorEnabled
              ? 'Dynamic Color is active. Tap any palette or disable Dynamic Color to customize.'
              : 'Selected: ${AppTheme.getPaletteName(settings.selectedPalette)}',
          style: TextStyle(
            fontSize: AppTextSize.small,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        AnimatedOpacity(
          opacity: settings.dynamicColorEnabled ? 0.56 : 1.0,
          duration: ExpressiveMotion.duration(context, AppMotion.fast),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: AppPalette.values
                .map((palette) {
                  final selected =
                      !settings.dynamicColorEnabled &&
                      settings.selectedPalette == palette;
                  final seed = AppTheme.getSeedColor(palette);
                  final label = AppTheme.getPaletteName(palette);
                  final checkColor =
                      ThemeData.estimateBrightnessForColor(seed) ==
                          Brightness.light
                      ? AppColors.black
                      : AppColors.white;
                  return Tooltip(
                    message: label,
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: label,
                      child: ExpressivePressable(
                        child: InkWell(
                          customBorder: const CircleBorder(),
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
                              AppMotion.fast,
                            ),
                            curve: ExpressiveMotion.standardCurve,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: seed,
                                shape: BoxShape.circle,
                              ),
                              child: selected
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: checkColor,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 22),

        _SectionLabel('BACKGROUND STYLE', color: primary),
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
              final isOled =
                  theme.extension<AppBackdropTheme>()?.isOled ?? false;
              final previewColors = backdrop == AppBackdrop.plain
                  ? <Color>[
                      isOled ? AppColors.black : scheme.surfaceContainer,
                      isOled ? AppColors.black : scheme.surfaceContainerHigh,
                    ]
                  : backdrop.gradientColors(theme.brightness, isOled: isOled);

              return Semantics(
                button: true,
                selected: selected,
                label: '${backdrop.label} background',
                child: ExpressivePressable(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppShapes.row),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      settings.setAppBackdrop(backdrop);
                    },
                    child: AnimatedContainer(
                      duration: ExpressiveMotion.duration(
                        context,
                        AppMotion.fast,
                      ),
                      width: 92,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppShapes.row),
                      ),
                      child: Column(
                        children: <Widget>[
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  AppShapes.lg,
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: previewColors,
                                ),
                              ),
                              child: selected
                                  ? Center(
                                      child: CircleAvatar(
                                        radius: 12,
                                        backgroundColor: primary,
                                        child: Icon(
                                          Icons.check_rounded,
                                          size: 15,
                                          color: scheme.onPrimary,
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
                              fontSize: AppTextSize.caption,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: color,
        ),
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

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExpressivePressable(
        child: Material(
          color: Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: ExpressiveMotion.duration(context, AppMotion.fast),
              curve: ExpressiveMotion.standardCurve,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
              decoration: ShapeDecoration(
                color: selected
                    ? scheme.secondaryContainer
                    : scheme.surfaceContainerHighest,
                shape: const StadiumBorder(),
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
                        fontSize: AppTextSize.small,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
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
  }
}

class _PanelCard extends StatelessWidget {
  final Widget child;

  const _PanelCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.card),
      ),
      child: child,
    );
  }
}
