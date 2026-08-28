import '../data/models/deck.dart';

List<Deck> filterDecksByName(Iterable<Deck> decks, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return List<Deck>.of(decks, growable: false);
  return decks
      .where((deck) => deck.name.toLowerCase().contains(normalized))
      .toList(growable: false);
}
