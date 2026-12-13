import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:watcher/services/apk_update_installer.dart';
import 'package:watcher/services/app_update_service.dart';

/// Serves [chunks] as a streamed response.
class _FakeClient extends http.BaseClient {
  final int status;
  final List<List<int>> chunks;
  final void Function(int index)? beforeChunk;
  bool closed = false;

  _FakeClient({this.status = 200, required this.chunks, this.beforeChunk});

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    Stream<List<int>> body() async* {
      for (var i = 0; i < chunks.length; i++) {
        beforeChunk?.call(i);
        yield chunks[i];
      }
    }

    final length = chunks.fold<int>(0, (sum, c) => sum + c.length);
    return http.StreamedResponse(body(), status, contentLength: length);
  }

  @override
  void close() => closed = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('watcher_update_test');
  });

  tearDown(() async {
    if (await cache.exists()) await cache.delete(recursive: true);
  });

  ApkUpdateInstaller installerWith(_FakeClient client, {MethodChannel? ch}) {
    return ApkUpdateInstaller(
      clientFactory: () => client,
      cacheDir: () async => cache,
      channel: ch,
    );
  }

  List<String> filesIn(Directory dir) => dir
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .toList();

  test(
    'downloads in chunks, reports progress and renames atomically',
    () async {
      final client = _FakeClient(
        chunks: [List.filled(400, 1), List.filled(600, 2)],
      );
      final progress = <List<int?>>[];

      final file = await installerWith(client).download(
        url: 'https://example.invalid/app.apk',
        fileName: 'Watcher-v9.9.9-build99.apk',
        expectedSize: 1000,
        onProgress: (r, t) => progress.add([r, t]),
      );

      expect(await file.length(), 1000);
      expect(file.path, endsWith('updates/Watcher-v9.9.9-build99.apk'));
      expect(progress.first, [0, 1000]);
      expect(progress.last, [1000, 1000]);
      expect(filesIn(cache), ['Watcher-v9.9.9-build99.apk']);
      expect(client.closed, isTrue);
    },
  );

  test('size mismatch fails and leaves no partial file', () async {
    final client = _FakeClient(chunks: [List.filled(10, 1)]);

    await expectLater(
      installerWith(client).download(
        url: 'https://example.invalid/app.apk',
        fileName: 'a.apk',
        expectedSize: 50,
      ),
      throwsA(isA<UpdateInstallException>()),
    );
    expect(filesIn(cache), isEmpty);
    expect(client.closed, isTrue);
  });

  test('cancel stops the download and removes the .part file', () async {
    final token = UpdateDownloadCancelToken();
    final client = _FakeClient(
      chunks: [List.filled(10, 1), List.filled(10, 2), List.filled(10, 3)],
      beforeChunk: (i) {
        if (i == 1) token.cancel();
      },
    );

    await expectLater(
      installerWith(client).download(
        url: 'https://example.invalid/app.apk',
        fileName: 'a.apk',
        cancelToken: token,
      ),
      throwsA(isA<UpdateDownloadCancelled>()),
    );
    expect(filesIn(cache), isEmpty);
  });

  test('HTTP errors and non-APK names are refused', () async {
    await expectLater(
      installerWith(
        _FakeClient(status: 404, chunks: const []),
      ).download(url: 'https://example.invalid/app.apk', fileName: 'a.apk'),
      throwsA(
        isA<UpdateInstallException>().having(
          (e) => e.message,
          'message',
          contains('404'),
        ),
      ),
    );

    await expectLater(
      installerWith(
        _FakeClient(
          chunks: [
            [1],
          ],
        ),
      ).download(url: 'https://example.invalid/x', fileName: 'notes.txt'),
      throwsA(isA<UpdateInstallException>()),
    );
  });

  test('a new download clears older update files first', () async {
    final old = File('${cache.path}/updates/Watcher-old.apk');
    await old.create(recursive: true);
    await old.writeAsBytes([1, 2, 3]);

    await installerWith(_FakeClient(chunks: [List.filled(5, 1)])).download(
      url: 'https://example.invalid/app.apk',
      fileName: 'Watcher-new.apk',
    );

    expect(filesIn(cache), ['Watcher-new.apk']);
  });

  group('native channel', () {
    const channel = MethodChannel('test/update_installer');
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            switch (call.method) {
              case 'canInstallPackages':
                return true;
              case 'verifyApk':
                return <String, dynamic>{
                  'ok': false,
                  'reason': 'The update is signed with a different key.',
                };
              case 'installApk':
                throw PlatformException(
                  code: 'install_failed',
                  message: 'No installer',
                );
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('passes path and sha256, and surfaces the native reason', () async {
      final installer = installerWith(
        _FakeClient(chunks: const []),
        ch: channel,
      );
      final apk = File('${cache.path}/updates/a.apk');

      expect(await installer.canInstallPackages(), isTrue);

      final result = await installer.verify(apk, sha256: 'abc');
      expect(result.ok, isFalse);
      expect(result.reason, contains('different key'));
      expect(calls.last.method, 'verifyApk');
      expect(calls.last.arguments, {'path': apk.path, 'sha256': 'abc'});

      await expectLater(
        installer.install(apk),
        throwsA(
          isA<UpdateInstallException>().having(
            (e) => e.message,
            'message',
            'No installer',
          ),
        ),
      );
    });

    test(
      'a missing native side reads as "cannot install", not a crash',
      () async {
        final installer = installerWith(
          _FakeClient(chunks: const []),
          ch: const MethodChannel('test/not_registered'),
        );
        expect(await installer.canInstallPackages(), isFalse);
        final result = await installer.verify(File('${cache.path}/x.apk'));
        expect(result.ok, isFalse);
      },
    );
  });

  group('release digest', () {
    test('parses GitHub sha256 digests only', () {
      const hex =
          '65164b71557cfee5cfcebc325d6d4a66cac1307c8ad26bfbe6a5dbf652bedc1d';
      expect(AppReleaseInfo.parseSha256Digest('sha256:$hex'), hex);
      expect(
        AppReleaseInfo.parseSha256Digest('SHA256:${hex.toUpperCase()}'),
        hex,
      );
      expect(AppReleaseInfo.parseSha256Digest('sha1:abcd'), isNull);
      expect(AppReleaseInfo.parseSha256Digest('sha256:xyz'), isNull);
      expect(AppReleaseInfo.parseSha256Digest(null), isNull);
    });

    test('fromJson picks up the APK asset digest', () {
      final info = AppReleaseInfo.fromJson({
        'tag_name': 'v4.4.2+31',
        'assets': [
          {
            'name': 'Watcher-v4.4.2-build31.apk',
            'browser_download_url': 'https://example.invalid/w.apk',
            'size': 123,
            'digest': 'sha256:${'a' * 64}',
          },
        ],
      });
      expect(info.apkSha256, 'a' * 64);
      expect(info.apkSize, 123);
      expect(info.canInstallInApp, isTrue);
    });
  });
}
