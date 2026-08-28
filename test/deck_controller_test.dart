import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/decks/controllers/deck_controller.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';

void main() {
  late Directory directory;
  late Box<Deck> deckBox;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp(
      'mindloop_deck_controller_test_',
    );
    Hive.init(directory.path);
    Hive.registerAdapter(DeckAdapter());
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    deckBox = await Hive.openBox<Deck>('test_decks_box');
    cardBox = await Hive.openBox<AppCard>('test_cards_box');
    reviewBox = await Hive.openBox<CardReviewState>('test_reviews_box');
  });

  setUp(() async {
    await deckBox.clear();
    await cardBox.clear();
    await reviewBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  group('Deck Controller', () {
    late DeckController controller;

    setUp(() {
      controller = DeckController(deckBox, cardBox, reviewBox, DueCountRevision());
    });

    tearDown(() {
      // Boxes cleared in setUp
    });

    test('createDeck sets description on the deck', () async {
      final deck = await controller.createDeck(
        name: 'Test Deck',
        description: 'A test deck description',
        icon: 1,
        color: 0,
      );

      expect(deck.name, equals('Test Deck'));
      expect(deck.description, equals('A test deck description'));
    });

    test('createDeck without description sets null', () async {
      final deck = await controller.createDeck(
        name: 'Test Deck',
        icon: 1,
        color: 0,
      );

      expect(deck.name, equals('Test Deck'));
      expect(deck.description, isNull);
    });

    test('updateDeckById updates description', () async {
      final deck = await controller.createDeck(
        name: 'Original',
        description: 'Old description',
        icon: 1,
        color: 0,
      );

      await controller.updateDeckById(deck.id, 'New description');

      final updatedDeck = controller.deckById(deck.id);
      expect(updatedDeck?.description, equals('New description'));
    });

    test('updateDeckById with non-existent id does not throw', () async {
      await controller.updateDeckById('non-existent-id', 'description');
    });

    test('addDeck also sets description', () async {
      final deck = await controller.addDeck(
        name: 'Add Deck',
        icon: 1,
        color: 0,
        description: 'Description from addDeck',
      );

      expect(deck.description, equals('Description from addDeck'));
    });
  });
}