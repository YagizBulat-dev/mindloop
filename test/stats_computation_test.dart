import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/review/data/models/learning_session.dart';
import 'package:mindloop/features/stats/logic/stats_computation.dart';

void main() {
  final now = DateTime(2026, 8, 14, 12);

  AppCard card(String id, {String deckId = 'deck'}) =>
      AppCard(id: id, deckId: deckId, front: id, back: 'back', createdAt: now);

  CardReviewState state(
    String cardId, {
    int repetitions = 5,
    double ease = 2.5,
    int interval = 10,
    DateTime? last,
  }) => CardReviewState(
    cardId: cardId,
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    nextReviewDate: now,
    lastReviewedAt: last ?? now.subtract(const Duration(days: 5)),
  );

  group('computeStatDistributions', () {
    test('splits memory bands and risk bands from review states', () {
      final cards = [
        card('new'),
        card('weak'),
        card('learning'),
        card('strong'),
        card('risky'),
      ];
      final states = {
        // low strength, medium risk
        'weak': state(
          'weak',
          repetitions: 1,
          ease: 1.5,
          interval: 1,
          last: now,
        ),
        // learning strength, low risk
        'learning': state('learning', repetitions: 3, ease: 2.0, interval: 5),
        // strong strength, low risk
        'strong': state('strong', repetitions: 10, ease: 2.8, interval: 30),
        // very low strength, high risk
        'risky': state(
          'risky',
          repetitions: 1,
          ease: 1.3,
          interval: 1,
          last: now.subtract(const Duration(days: 3)),
        )..nextReviewDate = now.subtract(const Duration(days: 2)),
      };

      final result = computeStatDistributions(
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
      );

      expect(result.memory.newCount, 1);
      expect(result.memory.learningCount, 3);
      expect(result.memory.strongCount, 1);
      expect(result.risk.lowCount, 2);
      expect(result.risk.mediumCount, 1);
      expect(result.risk.highCount, 1);
      expect(result.reviewedCardCount, 4);
      expect(result.averageMemoryStrength, greaterThan(0));
      expect(result.averageMemoryStrength, lessThanOrEqualTo(100));
    });

    test('empty set yields zero distributions', () {
      final result = computeStatDistributions(
        cards: const [],
        stateOf: (_) => null,
        now: now,
      );

      expect(result.memory.total, 0);
      expect(result.risk.total, 0);
      expect(result.averageMemoryStrength, 0);
    });
  });

  group('computeSessionDurations', () {
    LearningSession session({
      required String id,
      required DateTime startedAt,
      int durationSeconds = 120,
      bool earlyExit = false,
    }) => LearningSession(
      id: id,
      mode: SessionMode.normal,
      startedAt: startedAt,
      endedAt: startedAt.add(Duration(seconds: durationSeconds)),
      plannedCount: 10,
      completedCount: 5,
      qualityCounts: const [1, 1, 2, 1],
      durationSeconds: durationSeconds,
      earlyExit: earlyExit,
      completed: !earlyExit,
    );

    test('sums today and this-week durations from real sessions', () {
      final sessions = [
        session(
          id: 'today',
          startedAt: DateTime(2026, 8, 14, 9),
          durationSeconds: 180,
        ),
        session(
          id: 'today-early',
          startedAt: DateTime(2026, 8, 14, 10),
          durationSeconds: 45,
          earlyExit: true,
        ),
        session(
          id: 'monday',
          startedAt: DateTime(2026, 8, 10, 9),
          durationSeconds: 300,
        ),
        session(
          id: 'last-week',
          startedAt: DateTime(2026, 8, 2, 9),
          durationSeconds: 999,
        ),
      ];

      final result = computeSessionDurations(sessions, now);

      expect(result.sessionCountToday, 2);
      expect(result.todaySeconds, 225);
      expect(result.sessionCountThisWeek, 3);
      expect(result.thisWeekSeconds, 525);
    });
  });

  group('dailyRetentionFor', () {
    test('builds per-day retention from review and success lookups', () {
      final retention = dailyRetentionFor(
        reviewCountOn: (key) => key == '2026-08-14' ? 8 : 0,
        successCountOn: (key) => key == '2026-08-14' ? 6 : 0,
        now: now,
        days: 5,
      );

      expect(retention, hasLength(5));
      expect(retention.first.date, DateTime(2026, 8, 10));
      expect(retention.last.date, DateTime(2026, 8, 14));
      expect(retention.last.total, 8);
      expect(retention.last.success, 6);
      expect(retention.last.rate, closeTo(.75, .0001));
    });
  });

  test('formatDurationSeconds produces compact Turkish labels', () {
    expect(formatDurationSeconds(30), '30 sn');
    expect(formatDurationSeconds(180), '3 dk');
    expect(formatDurationSeconds(3700), '1 sa 1 dk');
    expect(formatDurationSeconds(7200), '2 sa');
  });
}
