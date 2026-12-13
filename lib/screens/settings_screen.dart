import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../models/changelog_item.dart';
import '../providers/settings_provider.dart';
import '../providers/show_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_theme.dart';
import '../widgets/expressive_motion.dart';
import '../widgets/expressive_shapes.dart';
import '../widgets/expressive_sheet.dart';
import '../widgets/glass_container.dart';
import '../widgets/section_header.dart';
import '../widgets/update_checker_modal.dart';
import 'appearance_screen.dart';
import 'data_backup_screen.dart';
import 'github_info_screen.dart';
import 'release_calendar_screen.dart';
import '../theme/app_text.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _appVersion = 'v0.0.0';
  String _buildNumber = '0';

  @override
  void initState() {
    super.initState();

    _loadAppInfo();
  }

  // ==========================================================
  // APP INFO
  // ==========================================================

  Future<void> _loadAppInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();

      if (!mounted) {
        return;
      }

      setState(() {
        _appVersion = 'v${info.version}';
        _buildNumber = info.buildNumber;
      });
    } catch (e) {
      debugPrint('SettingsScreen._loadAppInfo: $e');
    }
  }

  // ==========================================================
  // UPDATES & GITHUB
  // ==========================================================

  void _showUpdateCheckerModal() {
    UpdateCheckerModal.show(
      context,
      currentVersion: _appVersion,
      buildNumber: _buildNumber,
    );
  }

  void _openGithubInfoScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GithubInfoScreen()),
    );
  }

  // ==========================================================
  // CHANGELOG
  // ==========================================================

  void _showChangelogModal() {
    final changelogs = ChangelogData.changelogsFor(_appVersion);

    showExpressiveModalSheet<void>(
      context: context,
      title: "What's New",
      subtitle: 'Release history and improvements',
      maxHeightFraction: 0.84,
      body: Builder(
        builder: (sheetContext) {
          final primary = Theme.of(sheetContext).colorScheme.primary;
          return Column(
            children: List<Widget>.generate(changelogs.length, (index) {
              return _ReleaseTimelineItem(
                item: changelogs[index],
                isLatest: index == 0,
                isLast: index == changelogs.length - 1,
                primary: primary,
              );
            }),
          );
        },
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primary = colors.primary;

    final showCount = context.watch<ShowProvider>().allShows.length;

    final settings = context.watch<SettingsProvider>();

    final itemLabel = showCount == 1 ? 'title' : 'titles';

    final modeText = switch (settings.themeMode) {
      ThemeMode.dark => 'Dark',
      ThemeMode.light => 'Light',
      ThemeMode.system => 'System',
    };

    final paletteText = settings.dynamicColorEnabled
        ? 'Dynamic Color'
        : AppTheme.getPaletteName(settings.selectedPalette);

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
        children: [
          Text('Settings', style: theme.textTheme.headlineMedium),

          const SizedBox(height: 5),

          Text(
            'Customize Watcher and manage your library.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 18),

          ExpressiveEntrance(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _SettingsGradientTile(
                    icon: Icons.calendar_month_rounded,
                    label: 'Release Calendar',
                    polygon: ExpressivePolygon.sunny,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReleaseCalendarScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SettingsGradientTile(
                    icon: Icons.cloud_sync_rounded,
                    label: 'Data & Backup',
                    polygon: ExpressivePolygon.cookie7,
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DataBackupScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SettingsGradientTile(
                    icon: Icons.palette_outlined,
                    label: 'Appearance',
                    polygon: ExpressivePolygon.clover4,
                    backgroundColor: colors.tertiaryContainer,
                    foregroundColor: colors.onTertiaryContainer,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AppearanceScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ==================================================
          // WATCHER CARD
          // ==================================================
          GlassContainer(
            borderRadius: AppShapes.card,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    ExpressivePolygonBadge(
                      icon: Icons.movie_filter_rounded,
                      color: colors.onPrimaryContainer,
                      backgroundColor: colors.primaryContainer,
                      polygon: ExpressivePolygon.cookie9,
                      size: 54,
                      iconSize: 28,
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Watcher',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Personal movie & series tracker',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppShapes.row),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _AppStat(label: 'Version', value: _appVersion),
                      ),

                      _MiniDivider(color: colors.outlineVariant),

                      Expanded(
                        child: _AppStat(label: 'Build', value: _buildNumber),
                      ),

                      _MiniDivider(color: colors.outlineVariant),

                      Expanded(
                        child: _AppStat(
                          label: 'Library',
                          value: '$showCount $itemLabel',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3 Action Buttons / Pills
                Row(
                  children: [
                    // Release Notes
                    Expanded(
                      child: _WatcherQuickAction(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Release Notes',
                        accent: colors.tertiary,
                        onTap: _showChangelogModal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Update Checker
                    Expanded(
                      child: _WatcherQuickAction(
                        icon: Icons.system_update_alt_rounded,
                        label: 'Check Update',
                        accent: primary,
                        onTap: _showUpdateCheckerModal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // GitHub Info
                    Expanded(
                      child: _WatcherQuickAction(
                        icon: Icons.folder_special_rounded,
                        label: 'GitHub Info',
                        accent: colors.secondary,
                        onTap: _openGithubInfoScreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ==================================================
          // APPEARANCE (Card Restraint: clean borderless directory rows)
          // ==================================================
          const SectionHeader(
            title: 'Appearance',
            subtitle: 'Personalize how Watcher looks and feels.',
          ),

          const SizedBox(height: 8),

          _SettingsNavigationRow(
            icon: Icons.palette_outlined,
            title: 'Theme & Appearance',
            subtitle: '$modeText • $paletteText',
            iconColor: colors.onPrimaryContainer,
            iconBackground: colors.primaryContainer,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AppearanceScreen()),
              );
            },
          ),

          const SizedBox(height: 20),

          // ==================================================
          // DATA & BACKUP
          // ==================================================
          const SectionHeader(
            title: 'Data & Backup',
            subtitle: 'Protect and manage your local library.',
          ),

          const SizedBox(height: 8),

          _SettingsNavigationRow(
            icon: Icons.cloud_sync_outlined,
            title: 'Data & Backup',
            subtitle: 'Backup, restore, CSV & offline posters',
            iconColor: colors.onSecondaryContainer,
            iconBackground: colors.secondaryContainer,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DataBackupScreen()),
              );
            },
          ),

          const SizedBox(height: 30),

          // ==================================================
          // FOOTER
          // ==================================================
          Center(
            child: Column(
              children: [
                ExpressivePolygonBadge(
                  icon: Icons.movie_outlined,
                  color: colors.onPrimaryContainer,
                  backgroundColor: colors.primaryContainer,
                  polygon: ExpressivePolygon.cookie9,
                  size: 42,
                  iconSize: 20,
                ),

                const SizedBox(height: 9),

                Text('Watcher', style: theme.textTheme.titleSmall),

                const SizedBox(height: 2),

                Text(
                  '$_appVersion  •  Build $_buildNumber',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SETTINGS GRADIENT SHORTCUT TILE
// ============================================================

class _SettingsGradientTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final ExpressivePolygon polygon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  const _SettingsGradientTile({
    required this.icon,
    required this.label,
    required this.polygon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(AppShapes.featureTile);

    return MergeSemantics(
      child: ExpressivePressable(
        elevated: true,
        borderRadius: radius,
        child: Material(
          color: backgroundColor,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Stack(
              children: <Widget>[
                Positioned(
                  right: -18,
                  bottom: -18,
                  child: ExpressiveWatermark(
                    polygon: polygon,
                    color: foregroundColor,
                    alpha: 0.07,
                    size: 72,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ExpressivePolygonBadge(
                          icon: icon,
                          color: foregroundColor,
                          backgroundColor: scheme.surfaceContainerLowest,
                          polygon: polygon,
                          size: 40,
                          iconSize: 20,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          // Dense label: 11.5 keeps "Data & Backup" on one
                          // line in the three-across tile row.
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: foregroundColor,
                            fontSize: AppTextSize.caption,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SETTINGS NAVIGATION ROW
// ============================================================

class _SettingsNavigationRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback onTap;

  const _SettingsNavigationRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.iconBackground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(AppShapes.row);

    return MergeSemantics(
      child: ExpressivePressable(
        elevated: true,
        borderRadius: radius,
        child: Material(
          color: colors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: AppDepth.hairlineSide(theme.brightness),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: iconColor),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: colors.onSurfaceVariant,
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

// ============================================================
// RELEASE TIMELINE
// ============================================================

class _ReleaseTimelineItem extends StatelessWidget {
  final ChangelogItem item;
  final bool isLatest;
  final bool isLast;
  final Color primary;

  const _ReleaseTimelineItem({
    required this.item,
    required this.isLatest,
    required this.isLast,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: isLatest ? 14 : 10,
                  height: isLatest ? 14 : 10,
                  margin: EdgeInsets.only(top: isLatest ? 4 : 6),
                  decoration: BoxDecoration(
                    color: isLatest
                        ? primary
                        : colors.onSurfaceVariant.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                ),

                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: colors.outline.withValues(alpha: 0.14),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppShapes.row),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 5,
                            children: [
                              Text(
                                item.version,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: isLatest
                                          ? primary
                                          : colors.onSurface,
                                    ),
                              ),

                              if (isLatest)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.primaryContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppShapes.pill,
                                    ),
                                  ),
                                  child: Text(
                                    'LATEST',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: AppTextSize.micro,
                                          letterSpacing: 0.5,
                                          fontWeight: FontWeight.w800,
                                          color: colors.onPrimaryContainer,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        Text(
                          item.date,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),

                    if (item.newFeatures.isNotEmpty)
                      _ReleaseSection(
                        title: 'New',
                        icon: Icons.add_rounded,
                        color: AppColors.success(Theme.of(context).brightness),
                        items: item.newFeatures,
                      ),

                    if (item.improvements.isNotEmpty)
                      _ReleaseSection(
                        title: 'Improved',
                        icon: Icons.trending_up_rounded,
                        color: AppColors.info(Theme.of(context).brightness),
                        items: item.improvements,
                      ),

                    if (item.bugFixes.isNotEmpty)
                      _ReleaseSection(
                        title: 'Fixed',
                        icon: Icons.build_circle_outlined,
                        color: AppColors.warning(Theme.of(context).brightness),
                        items: item.bugFixes,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// RELEASE SECTION
// ============================================================

class _ReleaseSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  const _ReleaseSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppShapes.groupInner),
                ),
                child: Icon(icon, size: 13, color: color),
              ),

              const SizedBox(width: 7),

              Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          ...items.map((text) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 5, left: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.onSurfaceVariant.withValues(alpha: 0.65),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      text,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.38,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ============================================================
// APP STAT
// ============================================================

class _AppStat extends StatelessWidget {
  final String label;
  final String value;

  const _AppStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),

        const SizedBox(height: 2),

        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontSize: AppTextSize.micro),
        ),
      ],
    );
  }
}

// ============================================================
// MINI DIVIDER
// ============================================================

class _MiniDivider extends StatelessWidget {
  final Color color;

  const _MiniDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 27, color: color);
  }
}

// ============================================================
// WATCHER QUICK ACTION
// ============================================================

class _WatcherQuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _WatcherQuickAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppShapes.row),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppShapes.row),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
