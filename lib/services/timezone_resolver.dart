import 'package:timezone/timezone.dart' as tz;

/// Returns the device's UTC offset at [utcInstant].
typedef DeviceOffsetAt = Duration Function(DateTime utcInstant);

/// Fallback for when the platform cannot name the device's time zone (or names
/// one the bundled database does not know): find a zone that behaves the same
/// as the device clock for a whole year, DST changes included.
///
/// Falling back to UTC instead would schedule every reminder at the wrong
/// local time.
class TimezoneResolver {
  TimezoneResolver._();

  /// Sample instants: the 1st and 15th of each month of [year], 12:00 UTC.
  static List<DateTime> sampleInstants(int year) {
    return <DateTime>[
      for (var month = 1; month <= 12; month++) ...<DateTime>[
        DateTime.utc(year, month, 1, 12),
        DateTime.utc(year, month, 15, 12),
      ],
    ];
  }

  static Duration _systemOffsetAt(DateTime utcInstant) {
    return DateTime.fromMillisecondsSinceEpoch(
      utcInstant.millisecondsSinceEpoch,
    ).timeZoneOffset;
  }

  /// The location whose offsets equal the device's at every sample instant, or
  /// null when none does. Requires the timezone database to be initialised.
  ///
  /// Several zones can share a year of offsets (Asia/Dhaka and Asia/Thimphu,
  /// for example). Any of them schedules correctly, so the choice only needs
  /// to be stable: regional names win over `Etc/` aliases, then alphabetical.
  static tz.Location? byOffsets({
    DeviceOffsetAt? deviceOffsetAt,
    DateTime? now,
  }) {
    final offsetAt = deviceOffsetAt ?? _systemOffsetAt;
    final year = (now ?? DateTime.now()).toUtc().year;
    final samples = sampleInstants(year);
    final expected = <int>[
      for (final instant in samples) offsetAt(instant).inMilliseconds,
    ];

    final matches = <tz.Location>[];
    for (final location in tz.timeZoneDatabase.locations.values) {
      var same = true;
      for (var i = 0; i < samples.length; i++) {
        final offset = location
            .timeZone(samples[i].millisecondsSinceEpoch)
            .offset
            .inMilliseconds;
        if (offset != expected[i]) {
          same = false;
          break;
        }
      }
      if (same) matches.add(location);
    }

    if (matches.isEmpty) return null;

    int rank(tz.Location l) =>
        l.name.contains('/') && !l.name.startsWith('Etc/') ? 0 : 1;
    matches.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.name.compareTo(b.name);
    });
    return matches.first;
  }
}
