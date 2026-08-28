import '../../decks/logic/spaced_repetition.dart';

/// Immutable summary shown on the review completion screen. All values are
/// derived (defensible metrics) rather than pushed from the UI.
class CompletionSummary {
  const CompletionSummary({
    required this.completedCount,
    required this.plannedCount,
    required this.againCount,
    required this.hardCount,
    required this.goodCount,
    required this.easyCount,
    required this.strengthenedCount,
    required this.relearnedCount,
    required this.successRate,
    required this.nextStudyEstimate,
    required this.nextStudyInHours,
  });

  final int completedCount;
  final int plannedCount;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;

  /// Cards successfully recalled (good + easy). A defensible proxy for
  /// "strengthened" because SM-2 grows their intervals.
  final int strengthenedCount;

  /// Cards that need another look (again + hard).
  final int relearnedCount;

  /// (good + easy) / completed.
  final double successRate;

  /// Earliest next review date among cards reviewed in this session.
  final DateTime? nextStudyEstimate;

  /// Whole hours until [nextStudyEstimate] (from the end of the session).
  final int? nextStudyInHours;

  int qualityCount(ReviewQuality quality) => switch (quality) {
    ReviewQuality.again => againCount,
    ReviewQuality.hard => hardCount,
    ReviewQuality.good => goodCount,
    ReviewQuality.easy => easyCount,
  };
}

/// Builds a [CompletionSummary] from a quality-count map (indexed by
/// `ReviewQuality.values` order) and an optional next-study estimate.
CompletionSummary buildCompletionSummary({
  required int plannedCount,
  required List<int> qualityCounts,
  DateTime? nextStudyEstimate,
  DateTime? now,
}) {
  final safe = List<int>.filled(ReviewQuality.values.length, 0);
  for (var i = 0; i < qualityCounts.length && i < safe.length; i++) {
    safe[i] = qualityCounts[i];
  }
  final again = safe[ReviewQuality.again.index];
  final hard = safe[ReviewQuality.hard.index];
  final good = safe[ReviewQuality.good.index];
  final easy = safe[ReviewQuality.easy.index];
  final completed = again + hard + good + easy;
  final strengthened = good + easy;
  final relearned = again + hard;

  final hours = nextStudyEstimate == null
      ? null
      : (nextStudyEstimate.difference(now ?? DateTime.now()).inHours).clamp(
          0,
          1 << 31,
        );

  return CompletionSummary(
    completedCount: completed,
    plannedCount: plannedCount,
    againCount: again,
    hardCount: hard,
    goodCount: good,
    easyCount: easy,
    strengthenedCount: strengthened,
    relearnedCount: relearned,
    successRate: completed == 0 ? 0 : strengthened / completed,
    nextStudyEstimate: nextStudyEstimate,
    nextStudyInHours: hours,
  );
}
