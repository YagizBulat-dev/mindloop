import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/review/logic/difficulty_override.dart';

void main() {
  final base = CardReviewState(
    cardId: 'c1',
    easeFactor: 2.5,
    intervalDays: 10,
    repetitions: 3,
    nextReviewDate: DateTime(2026, 8, 20),
    lastReviewedAt: DateTime(2026, 8, 10),
  );

  test('override sets custom easeFactor and marks hard flag', () {
    final result = applyManualDifficultyOverride(base, 1.8);
    expect(result.easeFactor, 1.8);
    expect(result.isManuallyMarkedHard, isTrue);
  });

  test('override preserves all other fields', () {
    final result = applyManualDifficultyOverride(base, 2.0);
    expect(result.cardId, base.cardId);
    expect(result.intervalDays, base.intervalDays);
    expect(result.repetitions, base.repetitions);
    expect(result.nextReviewDate, base.nextReviewDate);
    expect(result.lastReviewedAt, base.lastReviewedAt);
    expect(result.snoozedUntil, base.snoozedUntil);
  });

  test('easeFactor is clamped to upper bound 3.0', () {
    final result = applyManualDifficultyOverride(base, 5.0);
    expect(result.easeFactor, 3.0);
  });

  test('easeFactor is clamped to lower bound 1.3', () {
    final result = applyManualDifficultyOverride(base, 0.5);
    expect(result.easeFactor, 1.3);
  });

  test('does not mutate the original state', () {
    applyManualDifficultyOverride(base, 1.5);
    expect(base.easeFactor, 2.5);
    expect(base.isManuallyMarkedHard, isFalse);
  });

  test('preserves snoozedUntil when present on original', () {
    final snoozed = CardReviewState(
      cardId: 'c2',
      nextReviewDate: DateTime(2026, 8, 15),
      snoozedUntil: DateTime(2026, 8, 22),
    );
    final result = applyManualDifficultyOverride(snoozed, 2.0);
    expect(result.snoozedUntil, DateTime(2026, 8, 22));
  });
}
