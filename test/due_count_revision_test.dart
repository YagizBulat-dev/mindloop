import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/decks/controllers/deck_controller.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/review/controllers/review_controller.dart';

void main() {
  late Directory directory;
  late Box<Deck> deckBox;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;
  late Box<int> logBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp(
      'mindloop_due_count_revision_test_',
    );
    Hive.init(directory.path);
    Hive.registerAdapter(DeckAdapter());
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    deckBox = await Hive.openBox<Deck>('due-count-decks');
    cardBox = await Hive.openBox<AppCard>('due-count-cards');
    reviewBox = await Hive.openBox<CardReviewState>('due-count-reviews');
    logBox = await Hive.openBox<int>('due-count-logs');
  });

  setUp(() async {
    await deckBox.clear();
    await cardBox.clear();
    await reviewBox.clear();
    await logBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'card CRUD reactively refreshes total and deck-filtered due counts',
    () async {
      final revision = DueCountRevision();
      final deckController = DeckController(
        deckBox,
        cardBox,
        reviewBox,
        revision,
      )..onInit();
      final reviewController = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        revision,
      );
      final firstDeck = await deckController.addDeck(
        name: 'First',
        icon: 1,
        color: 1,
      );
      final secondDeck = await deckController.addDeck(
        name: 'Second',
        icon: 1,
        color: 1,
      );
      final totalCounts = <int>[];
      final firstDeckCounts = <int>[];
      final subscription = revision.revision.listen((_) {
        totalCounts.add(reviewController.dueCount());
        firstDeckCounts.add(reviewController.dueCount(deckId: firstDeck.id));
      });

      final firstCard = await deckController.addCard(
        deckId: firstDeck.id,
        front: 'one',
        back: 'uno',
      );
      await deckController.addCard(
        deckId: secondDeck.id,
        front: 'two',
        back: 'dos',
      );
      await deckController.deleteCard(firstCard.id);

      expect(totalCounts, [1, 2, 1]);
      expect(firstDeckCounts, [1, 1, 0]);
      expect(reviewController.dueCount(), 1);
      expect(reviewController.dueCount(deckId: firstDeck.id), 0);
      expect(reviewController.dueCount(deckId: secondDeck.id), 1);

      await subscription.cancel();
    },
  );
}
