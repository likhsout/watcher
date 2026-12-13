import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:watcher/services/timezone_resolver.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final now = DateTime.utc(2026, 12, 13);

  DeviceOffsetAt deviceIn(String zone) {
    final location = tz.getLocation(zone);
    return (instant) =>
        location.timeZone(instant.millisecondsSinceEpoch).offset;
  }

  void expectSameClock(tz.Location? resolved, String zone) {
    expect(resolved, isNotNull, reason: 'no match for $zone');
    final device = deviceIn(zone);
    for (final instant in TimezoneResolver.sampleInstants(now.year)) {
      expect(
        resolved!.timeZone(instant.millisecondsSinceEpoch).offset,
        device(instant),
        reason: '$zone vs ${resolved.name} at $instant',
      );
    }
    expect(resolved!.name.startsWith('Etc/'), isFalse);
  }

  test('samples cover the whole year, twice a month', () {
    final samples = TimezoneResolver.sampleInstants(2026);
    expect(samples, hasLength(24));
    expect(samples.first, DateTime.utc(2026, 1, 1, 12));
    expect(samples.last, DateTime.utc(2026, 12, 15, 12));
  });

  test('resolves a fixed-offset zone (Dhaka, UTC+6)', () {
    final resolved = TimezoneResolver.byOffsets(
      deviceOffsetAt: deviceIn('Asia/Dhaka'),
      now: now,
    );
    expectSameClock(resolved, 'Asia/Dhaka');
    expect(
      resolved!.timeZone(now.millisecondsSinceEpoch).offset,
      const Duration(hours: 6),
    );
  });

  test('resolves a half-hour zone (Kolkata, UTC+5:30)', () {
    final resolved = TimezoneResolver.byOffsets(
      deviceOffsetAt: deviceIn('Asia/Kolkata'),
      now: now,
    );
    expectSameClock(resolved, 'Asia/Kolkata');
  });

  test('resolves a DST zone and keeps both offsets (New York)', () {
    final resolved = TimezoneResolver.byOffsets(
      deviceOffsetAt: deviceIn('America/New_York'),
      now: now,
    );
    expectSameClock(resolved, 'America/New_York');

    final winter = DateTime.utc(2026, 1, 15, 12).millisecondsSinceEpoch;
    final summer = DateTime.utc(2026, 7, 15, 12).millisecondsSinceEpoch;
    expect(resolved!.timeZone(winter).offset, const Duration(hours: -5));
    expect(resolved.timeZone(summer).offset, const Duration(hours: -4));
  });

  test(
    'a southern-hemisphere DST zone is not confused with a northern one',
    () {
      final resolved = TimezoneResolver.byOffsets(
        deviceOffsetAt: deviceIn('Australia/Sydney'),
        now: now,
      );
      expectSameClock(resolved, 'Australia/Sydney');
    },
  );

  test('is deterministic and returns null when nothing matches', () {
    final a = TimezoneResolver.byOffsets(
      deviceOffsetAt: deviceIn('Asia/Dhaka'),
      now: now,
    );
    final b = TimezoneResolver.byOffsets(
      deviceOffsetAt: deviceIn('Asia/Dhaka'),
      now: now,
    );
    expect(a!.name, b!.name);

    expect(
      TimezoneResolver.byOffsets(
        deviceOffsetAt: (_) => const Duration(hours: 3, minutes: 17),
        now: now,
      ),
      isNull,
    );
  });

  test('defaults to the system clock without throwing', () {
    expect(() => TimezoneResolver.byOffsets(now: now), returnsNormally);
  });
}
