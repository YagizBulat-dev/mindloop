import '../../decks/data/models/app_card.dart';
import '../logic/card_quality.dart';

/// Where a card-quality analysis originates. Kept at the domain level so a
/// future remote/AI provider can be introduced without touching the Hive
/// model or any stored field.
enum CardSource {
  /// Deterministic, offline heuristics evaluated on this device.
  localHeuristic,

  /// (Future) AI-backed analysis through a remote provider.
  remote,
}

/// Abstraction the card form uses for soft quality feedback. Today the app
/// wires a [LocalHeuristicCardCoach]; swapping in a remote provider later only
/// means registering a different implementation through the same DI slot.
abstract class CardCoachService {
  /// Analyzes a card. [siblings] are the other cards considered for duplicate
  /// detection; [thresholds] optionally override the default limits.
  /// Never throws — problems are reported as issues inside the result.
  Future<CardQualityResult> analyzeCard(
    AppCard card, {
    Iterable<AppCard>? siblings,
    CardQualityThresholds? thresholds,
  });

  /// Describes the analysis origin for transparency in the UI.
  CardSource get source;
}

/// Offline implementation backed by the pure heuristics in [analyzeCardQuality].
class LocalHeuristicCardCoach implements CardCoachService {
  @override
  CardSource get source => CardSource.localHeuristic;

  @override
  Future<CardQualityResult> analyzeCard(
    AppCard card, {
    Iterable<AppCard>? siblings,
    CardQualityThresholds? thresholds,
  }) async {
    return analyzeCardQuality(
      front: card.front,
      back: card.back,
      siblings: siblings,
      exclude: card,
      thresholds: thresholds ?? const CardQualityThresholds(),
    );
  }
}
