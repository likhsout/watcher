import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_update_service.dart';
import 'expressive_motion.dart';
import 'expressive_shapes.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_motion.dart';
import '../theme/app_colors.dart';

class UpdatePopupDialog extends StatefulWidget {
  final AppReleaseInfo release;
  final String currentVersion;
  final String buildNumber;

  const UpdatePopupDialog({
    super.key,
    required this.release,
    required this.currentVersion,
    required this.buildNumber,
  });

  static Future<void> show(
    BuildContext context, {
    required AppReleaseInfo release,
    required String currentVersion,
    required String buildNumber,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.black.withValues(alpha: 0.65),
      builder: (ctx) => UpdatePopupDialog(
        release: release,
        currentVersion: currentVersion,
        buildNumber: buildNumber,
      ),
    );
  }

  @override
  State<UpdatePopupDialog> createState() => _UpdatePopupDialogState();
}

class _UpdatePopupDialogState extends State<UpdatePopupDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: ExpressiveMotion.springCurve,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('UpdatePopupDialog._launchUrl: $e');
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
    final release = widget.release;

    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.82;
    final maxWidth = mediaQuery.size.width.clamp(0.0, 440.0);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: AppDepthScope.flat(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                maxHeight: maxHeight,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppShapes.dialog),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 14, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExpressivePolygonBadge(
                          icon: Icons.rocket_launch_rounded,
                          color: colors.onPrimaryContainer,
                          backgroundColor: colors.primaryContainer,
                          polygon: ExpressivePolygon.sunny,
                          size: 48,
                          iconSize: 22,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppShapes.pill,
                                  ),
                                ),
                                child: Text(
                                  'NEW UPDATE AVAILABLE',
                                  style: TextStyle(
                                    fontSize: AppTextSize.micro,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                    color: colors.onSecondaryContainer,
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
                                  letterSpacing: -0.3,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: colors.surfaceContainerLowest,
                            shape: const CircleBorder(),
                            minimumSize: const Size(40, 40),
                          ),
                          icon: Icon(
                            Icons.close_rounded,
                            color: colors.onSurfaceVariant,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Dismiss',
                        ),
                      ],
                    ),
                  ),

                  Divider(height: 1, color: colors.surfaceContainerHighest),

                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(
                                AppShapes.row,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'INSTALLED',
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
                                          fontSize: AppTextSize.compact,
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
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: primary,
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'NEW VERSION',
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
                                          fontSize: AppTextSize.compact,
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
                                _PopupChip(
                                  icon: Icons.calendar_today_rounded,
                                  label: _formatDate(release.publishedAt),
                                  color: colors.onSurfaceVariant,
                                ),
                              if (release.formattedApkSize.isNotEmpty)
                                _PopupChip(
                                  icon: Icons.data_usage_rounded,
                                  label: release.formattedApkSize,
                                  color: primary,
                                ),
                              if (release.downloadCount > 0)
                                _PopupChip(
                                  icon: Icons.download_rounded,
                                  label: '${release.downloadCount} downloads',
                                  color: AppColors.success(
                                    Theme.of(context).brightness,
                                  ),
                                ),
                            ],
                          ),

                          if (release.releaseNotes.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'WHAT\'S NEW',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 160),
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(
                                  AppShapes.row,
                                ),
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
                              onPressed: () {
                                _launchUrl(release.directDownloadUrl);
                              },
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 20,
                              ),
                              label: Text(
                                'Download APK (${release.tagName})',
                                style: const TextStyle(
                                  fontSize: AppTextSize.body,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    _launchUrl(release.releasePageUrl);
                                  },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'GitHub Release',
                                    style: TextStyle(
                                      fontSize: AppTextSize.small,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    'Later',
                                    style: TextStyle(
                                      fontSize: AppTextSize.compact,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
      ),
    );
  }
}

class _PopupChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _PopupChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTextSize.caption,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
