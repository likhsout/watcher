import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'timezone_resolver.dart';

// ============================================================
// NOTIFICATION SERVICE
// ============================================================

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void>? _initializationFuture;

  static bool get isInitialized => _initialized;

  static String _timezoneName = 'UTC';

  static String get timezoneName => _timezoneName;

  static String? _pendingPayload;

  static String? get pendingPayload => _pendingPayload;

  static final StreamController<void> _tapController =
      StreamController<void>.broadcast();

  /// Fires when the user taps a notification while the app is running.
  /// Call [consumePendingPayload] to read (and clear) the payload, so a tap
  /// is handled exactly once whether it arrived at launch or later.
  static Stream<void> get onNotificationTap => _tapController.stream;

  // ==========================================================
  // CHANNELS
  // ==========================================================

  static const String episodeChannelId = 'watcher_episode_reminders';

  static const String episodeChannelName = 'Episode Reminders';

  static const String episodeChannelDescription =
      'Notifications for upcoming series episodes';

  static const String movieChannelId = 'watcher_movie_reminders';

  static const String movieChannelName = 'Movie Premiere Reminders';

  static const String movieChannelDescription =
      'Notifications for upcoming movie releases and premieres';

  // ==========================================================
  // REMINDER TIME
  // ==========================================================

  static const int reminderHour = 10;

  static const int reminderMinute = 0;

  // ==========================================================
  // INITIALIZE
  // ==========================================================

  static Future<void> initialize() {
    if (_initialized) {
      return Future<void>.value();
    }

    final existing = _initializationFuture;

    if (existing != null) {
      return existing;
    }

    final future = _initializeSafely();

    _initializationFuture = future;

    return future;
  }

  static Future<void> _initializeSafely() async {
    try {
      await _performInitialization();
    } catch (e) {
      debugPrint('NotificationService._initializeSafely: $e');
      _initialized = false;
    } finally {
      _initializationFuture = null;
    }
  }

  static Future<void> _performInitialization() async {
    if (_initialized) {
      return;
    }

    // ========================================================
    // TIMEZONE
    // ========================================================

    tz.initializeTimeZones();

    await _configureLocalTimezone();

    // ========================================================
    // PLUGIN SETTINGS
    // ========================================================

    const androidSettings = AndroidInitializationSettings(
      'ic_watcher_notification',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    // ========================================================
    // INITIALIZE PLUGIN
    // ========================================================

    await _plugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    // ========================================================
    // CREATE ANDROID CHANNEL
    // ========================================================

    await _createAndroidChannel();

    // ========================================================
    // NOTIFICATION LAUNCH PAYLOAD
    // ========================================================

    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();

      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final payload = launchDetails.notificationResponse?.payload;

        if (payload != null && payload.trim().isNotEmpty) {
          _pendingPayload = payload;
        }
      }
    } catch (e) {
      debugPrint('NotificationService._performInitialization: $e');
      // Launch payload is optional.
    }

    _initialized = true;
  }

  // ==========================================================
  // TIMEZONE
  // ==========================================================

  static Future<void> _configureLocalTimezone() async {
    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone().timeout(
        const Duration(seconds: 3),
      );

      final identifier = timezoneInfo.identifier.trim();

      if (identifier.isEmpty) {
        debugPrint('NotificationService: device reported no time zone name');
        _useOffsetMatchedTimezone();
        return;
      }

      final location = tz.getLocation(identifier);

      tz.setLocalLocation(location);

      _timezoneName = identifier;
    } catch (e) {
      debugPrint('NotificationService: time zone lookup failed: $e');
      _useOffsetMatchedTimezone();
    }
  }

  /// The platform could not name a usable zone: pick the one whose UTC offsets
  /// match the device clock across the whole year, so reminders still fire at
  /// the right local time. UTC is only the last resort.
  static void _useOffsetMatchedTimezone() {
    try {
      final location = TimezoneResolver.byOffsets();

      if (location != null) {
        tz.setLocalLocation(location);
        _timezoneName = location.name;
        debugPrint(
          'NotificationService: matched time zone by offsets: ${location.name}',
        );
        return;
      }
    } catch (e) {
      debugPrint('NotificationService: offset time zone match failed: $e');
    }

    _useUtcTimezone();
  }

  static void _useUtcTimezone() {
    try {
      final utc = tz.getLocation('UTC');

      tz.setLocalLocation(utc);
    } catch (e) {
      debugPrint('NotificationService._useUtcTimezone: $e');
      // UTC is bundled with timezone data.
    }

    _timezoneName = 'UTC';
  }

  // ==========================================================
  // ANDROID CHANNEL
  // ==========================================================

  static Future<void> _createAndroidChannel() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin == null) {
      return;
    }

    const episodeChannel = AndroidNotificationChannel(
      episodeChannelId,
      episodeChannelName,
      description: episodeChannelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    const movieChannel = AndroidNotificationChannel(
      movieChannelId,
      movieChannelName,
      description: movieChannelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await androidPlugin.createNotificationChannel(episodeChannel);
    await androidPlugin.createNotificationChannel(movieChannel);
  }

  // ==========================================================
  // NOTIFICATION TAP
  // ==========================================================

  static void _onNotificationResponse(NotificationResponse response) {
    final payload = response.payload;

    if (payload == null || payload.trim().isEmpty) {
      return;
    }

    _pendingPayload = payload;

    _tapController.add(null);
  }

  /// Extracts the show id from a reminder payload, or null.
  static String? showIdFromPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(payload);

      if (decoded is! Map) {
        return null;
      }

      final id = decoded['showId']?.toString().trim() ?? '';

      return id.isEmpty ? null : id;
    } catch (e) {
      debugPrint('NotificationService.showIdFromPayload: $e');
      return null;
    }
  }

  static String? consumePendingPayload() {
    final value = _pendingPayload;

    _pendingPayload = null;

    return value;
  }

  // ==========================================================
  // PERMISSION
  // ==========================================================

  static Future<bool> requestNotificationPermission() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      // Non-Android platforms are handled by their own
      // notification permission systems.
      if (androidPlugin == null) {
        await initialize();
        return true;
      }

      // ======================================================
      // ALREADY GRANTED
      // ======================================================

      final alreadyEnabled = await androidPlugin.areNotificationsEnabled();

      if (alreadyEnabled == true) {
        await initialize();

        return true;
      }

      // ======================================================
      // REQUEST ANDROID 13+ PERMISSION
      // ======================================================

      final result = await androidPlugin.requestNotificationsPermission();

      if (result == true) {
        await initialize();

        return true;
      }

      // Some Android versions/devices may return null.
      // Verify the final OS state directly.
      final enabledAfterRequest = await androidPlugin.areNotificationsEnabled();

      final granted = enabledAfterRequest == true;

      if (granted) {
        await initialize();
      }

      return granted;
    } catch (e) {
      debugPrint('NotificationService.requestNotificationPermission: $e');
      return false;
    }
  }

  static bool _startupPermissionChecked = false;

  /// Once per app start: if reminders are already scheduled but the
  /// notification permission has been revoked, ask for it again. Does nothing
  /// for users with no reminders, so it never prompts unprompted.
  static Future<void> ensurePermissionForActiveReminders() async {
    if (_startupPermissionChecked) {
      return;
    }

    _startupPermissionChecked = true;

    try {
      await initialize();

      if (!_initialized) {
        return;
      }

      final pending = await getPendingNotifications();

      if (pending.isEmpty) {
        return;
      }

      if (await areNotificationsEnabled()) {
        return;
      }

      final granted = await requestNotificationPermission();

      debugPrint(
        'NotificationService: start-up permission re-request, granted=$granted',
      );
    } catch (e) {
      debugPrint('NotificationService: start-up permission check failed: $e');
    }
  }

  static Future<bool> areNotificationsEnabled() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin == null) {
        return true;
      }

      final enabled = await androidPlugin.areNotificationsEnabled();

      return enabled ?? false;
    } catch (e) {
      debugPrint('NotificationService.areNotificationsEnabled: $e');
      return false;
    }
  }

  // ==========================================================
  // SCHEDULE EPISODE REMINDER
  // ==========================================================

  static Future<bool> scheduleEpisodeReminder({
    required String showId,
    required String showTitle,
    required int season,
    required int episode,
    required DateTime airDate,
  }) async {
    try {
      await initialize();

      if (!_initialized) {
        return false;
      }

      if (showId.trim().isEmpty ||
          showTitle.trim().isEmpty ||
          season <= 0 ||
          episode <= 0) {
        return false;
      }

      final notificationsEnabled = await areNotificationsEnabled();

      if (!notificationsEnabled) {
        return false;
      }

      // Reminder fires at 10:00 AM local time
      // on the episode air date.
      final scheduledDate = tz.TZDateTime(
        tz.local,
        airDate.year,
        airDate.month,
        airDate.day,
        reminderHour,
        reminderMinute,
      );

      final now = tz.TZDateTime.now(tz.local);

      // Never schedule a reminder in the past.
      if (!scheduledDate.isAfter(now)) {
        return false;
      }

      final notificationId = notificationIdForShow(showId);

      final payload = jsonEncode(<String, dynamic>{
        'type': 'episode_reminder',
        'showId': showId,
        'season': season,
        'episode': episode,
      });

      final title = 'New episode today';

      final body = '$showTitle • S$season E$episode airs today.';

      const androidDetails = AndroidNotificationDetails(
        episodeChannelId,
        episodeChannelName,
        channelDescription: episodeChannelDescription,
        icon: 'ic_watcher_notification',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
        onlyAlertOnce: true,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      // One active upcoming-episode notification per show.
      // Existing reminder is replaced safely.
      await _plugin.cancel(id: notificationId);

      await _plugin.zonedSchedule(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('NotificationService.scheduleEpisodeReminder: $e');
      return false;
    }
  }

  // ==========================================================
  // CANCEL ONE REMINDER
  // ==========================================================

  static Future<void> cancelEpisodeReminder(String showId) async {
    if (showId.trim().isEmpty) {
      return;
    }

    try {
      await initialize();

      if (!_initialized) {
        return;
      }

      await _plugin.cancel(id: notificationIdForShow(showId));
    } catch (e) {
      debugPrint('NotificationService.cancelEpisodeReminder: $e');
      // Cancellation failure should not crash the app.
    }
  }

  // ==========================================================
  // CANCEL ALL
  // ==========================================================

  static Future<void> cancelAllNotifications() async {
    try {
      await initialize();

      if (!_initialized) {
        return;
      }

      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('NotificationService.cancelAllNotifications: $e');
      // Cancellation failure should not crash the app.
    }
  }

  // ==========================================================
  // PENDING NOTIFICATIONS
  // ==========================================================

  static Future<List<PendingNotificationRequest>>
  getPendingNotifications() async {
    try {
      await initialize();

      if (!_initialized) {
        return const <PendingNotificationRequest>[];
      }

      return await _plugin.pendingNotificationRequests();
    } catch (e) {
      debugPrint('NotificationService.getPendingNotifications: $e');
      return const <PendingNotificationRequest>[];
    }
  }

  static Future<int> getPendingReminderCount() async {
    final pending = await getPendingNotifications();

    return pending.where((notification) {
      final payload = notification.payload;

      if (payload == null || payload.isEmpty) {
        return false;
      }

      try {
        final decoded = jsonDecode(payload);

        return decoded is Map && decoded['type'] == 'episode_reminder';
      } catch (e) {
        debugPrint('NotificationService.getPendingReminderCount: $e');
        return false;
      }
    }).length;
  }

  // ==========================================================
  // SCHEDULE MOVIE PREMIERE REMINDER
  // ==========================================================

  static Future<bool> scheduleMovieReminder({
    required String showId,
    required String showTitle,
    required DateTime releaseDate,
  }) async {
    if (showId.trim().isEmpty || showTitle.trim().isEmpty) {
      return false;
    }

    try {
      await initialize();

      if (!_initialized) {
        return false;
      }

      if (!await areNotificationsEnabled()) {
        return false;
      }

      final scheduledDate = tz.TZDateTime(
        tz.local,
        releaseDate.year,
        releaseDate.month,
        releaseDate.day,
        reminderHour,
        reminderMinute,
      );

      final now = tz.TZDateTime.now(tz.local);

      if (!scheduledDate.isAfter(now)) {
        return false;
      }

      final notificationId = movieNotificationIdForShow(showId);

      final payload = jsonEncode(<String, dynamic>{
        'type': 'movie_reminder',
        'showId': showId,
      });

      final title = 'Movie Premiere Today!';
      final body = '$showTitle officially releases today.';

      const androidDetails = AndroidNotificationDetails(
        movieChannelId,
        movieChannelName,
        channelDescription: movieChannelDescription,
        icon: 'ic_watcher_notification',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
        onlyAlertOnce: true,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      await _plugin.cancel(id: notificationId);

      await _plugin.zonedSchedule(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('NotificationService.scheduleMovieReminder: $e');
      return false;
    }
  }

  static Future<void> cancelMovieReminder(String showId) async {
    if (showId.trim().isEmpty) {
      return;
    }

    try {
      await initialize();

      if (!_initialized) {
        return;
      }

      await _plugin.cancel(id: movieNotificationIdForShow(showId));
    } catch (e) {
      debugPrint('NotificationService.cancelMovieReminder: $e');
    }
  }

  // ==========================================================
  // STABLE NOTIFICATION ID
  // ==========================================================

  static int notificationIdForShow(String showId) {
    final input = 'watcher_episode_$showId';

    int hash = 0x811C9DC5;

    for (final unit in input.codeUnits) {
      hash ^= unit;

      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }

    final positive = hash & 0x7FFFFFFF;

    return positive == 0 ? 1 : positive;
  }

  static int movieNotificationIdForShow(String showId) {
    final input = 'watcher_movie_$showId';

    int hash = 0x811C9DC5;

    for (final unit in input.codeUnits) {
      hash ^= unit;

      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }

    final positive = hash & 0x7FFFFFFF;

    return positive == 0 ? 2 : positive;
  }
}
