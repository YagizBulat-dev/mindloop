import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/reactive/due_count_revision.dart';
import '../../../core/utils/date_utils.dart';
import '../data/models/daily_goal.dart';
import '../logic/daily_goal_logic.dart';

class DailyGoalController extends GetxController {
  DailyGoalController(
    this._goalBox,
    this._reviewLogBox,
    this._dueCountRevision, [
    this._typedGoalBox,
  ]) : _dailyGoal = _loadGoal(_goalBox, _typedGoalBox).obs;

  static const int defaultCardGoal = 10;
  static const List<int> availableGoals = [5, 10, 20, 30];
  static const List<int> availableMinuteGoals = [5, 10, 15, 30];

  /// Legacy `Box<int>` holding `daily_goal_cards` (kept for migration and
  /// for existing stats consumers that still read the primitive).
  final Box<int> _goalBox;
  final Box<int> _reviewLogBox;
  final DueCountRevision _dueCountRevision;

  /// Optional typed box. When null (e.g. tests), the controller behaves
  /// exactly like the old primitive-based version.
  final Box<DailyGoal>? _typedGoalBox;

  final Rx<DailyGoal> _dailyGoal;

  DailyGoal get dailyGoal => _dailyGoal.value;

  /// Numeric value of the current goal (card count or minutes).
  int get goalValue => _dailyGoal.value.value;

  DailyGoalMode get goalMode => _dailyGoal.value.mode;

  int get goal => goalValue;

  /// Migration helper: typed value wins, then the legacy `daily_goal_cards`
  /// int is read as a cards-mode goal, then the default applies. Old user
  /// data is never lost.
  static DailyGoal _loadGoal(Box<int> legacyBox, Box<DailyGoal>? typedBox) {
    final typed = typedBox?.get(AppConstants.dailyGoalModelKey);
    if (typed != null) return typed;
    final legacy = legacyBox.get(AppConstants.dailyGoalKey);
    if (legacy != null) {
      return DailyGoal(mode: DailyGoalMode.cards, value: legacy);
    }
    return DailyGoal(mode: DailyGoalMode.cards, value: defaultCardGoal);
  }

  int completedToday({DateTime? now}) {
    _dueCountRevision.revision.value;
    return _reviewLogBox.get(dayKey(now ?? DateTime.now())) ?? 0;
  }

  /// Estimated whole minutes studied today (from the shared per-card time).
  int estimatedMinutesToday({DateTime? now}) =>
      estimatedMinutesFromCards(completedToday(now: now));

  DailyGoalProgress progress({DateTime? now}) => computeDailyGoalProgress(
    goal: _dailyGoal.value,
    completedCards: completedToday(now: now),
  );

  bool isCompleted({DateTime? now}) => progress(now: now).isCompleted;

  /// Sets a card-count goal and mirrors the primitive to the legacy key so
  /// existing consumers (and future stats reads) stay consistent.
  Future<void> setCardGoal(int value) =>
      setDailyGoal(DailyGoal(mode: DailyGoalMode.cards, value: value));

  /// Sets a minute-based goal.
  Future<void> setMinuteGoal(int value) =>
      setDailyGoal(DailyGoal(mode: DailyGoalMode.minutes, value: value));

  Future<void> setDailyGoal(DailyGoal goal) async {
    if (goal.value <= 0) {
      throw ArgumentError.value(
        goal.value,
        'value',
        'Hedef değeri pozitif olmalı',
      );
    }
    if (_dailyGoal.value.mode == goal.mode &&
        _dailyGoal.value.value == goal.value) {
      return;
    }
    final previous = _dailyGoal.value;
    _dailyGoal.value = goal;
    try {
      if (_typedGoalBox != null) {
        await _typedGoalBox.put(AppConstants.dailyGoalModelKey, goal);
      }
      await _goalBox.put(
        AppConstants.dailyGoalKey,
        goal.mode == DailyGoalMode.cards ? goal.value : 0,
      );
      _dueCountRevision.invalidate();
    } catch (_) {
      _dailyGoal.value = previous;
      rethrow;
    }
  }
}
