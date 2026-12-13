import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Why an in-app update could not continue. [message] is shown to the user.
class UpdateInstallException implements Exception {
  final String message;

  const UpdateInstallException(this.message);

  @override
  String toString() => message;
}

/// Thrown when the user cancels a running download.
class UpdateDownloadCancelled implements Exception {
  const UpdateDownloadCancelled();

  @override
  String toString() => 'Download cancelled';
}

/// Cancels a running [ApkUpdateInstaller.download].
class UpdateDownloadCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

/// Result of the native APK check before installing.
class ApkVerification {
  final bool ok;
  final String reason;

  const ApkVerification({required this.ok, required this.reason});
}

/// Downloads a release APK into the app's cache and hands it to Android's
/// package installer, so updating never leaves the app.
///
/// The native side (MainActivity, channel [channelName]) refuses an APK that
/// is not this app, is not newer than the installed build, is signed with a
/// different key, or does not match the published SHA-256.
class ApkUpdateInstaller {
  static const String channelName = 'watcher/update_installer';
  static const String updatesFolder = 'updates';

  /// Abort when no bytes arrive for this long (also the connect timeout).
  static const Duration stallTimeout = Duration(seconds: 15);

  final MethodChannel _channel;
  final http.Client Function() _clientFactory;
  final Future<Directory> Function() _cacheDir;

  ApkUpdateInstaller({
    MethodChannel? channel,
    http.Client Function()? clientFactory,
    Future<Directory> Function()? cacheDir,
  }) : _channel = channel ?? const MethodChannel(channelName),
       _clientFactory = clientFactory ?? http.Client.new,
       _cacheDir = cacheDir ?? getTemporaryDirectory;

  /// In-app install is only wired up on Android.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<Directory> _updatesDir() async {
    final base = await _cacheDir();
    final dir = Directory(
      '${base.path}${Platform.pathSeparator}$updatesFolder',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Deletes every downloaded update (finished or partial).
  Future<void> clearDownloads() async {
    try {
      final dir = await _updatesDir();
      await for (final entity in dir.list()) {
        if (entity is File) {
          await entity.delete();
        }
      }
    } catch (e) {
      debugPrint('ApkUpdateInstaller.clearDownloads: $e');
    }
  }

  /// Streams [url] to `cache/updates/[fileName]`.
  ///
  /// Writes to `[fileName].part` and renames only after the full file has
  /// arrived, so a half-downloaded APK is never offered for install.
  /// [onProgress] gets (received, total); total is null when unknown.
  Future<File> download({
    required String url,
    required String fileName,
    int? expectedSize,
    void Function(int received, int? total)? onProgress,
    UpdateDownloadCancelToken? cancelToken,
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._+-]'), '_');
    if (!safeName.toLowerCase().endsWith('.apk')) {
      throw const UpdateInstallException('The release file is not an APK.');
    }

    await clearDownloads();
    final dir = await _updatesDir();
    final target = File('${dir.path}${Platform.pathSeparator}$safeName');
    final part = File('${target.path}.part');

    final client = _clientFactory();
    IOSink? sink;
    var completed = false;

    try {
      final http.StreamedResponse response;
      try {
        response = await client
            .send(http.Request('GET', Uri.parse(url)))
            .timeout(stallTimeout);
      } on TimeoutException {
        throw const UpdateInstallException(
          'GitHub did not respond. Check your connection and try again.',
        );
      } on SocketException {
        throw const UpdateInstallException(
          'No internet connection. Check your connection and try again.',
        );
      }

      if (response.statusCode != 200) {
        throw UpdateInstallException(
          'Download failed (HTTP ${response.statusCode}).',
        );
      }

      final total = (expectedSize != null && expectedSize > 0)
          ? expectedSize
          : response.contentLength;

      sink = part.openWrite();
      var received = 0;
      onProgress?.call(0, total);

      try {
        await for (final chunk in response.stream.timeout(stallTimeout)) {
          if (cancelToken?.isCancelled ?? false) {
            throw const UpdateDownloadCancelled();
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
      } on TimeoutException {
        throw const UpdateInstallException(
          'The download stalled. Check your connection and try again.',
        );
      }

      if (cancelToken?.isCancelled ?? false) {
        throw const UpdateDownloadCancelled();
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (expectedSize != null &&
          expectedSize > 0 &&
          received != expectedSize) {
        throw UpdateInstallException(
          'The download was incomplete ($received of $expectedSize bytes).',
        );
      }
      if (received == 0) {
        throw const UpdateInstallException('The downloaded file is empty.');
      }

      await part.rename(target.path);
      completed = true;
      return target;
    } finally {
      if (sink != null) {
        try {
          await sink.close();
        } catch (e) {
          debugPrint('ApkUpdateInstaller.download sink close: $e');
        }
      }
      client.close();
      if (!completed) {
        try {
          if (await part.exists()) {
            await part.delete();
          }
        } catch (e) {
          debugPrint('ApkUpdateInstaller.download cleanup: $e');
        }
      }
    }
  }

  /// Whether Android lets this app open the package installer.
  Future<bool> canInstallPackages() async {
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } catch (e) {
      debugPrint('ApkUpdateInstaller.canInstallPackages: $e');
      return false;
    }
  }

  /// Opens the "Install unknown apps" setting for this app.
  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod<void>('openInstallPermissionSettings');
    } catch (e) {
      debugPrint('ApkUpdateInstaller.openInstallPermissionSettings: $e');
      throw const UpdateInstallException(
        'Could not open the install permission setting.',
      );
    }
  }

  /// Checks package name, version, signing key and (when given) SHA-256.
  Future<ApkVerification> verify(File apk, {String? sha256}) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'verifyApk',
        <String, dynamic>{'path': apk.path, 'sha256': sha256},
      );
      return ApkVerification(
        ok: result?['ok'] == true,
        reason:
            (result?['reason'] as String?) ?? 'Unknown verification result.',
      );
    } catch (e) {
      debugPrint('ApkUpdateInstaller.verify: $e');
      return const ApkVerification(
        ok: false,
        reason: 'The update could not be checked.',
      );
    }
  }

  /// Opens Android's installer for [apk]. Android asks the user to confirm.
  Future<void> install(File apk) async {
    try {
      await _channel.invokeMethod<void>('installApk', <String, dynamic>{
        'path': apk.path,
      });
    } on PlatformException catch (e) {
      debugPrint('ApkUpdateInstaller.install: $e');
      throw UpdateInstallException(
        e.message ?? 'Could not open the Android installer.',
      );
    }
  }
}
