import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import 'card_insights.dart';

/// Average seconds a card takes in a review session (read + answer + rate).
const int reviewSecondsPerCard = 18;

/// Card count for a rescue session.
const int rescueSessionSize = 10;

/// Due cards at or above this count are considered a serious backlog.
const int seriousBacklogThreshold = 30;

/// Immutable summary of today's due workload.
class TodaySummary {
  const TodaySummary({
    required this.total,
    required this.newCount,
    required this.reviewCount,
    required this.atRiskCount,
    required this.seriousBacklog,
  });

  final int total;
  final int newCount;
  final int reviewCount;

  /// Due cards whose deterministic forgetting risk is at or above the
  /// [atRiskThreshold].
  final int atRiskCount;

  final bool seriousBacklog;

  int get estimatedSeconds => estimateReviewSeconds(total);
}

/// Deterministic priority score used to order Quick Review, rescue and
/// Learning Autopilot sessions. Newer/unreviewed cards rank by how long they
/// have been waiting; reviewed cards rank by a fixed blend of forgetting
/// risk, lateness, learning stage and memory fragility (lower strength ranks
/// first). The blend is bounded and fully deterministic, so the same inputs
/// always produce the same order with no duplicates.
double priorityScore(AppCard card, CardReviewState? state, DateTime now) {
  if (isNewCard(state)) {
    final waitingDays = math.max(
      0,
      daysBetween(startOfDay(card.createdAt), startOfDay(now)),
    );
    return 0.30 + 0.02 * math.min(waitingDays, 10);
  }
  final s = state!;
  final interval = s.intervalDays < 1 ? 1 : s.intervalDays;
  final lateRatio = math.min(1.0, daysOverdue(s, now) / interval);
  final learningBoost = s.repetitions <= 1 ? 1.0 : 0.0;
  final fragility = 1.0 - memoryStrength(s, now) / 100.0;
  return (0.45 * forgettingRisk(s, now) +
      0.25 * lateRatio +
      0.15 * learningBoost +
      0.15 * fragility);
}

/// Selects the highest-priority due cards, capped by [limit] (or all when
/// [limit] is null). Never takes "the first N": ordering is deterministic and
/// driven by delay, learning stage and forgetting risk.
List<AppCard> selectQuickReviewCards({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
  int? limit,
}) {
  final reference = now ?? DateTime.now();
  final tomorrow = startOfNextDay(reference);
  final due =
      cards
          .where((card) {
            final state = stateOf(card.id);
            return state == null || state.nextReviewDate.isBefore(tomorrow);
          })
          .map(
            (card) => (
              card: card,
              score: priorityScore(card, stateOf(card.id), reference),
            ),
          )
          .toList()
        ..sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          if (byScore != 0) return byScore;
          final aDue = stateOf(a.card.id)?.nextReviewDate ?? a.card.createdAt;
          final bDue = stateOf(b.card.id)?.nextReviewDate ?? b.card.createdAt;
          return aDue.compareTo(bDue);
        });
  final selected = limit != null && limit > 0 && due.length > limit
      ? due.take(limit)
      : due;
  return selected.map((entry) => entry.card).toList(growable: false);
}

/// Builds today's summary over the whole card set using the same due
/// boundary (before the start of the next day) as the review flow.
TodaySummary computeTodaySummary({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final tomorrow = startOfNextDay(reference);
  var total = 0;
  var newCount = 0;
  var reviewCount = 0;
  var atRisk = 0;
  for (final card in cards) {
    final state = stateOf(card.id);
    if (state != null && !state.nextReviewDate.isBefore(tomorrow)) continue;
    total += 1;
    if (isNewCard(state)) {
      newCount += 1;
    } else {
      reviewCount += 1;
      if (forgettingRisk(state, reference) >= atRiskThreshold) atRisk += 1;
    }
  }
  return TodaySummary(
    total: total,
    newCount: newCount,
    reviewCount: reviewCount,
    atRiskCount: atRisk,
    seriousBacklog: total >= seriousBacklogThreshold,
  );
}

int estimateReviewSeconds(int cardCount) => cardCount * reviewSecondsPerCard;

/// Compact Turkish duration label such as "~2 sn" or "~3 dk".
String formatEstimatedDuration(int seconds) {
  if (seconds < 60) return '~$seconds sn';
  return '~${(seconds / 60).ceil()} dk';
}
