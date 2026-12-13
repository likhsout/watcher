import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_update_service.dart';
import 'expressive_shapes.dart';
import 'expressive_sheet.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_colors.dart';

class UpdateCheckerModal extends StatefulWidget {
  final String currentVersion;
  final String buildNumber;

  const UpdateCheckerModal({
    super.key,
    required this.currentVersion,
    required this.buildNumber,
  });

  static void show(
    BuildContext context, {
    required String currentVersion,
    required String buildNumber,
  }) {
    showExpressiveModalSheet<void>(
      context: context,
      title: 'Update Checker',
      subtitle: 'GitHub Releases live version check',
      maxHeightFraction: 0.85,
      body: UpdateCheckerModal(
        currentVersion: currentVersion,
        buildNumber: buildNumber,
      ),
    );
  }

  @override
  State<UpdateCheckerModal> createState() => _UpdateCheckerModalState();
}

class _UpdateCheckerModalState extends State<UpdateCheckerModal>
    with SingleTickerProviderStateMixin {
  bool _isChecking = true;
  AppReleaseInfo? _latestRelease;
  String? _errorMessage;
  bool _hasUpdate = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _checkForUpdates();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkForUpdates() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      final release = await AppUpdateService.getLatestRelease();

      if (!mounted) return;

      if (release != null) {
        final isNewer = release.isNewerThan(
          widget.currentVersion,
          widget.buildNumber,
        );

        setState(() {
          _latestRelease = release;
          _hasUpdate = isNewer;
          _isChecking = false;
        });
      } else {
        setState(() {
          _errorMessage =
              'Could not connect to GitHub. Please check your internet connection and try again.';
          _isChecking = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An error occurred while checking for updates: $e';
        _isChecking = false;
      });
    }
  }

  Future<void> _launchUrl(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('UpdateCheckerModal._launchUrl: $e');
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primary = colors.primary;

    if (_isChecking) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(primary),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Checking for Updates...',
                style: TextStyle(
                  fontSize: AppTextSize.bodyLarge,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Connecting to GitHub Releases API',
                style: TextStyle(
                  fontSize: AppTextSize.small,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppShapes.featureTile),
            ),
            child: Column(
              children: [
                ExpressivePolygonBadge(
                  icon: Icons.wifi_off_rounded,
                  color: AppColors.warning(Theme.of(context).brightness),
                  polygon: ExpressivePolygon.pentagon,
                  size: 58,
                  iconSize: 28,
                ),
                const SizedBox(height: 12),
                Text(
                  'Check Failed',
                  style: TextStyle(
                    fontSize: AppTextSize.bodyLarge,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTextSize.small,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _launchUrl(AppUpdateService.githubReleasesUrl),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Open GitHub'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _checkForUpdates,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (_hasUpdate && _latestRelease != null) {
      final release = _latestRelease!;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(AppShapes.card),
            ),
            child: Row(
              children: [
                ExpressivePolygonBadge(
                  icon: Icons.new_releases_rounded,
                  color: colors.onPrimaryContainer,
                  backgroundColor: colors.surfaceContainerLowest,
                  polygon: ExpressivePolygon.sunny,
                  size: 50,
                  iconSize: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(AppShapes.pill),
                        ),
                        child: Text(
                          'UPDATE AVAILABLE',
                          style: TextStyle(
                            fontSize: AppTextSize.micro,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                            color: AppColors.success(
                              Theme.of(context).brightness,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        release.title.isNotEmpty
                            ? release.title
                            : 'Watcher ${release.tagName}',
                        style: TextStyle(
                          fontSize: AppTextSize.bodyLarge,
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppShapes.row),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CURRENT',
                        style: TextStyle(
                          fontSize: AppTextSize.micro,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.currentVersion,
                        style: TextStyle(
                          fontSize: AppTextSize.body,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, size: 18, color: primary),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'LATEST',
                        style: TextStyle(
                          fontSize: AppTextSize.micro,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        release.tagName,
                        style: TextStyle(
                          fontSize: AppTextSize.body,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (release.publishedAt != null)
                _InfoChip(
                  icon: Icons.calendar_today_rounded,
                  label: _formatDate(release.publishedAt),
                  color: colors.onSurfaceVariant,
                ),
              if (release.formattedApkSize.isNotEmpty)
                _InfoChip(
                  icon: Icons.data_usage_rounded,
                  label: release.formattedApkSize,
                  color: primary,
                ),
              if (release.downloadCount > 0)
                _InfoChip(
                  icon: Icons.download_rounded,
                  label: '${release.downloadCount} downloads',
                  color: AppColors.success(Theme.of(context).brightness),
                ),
            ],
          ),

          if (release.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'WHAT\'S NEW IN ${release.tagName.toUpperCase()}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: primary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 180),
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppShapes.row),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Text(
                  release.releaseNotes,
                  style: TextStyle(
                    fontSize: AppTextSize.small,
                    height: 1.45,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _launchUrl(release.directDownloadUrl),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.download_rounded, size: 20),
              label: Text(
                'Download APK (${release.tagName})',
                style: const TextStyle(
                  fontSize: AppTextSize.body,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _launchUrl(release.releasePageUrl),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('View Release on GitHub'),
            ),
          ),
        ],
      );
    }

    final release = _latestRelease;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppShapes.card),
          ),
          child: Column(
            children: [
              ExpressivePolygonBadge(
                icon: Icons.verified_rounded,
                color: AppColors.success(Theme.of(context).brightness),
                polygon: ExpressivePolygon.cookie9,
                size: 62,
                iconSize: 30,
              ),
              const SizedBox(height: 14),
              Text(
                'You\'re Up to Date!',
                style: TextStyle(
                  fontSize: AppTextSize.bodyLarge,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Watcher ${widget.currentVersion} is currently the latest version available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextSize.small,
                  height: 1.4,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppShapes.pill),
                ),
                child: Text(
                  'Build ${widget.buildNumber} • GitHub Release synchronized',
                  style: TextStyle(
                    fontSize: AppTextSize.caption,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _launchUrl(
                  release?.htmlUrl ?? AppUpdateService.githubReleasesUrl,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.history_rounded, size: 18),
                label: const Text('All Releases'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _checkForUpdates,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Check Again'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTextSize.caption,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
