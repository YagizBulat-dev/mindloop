import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/constants/app_constants.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/goals/controllers/daily_goal_controller.dart';
import 'package:mindloop/features/goals/data/models/daily_goal.dart';
import 'package:mindloop/features/goals/data/models/daily_goal_mode_adapter.dart';

void main() {
  late Directory directory;
  late Box<int> goalBox;
  late Box<int> logBox;
  late Box<DailyGoal> typedGoalBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_goal_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(DailyGoalModeAdapter());
    Hive.registerAdapter(DailyGoalAdapter());
    goalBox = await Hive.openBox<int>('goal');
    logBox = await Hive.openBox<int>('goal-logs');
    typedGoalBox = await Hive.openBox<DailyGoal>('goal-settings');
  });

  setUp(() async {
    await goalBox.clear();
    await logBox.clear();
    await typedGoalBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'card goal defaults, persists, and progress uses local day log',
    () async {
      final revision = DueCountRevision();
      final controller = DailyGoalController(
        goalBox,
        logBox,
        revision,
        typedGoalBox,
      );
      final now = DateTime(2026, 8, 14, 23, 30);

      expect(controller.dailyGoal.value, 10);
      expect(controller.goalValue, 10);
      await controller.setCardGoal(20);
      await logBox.put('2026-08-14', 7);
      revision.invalidate();

      expect(typedGoalBox.get(AppConstants.dailyGoalModelKey)?.value, 20);
      expect(goalBox.get(AppConstants.dailyGoalKey), 20);
      expect(controller.completedToday(now: now), 7);
      final progress = controller.progress(now: now);
      expect(progress.completedCards, 7);
      expect(progress.goalUnits, 20);
      expect(progress.progress, closeTo(.35, .0001));
      expect(progress.isCompleted, isFalse);
      expect(controller.isCompleted(now: now), isFalse);

      final reloaded = DailyGoalController(
        goalBox,
        logBox,
        revision,
        typedGoalBox,
      );
      expect(reloaded.dailyGoal.value, 20);
      expect(reloaded.goalMode, DailyGoalMode.cards);
    },
  );

  test('progress is capped and unsupported values are rejected', () async {
    final controller = DailyGoalController(
      goalBox,
      logBox,
      DueCountRevision(),
      typedGoalBox,
    );
    final now = DateTime(2026, 8, 14);
    await logBox.put('2026-08-14', 15);

    expect(controller.progress(now: now).progress, 1);
    expect(controller.isCompleted(now: now), isTrue);
    expect(() => controller.setCardGoal(0), throwsArgumentError);
    expect(() => controller.setMinuteGoal(-5), throwsArgumentError);
  });

  test(
    'minute goal computes progress from the per-card time estimate',
    () async {
      final controller = DailyGoalController(
        goalBox,
        logBox,
        DueCountRevision(),
        typedGoalBox,
      );
      final now = DateTime(2026, 8, 14);

      await controller.setMinuteGoal(10); // 10 minutes ≈ 33 cards
      await logBox.put('2026-08-14', 17);

      final progress = controller.progress(now: now);
      // 17 cards * 18s = 306s = 5 whole minutes.
      expect(progress.mode, DailyGoalMode.minutes);
      expect(progress.completedUnits, 5);
      expect(progress.goalUnits, 10);
      expect(progress.progress, closeTo(.5, .0001));
      expect(progress.isCompleted, isFalse);
      expect(controller.estimatedMinutesToday(now: now), 5);
      expect(goalBox.get(AppConstants.dailyGoalKey), 0); // mirror is neutral
      expect(
        typedGoalBox.get(AppConstants.dailyGoalModelKey)?.mode,
        DailyGoalMode.minutes,
      );
    },
  );

  test('day change resets completion for the new day', () async {
    final controller = DailyGoalController(
      goalBox,
      logBox,
      DueCountRevision(),
      typedGoalBox,
    );
    await logBox.put('2026-08-14', 12);

    expect(controller.isCompleted(now: DateTime(2026, 8, 14, 23, 59)), isTrue);
    expect(controller.completedToday(now: DateTime(2026, 8, 15, 0, 1)), 0);
    expect(controller.isCompleted(now: DateTime(2026, 8, 15, 0, 1)), isFalse);
  });

  test('legacy primitive value migrates as a cards-mode goal', () async {
    await goalBox.put(AppConstants.dailyGoalKey, 30);
    // typedGoalBox intentionally empty.

    final controller = DailyGoalController(
      goalBox,
      logBox,
      DueCountRevision(),
      typedGoalBox,
    );

    expect(controller.goalMode, DailyGoalMode.cards);
    expect(controller.goalValue, 30);
  });

  test('typed goal wins over the legacy primitive fallback', () async {
    await goalBox.put(AppConstants.dailyGoalKey, 30);
    await typedGoalBox.put(
      AppConstants.dailyGoalModelKey,
      DailyGoal(mode: DailyGoalMode.minutes, value: 15),
    );

    final controller = DailyGoalController(
      goalBox,
      logBox,
      DueCountRevision(),
      typedGoalBox,
    );

    expect(controller.goalMode, DailyGoalMode.minutes);
    expect(controller.goalValue, 15);
  });

  test('legacy box without typed box keeps working as before', () async {
    final controller = DailyGoalController(goalBox, logBox, DueCountRevision());
    final now = DateTime(2026, 8, 14, 23, 30);

    expect(controller.goalValue, 10);
    await controller.setCardGoal(20);
    await logBox.put('2026-08-14', 7);
    expect(goalBox.get(AppConstants.dailyGoalKey), 20);
    expect(controller.progress(now: now).progress, closeTo(.35, .0001));

    final reloaded = DailyGoalController(goalBox, logBox, DueCountRevision());
    expect(reloaded.goalValue, 20);
  });
}
