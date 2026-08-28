import 'dart:math' as math;

import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import 'quick_review.dart';

/// Time budgets (in minutes) offered by the Learning Autopilot on the home
/// screen. These are time-based smart sessions: each budget is converted to a
/// card count using the same per-card estimate as the rest of the app, and the
/// cards are picked with the deterministic risk/due/strength/new priority.
const List<int> quickSessionMinutes = [5, 10, 15];

/// Number of cards that fit into a [minutes]-long smart session, using the
/// shared [reviewSecondsPerCard] estimate. Always at least 1 for a positive
/// budget, 0 for a non-positive one.
int cardsForTimeBudget(int minutes) {
  if (minutes <= 0) return 0;
  return math.max(1, (minutes * 60 / reviewSecondsPerCard).floor());
}

/// A pure, immutable study session plan produced by the Learning Autopilot.
///
/// The plan is fully derived from the due workload and the requested time
/// budget: it never mutates state and never depends on wall-clock side
/// effects (a [now] can be injected for deterministic tests).
class SessionPlan {
  const SessionPlan({
    required this.minutes,
    required this.cardCount,
    required this.estimatedSeconds,
    required this.cards,
  });

  /// Requested time budget in minutes (0 when nothing was due).
  final int minutes;

  /// How many cards ended up in the plan (may be less than the budget allows
  /// when fewer due cards exist).
  final int cardCount;

  /// Estimated total review seconds for [cards].
  final int estimatedSeconds;

  /// The selected cards, ordered by descending priority. Contains no
  /// duplicates: each card appears at most once.
  final List<AppCard> cards;
}

/// Plans a time-budgeted smart session over the whole card set.
///
/// Uses the same deterministic, duplicate-free prioritization as Quick Review
/// ([selectQuickReviewCards]) and caps the result to the number of cards that
/// fit inside [minutes] of estimated review time. Cards due after the start
/// of the next day are never included.
SessionPlan planTimeBudgetSession({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  required int minutes,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final budget = cardsForTimeBudget(minutes);
  if (budget <= 0) {
    return SessionPlan(
      minutes: minutes,
      cardCount: 0,
      estimatedSeconds: 0,
      cards: const [],
    );
  }
  final selected = selectQuickReviewCards(
    cards: cards,
    stateOf: stateOf,
    now: reference,
    limit: budget,
  );
  return SessionPlan(
    minutes: minutes,
    cardCount: selected.length,
    estimatedSeconds: estimateReviewSeconds(selected.length),
    cards: selected,
  );
}

/// Builds a combined 5/10/15-minute plan for display purposes: the smartest
/// available budget for the current workload is the largest one whose card
/// count does not exceed the total due count, falling back to the smallest.
/// Purely informative; sessions are started via [planTimeBudgetSession].
int recommendedBudgetMinutes(int dueTotal) {
  if (dueTotal <= 0) return 0;
  for (final minutes in quickSessionMinutes.reversed) {
    if (cardsForTimeBudget(minutes) <= dueTotal) return minutes;
  }
  return quickSessionMinutes.first;
}
