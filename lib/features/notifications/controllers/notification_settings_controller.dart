import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../service/notification_service.dart';

/// Persists and drives the optional daily reminder. Opt-in by default (off).
/// All scheduling/permission work goes through the injected [NotificationService]
/// abstraction, so tests can fake it and never hit a platform channel.
class NotificationSettingsController extends GetxController {
  NotificationSettingsController(this._preferencesBox, this._service);

  final Box<String> _preferencesBox;
  final NotificationService _service;

  static const String enabledKey = 'daily_reminder_enabled';
  static const String hourKey = 'daily_reminder_hour';
  static const String minuteKey = 'daily_reminder_minute';
  static const int defaultHour = 20;
  static const int defaultMinute = 0;

  final RxBool enabled = false.obs;
  final RxInt hour = defaultHour.obs;
  final RxInt minute = defaultMinute.obs;

  /// Empty when everything is fine; otherwise a calm, actionable message
  /// (permission denied, unsupported platform, scheduling failure).
  final RxString notice = ''.obs;

  @override
  void onInit() {
    super.onInit();
    enabled.value = _preferencesBox.get(enabledKey) == 'true';
    hour.value = _readInt(hourKey) ?? defaultHour;
    minute.value = _readInt(minuteKey) ?? defaultMinute;
    if (_service.initError != null) {
      notice.value =
          'Bu cihazda bildirimler kullanılamıyor; hatırlatma kapalı kaldı.';
    }
  }

  int? _readInt(String key) {
    final raw = _preferencesBox.get(key);
    return raw == null ? null : int.tryParse(raw);
  }

  String get timeLabel =>
      '${hour.value.toString().padLeft(2, '0')}:'
      '${minute.value.toString().padLeft(2, '0')}';

  /// Turns the reminder on/off. Enabling requests permission first and only
  /// persists after a successful schedule. Fails softly with a notice.
  Future<bool> setEnabled(
    bool value, {
    required int dueCount,
    required int estimatedMinutes,
  }) async {
    if (value == enabled.value) return true;
    if (value) {
      final granted = await _service.requestPermission();
      if (!granted) {
        notice.value =
            'Bildirim izni alınamadı; hatırlatma kapalı kaldı. Uygulama '
            'ayarlarından izin verip tekrar deneyebilirsin.';
        return false;
      }
      final scheduled = await _service.scheduleDailyReminder(
        hour: hour.value,
        minute: minute.value,
        dueCount: dueCount,
        estimatedMinutes: estimatedMinutes,
      );
      if (!scheduled) {
        notice.value =
            'Hatırlatma planlanamadı; cihaz bildirimleri desteklemiyor '
            'olabilir.';
        return false;
      }
      enabled.value = true;
      notice.value = '';
      await _preferencesBox.put(enabledKey, 'true');
      return true;
    }
    await _service.cancelDailyReminder();
    enabled.value = false;
    notice.value = '';
    await _preferencesBox.put(enabledKey, 'false');
    return true;
  }

  /// Updates the reminder time and, when enabled, re-schedules with the same
  /// content (schedule/replace on the same id).
  Future<void> setTime({
    required int hourOfDay,
    required int minuteOfDay,
    required int dueCount,
    required int estimatedMinutes,
  }) async {
    if (hourOfDay == hour.value && minuteOfDay == minute.value) return;
    hour.value = hourOfDay;
    minute.value = minuteOfDay;
    await _preferencesBox.putAll({
      hourKey: '$hourOfDay',
      minuteKey: '$minuteOfDay',
    });
    if (enabled.value) {
      await _service.scheduleDailyReminder(
        hour: hourOfDay,
        minute: minuteOfDay,
        dueCount: dueCount,
        estimatedMinutes: estimatedMinutes,
      );
    }
  }

  /// Re-syncs the reminder with today's workload (called on app start and
  /// after a completed session). Never shows a zero-work notification: a
  /// `dueCount <= 0` cancels the existing reminder instead.
  Future<void> refreshReminder({
    required int dueCount,
    required int estimatedMinutes,
  }) async {
    if (!enabled.value) return;
    if (dueCount <= 0) {
      await _service.cancelDailyReminder();
      return;
    }
    await _service.scheduleDailyReminder(
      hour: hour.value,
      minute: minute.value,
      dueCount: dueCount,
      estimatedMinutes: estimatedMinutes,
    );
  }
}
