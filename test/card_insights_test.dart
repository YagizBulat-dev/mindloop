import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/review/logic/card_insights.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  CardReviewState reviewed({
    int repetitions = 5,
    double ease = 2.5,
    int interval = 10,
    DateTime? last,
    DateTime? due,
  }) => CardReviewState(
    cardId: 'card',
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    nextReviewDate: due ?? now,
    lastReviewedAt: last ?? now.subtract(const Duration(days: 5)),
  );

  test('new cards have zero memory strength and fixed moderate risk', () {
    expect(isNewCard(null), isTrue);
    expect(
      isNewCard(CardReviewState(cardId: 'c', nextReviewDate: now)),
      isTrue,
    );
    expect(memoryStrength(null, now), 0);
    expect(forgettingRisk(null, now), newCardForgettingRisk);
    expect(newCardForgettingRisk, lessThan(atRiskThreshold));
  });

  test('memory strength grows with repetitions and decays toward due', () {
    final fresh = reviewed(
      repetitions: 1,
      interval: 10,
      last: now.subtract(const Duration(days: 1)),
    );
    final mature = reviewed(
      repetitions: 10,
      interval: 30,
      last: now.subtract(const Duration(days: 1)),
    );
    final atDue = reviewed(
      repetitions: 10,
      interval: 30,
      last: now.subtract(const Duration(days: 30)),
    );

    expect(memoryStrength(fresh, now), lessThan(memoryStrength(mature, now)));
    expect(
      memoryStrength(mature, now),
      greaterThan(memoryStrength(atDue, now)),
    );
    expect(memoryStrength(mature, now), inInclusiveRange(0, 100));
  });

  test(
    'forgetting risk is low for healthy cards and high for overdue ones',
    () {
      final healthy = reviewed();
      final risky = reviewed(
        repetitions: 1,
        ease: 1.3,
        interval: 1,
        last: now.subtract(const Duration(days: 2)),
        due: now.subtract(const Duration(days: 2)),
      );

      expect(forgettingRisk(healthy, now), lessThan(atRiskThreshold));
      expect(forgettingRisk(risky, now), greaterThanOrEqualTo(atRiskThreshold));
      expect(forgettingRisk(risky, now), lessThanOrEqualTo(1));
    },
  );

  test('daysOverdue is zero before due and positive after', () {
    final future = reviewed(due: now.add(const Duration(days: 1)));
    final late = reviewed(
      due: now.subtract(const Duration(days: 4)),
      last: now.subtract(const Duration(days: 6)),
    );
    expect(daysOverdue(future, now), 0);
    expect(daysOverdue(late, now), 4);
  });

  test('memory and risk bands map thresholds', () {
    expect(memoryStrengthBand(80), MemoryStrengthBand.strong);
    expect(memoryStrengthBand(40), MemoryStrengthBand.medium);
    expect(memoryStrengthBand(10), MemoryStrengthBand.weak);
    expect(forgettingRiskBand(0.1), RiskBand.low);
    expect(forgettingRiskBand(0.45), RiskBand.medium);
    expect(forgettingRiskBand(0.8), RiskBand.high);
  });

  test(
    'memory strength and forgetting risk use day-granular lastReviewedAt across 23:59/00:01',
    () {
      final lastReviewed = DateTime(2026, 8, 14, 23, 59);
      final nowNextDay = DateTime(2026, 8, 15, 0, 1);

      final reviewed = CardReviewState(
        cardId: 'boundary-card',
        easeFactor: 2.5,
        intervalDays: 10,
        repetitions: 5,
        nextReviewDate: nowNextDay,
        lastReviewedAt: lastReviewed,
      );

      // daysBetween(startOfDay(Aug14 23:59), startOfDay(Aug15 00:01)) = 1
      // so elapsedRatio = 1/10 = 0.1, retrievability = exp(-1.3 * 0.1)
      final strength = memoryStrength(reviewed, nowNextDay);
      expect(strength, greaterThan(0));
      expect(strength, lessThan(100));

      final risk = forgettingRisk(reviewed, nowNextDay);
      expect(risk, inInclusiveRange(0, 1));

      // Compare with same card at 23:59 on the same day (0 elapsed days).
      final sameDayStrength = memoryStrength(reviewed, lastReviewed);
      // Same day = 0 elapsed ratio → higher retrievability → stronger.
      expect(sameDayStrength, greaterThanOrEqualTo(strength));
    },
  );
}
