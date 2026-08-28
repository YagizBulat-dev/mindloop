import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/logic/spaced_repetition.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  CardReviewState initial() =>
      CardReviewState(cardId: 'card-1', nextReviewDate: now);

  test('again resets repetitions and schedules one day', () {
    final current = CardReviewState(
      cardId: 'card-1',
      repetitions: 5,
      intervalDays: 30,
      nextReviewDate: now,
    );
    final next = calculateNextReview(
      current: current,
      quality: ReviewQuality.again,
      reviewedAt: now,
    );
    expect(next.repetitions, 0);
    expect(next.intervalDays, 1);
    expect(next.nextReviewDate, now.add(const Duration(days: 1)));
  });

  test('first successful review uses one day interval', () {
    final next = calculateNextReview(
      current: initial(),
      quality: ReviewQuality.good,
      reviewedAt: now,
    );
    expect(next.repetitions, 1);
    expect(next.intervalDays, 1);
  });

  test('second successful review uses six day interval', () {
    final current = CardReviewState(
      cardId: 'card-1',
      repetitions: 1,
      intervalDays: 1,
      nextReviewDate: now,
    );
    final next = calculateNextReview(
      current: current,
      quality: ReviewQuality.good,
      reviewedAt: now,
    );
    expect(next.repetitions, 2);
    expect(next.intervalDays, 6);
  });

  test('later successful review multiplies interval by ease factor', () {
    final current = CardReviewState(
      cardId: 'card-1',
      repetitions: 2,
      intervalDays: 6,
      easeFactor: 2.5,
      nextReviewDate: now,
    );
    final next = calculateNextReview(
      current: current,
      quality: ReviewQuality.good,
      reviewedAt: now,
    );
    expect(next.intervalDays, 15);
    expect(next.repetitions, 3);
  });

  test('easy quality increases ease factor', () {
    final next = calculateNextReview(
      current: initial(),
      quality: ReviewQuality.easy,
      reviewedAt: now,
    );
    expect(next.easeFactor, closeTo(2.6, .0001));
  });

  test('hard quality reduces ease factor', () {
    final next = calculateNextReview(
      current: initial(),
      quality: ReviewQuality.hard,
      reviewedAt: now,
    );
    expect(next.easeFactor, closeTo(2.36, .0001));
  });

  test('ease factor never drops below 1.3', () {
    final current = CardReviewState(
      cardId: 'card-1',
      easeFactor: 1.3,
      nextReviewDate: now,
    );
    final next = calculateNextReview(
      current: current,
      quality: ReviewQuality.again,
      reviewedAt: now,
    );
    expect(next.easeFactor, 1.3);
  });

  test('extreme interval * ease is clamped to the 36500 day upper bound', () {
    final current = CardReviewState(
      cardId: 'card-1',
      repetitions: 3,
      intervalDays: 30000,
      easeFactor: 3.0,
      nextReviewDate: now,
    );
    final next = calculateNextReview(
      current: current,
      quality: ReviewQuality.easy,
      reviewedAt: now,
    );
    expect(next.intervalDays, 36500);
  });

  test('calculation does not mutate current state', () {
    final current = initial();
    calculateNextReview(
      current: current,
      quality: ReviewQuality.good,
      reviewedAt: now,
    );
    expect(current.repetitions, 0);
    expect(current.intervalDays, 0);
    expect(current.lastReviewedAt, isNull);
  });
}
