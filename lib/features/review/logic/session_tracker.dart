import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../decks/logic/spaced_repetition.dart';
import '../data/models/learning_session.dart';

/// In-memory representation of a running review session. Kept intentionally
/// small and immutable so undo/redo consistency is easy to reason about and
/// to test.
class InProgressSession {
  const InProgressSession({
    required this.id,
    required this.mode,
    required this.plannedCount,
    required this.startedAt,
    required this.completedCount,
    required this.qualityCounts,
  });

  final String id;
  final SessionMode mode;
  final int plannedCount;
  final DateTime startedAt;
  final int completedCount;

  /// Counts indexed by `ReviewQuality.values` order.
  final List<int> qualityCounts;

  InProgressSession copyWith({int? completedCount, List<int>? qualityCounts}) =>
      InProgressSession(
        id: id,
        mode: mode,
        plannedCount: plannedCount,
        startedAt: startedAt,
        completedCount: completedCount ?? this.completedCount,
        qualityCounts: qualityCounts ?? this.qualityCounts,
      );
}

InProgressSession startSessionTracker({
  required String id,
  required SessionMode mode,
  required int plannedCount,
  DateTime? now,
}) => InProgressSession(
  id: id,
  mode: mode,
  plannedCount: math.max(0, plannedCount),
  startedAt: now ?? DateTime.now(),
  completedCount: 0,
  qualityCounts: List<int>.filled(ReviewQuality.values.length, 0),
);

/// Registers one completed review at [quality].
InProgressSession recordSessionQuality(
  InProgressSession session,
  ReviewQuality quality,
) {
  final counts = List<int>.of(session.qualityCounts);
  counts[quality.index] += 1;
  return session.copyWith(
    completedCount: session.completedCount + 1,
    qualityCounts: counts,
  );
}

/// Reverts one review at [quality] (undo). Counters never go below zero, so
/// an undo after a failed earlier undo stays consistent.
InProgressSession undoSessionQuality(
  InProgressSession session,
  ReviewQuality quality,
) {
  final counts = List<int>.of(session.qualityCounts);
  final newCompleted = math.max(0, session.completedCount - 1);
  if (counts[quality.index] > 0) {
    counts[quality.index] -= 1;
  } else {
    // The exact quality bucket is unknown; balance by removing from the
    // bucket with the highest count so totals stay aligned.
    final highest = _highestIndex(counts);
    if (highest != -1) counts[highest] -= 1;
  }
  return session.copyWith(completedCount: newCompleted, qualityCounts: counts);
}

int _highestIndex(List<int> counts) {
  var best = -1;
  var bestValue = 0;
  for (var i = 0; i < counts.length; i++) {
    if (counts[i] > bestValue) {
      best = i;
      bestValue = counts[i];
    }
  }
  return best;
}

/// Builds the persisted [LearningSession] from an in-progress tracker.
LearningSession buildLearningSession(
  InProgressSession session, {
  required DateTime endedAt,
  bool earlyExit = false,
}) => LearningSession(
  id: session.id,
  mode: session.mode,
  startedAt: session.startedAt,
  endedAt: endedAt,
  plannedCount: session.plannedCount,
  completedCount: session.completedCount,
  qualityCounts: List<int>.of(session.qualityCounts),
  durationSeconds: math.max(0, endedAt.difference(session.startedAt).inSeconds),
  earlyExit: earlyExit,
  completed: !earlyExit,
);

/// Earliest next review date among cards that were reviewed on [now]'s day.
/// Used to estimate "next study" after a completed session.
DateTime? estimateNextStudy(Iterable<CardReviewState> states, DateTime now) {
  final today = startOfDay(now);
  DateTime? earliest;
  for (final state in states) {
    final last = state.lastReviewedAt;
    if (last == null || !isSameDay(last, today)) continue;
    if (earliest == null || state.nextReviewDate.isBefore(earliest)) {
      earliest = state.nextReviewDate;
    }
  }
  return earliest;
}
