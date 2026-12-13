import 'dart:io';

import 'package:flutter/material.dart';

import '../services/apk_update_installer.dart';
import '../services/app_update_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_text.dart';
import 'expressive_progress.dart';

enum _Stage {
  idle,
  downloading,
  verifying,
  needsPermission,
  ready,
  installerOpen,
  failed,
}

/// The primary action of the update dialogs: downloads the release APK,
/// verifies it and opens Android's installer without leaving the app.
///
/// Falls back to [onOpenInBrowser] off Android, when the release has no APK
/// asset, and as a button after any failure.
class UpdateInstallPanel extends StatefulWidget {
  final AppReleaseInfo release;
  final VoidCallback onOpenInBrowser;
  final ApkUpdateInstaller? installer;

  const UpdateInstallPanel({
    super.key,
    required this.release,
    required this.onOpenInBrowser,
    this.installer,
  });

  @override
  State<UpdateInstallPanel> createState() => _UpdateInstallPanelState();
}

class _UpdateInstallPanelState extends State<UpdateInstallPanel>
    with WidgetsBindingObserver {
  late final ApkUpdateInstaller _installer =
      widget.installer ?? ApkUpdateInstaller();

  _Stage _stage = _Stage.idle;
  int _received = 0;
  int? _total;
  String? _error;
  File? _apk;
  UpdateDownloadCancelToken? _cancelToken;
  DateTime _lastProgressPaint = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _inApp =>
      ApkUpdateInstaller.isSupported && widget.release.canInstallInApp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the "Install unknown apps" setting: continue if allowed.
    if (state == AppLifecycleState.resumed &&
        _stage == _Stage.needsPermission) {
      _installIfAllowed(openSettingsIfNot: false);
    }
  }

  void _set(VoidCallback change) {
    if (mounted) setState(change);
  }

  Future<void> _start() async {
    final release = widget.release;
    final token = UpdateDownloadCancelToken();
    _cancelToken = token;
    _set(() {
      _stage = _Stage.downloading;
      _received = 0;
      _total = release.apkSize;
      _error = null;
    });

    try {
      final apk = await _installer.download(
        url: release.apkDownloadUrl!,
        fileName: release.apkName ?? 'Watcher-${release.tagName}.apk',
        expectedSize: release.apkSize,
        cancelToken: token,
        onProgress: (received, total) {
          _received = received;
          _total = total;
          final now = DateTime.now();
          final done = total != null && received >= total;
          if (done ||
              now.difference(_lastProgressPaint) >=
                  const Duration(milliseconds: 120)) {
            _lastProgressPaint = now;
            _set(() {});
          }
        },
      );

      _set(() => _stage = _Stage.verifying);
      final check = await _installer.verify(apk, sha256: release.apkSha256);
      if (!check.ok) {
        await _installer.clearDownloads();
        throw UpdateInstallException(check.reason);
      }

      _apk = apk;
      await _installIfAllowed(openSettingsIfNot: true);
    } on UpdateDownloadCancelled {
      _set(() => _stage = _Stage.idle);
    } on UpdateInstallException catch (e) {
      _fail(e.message);
    } catch (e) {
      debugPrint('UpdateInstallPanel._start: $e');
      _fail('Something went wrong while updating.');
    } finally {
      if (identical(_cancelToken, token)) _cancelToken = null;
    }
  }

  Future<void> _installIfAllowed({required bool openSettingsIfNot}) async {
    final apk = _apk;
    if (apk == null) return;

    if (!await _installer.canInstallPackages()) {
      _set(() => _stage = _Stage.needsPermission);
      if (openSettingsIfNot) {
        try {
          await _installer.openInstallPermissionSettings();
        } on UpdateInstallException catch (e) {
          _fail(e.message);
        }
      }
      return;
    }

    try {
      _set(() => _stage = _Stage.ready);
      await _installer.install(apk);
      _set(() => _stage = _Stage.installerOpen);
    } on UpdateInstallException catch (e) {
      _fail(e.message);
    }
  }

  void _fail(String message) {
    _set(() {
      _stage = _Stage.failed;
      _error = message;
    });
  }

  String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    if (!_inApp) {
      return _PrimaryButton(
        icon: Icons.download_rounded,
        label: 'Download APK (${widget.release.tagName})',
        onPressed: widget.onOpenInBrowser,
      );
    }

    switch (_stage) {
      case _Stage.idle:
        return _PrimaryButton(
          icon: Icons.system_update_rounded,
          label: 'Download & install (${widget.release.tagName})',
          onPressed: _start,
        );
      case _Stage.downloading:
        return _progressCard(context);
      case _Stage.verifying:
        return _statusCard(
          context,
          icon: Icons.verified_user_rounded,
          title: 'Verifying update…',
          message: 'Checking the file and its signature.',
          busy: true,
        );
      case _Stage.needsPermission:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statusCard(
              context,
              icon: Icons.admin_panel_settings_rounded,
              title: 'Allow Watcher to install updates',
              message:
                  'Turn on "Allow from this source" for Watcher, then come '
                  'back. Installation continues automatically.',
            ),
            const SizedBox(height: 10),
            _PrimaryButton(
              icon: Icons.settings_rounded,
              label: 'Open setting',
              onPressed: () => _installIfAllowed(openSettingsIfNot: true),
            ),
          ],
        );
      case _Stage.ready:
        return _statusCard(
          context,
          icon: Icons.install_mobile_rounded,
          title: 'Opening installer…',
          message: 'Android will ask you to confirm the update.',
          busy: true,
        );
      case _Stage.installerOpen:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statusCard(
              context,
              icon: Icons.check_circle_rounded,
              title: 'Ready to update',
              message:
                  'Tap Update in Android\'s installer. Your library and '
                  'settings are kept.',
              color: AppColors.success(Theme.of(context).brightness),
            ),
            const SizedBox(height: 10),
            _PrimaryButton(
              icon: Icons.install_mobile_rounded,
              label: 'Open installer again',
              onPressed: () => _installIfAllowed(openSettingsIfNot: true),
            ),
          ],
        );
      case _Stage.failed:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statusCard(
              context,
              icon: Icons.error_outline_rounded,
              title: 'Update not installed',
              message: _error ?? 'Something went wrong.',
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _start,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Try again'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onOpenInBrowser,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                    label: const Text('Use browser'),
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }

  Widget _progressCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = _total;
    final fraction = (total != null && total > 0)
        ? (_received / total).clamp(0.0, 1.0)
        : null;
    final detail = total != null && total > 0
        ? '${_mb(_received)} of ${_mb(total)} MB'
        : '${_mb(_received)} MB';

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.downloading_rounded, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Downloading ${widget.release.tagName}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (fraction != null)
                Text(
                  '${(fraction * 100).round()}%',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ExpressiveLinearProgress(
            value: fraction,
            color: scheme.primary,
            duration: const Duration(milliseconds: 120),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _cancelToken?.cancel(),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    Color? color,
    bool busy = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = color ?? scheme.primary;

    return _CardShell(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: busy
                ? Padding(
                    padding: const EdgeInsets.all(9),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: accent,
                    ),
                  )
                : Icon(icon, size: 19, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: AppTextSize.compact,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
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

class _CardShell extends StatelessWidget {
  final Widget child;

  const _CardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.row),
      ),
      child: child,
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: const StadiumBorder(),
        ),
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: AppTextSize.body,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
