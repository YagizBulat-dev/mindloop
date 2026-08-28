import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/logic/spaced_repetition.dart';
import 'package:mindloop/features/review/logic/session_summary.dart';
import 'package:mindloop/features/review/logic/session_tracker.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  test('builds a completion summary from quality counts', () {
    final counts = List<int>.filled(ReviewQuality.values.length, 0);
    counts[ReviewQuality.again.index] = 1;
    counts[ReviewQuality.hard.index] = 1;
    counts[ReviewQuality.good.index] = 4;
    counts[ReviewQuality.easy.index] = 2;

    final summary = buildCompletionSummary(
      plannedCount: 10,
      qualityCounts: counts,
      now: now,
    );

    expect(summary.completedCount, 8);
    expect(summary.againCount, 1);
    expect(summary.hardCount, 1);
    expect(summary.goodCount, 4);
    expect(summary.easyCount, 2);
    expect(summary.strengthenedCount, 6);
    expect(summary.relearnedCount, 2);
    expect(summary.successRate, closeTo(6 / 8, .0001));
  });

  test('zero-completion summary is safe', () {
    final summary = buildCompletionSummary(
      plannedCount: 5,
      qualityCounts: const [],
      now: now,
    );

    expect(summary.completedCount, 0);
    expect(summary.strengthenedCount, 0);
    expect(summary.successRate, 0);
    expect(summary.nextStudyEstimate, isNull);
  });

  test('next study estimate comes from cards reviewed on the session day', () {
    final reviewedToday = CardReviewState(
      cardId: 'a',
      easeFactor: 2.5,
      intervalDays: 2,
      repetitions: 1,
      nextReviewDate: DateTime(2026, 8, 16, 9),
      lastReviewedAt: now,
    );
    final reviewedYesterday = CardReviewState(
      cardId: 'b',
      easeFactor: 2.5,
      intervalDays: 1,
      repetitions: 1,
      nextReviewDate: DateTime(2026, 8, 15, 9),
      lastReviewedAt: now.subtract(const Duration(days: 1)),
    );
    final never = CardReviewState(
      cardId: 'c',
      nextReviewDate: DateTime(2026, 8, 15, 8),
    );

    final estimate = estimateNextStudy([
      reviewedToday,
      reviewedYesterday,
      never,
    ], now);

    expect(estimate, DateTime(2026, 8, 16, 9));
  });

  test('next study hours are derived from the estimate', () {
    final summary = buildCompletionSummary(
      plannedCount: 5,
      qualityCounts: List.filled(4, 1),
      nextStudyEstimate: now.add(const Duration(hours: 26)),
      now: now,
    );

    expect(summary.nextStudyInHours, 26);
    expect(summary.nextStudyEstimate, now.add(const Duration(hours: 26)));
  });
}
