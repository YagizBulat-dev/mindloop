import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/review/logic/learning_autopilot.dart';
import 'package:mindloop/features/review/logic/quick_review.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  AppCard card(String id, {String? deckId, DateTime? createdAt}) => AppCard(
    id: id,
    deckId: deckId ?? 'deck',
    front: id,
    back: 'back',
    createdAt: createdAt ?? now,
  );

  CardReviewState state(
    String cardId, {
    int repetitions = 3,
    double ease = 2.5,
    int interval = 10,
    DateTime? due,
    DateTime? last,
  }) => CardReviewState(
    cardId: cardId,
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    nextReviewDate: due ?? now,
    lastReviewedAt: last ?? now.subtract(const Duration(days: 5)),
  );

  group('cardsForTimeBudget', () {
    test('maps minutes to the number of cards that fit the estimate', () {
      expect(cardsForTimeBudget(1), 3); // 60/18 = 3.33 -> 3
      expect(cardsForTimeBudget(5), 16); // 300/18 = 16.66 -> 16
      expect(cardsForTimeBudget(10), 33); // 600/18 = 33.33 -> 33
      expect(cardsForTimeBudget(15), 50); // 900/18 = 50
    });

    test('non-positive budgets yield zero cards', () {
      expect(cardsForTimeBudget(0), 0);
      expect(cardsForTimeBudget(-5), 0);
    });
  });

  group('planTimeBudgetSession', () {
    test('caps the plan to the time budget and orders by priority', () {
      final cards = List.generate(40, (index) => card('c$index'));
      final states = {
        'c0': state(
          'c0',
          repetitions: 1,
          ease: 1.3,
          interval: 1,
          due: now.subtract(const Duration(days: 5)),
        ),
        'c1': state(
          'c1',
          repetitions: 1,
          ease: 1.4,
          interval: 2,
          due: now.subtract(const Duration(days: 3)),
        ),
      };
      final plan = planTimeBudgetSession(
        cards: cards,
        stateOf: (id) => states[id],
        minutes: 5,
        now: now,
      );

      expect(plan.minutes, 5);
      expect(plan.cardCount, cardsForTimeBudget(5));
      expect(plan.estimatedSeconds, plan.cardCount * reviewSecondsPerCard);
      expect(plan.cards.first.id, 'c0');
      // Duplicate-free: every planned card appears exactly once.
      expect(plan.cards.toSet().length, plan.cardCount);
    });

    test('returns every due card when the workload fits the budget', () {
      final cards = List.generate(6, (index) => card('c$index'));
      final plan = planTimeBudgetSession(
        cards: cards,
        stateOf: (_) => null,
        minutes: 15,
        now: now,
      );

      expect(plan.cardCount, 6);
      expect(plan.cards.map((c) => c.id).toSet(), {
        for (var i = 0; i < 6; i++) 'c$i',
      });
    });

    test('never includes cards due after the start of the next day', () {
      final dueToday = card('today');
      final dueTomorrow = card('tomorrow');
      final states = {
        'tomorrow': state('tomorrow', due: now.add(const Duration(days: 1))),
      };
      final plan = planTimeBudgetSession(
        cards: [dueToday, dueTomorrow],
        stateOf: (id) => states[id],
        minutes: 5,
        now: now,
      );

      expect(plan.cards.map((c) => c.id), ['today']);
      expect(plan.cardCount, 1);
    });

    test('is deterministic for identical inputs', () {
      final cards = List.generate(12, (index) => card('c$index'));
      final first = planTimeBudgetSession(
        cards: cards,
        stateOf: (_) => null,
        minutes: 5,
        now: now,
      );
      final second = planTimeBudgetSession(
        cards: cards,
        stateOf: (_) => null,
        minutes: 5,
        now: now,
      );

      expect(first.cards.map((c) => c.id), second.cards.map((c) => c.id));
      expect(first.cardCount, second.cardCount);
    });

    test('a zero budget yields an empty plan', () {
      final plan = planTimeBudgetSession(
        cards: [card('a'), card('b')],
        stateOf: (_) => null,
        minutes: 0,
        now: now,
      );

      expect(plan.cardCount, 0);
      expect(plan.cards, isEmpty);
      expect(plan.estimatedSeconds, 0);
    });

    test('new cards rank by waiting time inside the plan', () {
      final older = card(
        'old',
        createdAt: now.subtract(const Duration(days: 6)),
      );
      final fresh = card('fresh');
      final plan = planTimeBudgetSession(
        cards: [fresh, older],
        stateOf: (_) => null,
        minutes: 5,
        now: now,
      );

      expect(plan.cards.first.id, 'old');
    });

    test('plan result is a pure function of the inputs', () {
      // Planning must not depend on mutable state: two independent plans over
      // the same input produce the same output, and the input lists are left
      // untouched.
      final cards = List.generate(20, (index) => card('c$index'));
      final before = List<AppCard>.of(cards);
      final plan = planTimeBudgetSession(
        cards: cards,
        stateOf: (_) => null,
        minutes: 10,
        now: now,
      );
      expect(cards, before);
      expect(plan.cardCount, greaterThan(0));
    });
  });

  group('recommendedBudgetMinutes', () {
    test('picks the largest budget that fits the due workload', () {
      expect(recommendedBudgetMinutes(0), 0);
      expect(recommendedBudgetMinutes(5), 5);
      expect(recommendedBudgetMinutes(30), 5); // 10 dk -> 33 > 30
      expect(recommendedBudgetMinutes(40), 10); // 15 dk -> 50 > 40
      expect(recommendedBudgetMinutes(60), 15);
      expect(recommendedBudgetMinutes(100), 15);
    });
  });
}
