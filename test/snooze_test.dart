import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/logic/spaced_repetition.dart';
import 'package:mindloop/features/review/controllers/review_controller.dart';

void main() {
  late Directory directory;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;
  late Box<int> logBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_snooze_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    cardBox = await Hive.openBox<AppCard>('cards');
    reviewBox = await Hive.openBox<CardReviewState>('reviews');
    logBox = await Hive.openBox<int>('logs');
  });

  setUp(() async {
    await cardBox.clear();
    await reviewBox.clear();
    await logBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  AppCard makeCard(String id, DateTime now) => AppCard(
    id: id,
    deckId: 'deck',
    front: 'front',
    back: 'back',
    createdAt: now,
  );

  test('snoozeCurrentCard sets snoozedUntil and removes card from list', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = makeCard('snooze-1', now);
    await cardBox.put(card.id, card);
    await reviewBox.put(
      card.id,
      CardReviewState(cardId: card.id, nextReviewDate: now),
    );
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    )..loadDueCards(now: now);

    expect(controller.dueCards.length, 1);
    expect(controller.currentCard?.id, 'snooze-1');

    await controller.snoozeCurrentCard(
      const Duration(days: 1),
      now: now,
    );

    // Card removed from active list.
    expect(controller.dueCards.length, 0);

    // snoozedUntil persisted.
    final state = reviewBox.get('snooze-1')!;
    expect(state.snoozedUntil, now.add(const Duration(days: 1)));
  });

  test('snoozed card is excluded from loadDueCards until snooze expires', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = makeCard('snooze-2', now);
    await cardBox.put(card.id, card);
    // Set a future snooze.
    await reviewBox.put(
      card.id,
      CardReviewState(
        cardId: card.id,
        nextReviewDate: now, // would normally be due
        snoozedUntil: now.add(const Duration(days: 1)),
      ),
    );
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    controller.loadDueCards(now: now);

    // Card is hidden because snoozedUntil is in the future.
    expect(controller.dueCards.length, 0);
  });

  test('expired snooze allows card to appear in loadDueCards', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = makeCard('snooze-3', now);
    await cardBox.put(card.id, card);
    // Snooze already expired.
    await reviewBox.put(
      card.id,
      CardReviewState(
        cardId: card.id,
        nextReviewDate: now,
        snoozedUntil: now.subtract(const Duration(hours: 1)),
      ),
    );
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    controller.loadDueCards(now: now);

    expect(controller.dueCards.length, 1);
    expect(controller.currentCard?.id, 'snooze-3');
  });

  test('snoozeCurrentCard is no-op when no current card', () async {
    final now = DateTime(2026, 8, 14, 10);
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    // No cards loaded – should not throw.
    await controller.snoozeCurrentCard(const Duration(days: 1), now: now);
    expect(controller.dueCards.length, 0);
  });

  test('submitReviewWithOverride applies SM-2 then overrides easeFactor', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = makeCard('override-1', now);
    await cardBox.put(card.id, card);
    await reviewBox.put(
      card.id,
      CardReviewState(cardId: card.id, nextReviewDate: now),
    );
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );
    controller.loadDueCards(now: now);
    controller.revealAnswer();

    await controller.submitReviewWithOverride(
      ReviewQuality.good,
      1.5, // custom ease factor
      now: now,
    );

    final state = reviewBox.get('override-1')!;
    // SM-2 computed interval + repetitions should be preserved.
    expect(state.repetitions, 1);
    // But the easeFactor should be overridden, not the SM-2 value.
    expect(state.easeFactor, 1.5);
    expect(state.isManuallyMarkedHard, isTrue);
  });

  test('dueCount excludes snoozed cards', () async {
    final now = DateTime(2026, 8, 14, 10);
    final visible = makeCard('visible', now);
    final hidden = makeCard('hidden', now);
    await cardBox.putAll({visible.id: visible, hidden.id: hidden});
    await reviewBox.put(
      hidden.id,
      CardReviewState(
        cardId: hidden.id,
        nextReviewDate: now,
        snoozedUntil: now.add(const Duration(days: 3)),
      ),
    );
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    expect(controller.dueCount(now: now), 1);
  });
}
