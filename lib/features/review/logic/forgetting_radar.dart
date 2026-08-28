import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import 'card_insights.dart';

/// Counts of due cards across forgetting-risk bands (reviewed cards only) and
/// separate counts for new cards. Everything is derived, never stored.
class ForgettingRadar {
  const ForgettingRadar({
    required this.newCount,
    required this.lowCount,
    required this.mediumCount,
    required this.highCount,
  });

  /// Cards never reviewed (not part of any risk band).
  final int newCount;
  final int lowCount;
  final int mediumCount;

  /// At-risk (>= [atRiskThreshold]).
  final int highCount;

  int get reviewedTotal => lowCount + mediumCount + highCount;
  int get atRiskTotal => highCount;
  int get total => newCount + reviewedTotal;
}

/// Computes the risk radar over due cards only (new cards are always due).
ForgettingRadar computeForgettingRadar({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final tomorrow = startOfNextDay(reference);
  var newCount = 0;
  var low = 0;
  var medium = 0;
  var high = 0;
  for (final card in cards) {
    final state = stateOf(card.id);
    if (state != null && !state.nextReviewDate.isBefore(tomorrow)) continue;
    if (isNewCard(state)) {
      newCount += 1;
      continue;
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
  return ForgettingRadar(
    newCount: newCount,
    lowCount: low,
    mediumCount: medium,
    highCount: high,
  );
}

/// Memory-band counts over all cards (Yeni / Öğreniliyor / Güçlü).
class MemoryDistribution {
  const MemoryDistribution({
    required this.newCount,
    required this.learningCount,
    required this.strongCount,
  });

  final int newCount;
  final int learningCount;
  final int strongCount;

  int get total => newCount + learningCount + strongCount;
}

MemoryDistribution computeMemoryDistribution({
  required Iterable<AppCard> cards,
  required CardReviewState? Function(String cardId) stateOf,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  var newCount = 0;
  var learning = 0;
  var strong = 0;
  for (final card in cards) {
    final state = stateOf(card.id);
    if (isNewCard(state)) {
      newCount += 1;
      continue;
    }
    final strength = memoryStrength(state, reference);
    if (strength >= 60) {
      strong += 1;
    } else {
      learning += 1;
    }
  }
  return MemoryDistribution(
    newCount: newCount,
    learningCount: learning,
    strongCount: strong,
  );
}
