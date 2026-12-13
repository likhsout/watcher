import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/show_provider.dart';
import '../utils/status_style.dart';
import '../widgets/ambient_background.dart';
import '../widgets/expressive_motion.dart';
import '../widgets/expressive_progress.dart';
import '../widgets/expressive_shapes.dart';
import '../widgets/glass_container.dart';
import '../widgets/section_header.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_motion.dart';
import '../theme/app_colors.dart';

class _BadgeInfo {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool isUnlocked;
  final int currentProgress;
  final int targetProgress;

  const _BadgeInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.isUnlocked,
    required this.currentProgress,
    required this.targetProgress,
  });

  double get progressRatio =>
      (currentProgress / targetProgress).clamp(0.0, 1.0);
}

class StatsScreen extends StatelessWidget {
  final ValueChanged<String> onCategoryTap;

  const StatsScreen({super.key, required this.onCategoryTap});

  List<_BadgeInfo> _computeBadges({
    required int totalCount,
    required int completedCount,
    required int completedMovies,
    required int completedSeries,
    required int totalEpisodesWatched,
    required int totalHours,
    required int taggedShowsCount,
  }) {
    return [
      _BadgeInfo(
        id: 'first_spark',
        title: 'First Spark',
        description: 'Track your very first title in Watcher',
        icon: Icons.auto_awesome_rounded,
        color: AppColors.accentYellow,
        isUnlocked: totalCount >= 1,
        currentProgress: totalCount,
        targetProgress: 1,
      ),
      _BadgeInfo(
        id: 'movie_novice',
        title: 'Movie Novice',
        description: 'Finish watching 1 movie',
        icon: Icons.movie_outlined,
        color: AppColors.accentBlue,
        isUnlocked: completedMovies >= 1,
        currentProgress: completedMovies,
        targetProgress: 1,
      ),
      _BadgeInfo(
        id: 'couch_potato',
        title: 'Couch Potato',
        description: 'Watch at least 10 TV episodes',
        icon: Icons.chair_rounded,
        color: AppColors.accentEmerald,
        isUnlocked: totalEpisodesWatched >= 10,
        currentProgress: totalEpisodesWatched,
        targetProgress: 10,
      ),
      _BadgeInfo(
        id: 'binge_initiate',
        title: 'Binge Initiate',
        description: 'Watch 50 TV episodes',
        icon: Icons.play_arrow_rounded,
        color: AppColors.accentViolet,
        isUnlocked: totalEpisodesWatched >= 50,
        currentProgress: totalEpisodesWatched,
        targetProgress: 50,
      ),
      _BadgeInfo(
        id: 'century_club',
        title: 'Century Club',
        description: 'Watch 100 TV episodes',
        icon: Icons.workspace_premium_rounded,
        color: AppColors.accentPink,
        isUnlocked: totalEpisodesWatched >= 100,
        currentProgress: totalEpisodesWatched,
        targetProgress: 100,
      ),
      _BadgeInfo(
        id: 'series_finisher',
        title: 'Series Finisher',
        description: 'Complete 3 full TV series',
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.accentCyan,
        isUnlocked: completedSeries >= 3,
        currentProgress: completedSeries,
        targetProgress: 3,
      ),
      _BadgeInfo(
        id: 'cinema_buff',
        title: 'Cinema Buff',
        description: 'Complete 10 feature movies',
        icon: Icons.local_movies_rounded,
        color: AppColors.accentOrange,
        isUnlocked: completedMovies >= 10,
        currentProgress: completedMovies,
        targetProgress: 10,
      ),
      _BadgeInfo(
        id: 'marathon_master',
        title: 'Marathon Master',
        description: 'Log 50+ hours of watch time',
        icon: Icons.timer_rounded,
        color: AppColors.accentIndigo,
        isUnlocked: totalHours >= 50,
        currentProgress: totalHours,
        targetProgress: 50,
      ),
      _BadgeInfo(
        id: 'grand_cinephile',
        title: 'Grand Cinephile',
        description: 'Complete 25 total titles',
        icon: Icons.military_tech_rounded,
        color: AppColors.accentTeal,
        isUnlocked: completedCount >= 25,
        currentProgress: completedCount,
        targetProgress: 25,
      ),
      _BadgeInfo(
        id: 'tag_organizer',
        title: 'List Organizer',
        description: 'Organize 3+ shows with custom tags',
        icon: Icons.label_important_rounded,
        color: AppColors.accentPurple,
        isUnlocked: taggedShowsCount >= 3,
        currentProgress: taggedShowsCount,
        targetProgress: 3,
      ),
      _BadgeInfo(
        id: 'vault_keeper',
        title: 'Vault Keeper',
        description: 'Keep 50 titles in your watchlist',
        icon: Icons.all_inbox_rounded,
        color: AppColors.accentSky,
        isUnlocked: totalCount >= 50,
        currentProgress: totalCount,
        targetProgress: 50,
      ),
      _BadgeInfo(
        id: 'legendary_watcher',
        title: 'Legendary Watcher',
        description: 'Watch 500 episodes or 50 completed titles',
        icon: Icons.diamond_rounded,
        color: AppColors.accentMagenta,
        isUnlocked: totalEpisodesWatched >= 500 || completedCount >= 50,
        currentProgress: totalEpisodesWatched >= 500
            ? totalEpisodesWatched
            : completedCount,
        targetProgress: totalEpisodesWatched >= 500 ? 500 : 50,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowProvider>();
    final allShows = provider.allShows;
    final primary = Theme.of(context).colorScheme.primary;

    final totalCount = allShows.length;
    final seriesCount = allShows.where((s) => s.isSeries).length;
    final movieCount = allShows.where((s) => !s.isSeries).length;

    int totalEpisodesWatched = 0;
    int totalMinutesWatched = 0;
    int completedMovies = 0;
    int completedSeries = 0;
    int taggedShowsCount = 0;

    for (final show in allShows) {
      if (show.customTags.isNotEmpty) {
        taggedShowsCount++;
      }

      if (show.isSeries) {
        totalEpisodesWatched += show.currentEpisode;
        totalMinutesWatched += (show.currentEpisode * 45);
        if (show.status == 'Completed') {
          completedSeries++;
        }
      } else {
        if (show.status == 'Completed') {
          completedMovies++;
          totalMinutesWatched += (show.runtimeMinutes > 0
              ? show.runtimeMinutes
              : 120);
        }
      }
    }

    final totalHours = (totalMinutesWatched / 60).round();
    final totalHoursWatched = (totalMinutesWatched / 60).toStringAsFixed(1);

    final completedCount = allShows
        .where((s) => s.status == 'Completed')
        .length;
    final watchingCount = allShows.where((s) => s.status == 'Watching').length;
    final planCount = allShows.where((s) => s.status == 'Plan to Watch').length;

    final badges = _computeBadges(
      totalCount: totalCount,
      completedCount: completedCount,
      completedMovies: completedMovies,
      completedSeries: completedSeries,
      totalEpisodesWatched: totalEpisodesWatched,
      totalHours: totalHours,
      taggedShowsCount: taggedShowsCount,
    );

    final unlockedBadges = badges.where((b) => b.isUnlocked).toList();
    final topBadge = unlockedBadges.isNotEmpty
        ? unlockedBadges.last
        : badges.first;

    return AmbientBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: <Widget>[
            Text(
              'Statistics',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),

            // CURRENT ACHIEVEMENT HERO CARD
            ExpressiveEntrance(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppShapes.card),
                child: Container(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Stack(
                    children: <Widget>[
                      Positioned(
                        right: -22,
                        bottom: -22,
                        child: ExpressiveWatermark(
                          polygon: ExpressivePolygon.sunny,
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                          alpha: 0.07,
                          size: 108,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: <Widget>[
                            ExpressivePolygonBadge(
                              icon: topBadge.icon,
                              color: topBadge.color,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerLowest,
                              polygon: ExpressivePolygon.sunny,
                              size: 48,
                              iconSize: 24,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Text(
                                        'RANK STATUS',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              fontSize: AppTextSize.micro,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onPrimaryContainer,
                                            ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerLowest,
                                          borderRadius: BorderRadius.circular(
                                            AppShapes.pill,
                                          ),
                                        ),
                                        child: Text(
                                          '${unlockedBadges.length}/${badges.length} Unlocked',
                                          style: TextStyle(
                                            fontSize: AppTextSize.micro,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    topBadge.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: AppTextSize.bodyLarge,
                                      fontWeight: FontWeight.w800,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            HeroMetricText(
                              value: totalCount > 0
                                  ? ((completedCount / totalCount) * 100)
                                        .toStringAsFixed(0)
                                  : '0',
                              suffix: '%',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer,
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
            const SizedBox(height: 14),

            // KEY METRICS (Bento cluster with groupedCornerShape + 4dp gap)
            ExpressiveEntrance(
              offsetY: 14,
              duration: AppMotion.medium,
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _MetricCard(
                          title: 'Total Tracked',
                          value: '$totalCount',
                          icon: Icons.video_library_rounded,
                          color: primary,
                          polygon: ExpressivePolygon.cookie7,
                          borderRadius: groupedCornerShape(0, 3),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _MetricCard(
                          title: 'EPs Watched',
                          value: '$totalEpisodesWatched',
                          icon: Icons.play_circle_fill_rounded,
                          color: AppColors.accentEmerald,
                          polygon: ExpressivePolygon.cookie9,
                          borderRadius: groupedCornerShape(0, 3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _MetricCard(
                          title: 'TV Series',
                          value: '$seriesCount',
                          icon: Icons.tv_rounded,
                          color: AppColors.brandBlue,
                          polygon: ExpressivePolygon.clover4,
                          borderRadius: groupedCornerShape(1, 3),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _MetricCard(
                          title: 'Movies',
                          value: '$movieCount',
                          icon: Icons.movie_rounded,
                          color: AppColors.accentAmber,
                          polygon: ExpressivePolygon.sunny,
                          borderRadius: groupedCornerShape(1, 3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _MetricCard(
                    title: 'Approx. Watch Time',
                    value: '$totalHoursWatched Hours',
                    icon: Icons.timer_rounded,
                    color: AppColors.accentViolet,
                    polygon: ExpressivePolygon.cookie9,
                    borderRadius: groupedCornerShape(2, 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // MILESTONE BADGES SECTION (FEATURE 6)
            SectionHeader(
              title: 'Milestone Badges',
              subtitle: '${unlockedBadges.length} of ${badges.length} unlocked',
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: badges.length,
                separatorBuilder: (ctx, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final badge = badges[index];
                  return _BadgeCard(badge: badge);
                },
              ),
            ),

            const SizedBox(height: 24),
            const SectionHeader(title: 'Watch Status Breakdown'),
            const SizedBox(height: 10),
            GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: AppShapes.card,
              child: Column(
                children: StatusStyle.statuses.map((status) {
                  final count = allShows
                      .where((s) => s.status == status)
                      .length;
                  final percentage = totalCount > 0
                      ? (count / totalCount)
                      : 0.0;
                  final color = StatusStyle.color(
                    status,
                    Theme.of(context).brightness,
                  );

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppShapes.md),
                      onTap: () => onCategoryTap(status),
                      child: Column(
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    StatusStyle.icon(status),
                                    size: 16,
                                    color: color,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    status,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: AppTextSize.compact,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '$count (${(percentage * 100).toStringAsFixed(0)}%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontSize: AppTextSize.compact,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ExpressiveLinearProgress(
                            value: percentage.clamp(0.0, 1.0),
                            color: color,
                            height: 8,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Distribution Chart'),
            const SizedBox(height: 10),
            GlassContainer(
              borderRadius: AppShapes.card,
              padding: const EdgeInsets.all(16),
              child: ExpressiveStatusChart(
                total: totalCount,
                items: StatusStyle.statuses
                    .map(
                      (status) => StatusChartEntry(
                        label: status,
                        count: allShows.where((s) => s.status == status).length,
                        color: StatusStyle.color(
                          status,
                          Theme.of(context).brightness,
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Quick Overview'),
            const SizedBox(height: 10),
            GlassContainer(
              borderRadius: AppShapes.card,
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: <Widget>[
                  _QuickStatItem(
                    label: 'Watching',
                    count: watchingCount,
                    color: StatusStyle.color(
                      'Watching',
                      Theme.of(context).brightness,
                    ),
                  ),
                  _QuickStatItem(
                    label: 'Completed',
                    count: completedCount,
                    color: StatusStyle.color(
                      'Completed',
                      Theme.of(context).brightness,
                    ),
                  ),
                  _QuickStatItem(
                    label: 'Plan to Watch',
                    count: planCount,
                    color: StatusStyle.color(
                      'Plan to Watch',
                      Theme.of(context).brightness,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  final _BadgeInfo badge;

  const _BadgeCard({required this.badge});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isUnlocked = badge.isUnlocked;

    return Container(
      width: 140,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isUnlocked
            ? Color.alphaBlend(
                badge.color.withValues(alpha: 0.14),
                scheme.surfaceContainerLowest,
              )
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.row),
        border: Border.fromBorderSide(AppDepth.hairlineSide(theme.brightness)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ExpressivePolygonBadge(
                icon: badge.icon,
                color: isUnlocked ? badge.color : scheme.onSurfaceVariant,
                polygon: isUnlocked
                    ? ExpressivePolygon.cookie9
                    : ExpressivePolygon.pentagon,
                size: 36,
                iconSize: 18,
              ),
              Icon(
                isUnlocked
                    ? Icons.lock_open_rounded
                    : Icons.lock_outline_rounded,
                size: 14,
                color: isUnlocked
                    ? badge.color
                    : scheme.onSurfaceVariant.withValues(alpha: 0.72),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: AppTextSize.small,
                  color: isUnlocked
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                badge.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTextSize.micro,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: isUnlocked ? 1.0 : 0.6,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isUnlocked
                        ? 'Completed'
                        : '${badge.currentProgress}/${badge.targetProgress}',
                    style: TextStyle(
                      fontSize: AppTextSize.micro,
                      fontWeight: FontWeight.w700,
                      color: isUnlocked
                          ? badge.color
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ExpressiveLinearProgress(
                value: badge.progressRatio,
                color: isUnlocked ? badge.color : scheme.onSurfaceVariant,
                height: 6,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final ExpressivePolygon polygon;
  final BorderRadiusGeometry? borderRadius;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.polygon = ExpressivePolygon.cookie9,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: AppShapes.featureTile,
      customBorderRadius: borderRadius,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          ExpressivePolygonBadge(
            icon: icon,
            color: color,
            polygon: polygon,
            size: 42,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: AppTextSize.subtitle,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTextSize.caption,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatItem extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _QuickStatItem({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          '$count',
          style: TextStyle(
            fontSize: AppTextSize.titleLarge,
            fontWeight: FontWeight.w800,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: AppTextSize.small,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
