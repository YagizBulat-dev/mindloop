import 'package:hive/hive.dart';

part 'daily_goal.g.dart';

/// How the user's daily goal is measured.
enum DailyGoalMode {
  /// A target number of reviewed cards per day.
  cards,

  /// A target number of study minutes per day. Minutes are derived from the
  /// shared per-card time estimate, so they remain fully offline and
  /// deterministic.
  minutes,
}

/// Typed daily goal. Replaces the legacy primitive `daily_goal_cards` int
/// while staying backward compatible: the old value is read as a fallback
/// and card-mode goals are still mirrored to the legacy key.
@HiveType(typeId: 3)
class DailyGoal extends HiveObject {
  DailyGoal({required this.mode, required this.value});

  @HiveField(0)
  DailyGoalMode mode;

  @HiveField(1)
  int value;

  String get unitLabel => mode == DailyGoalMode.cards ? 'kart' : 'dk';

  DailyGoal copyWith({DailyGoalMode? mode, int? value}) =>
      DailyGoal(mode: mode ?? this.mode, value: value ?? this.value);
}
