import '../data/models/daily_goal.dart';

/// Shared seconds a reviewed card takes (mirrors `quick_review.dart` so the
/// goal logic stays independent of the review UI).
const int dailyGoalSecondsPerCard = 18;

/// Estimated whole study minutes derived from a reviewed-card count.
int estimatedMinutesFromCards(int cards) =>
    (cards * dailyGoalSecondsPerCard) ~/ 60;

/// Pure, immutable result of evaluating a [DailyGoal] against a day's
/// completed card count. Minutes goals use the shared per-card estimate, so
/// the whole calculation is deterministic and offline-friendly.
class DailyGoalProgress {
  const DailyGoalProgress({
    required this.mode,
    required this.completedCards,
    required this.completedUnits,
    required this.goalUnits,
    required this.progress,
    required this.isCompleted,
  });

  final DailyGoalMode mode;

  /// Cards actually reviewed today.
  final int completedCards;

  /// Completed units in the goal's own unit (cards or estimated minutes).
  final int completedUnits;

  /// The goal's target value in its own unit.
  final int goalUnits;

  /// Clamped 0..1 progress in goal units.
  final double progress;

  final bool isCompleted;
}

DailyGoalProgress computeDailyGoalProgress({
  required DailyGoal goal,
  required int completedCards,
}) {
  final completedUnits = goal.mode == DailyGoalMode.cards
      ? completedCards
      : estimatedMinutesFromCards(completedCards);
  final progress = goal.value <= 0
      ? 0.0
      : (completedUnits / goal.value).clamp(0.0, 1.0);
  return DailyGoalProgress(
    mode: goal.mode,
    completedCards: completedCards,
    completedUnits: completedUnits,
    goalUnits: goal.value,
    progress: progress,
    isCompleted: goal.value > 0 && completedUnits >= goal.value,
  );
}

/// Calm, non-judgmental message describing today's progress.
String dailyGoalStatusText(DailyGoalProgress progress) {
  if (progress.isCompleted) {
    return 'Günlük hedef tamamlandı. Bugünkü emeğin yeterli.';
  }
  final unit = progress.mode == DailyGoalMode.cards ? 'kart' : 'dk';
  return 'Günlük hedef: ${progress.completedUnits} / ${progress.goalUnits} $unit';
}
