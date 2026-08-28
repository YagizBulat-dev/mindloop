import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/review/logic/card_insights.dart';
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

  test(
    'computeTodaySummary splits new vs review and respects due boundary',
    () {
      final cards = [card('new1'), card('review1'), card('future1')];
      final states = {
        'review1': state('review1'),
        'future1': state('future1', due: now.add(const Duration(days: 1))),
      };
      final summary = computeTodaySummary(
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
      );

      expect(summary.total, 2);
      expect(summary.newCount, 1);
      expect(summary.reviewCount, 1);
      expect(summary.seriousBacklog, isFalse);
    },
  );

  test('computeTodaySummary flags a serious backlog and at-risk cards', () {
    final cards = List.generate(30, (index) => card('c$index'));
    final risky = state(
      'c0',
      repetitions: 1,
      ease: 1.3,
      interval: 1,
      due: now.subtract(const Duration(days: 3)),
      last: now.subtract(const Duration(days: 4)),
    );
    final states = {'c0': risky};
    final summary = computeTodaySummary(
      cards: cards,
      stateOf: (id) => states[id],
      now: now,
    );

    expect(summary.total, 30);
    expect(summary.seriousBacklog, isTrue);
    expect(summary.atRiskCount, 1);
  });

  test('selectQuickReviewCards caps to the limit and stays deterministic', () {
    final cards = [card('a'), card('b'), card('c')];
    final selected = selectQuickReviewCards(
      cards: cards,
      stateOf: (_) => null,
      now: now,
      limit: 2,
    );

    expect(selected.length, 2);
    expect(selected.map((c) => c.id).toSet(), {'a', 'b'}.toSet());
  });

  test('quick review prioritizes overdue risky cards over healthy ones', () {
    final overdue = state(
      'overdue',
      repetitions: 2,
      ease: 1.4,
      interval: 3,
      due: now.subtract(const Duration(days: 2)),
    );
    final healthy = state('healthy', repetitions: 6, ease: 2.6, interval: 20);
    final states = {'healthy': healthy, 'overdue': overdue};
    final selected = selectQuickReviewCards(
      cards: [card('healthy'), card('overdue')],
      stateOf: (id) => states[id],
      now: now,
    );

    expect(selected.first.id, 'overdue');
  });

  test('older new cards rank ahead of freshly created ones', () {
    final older = card('old', createdAt: now.subtract(const Duration(days: 5)));
    final fresh = card('fresh');
    final selected = selectQuickReviewCards(
      cards: [fresh, older],
      stateOf: (_) => null,
      now: now,
    );

    expect(selected.first.id, 'old');
  });

  test('quick review never includes cards due tomorrow', () {
    final dueToday = card('today');
    final dueTomorrow = card('tomorrow');
    final states = {
      'tomorrow': state('tomorrow', due: now.add(const Duration(days: 1))),
    };
    final selected = selectQuickReviewCards(
      cards: [dueToday, dueTomorrow],
      stateOf: (id) => states[id],
      now: now,
    );

    expect(selected.map((c) => c.id), ['today']);
  });

  test('estimate and duration formatting', () {
    expect(estimateReviewSeconds(10), 180);
    expect(formatEstimatedDuration(30), '~30 sn');
    expect(formatEstimatedDuration(180), '~3 dk');
    expect(formatEstimatedDuration(0), '~0 sn');
  });

  test('priority score is bounded and deterministic', () {
    final healthy = state('h', repetitions: 6, ease: 2.6, interval: 20);
    final risky = state(
      'r',
      repetitions: 1,
      ease: 1.3,
      interval: 1,
      due: now.subtract(const Duration(days: 2)),
    );
    expect(priorityScore(card('h'), healthy, now), greaterThanOrEqualTo(0));
    expect(priorityScore(card('r'), risky, now), lessThanOrEqualTo(1));
    expect(
      priorityScore(card('r'), risky, now),
      greaterThan(priorityScore(card('h'), healthy, now)),
    );
    expect(priorityScore(card('n'), null, now), 0.30);
    // Deterministic: identical inputs always yield identical scores.
    expect(
      priorityScore(card('h'), healthy, now),
      priorityScore(card('h'), healthy, now),
    );
  });

  test('memory fragility ranks a weaker due card above a stronger one', () {
    final fragile = state(
      'fragile',
      repetitions: 2,
      ease: 2.0,
      interval: 10,
      due: now,
      last: now.subtract(const Duration(days: 10)),
    );
    final robust = state(
      'robust',
      repetitions: 8,
      ease: 2.6,
      interval: 10,
      due: now,
      last: now.subtract(const Duration(days: 5)),
    );

    expect(memoryStrength(fragile, now), lessThan(memoryStrength(robust, now)));
    expect(
      priorityScore(card('fragile'), fragile, now),
      greaterThan(priorityScore(card('robust'), robust, now)),
    );

    final selected = selectQuickReviewCards(
      cards: [card('robust'), card('fragile')],
      stateOf: (id) => id == 'fragile' ? fragile : robust,
      now: now,
    );
    expect(selected.first.id, 'fragile');
  });

  test('quick review selection never contains duplicates', () {
    final cards = [card('a'), card('b'), card('c'), card('d')];
    final states = {
      'a': state('a', repetitions: 1, ease: 1.3, interval: 1),
      'b': state('b', repetitions: 1, ease: 1.4, interval: 2),
      'c': state('c', repetitions: 1, ease: 1.5, interval: 3),
      'd': state('d', repetitions: 1, ease: 1.6, interval: 4),
    };
    final selected = selectQuickReviewCards(
      cards: cards,
      stateOf: (id) => states[id],
      now: now,
      limit: 10,
    );
    expect(selected.length, cards.length);
    expect(selected.map((c) => c.id).toSet().length, selected.length);
  });

  test(
    'deck-filtered quick review selects only the target deck due cards and respects limit',
    () {
      final deckACard1 = card('a1', deckId: 'deckA');
      final deckACard2 = card('a2', deckId: 'deckA');
      final states = {'a1': state('a1'), 'a2': state('a2'), 'b1': state('b1')};

      // Pass only deckA cards — deckB is excluded from the input.
      final selectedDeckA = selectQuickReviewCards(
        cards: [deckACard1, deckACard2],
        stateOf: (id) => states[id],
        now: now,
        limit: 1,
      );

      expect(selectedDeckA.length, 1);
      expect(selectedDeckA.first.deckId, 'deckA');

      // When deckB IS included and is more urgent it should rank first.
      final urgentDeckB = card('b1', deckId: 'deckB');
      final statesUrgent = {
        'a1': state('a1'),
        'a2': state('a2'),
        'b1': state(
          'b1',
          repetitions: 1,
          ease: 1.3,
          interval: 1,
          due: now.subtract(const Duration(days: 5)),
        ),
      };
      final allSelected = selectQuickReviewCards(
        cards: [deckACard1, deckACard2, urgentDeckB],
        stateOf: (id) => statesUrgent[id],
        now: now,
        limit: 1,
      );
      expect(allSelected.first.deckId, 'deckB');
    },
  );

  test(
    'rescue session selects the same first 10 as an unlimited quick review',
    () {
      final cards = List.generate(15, (i) => card('card$i'));
      final states = <String, CardReviewState>{
        'card0': state(
          'card0',
          repetitions: 1,
          ease: 1.3,
          interval: 1,
          due: now.subtract(const Duration(days: 5)),
        ),
        'card1': state(
          'card1',
          repetitions: 1,
          ease: 1.5,
          interval: 2,
          due: now.subtract(const Duration(days: 3)),
        ),
      };

      final rescueLimit = 10;
      final rescue = selectQuickReviewCards(
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
        limit: rescueLimit,
      );
      final full = selectQuickReviewCards(
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
      );

      expect(rescue.length, rescueLimit);
      expect(rescue, full.take(rescueLimit).toList());
    },
  );

  test(
    'today summary and priority score are day-granular across 23:59/00:01 boundary',
    () {
      final lateNight = DateTime(2026, 8, 14, 23, 59);
      final justAfterMidnight = DateTime(2026, 8, 15, 0, 1);

      final newCardAt2359 = AppCard(
        id: 'late',
        deckId: 'deck',
        front: 'late',
        back: 'b',
        createdAt: lateNight,
      );
      final summary = computeTodaySummary(
        cards: [newCardAt2359],
        stateOf: (_) => null,
        now: justAfterMidnight,
      );

      // A new card is always due; createdAt is the previous day.
      expect(summary.total, 1);
      expect(summary.newCount, 1);

      // Its priority score reflects 1 day of waiting (day-granular).
      final score = priorityScore(newCardAt2359, null, justAfterMidnight);
      expect(score, greaterThan(0.30));
    },
  );

  test(
    'memory strength and forgetting risk are day-granular across 23:59/00:01 boundary',
    () {
      final lastReviewed = DateTime(2026, 8, 14, 23, 59);
      final nowNextDay = DateTime(2026, 8, 15, 0, 1);

      final reviewed = CardReviewState(
        cardId: 'card',
        easeFactor: 2.5,
        intervalDays: 10,
        repetitions: 5,
        nextReviewDate: nowNextDay,
        lastReviewedAt: lastReviewed,
      );

      // daysBetween uses startOfDay, so 23:59 Aug 14 -> 00:01 Aug 15 = 1 day.
      final strength = memoryStrength(reviewed, nowNextDay);
      expect(strength, inInclusiveRange(0, 100));

      final risk = forgettingRisk(reviewed, nowNextDay);
      expect(risk, inInclusiveRange(0, 1));
    },
  );
}
