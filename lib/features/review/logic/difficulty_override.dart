import '../../decks/data/models/card_review_state.dart';

/// Applies a manual ease-factor override to a [CardReviewState], flagging it
/// so that the normal SM-2 adjustments can account for the user's explicit
/// difficulty rating.
///
/// Returns a **new** [CardReviewState] (immutable copy pattern) with:
/// - `easeFactor` set to [customEaseFactor] (clamped to SM-2 bounds 1.3–3.0)
/// - `isManuallyMarkedHard` set to `true`
///
/// This is intentionally a pure function — no side-effects, no Hive writes —
/// so it can be unit-tested trivially and composed inside controller methods
/// that handle persistence.
CardReviewState applyManualDifficultyOverride(
  CardReviewState state,
  double customEaseFactor,
) {
  final clamped = customEaseFactor.clamp(1.3, 3.0);
  return CardReviewState(
    cardId: state.cardId,
    easeFactor: clamped,
    intervalDays: state.intervalDays,
    repetitions: state.repetitions,
    nextReviewDate: state.nextReviewDate,
    lastReviewedAt: state.lastReviewedAt,
    snoozedUntil: state.snoozedUntil,
    isManuallyMarkedHard: true,
  );
}
