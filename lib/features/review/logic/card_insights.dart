import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/card_review_state.dart';

/// Deterministic, approximate insight metrics derived from the SM-2 state.
/// These are heuristics for guidance only and are never presented as a
/// precise scientific measurement.

/// Forgetting risk assigned to cards that have never been reviewed.
const double newCardForgettingRisk = 0.40;

/// Risk at or above this value is considered "at risk" in the UI.
const double atRiskThreshold = 0.60;

/// A card is "new" until it has been reviewed at least once.
bool isNewCard(CardReviewState? state) =>
    state == null || state.lastReviewedAt == null;

/// Whole days the card is late, relative to its due date (0 when not late).
int daysOverdue(CardReviewState state, DateTime now) {
  final today = startOfDay(now);
  final due = startOfDay(state.nextReviewDate);
  return today.isAfter(due) ? daysBetween(due, today) : 0;
}

double _normalizedEase(double easeFactor) =>
    math.max(0.0, math.min(1.0, (easeFactor - 1.3) / (3.0 - 1.3)));

/// Approximate 0–100 memory strength derived from the SM-2 state.
///
/// Combines a saturating *stability* term (repetitions + ease factor) with an
/// exponential *retrievability* decay since the last review relative to the
/// scheduled interval. A never-reviewed card has strength 0 because nothing
/// has been committed to memory yet.
double memoryStrength(CardReviewState? state, DateTime now) {
  if (isNewCard(state)) return 0;
  final s = state!;
  final interval = s.intervalDays < 1 ? 1 : s.intervalDays;
  final daysSinceReview = math.max(0, daysBetween(s.lastReviewedAt!, now));
  final elapsedRatio = daysSinceReview / interval;
  final stability =
      (1 - math.exp(-s.repetitions / 3.5)) *
      (0.5 + 0.5 * _normalizedEase(s.easeFactor));
  final retrievability = math.exp(-1.3 * elapsedRatio);
  return math.max(0.0, math.min(100.0, 100 * stability * retrievability));
}

/// Deterministic 0–1 forgetting risk from delay, ease, learning stage and
/// how much of the interval has elapsed.
double forgettingRisk(CardReviewState? state, DateTime now) {
  if (isNewCard(state)) return newCardForgettingRisk;
  final s = state!;
  final interval = s.intervalDays < 1 ? 1 : s.intervalDays;
  final lateRatio = daysOverdue(s, now) / interval;
  final easeTerm = 1 - _normalizedEase(s.easeFactor);
  final learningTerm = s.repetitions <= 2 ? 0.15 : 0.0;
  final overdueTerm = lateRatio / (lateRatio + 1.5);
  return math.max(
    0.0,
    math.min(1.0, 0.45 * easeTerm + 0.40 * overdueTerm + learningTerm),
  );
}

enum MemoryStrengthBand { weak, medium, strong }

MemoryStrengthBand memoryStrengthBand(double strength) => strength >= 60
    ? MemoryStrengthBand.strong
    : strength >= 35
    ? MemoryStrengthBand.medium
    : MemoryStrengthBand.weak;

enum RiskBand { low, medium, high }

RiskBand forgettingRiskBand(double risk) => risk >= atRiskThreshold
    ? RiskBand.high
    : risk >= 0.35
    ? RiskBand.medium
    : RiskBand.low;
