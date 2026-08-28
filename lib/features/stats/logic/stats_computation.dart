import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../review/data/models/learning_session.dart';
import '../../review/logic/card_insights.dart';
import '../../review/logic/forgetting_radar.dart';

/// Aggregated distributions over the card set, kept separate from the UI.
class StatDistributions {
  const StatDistributions({
    required this.memory,
    required this.risk,
    required this.averageMemoryStrength,
    required this.reviewedCardCount,
  });

  final MemoryDistribution memory;
  final RiskDistribution risk;

  /// Mean 0–100 memory strength over reviewed cards.
  final double averageMemoryStrength;
  final int reviewedCardCount;
}

class RiskDistribution {
  const RiskDistribution({
    required this.lowCount,
    required this.mediumCount,
    required this.highCount,
  });

  final int lowCount;
  final int mediumCount;
  final int highCount;

  int get total => lowCount + mediumCount + highCount;
}

/// Pure aggregation of memory/risk distributions. New cards are counted in
/// the memory distribution as "Yeni" and are excluded from risk bands (they
/// carry no scheduling risk yet).
StatDistributions computeStatDistributions({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  var newCount = 0;
  var learning = 0;
  var strong = 0;
  var low = 0;
  var medium = 0;
  var high = 0;
  var strengthSum = 0.0;
  var reviewed = 0;

  for (final card in cards) {
    final state = stateOf(card.id);
    if (isNewCard(state)) {
      newCount += 1;
      continue;
    }
    final strength = memoryStrength(state, reference);
    strengthSum += strength;
    reviewed += 1;
    if (strength >= 60) {
      strong += 1;
    } else {
      learning += 1;
    }
    switch (forgettingRiskBand(forgettingRisk(state, reference))) {
      case RiskBand.low:
        low += 1;
      case RiskBand.medium:
        medium += 1;
      case RiskBand.high:
        high += 1;
    }
  }

  return StatDistributions(
    memory: MemoryDistribution(
      newCount: newCount,
      learningCount: learning,
      strongCount: strong,
    ),
    risk: RiskDistribution(lowCount: low, mediumCount: medium, highCount: high),
    averageMemoryStrength: reviewed == 0 ? 0 : strengthSum / reviewed,
    reviewedCardCount: reviewed,
  );
}

/// Real session durations from persisted session records.
class SessionDurationSummary {
  const SessionDurationSummary({
    required this.todaySeconds,
    required this.thisWeekSeconds,
    required this.sessionCountToday,
    required this.sessionCountThisWeek,
  });

  final int todaySeconds;
  final int thisWeekSeconds;
  final int sessionCountToday;
  final int sessionCountThisWeek;
}

SessionDurationSummary computeSessionDurations(
  Iterable<LearningSession> sessions,
  DateTime now,
) {
  final today = startOfDay(now);
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  var todaySeconds = 0;
  var weekSeconds = 0;
  var todayCount = 0;
  var weekCount = 0;
  for (final session in sessions) {
    final day = startOfDay(session.startedAt);
    if (isSameDay(day, today)) {
      todaySeconds += session.durationSeconds;
      todayCount += 1;
    }
    if (!day.isBefore(weekStart)) {
      weekSeconds += session.durationSeconds;
      weekCount += 1;
    }
  }
  return SessionDurationSummary(
    todaySeconds: todaySeconds,
    thisWeekSeconds: weekSeconds,
    sessionCountToday: todayCount,
    sessionCountThisWeek: weekCount,
  );
}

/// Per-day retention (successful / total) over the last [days] days.
class DailyRetention {
  const DailyRetention(this.date, this.total, this.success);
  final DateTime date;
  final int total;
  final int success;

  double get rate => total == 0 ? 0 : success / total;
}

/// Aggregates review log and quality log into per-day retention entries.
List<DailyRetention> dailyRetentionFor({
  required int Function(String dayKey) reviewCountOn,
  required int Function(String dayKey) successCountOn,
  DateTime? now,
  int days = 30,
}) {
  final today = startOfDay(now ?? DateTime.now());
  return List.generate(days, (index) {
    final date = today.subtract(Duration(days: days - 1 - index));
    final key = dayKey(date);
    final total = reviewCountOn(key);
    final success = successCountOn(key);
    return DailyRetention(date, total, success);
  });
}

/// Compact Turkish duration label for real session seconds.
String formatDurationSeconds(int seconds) {
  if (seconds < 60) return '$seconds sn';
  if (seconds < 3600) return '${(seconds / 60).floor()} dk';
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  return minutes == 0 ? '$hours sa' : '$hours sa $minutes dk';
}
