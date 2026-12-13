import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/changelog_item.dart';
import '../services/app_update_service.dart';
import '../widgets/ambient_background.dart';
import '../widgets/expressive_sheet.dart';
import '../widgets/glass_container.dart';
import '../widgets/scallop_badge.dart';
import '../widgets/section_header.dart';
import '../widgets/update_checker_modal.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_colors.dart';

class GithubInfoScreen extends StatefulWidget {
  const GithubInfoScreen({super.key});

  @override
  State<GithubInfoScreen> createState() => _GithubInfoScreenState();
}

class _GithubInfoScreenState extends State<GithubInfoScreen> {
  GithubRepoStats _stats = GithubRepoStats.fallback();
  bool _isLoadingStats = true;
  String _appVersion = 'v0.0.0';
  String _buildNumber = '0';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
    _loadStats();
  }

  Future<void> _loadAppInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _appVersion = 'v${info.version}';
          _buildNumber = info.buildNumber;
        });
      }
    } catch (e) {
      debugPrint('GithubInfoScreen._loadAppInfo: $e');
    }
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    try {
      final stats = await AppUpdateService.fetchGithubStats();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoadingStats = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingStats = false);
      }
    }
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('GithubInfoScreen._launchUrl: $e');
    }
  }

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
              return _ReleaseTimelineTile(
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primary = colors.primary;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('GitHub & Developer'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Open Repository',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => _launchUrl(AppUpdateService.githubRepoUrl),
          ),
          IconButton(
            tooltip: 'Refresh Stats',
            icon: _isLoadingStats
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _isLoadingStats ? null : _loadStats,
          ),
        ],
      ),
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _loadStats,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              children: [
                // ====================================================
                // DEVELOPER CARD
                // ====================================================
                GlassContainer(
                  borderRadius: AppShapes.card,
                  padding: const EdgeInsets.all(18),
                  opacity: 0.13,
                  borderColor: primary.withValues(alpha: 0.20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Profile Image / Avatar
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.primaryContainer,
                            ),
                            padding: const EdgeInsets.all(2.5),
                            child: ClipOval(
                              child: Image.network(
                                _stats.ownerAvatarUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: colors.primaryContainer,
                                      child: Icon(
                                        Icons.person_rounded,
                                        size: 34,
                                        color: colors.onPrimaryContainer,
                                      ),
                                    ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 16),

                          // Name & Bio
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      _stats.ownerName,
                                      style: const TextStyle(
                                        fontSize: AppTextSize.subtitle,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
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
                                        'DEV',
                                        style: TextStyle(
                                          fontSize: AppTextSize.micro,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                          color: colors.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _stats.ownerBio ??
                                      'Creator & Maintainer of Watcher',
                                  style: TextStyle(
                                    fontSize: AppTextSize.small,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Profile Action Button
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _launchUrl(_stats.ownerProfileUrl),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const StadiumBorder(),
                          ),
                          icon: Icon(
                            Icons.code_rounded,
                            size: 18,
                            color: primary,
                          ),
                          label: Text(
                            'Visit Developer GitHub Profile',
                            style: TextStyle(
                              fontSize: AppTextSize.compact,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ====================================================
                // REPOSITORY OVERVIEW & STATS CARD
                // ====================================================
                GlassContainer(
                  borderRadius: AppShapes.card,
                  padding: const EdgeInsets.all(18),
                  opacity: 0.11,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: colors.onSurface.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(AppShapes.md),
                            ),
                            child: Icon(
                              Icons.folder_special_rounded,
                              size: 20,
                              color: primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppUpdateService.repoFullName,
                                  style: const TextStyle(
                                    fontSize: AppTextSize.bodyLarge,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Public Open Source Repository',
                                  style: TextStyle(
                                    fontSize: AppTextSize.caption,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Text(
                        _stats.description,
                        style: TextStyle(
                          fontSize: AppTextSize.compact,
                          height: 1.42,
                          color: colors.onSurface.withValues(alpha: 0.9),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Live Stats Grid
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(AppShapes.row),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _RepoStatItem(
                                icon: Icons.star_rounded,
                                iconColor: AppColors.tagGold,
                                value: '${_stats.stars}',
                                label: 'Stars',
                              ),
                            ),
                            _DividerDot(
                              color: colors.outline.withValues(alpha: 0.15),
                            ),
                            Expanded(
                              child: _RepoStatItem(
                                icon: Icons.fork_right_rounded,
                                iconColor: AppColors.tagBlue,
                                value: '${_stats.forks}',
                                label: 'Forks',
                              ),
                            ),
                            _DividerDot(
                              color: colors.outline.withValues(alpha: 0.15),
                            ),
                            Expanded(
                              child: _RepoStatItem(
                                icon: Icons.bug_report_rounded,
                                iconColor: AppColors.tagRed,
                                value: '${_stats.openIssues}',
                                label: 'Issues',
                              ),
                            ),
                            _DividerDot(
                              color: colors.outline.withValues(alpha: 0.15),
                            ),
                            Expanded(
                              child: _RepoStatItem(
                                icon: Icons.verified_outlined,
                                iconColor: AppColors.tagGreen,
                                value: _stats.license ?? 'MIT',
                                label: 'License',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ====================================================
                // QUICK ACTIONS SECTION
                // ====================================================
                const SectionHeader(
                  title: 'Quick Actions',
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.open_in_browser_rounded,
                        title: 'Repository',
                        subtitle: 'View source code',
                        accent: AppColors.tagIndigoBright,
                        onTap: () => _launchUrl(AppUpdateService.githubRepoUrl),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.star_border_rounded,
                        title: 'Star Project',
                        subtitle: 'Support on GitHub',
                        accent: AppColors.tagGold,
                        onTap: () => _launchUrl(AppUpdateService.githubRepoUrl),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.download_for_offline_outlined,
                        title: 'Releases & APK',
                        subtitle: 'All version downloads',
                        accent: AppColors.tagTeal,
                        onTap: () =>
                            _launchUrl(AppUpdateService.githubReleasesUrl),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.feedback_outlined,
                        title: 'Report Issue',
                        subtitle: 'Suggest feature / bug',
                        accent: AppColors.tagDeepOrange,
                        onTap: () =>
                            _launchUrl(AppUpdateService.githubNewIssueUrl),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.system_update_alt_rounded,
                        title: 'Update Checker',
                        subtitle: 'Check latest release',
                        accent: primary,
                        onTap: () {
                          UpdateCheckerModal.show(
                            context,
                            currentVersion: _appVersion,
                            buildNumber: _buildNumber,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.auto_awesome_rounded,
                        title: 'Release Notes',
                        subtitle: 'What\'s new history',
                        accent: AppColors.tagPurple,
                        onTap: _showChangelogModal,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // ====================================================
                // TECH STACK & ARCHITECTURE
                // ====================================================
                const SectionHeader(
                  title: 'Tech Stack & Architecture',
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 10),

                GlassContainer(
                  borderRadius: AppShapes.card,
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _TechBadge(label: 'Flutter', icon: Icons.flutter_dash),
                      _TechBadge(label: 'Dart', icon: Icons.code_rounded),
                      _TechBadge(
                        label: 'Material 3',
                        icon: Icons.palette_outlined,
                      ),
                      _TechBadge(label: 'TMDB API', icon: Icons.movie_outlined),
                      _TechBadge(label: 'OMDb API', icon: Icons.search_rounded),
                      _TechBadge(
                        label: 'SQLite Storage',
                        icon: Icons.storage_rounded,
                      ),
                      _TechBadge(
                        label: 'Google Drive Sync',
                        icon: Icons.cloud_sync_outlined,
                      ),
                      _TechBadge(
                        label: 'M3 Expressive UI',
                        icon: Icons.auto_awesome_rounded,
                      ),
                      _TechBadge(
                        label: 'GitHub Actions CI',
                        icon: Icons.rocket_launch_rounded,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ====================================================
                // OPEN SOURCE NOTE
                // ====================================================
                GlassContainer(
                  borderRadius: AppShapes.row,
                  padding: const EdgeInsets.all(16),
                  opacity: 0.06,
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.tagGreen.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: AppColors.tagGreen,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Watcher is an open-source, ad-free project. Contributions, feature requests, and feedback are always welcome!',
                          style: TextStyle(
                            fontSize: AppTextSize.small,
                            height: 1.4,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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

class _RepoStatItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _RepoStatItem({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: AppTextSize.compact,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: AppTextSize.micro,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DividerDot extends StatelessWidget {
  final Color color;

  const _DividerDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 24, color: color);
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: AppShapes.featureTile,
      opacity: 0.08,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(icon: icon, color: accent, size: 38, iconSize: 18),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: AppTextSize.compact,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppTextSize.caption,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TechBadge extends StatelessWidget {
  final String label;
  final IconData icon;

  const _TechBadge({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppShapes.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTextSize.caption,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReleaseTimelineTile extends StatelessWidget {
  final ChangelogItem item;
  final bool isLatest;
  final bool isLast;
  final Color primary;

  const _ReleaseTimelineTile({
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
                      color: colors.outlineVariant,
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
                                style: TextStyle(
                                  fontSize: AppTextSize.bodyLarge,
                                  fontWeight: FontWeight.w800,
                                  color: isLatest ? primary : colors.onSurface,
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
                                    style: TextStyle(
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
                          style: TextStyle(
                            fontSize: AppTextSize.caption,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (item.newFeatures.isNotEmpty)
                      _ReleaseNotesSection(
                        title: 'New',
                        icon: Icons.add_rounded,
                        color: AppColors.success(Theme.of(context).brightness),
                        items: item.newFeatures,
                      ),
                    if (item.improvements.isNotEmpty)
                      _ReleaseNotesSection(
                        title: 'Improved',
                        icon: Icons.trending_up_rounded,
                        color: AppColors.info(Theme.of(context).brightness),
                        items: item.improvements,
                      ),
                    if (item.bugFixes.isNotEmpty)
                      _ReleaseNotesSection(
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

class _ReleaseNotesSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  const _ReleaseNotesSection({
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
                style: TextStyle(
                  fontSize: AppTextSize.caption,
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
                      style: TextStyle(
                        fontSize: AppTextSize.small,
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
