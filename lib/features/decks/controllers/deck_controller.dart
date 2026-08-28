import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/reactive/due_count_revision.dart';
import '../data/models/app_card.dart';
import '../data/models/card_review_state.dart';
import '../data/models/deck.dart';
import '../logic/deck_filter.dart';

class DeckController extends GetxController {
  DeckController(
    this._deckBox,
    this._cardBox,
    this._reviewBox,
    this._dueCountRevision,
  );

  final Box<Deck> _deckBox;
  final Box<AppCard> _cardBox;
  final Box<CardReviewState> _reviewBox;
  final DueCountRevision _dueCountRevision;
  final _uuid = const Uuid();

  final RxList<Deck> decks = <Deck>[].obs;
  final RxList<AppCard> cards = <AppCard>[].obs;
  final RxString searchQuery = ''.obs;

  List<Deck> get filteredDecks => filterDecksByName(decks, searchQuery.value);

  void setSearchQuery(String value) => searchQuery.value = value;
  void clearSearch() => searchQuery.value = '';

  @override
  void onInit() {
    super.onInit();
    _refresh();
  }

  void _refresh() {
    decks.assignAll(
      _deckBox.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
    );
    cards.assignAll(
      _cardBox.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
    );
  }

  List<AppCard> cardsForDeck(String deckId) =>
      cards.where((card) => card.deckId == deckId).toList(growable: false);

  Deck? deckById(String id) => decks.firstWhereOrNull((deck) => deck.id == id);

  Future<Deck> addDeck({
    required String name,
    required int icon,
    required int color,
    String? description,
  }) async {
    final deck = Deck(
      id: _uuid.v4(),
      name: name.trim(),
      icon: icon,
      color: color,
      createdAt: DateTime.now(),
      description: description?.trim(),
    );
    await _deckBox.put(deck.id, deck);
    _refresh();
    _dueCountRevision.invalidate();
    return deck;
  }

  Future<Deck> createDeck({
    required String name,
    String? description,
    required int icon,
    required int color,
  }) async {
    final deck = Deck(
      id: _uuid.v4(),
      name: name.trim(),
      icon: icon,
      color: color,
      createdAt: DateTime.now(),
      description: description?.trim(),
    );
    await _deckBox.put(deck.id, deck);
    _refresh();
    _dueCountRevision.invalidate();
    return deck;
  }

  Future<void> updateDeck(Deck deck, {required String name}) async {
    final previousName = deck.name;
    deck.name = name.trim();
    try {
      await deck.save();
    } catch (_) {
      deck.name = previousName;
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
  }

  Future<void> updateDeckById(String id, String description) async {
    final deck = deckById(id);
    if (deck == null) return;
    final previousDescription = deck.description;
    deck.description = description.trim();
    try {
      await deck.save();
    } catch (_) {
      deck.description = previousDescription;
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
  }

  Future<void> deleteDeck(String deckId) async {
    final deckCards = cardsForDeck(deckId);
    final deck = _deckBox.get(deckId);
    final reviewStates = <String, CardReviewState>{};
    for (final card in deckCards) {
      final state = _reviewBox.get(card.id);
      if (state != null) reviewStates[card.id] = state;
    }
    try {
      for (final card in deckCards) {
        await _reviewBox.delete(card.id);
        await _cardBox.delete(card.id);
      }
      await _deckBox.delete(deckId);
    } catch (_) {
      if (deck != null) await _deckBox.put(deckId, deck);
      for (final card in deckCards) {
        await _cardBox.put(card.id, card);
      }
      await _reviewBox.putAll(reviewStates);
      _refresh();
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
  }

  Future<AppCard> addCard({
    required String deckId,
    required String front,
    required String back,
    List<String> tags = const [],
    int cardType = 0,
    String? imagePath,
    String? audioPath,
  }) async {
    final now = DateTime.now();
    final card = AppCard(
      id: _uuid.v4(),
      deckId: deckId,
      front: front.trim(),
      back: back.trim(),
      createdAt: now,
      tags: List<String>.of(tags),
      cardType: cardType,
      imagePath: imagePath,
      audioPath: audioPath,
    );
    await _cardBox.put(card.id, card);
    try {
      await _reviewBox.put(
        card.id,
        CardReviewState(cardId: card.id, nextReviewDate: now),
      );
    } catch (_) {
      await _cardBox.delete(card.id);
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
    return card;
  }

  Future<void> updateCard(
    AppCard card, {
    required String front,
    required String back,
    List<String> tags = const [],
    int? cardType,
    String? imagePath,
    String? audioPath,
  }) async {
    final previousFront = card.front;
    final previousBack = card.back;
    final previousTags = card.tags;
    final previousCardType = card.cardType;
    final previousImagePath = card.imagePath;
    final previousAudioPath = card.audioPath;
    card
      ..front = front.trim()
      ..back = back.trim()
      ..tags = List<String>.of(tags);
    if (cardType != null) card.cardType = cardType;
    if (imagePath != null || audioPath != null) {
      // Only overwrite media when explicitly provided; null means "keep existing".
      card.imagePath = imagePath ?? card.imagePath;
      card.audioPath = audioPath ?? card.audioPath;
    }
    try {
      await card.save();
    } catch (_) {
      card
        ..front = previousFront
        ..back = previousBack
        ..tags = previousTags
        ..cardType = previousCardType
        ..imagePath = previousImagePath
        ..audioPath = previousAudioPath;
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
  }

  Future<void> deleteCard(String cardId) async {
    final card = _cardBox.get(cardId);
    final reviewState = _reviewBox.get(cardId);
    try {
      await _reviewBox.delete(cardId);
      await _cardBox.delete(cardId);
    } catch (_) {
      if (card != null) await _cardBox.put(cardId, card);
      if (reviewState != null) await _reviewBox.put(cardId, reviewState);
      _refresh();
      rethrow;
    }
    _refresh();
    _dueCountRevision.invalidate();
  }
}
