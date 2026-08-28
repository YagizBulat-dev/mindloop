import '../../../core/utils/normalization.dart';
import '../../../core/utils/tag_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../decks/data/models/deck.dart';
import '../../review/logic/card_insights.dart';

/// One matched card in the global search results, enriched with the deck name,
/// a short excerpt around the first match and the deterministic memory/risk
/// metrics so the list stays useful at a glance.
class CardSearchHit {
  const CardSearchHit({
    required this.card,
    required this.deckName,
    required this.snippet,
    required this.memoryStrength,
    required this.forgettingRisk,
  });

  final AppCard card;
  final String deckName;

  /// Short excerpt around the first matched text (front preferred).
  final String snippet;

  /// 0–100 heuristic memory strength.
  final double memoryStrength;

  /// 0–1 heuristic forgetting risk.
  final double forgettingRisk;

  String get strengthLabel => memoryStrength.round().toString();

  String get riskLabel => switch (forgettingRiskBand(forgettingRisk)) {
    RiskBand.low => 'düşük',
    RiskBand.medium => 'orta',
    RiskBand.high => 'yüksek',
  };
}

/// Whether a card (with its deck name) matches a normalized query.
bool cardMatches(AppCard card, String? deckName, String normalizedQuery) =>
    normalizeForSearch(card.front).contains(normalizedQuery) ||
    normalizeForSearch(card.back).contains(normalizedQuery) ||
    (deckName != null &&
        normalizeForSearch(deckName).contains(normalizedQuery)) ||
    card.tags.any((tag) => normalizeForSearch(tag).contains(normalizedQuery));

/// Builds a short excerpt around the first match, prioritizing the front, then
/// the back, then the deck name, then tags. Indexes are 1:1 between the raw
/// and the normalized text, so the match position is stable.
String buildSnippet(AppCard card, String? deckName, String normalizedQuery) {
  final candidates = <(String, String)>[
    (card.front, normalizeForSearch(card.front)),
    (card.back, normalizeForSearch(card.back)),
    if (deckName != null) (deckName, normalizeForSearch(deckName)),
    for (final tag in card.tags) (tag, normalizeForSearch(tag)),
  ];
  for (final (raw, normalized) in candidates) {
    if (normalized.isEmpty) continue;
    final index = normalized.indexOf(normalizedQuery);
    if (index != -1) {
      return _excerpt(raw, index, normalizedQuery.length);
    }
  }
  return _excerpt(card.front, 0, 0);
}

/// Linear scan over the whole card set — deliberately simple and deterministic
/// (fine at the app's current scale). Matching is case- and diacritic-
/// insensitive across front, back, tags and the deck name; an optional
/// [tagFilter] narrows results to cards carrying that tag.
List<CardSearchHit> searchCards({
  required Iterable<AppCard> cards,
  required Deck? Function(String deckId) deckOf,
  required CardReviewState? Function(String cardId) stateOf,
  required String query,
  DateTime? now,
  String? tagFilter,
}) {
  final normalizedQuery = normalizeForSearch(query.trim());
  if (normalizedQuery.isEmpty) return const [];
  final reference = now ?? DateTime.now();
  final tagQuery = tagFilter?.trim();
  final hits = <CardSearchHit>[];

  for (final card in cards) {
    if (tagQuery != null && !hasTag(card.tags, tagQuery)) continue;
    final deck = deckOf(card.deckId);
    if (!cardMatches(card, deck?.name, normalizedQuery)) continue;
    final state = stateOf(card.id);
    hits.add(
      CardSearchHit(
        card: card,
        deckName: deck?.name ?? 'Bilinmeyen deste',
        snippet: buildSnippet(card, deck?.name, normalizedQuery),
        memoryStrength: memoryStrength(state, reference),
        forgettingRisk: forgettingRisk(state, reference),
      ),
    );
  }

  hits.sort((a, b) {
    final byDeck = normalizeForSearch(
      a.deckName,
    ).compareTo(normalizeForSearch(b.deckName));
    if (byDeck != 0) return byDeck;
    return a.card.createdAt.compareTo(b.card.createdAt);
  });
  return hits;
}

String _excerpt(
  String text,
  int matchIndex,
  int matchLength, {
  int window = 20,
}) {
  if (text.isEmpty) return '';
  final start = matchIndex - window < 0 ? 0 : matchIndex - window;
  final rawEnd = matchIndex + matchLength + window;
  final end = rawEnd > text.length ? text.length : rawEnd;
  final prefix = start > 0 ? '…' : '';
  final suffix = end < text.length ? '…' : '';
  return '$prefix${text.substring(start, end)}$suffix';
}
