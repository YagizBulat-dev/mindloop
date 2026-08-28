import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/features/notifications/controllers/notification_settings_controller.dart';
import 'package:mindloop/features/notifications/service/notification_service.dart';

/// In-memory fake that records every call so tests verify behaviour without
/// ever touching a platform channel.
class FakeNotificationService implements NotificationService {
  bool initResult = true;
  bool permissionResult = true;
  bool scheduleResult = true;
  bool cancelResult = true;
  String? initErrorValue;

  int initializeCalls = 0;
  int permissionCalls = 0;
  final List<({int hour, int minute, int dueCount, int estimatedMinutes})>
  scheduleCalls = [];
  int cancelCalls = 0;

  @override
  Future<bool> initialize() async {
    initializeCalls += 1;
    return initResult;
  }

  @override
  String? get initError => initErrorValue;

  @override
  bool get isReady => true;

  @override
  String? get lastError => null;

  @override
  Future<bool> requestPermission() async {
    permissionCalls += 1;
    return permissionResult;
  }

  @override
  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
    required int dueCount,
    required int estimatedMinutes,
  }) async {
    scheduleCalls.add((
      hour: hour,
      minute: minute,
      dueCount: dueCount,
      estimatedMinutes: estimatedMinutes,
    ));
    return scheduleResult;
  }

  @override
  Future<bool> cancelDailyReminder() async {
    cancelCalls += 1;
    return cancelResult;
  }
}

void main() {
  late Directory directory;
  late Box<String> preferencesBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp(
      'mindloop_notifications_test_',
    );
    Hive.init(directory.path);
    preferencesBox = await Hive.openBox<String>('preferences');
  });

  setUp(() async {
    await preferencesBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  NotificationSettingsController build(FakeNotificationService service) =>
      NotificationSettingsController(preferencesBox, service)..onInit();

  test('is off by default and loads persisted settings', () {
    final service = FakeNotificationService();
    final controller = build(service);
    expect(controller.enabled.value, isFalse);
    expect(controller.hour.value, NotificationSettingsController.defaultHour);
    expect(
      controller.minute.value,
      NotificationSettingsController.defaultMinute,
    );
  });

  test(
    'setEnabled(true) requests permission, schedules and persists',
    () async {
      final service = FakeNotificationService();
      final controller = build(service);

      final ok = await controller.setEnabled(
        true,
        dueCount: 8,
        estimatedMinutes: 3,
      );

      expect(ok, isTrue);
      expect(service.permissionCalls, 1);
      expect(service.scheduleCalls, hasLength(1));
      expect(service.scheduleCalls.single.dueCount, 8);
      expect(service.scheduleCalls.single.estimatedMinutes, 3);
      expect(controller.enabled.value, isTrue);
      expect(preferencesBox.get('daily_reminder_enabled'), 'true');

      // A fresh controller reads the persisted value.
      final reloaded = build(FakeNotificationService());
      expect(reloaded.enabled.value, isTrue);
    },
  );

  test('denied permission keeps the reminder off with a notice', () async {
    final service = FakeNotificationService()..permissionResult = false;
    final controller = build(service);

    final ok = await controller.setEnabled(
      true,
      dueCount: 5,
      estimatedMinutes: 2,
    );

    expect(ok, isFalse);
    expect(controller.enabled.value, isFalse);
    expect(service.scheduleCalls, isEmpty);
    expect(controller.notice.value, isNotEmpty);
  });

  test('scheduling failure keeps the reminder off with a notice', () async {
    final service = FakeNotificationService()..scheduleResult = false;
    final controller = build(service);

    final ok = await controller.setEnabled(
      true,
      dueCount: 5,
      estimatedMinutes: 2,
    );

    expect(ok, isFalse);
    expect(controller.enabled.value, isFalse);
    expect(controller.notice.value, isNotEmpty);
  });

  test('setEnabled(false) cancels and persists off', () async {
    final service = FakeNotificationService();
    final controller = build(service);
    await controller.setEnabled(true, dueCount: 3, estimatedMinutes: 1);

    final ok = await controller.setEnabled(
      false,
      dueCount: 3,
      estimatedMinutes: 1,
    );

    expect(ok, isTrue);
    expect(service.cancelCalls, 1);
    expect(controller.enabled.value, isFalse);
    expect(preferencesBox.get('daily_reminder_enabled'), 'false');
  });

  test('setTime persists and re-schedules when enabled', () async {
    final service = FakeNotificationService();
    final controller = build(service);
    await controller.setEnabled(true, dueCount: 4, estimatedMinutes: 1);

    await controller.setTime(
      hourOfDay: 21,
      minuteOfDay: 15,
      dueCount: 6,
      estimatedMinutes: 2,
    );

    expect(controller.hour.value, 21);
    expect(controller.minute.value, 15);
    expect(preferencesBox.get('daily_reminder_hour'), '21');
    expect(service.scheduleCalls.last.hour, 21);
    expect(service.scheduleCalls.last.minute, 15);
  });

  test('setTime does not re-schedule when disabled', () async {
    final service = FakeNotificationService();
    final controller = build(service);

    await controller.setTime(
      hourOfDay: 8,
      minuteOfDay: 30,
      dueCount: 2,
      estimatedMinutes: 1,
    );

    expect(service.scheduleCalls, isEmpty);
    expect(controller.hour.value, 8);
  });

  test('refreshReminder is a no-op while disabled', () async {
    final service = FakeNotificationService();
    final controller = build(service);

    await controller.refreshReminder(dueCount: 10, estimatedMinutes: 3);

    expect(service.scheduleCalls, isEmpty);
    expect(service.cancelCalls, 0);
  });

  test('refreshReminder cancels when nothing is due (no spam)', () async {
    final service = FakeNotificationService();
    final controller = build(service);
    await controller.setEnabled(true, dueCount: 3, estimatedMinutes: 1);

    await controller.refreshReminder(dueCount: 0, estimatedMinutes: 0);

    expect(service.cancelCalls, 1);
    expect(service.scheduleCalls, hasLength(1)); // only the initial enable
  });

  test('refreshReminder re-schedules with the fresh workload', () async {
    final service = FakeNotificationService();
    final controller = build(service);
    await controller.setEnabled(true, dueCount: 3, estimatedMinutes: 1);

    await controller.refreshReminder(dueCount: 7, estimatedMinutes: 2);

    expect(service.scheduleCalls.last.dueCount, 7);
    expect(service.scheduleCalls.last.estimatedMinutes, 2);
  });

  test('a service init error is reported as a calm notice', () {
    final service = FakeNotificationService()..initErrorValue = 'plugin failed';
    final controller = build(service);
    expect(controller.notice.value, isNotEmpty);
  });
}
