import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../review/logic/card_insights.dart';
import '../../review/logic/quick_review.dart';
import '../data/models/learning_goal.dart';

/// Daily review capacity used to cap the recommended plan.
const int learningGoalDailyCapacityCards = 50;

/// Default exam-goal pacing: how many days ahead to smooth the workload.
const int learningGoalSmoothingDays = 3;

/// Immutable daily study plan for a [LearningGoal], derived purely from the
/// goal, the relevant cards and their review states.
class LearningGoalPlan {
  const LearningGoalPlan({
    required this.daysRemaining,
    required this.isPastExam,
    required this.isExamToday,
    required this.totalCards,
    required this.newCount,
    required this.reviewedCount,
    required this.dueCount,
    required this.atRiskCount,
    required this.averageMemoryStrength,
    required this.lowRiskCount,
    required this.mediumRiskCount,
    required this.highRiskCount,
    required this.recommendedCardsToday,
    required this.recommendedMinutesToday,
    required this.progress,
  });

  /// Whole days from today to the exam date. Negative when the exam is past.
  final int daysRemaining;

  /// Exam date is strictly before today.
  final bool isPastExam;

  /// Exam date is today (same calendar day).
  final bool isExamToday;

  final int totalCards;
  final int newCount;
  final int reviewedCount;
  final int dueCount;
  final int atRiskCount;

  /// Mean 0–100 memory strength over reviewed cards (0 when none).
  final double averageMemoryStrength;

  final int lowRiskCount;
  final int mediumRiskCount;
  final int highRiskCount;

  /// Recommended card count to study today (capped by daily capacity).
  final int recommendedCardsToday;

  /// Estimated minutes for [recommendedCardsToday].
  final int recommendedMinutesToday;

  /// Fraction of the relevant cards already studied at least once.
  final double progress;

  String get countdownLabel {
    if (isPastExam) return 'Sınav tarihi geçti';
    if (isExamToday) return 'Sınav bugün';
    if (daysRemaining == 1) return 'Yarın sınav';
    return 'Sınava $daysRemaining gün';
  }
}

/// Plans today's study for a [LearningGoal] over its relevant decks.
///
/// Past dates and exam-today are handled calmly: a past exam yields a zero
/// recommendation (there is nothing to "catch up" to, and no blaming
/// language), while an exam today recommends the remaining relevant cards
/// capped by the daily capacity.
LearningGoalPlan planLearningGoal({
  required LearningGoal goal,
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
  int dailyCapacityCards = learningGoalDailyCapacityCards,
  Set<String>? tagFilter,
}) {
  final reference = now ?? DateTime.now();
  final today = startOfDay(reference);
  final examDay = startOfDay(goal.examDate);
  final daysRemaining = daysBetween(today, examDay);
  final isPastExam = examDay.isBefore(today);
  final isExamToday = isSameDay(today, examDay);

  final deckSet = goal.deckIds.toSet();
  final relevant = cards.where((card) {
    if (!deckSet.contains(card.deckId)) return false;
    if (tagFilter != null && !card.tags.any(tagFilter.contains)) return false;
    return true;
  }).toList();

  var newCount = 0;
  var reviewedCount = 0;
  var dueCount = 0;
  var atRisk = 0;
  var strengthSum = 0.0;
  var low = 0;
  var medium = 0;
  var high = 0;

  for (final card in relevant) {
    final state = stateOf(card.id);
    if (isNewCard(state)) {
      newCount += 1;
      dueCount += 1;
      continue;
    }
    reviewedCount += 1;
    final risk = forgettingRisk(state, reference);
    final strength = memoryStrength(state, reference);
    strengthSum += strength;
    switch (forgettingRiskBand(risk)) {
      case RiskBand.low:
        low += 1;
      case RiskBand.medium:
        medium += 1;
      case RiskBand.high:
        high += 1;
        atRisk += 1;
    }
    if (state!.nextReviewDate.isBefore(startOfNextDay(reference))) {
      dueCount += 1;
    }
  }

  final total = relevant.length;
  final averageStrength = reviewedCount == 0
      ? 0.0
      : strengthSum / reviewedCount;

  final remainingDays = math.max(1, daysRemaining);
  final rawRecommended = total == 0
      ? 0
      : isPastExam
      ? 0
      : (total / math.max(1, remainingDays)).ceil();
  final recommended = math
      .min(rawRecommended, dailyCapacityCards)
      .clamp(0, math.max(0, total))
      .toInt();

  return LearningGoalPlan(
    daysRemaining: daysRemaining,
    isPastExam: isPastExam,
    isExamToday: isExamToday,
    totalCards: total,
    newCount: newCount,
    reviewedCount: reviewedCount,
    dueCount: dueCount,
    atRiskCount: atRisk,
    averageMemoryStrength: averageStrength,
    lowRiskCount: low,
    mediumRiskCount: medium,
    highRiskCount: high,
    recommendedCardsToday: recommended,
    recommendedMinutesToday: recommended == 0
        ? 0
        : math.max(1, (recommended * reviewSecondsPerCard) ~/ 60),
    progress: total == 0 ? 0.0 : reviewedCount / total,
  );
}
