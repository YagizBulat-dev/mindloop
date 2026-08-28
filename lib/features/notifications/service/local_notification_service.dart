import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../logic/notification_content.dart';
import 'notification_service.dart';

/// [NotificationService] backed by `flutter_local_notifications` + `timezone`
/// + `flutter_timezone`. All platform calls are wrapped so initialization
/// failure, missing permission or an unsupported platform degrade to a
/// reported no-op instead of breaking the app.
class LocalNotificationService implements NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _timezoneReady = false;
  String? _initError;
  String? _lastError;

  @override
  String? get initError => _initError;

  @override
  bool get isReady => _ready;

  @override
  String? get lastError => _lastError;

  @override
  Future<bool> initialize() async {
    if (_ready) return true;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
        macOS: DarwinInitializationSettings(),
        linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: 'Mindloop',
          appUserModelId: 'com.yagiz.mindloop',
          guid: '{d3a10f28-0e5a-4d3b-9c2f-7a1b5c6d8e9f}',
        ),
      );
      await _plugin.initialize(settings: settings);
      _timezoneReady = await _tryInitializeTimezone();
      _ready = true;
      return true;
    } catch (error) {
      _initError = error.toString();
      _ready = false;
      return false;
    }
  }

  /// Loads the bundled timezone database (fully offline) and switches to the
  /// device's IANA zone so daily scheduling lands on the user's wall clock.
  Future<bool> _tryInitializeTimezone() async {
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return false;
        final granted = await android.requestNotificationsPermission();
        return granted != false;
      }
      if (Platform.isIOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return (await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
      if (Platform.isMacOS) {
        final macos = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        return (await macos?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
      // Windows/Linux/web: scheduling is a graceful no-op; treat as granted.
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  @override
  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
    required int dueCount,
    required int estimatedMinutes,
  }) async {
    _lastError = null;
    if (!_ready) return false;
    if (dueCount <= 0) return cancelDailyReminder();
    try {
      final content = buildDailyReminderContent(
        dueCount: dueCount,
        estimatedMinutes: estimatedMinutes,
      );
      await _plugin.zonedSchedule(
        id: dailyReminderNotificationId,
        title: content.title,
        body: content.body,
        scheduledDate: _nextScheduledTime(hour, minute),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            dailyReminderChannelId,
            dailyReminderChannelName,
            channelDescription:
                'Her gün bir kez, sakin bir tekrar hatırlatması',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  /// Preferred path uses the device timezone. If the timezone lookup failed,
  /// the reminder is still scheduled at the correct wall-clock moment
  /// expressed in UTC — a fixed offset that stays correct for day-to-day use.
  tz.TZDateTime _nextScheduledTime(int hour, int minute) {
    final now = DateTime.now();
    if (_timezoneReady) {
      final localNow = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(
        tz.local,
        localNow.year,
        localNow.month,
        localNow.day,
        hour,
        minute,
      );
      if (!next.isAfter(localNow)) {
        next = next.add(const Duration(days: 1));
      }
      return next;
    }
    final localNext = nextOccurrence(now, hour, minute);
    return tz.TZDateTime.from(localNext.toUtc(), tz.UTC);
  }

  @override
  Future<bool> cancelDailyReminder() async {
    if (!_ready) return false;
    try {
      await _plugin.cancel(id: dailyReminderNotificationId);
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }
}
