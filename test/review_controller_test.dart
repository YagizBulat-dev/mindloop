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
  late Box<int> qualityLogBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_review_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    cardBox = await Hive.openBox<AppCard>('cards');
    reviewBox = await Hive.openBox<CardReviewState>('reviews');
    logBox = await Hive.openBox<int>('logs');
    qualityLogBox = await Hive.openBox<int>('quality-logs');
  });

  setUp(() async {
    await cardBox.clear();
    await reviewBox.clear();
    await logBox.clear();
    await qualityLogBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'loadDueCards includes final microsecond but excludes next day',
    () async {
      final now = DateTime(2026, 8, 14, 10);
      final finalMicrosecond = AppCard(
        id: 'due',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      );
      final nextDay = AppCard(
        id: 'not-due',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      );
      await cardBox.putAll({
        finalMicrosecond.id: finalMicrosecond,
        nextDay.id: nextDay,
      });
      await reviewBox.putAll({
        finalMicrosecond.id: CardReviewState(
          cardId: finalMicrosecond.id,
          nextReviewDate: DateTime(2026, 8, 14, 23, 59, 59, 999, 999),
        ),
        nextDay.id: CardReviewState(
          cardId: nextDay.id,
          nextReviewDate: DateTime(2026, 8, 15),
        ),
      });
      final controller = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
      );

      controller.loadDueCards(now: now);

      expect(controller.dueCards.map((card) => card.id), ['due']);
    },
  );

  test('concurrent submits advance and log only once', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = AppCard(
      id: 'card',
      deckId: 'deck',
      front: 'front',
      back: 'back',
      createdAt: now,
    );
    await cardBox.put(card.id, card);
    final controller =
        ReviewController(cardBox, reviewBox, logBox, DueCountRevision())
          ..loadDueCards(now: now)
          ..revealAnswer();

    await Future.wait([
      controller.submitReview(ReviewQuality.good, now: now),
      controller.submitReview(ReviewQuality.easy, now: now),
    ]);

    expect(controller.currentIndex.value, 1);
    expect(logBox.get('2026-08-14'), 1);
    expect(reviewBox.get(card.id)?.repetitions, 1);
    expect(controller.isSubmitting.value, isFalse);
  });

  test('progress and undo restore review state and both logs', () async {
    final now = DateTime(2026, 8, 14, 10);
    final card = AppCard(
      id: 'undo-card',
      deckId: 'deck',
      front: 'front',
      back: 'back',
      createdAt: now,
    );
    final previous = CardReviewState(
      cardId: card.id,
      easeFactor: 2.2,
      intervalDays: 3,
      repetitions: 2,
      nextReviewDate: now,
      lastReviewedAt: now.subtract(const Duration(days: 3)),
    );
    await cardBox.put(card.id, card);
    await reviewBox.put(card.id, previous);
    await logBox.put('2026-08-14', 4);
    await qualityLogBox.put('2026-08-14:good', 2);
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
      qualityLogBox,
    )..loadDueCards(now: now);

    expect(controller.displayPosition, 1);
    expect(controller.totalCards, 1);
    controller.revealAnswer();
    await controller.submitReview(ReviewQuality.good, now: now);

    expect(controller.currentIndex.value, 1);
    expect(controller.canUndo.value, isTrue);
    expect(logBox.get('2026-08-14'), 5);
    expect(qualityLogBox.get('2026-08-14:good'), 3);

    expect(await controller.undoLastReview(), isTrue);
    final restored = reviewBox.get(card.id)!;
    expect(restored.easeFactor, previous.easeFactor);
    expect(restored.intervalDays, previous.intervalDays);
    expect(restored.repetitions, previous.repetitions);
    expect(restored.nextReviewDate, previous.nextReviewDate);
    expect(logBox.get('2026-08-14'), 4);
    expect(qualityLogBox.get('2026-08-14:good'), 2);
    expect(controller.currentIndex.value, 0);
    expect(controller.answerVisible.value, isTrue);
    expect(controller.canUndo.value, isFalse);
    expect(await controller.undoLastReview(), isFalse);
  });

  test(
    'quick review loads a prioritized capped subset and resets session',
    () async {
      final now = DateTime(2026, 8, 14, 10);
      final cards = [
        AppCard(
          id: 'overdue',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
        AppCard(
          id: 'new1',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
        AppCard(
          id: 'new2',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
        AppCard(
          id: 'new3',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
      ];
      await cardBox.putAll({for (final card in cards) card.id: card});
      await reviewBox.put(
        'overdue',
        CardReviewState(
          cardId: 'overdue',
          easeFactor: 1.3,
          intervalDays: 1,
          repetitions: 1,
          nextReviewDate: now.subtract(const Duration(days: 3)),
          lastReviewedAt: now.subtract(const Duration(days: 4)),
        ),
      );
      final controller = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
      );

      controller.loadQuickReview(limit: 2, now: now);

      expect(controller.dueCards.length, 2);
      expect(controller.dueCards.first.id, 'overdue');
      expect(controller.currentIndex.value, 0);
      expect(controller.answerVisible.value, isFalse);
      expect(controller.isSubmitting.value, isFalse);
      expect(controller.canUndo.value, isFalse);
    },
  );

  test('quick review with no limit loads all prioritized due cards', () async {
    final now = DateTime(2026, 8, 14, 10);
    final cards = [
      AppCard(
        id: 'a',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      ),
      AppCard(
        id: 'b',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      ),
    ];
    await cardBox.putAll({for (final card in cards) card.id: card});
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    controller.loadQuickReview(now: now);

    expect(controller.dueCards.length, 2);
    expect(controller.totalCards, 2);
  });

  test(
    'autopilot session plans a time-budgeted prioritized subset and resets session',
    () async {
      final now = DateTime(2026, 8, 14, 10);
      final cards = List.generate(
        30,
        (index) => AppCard(
          id: 'c$index',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
      );
      await cardBox.putAll({for (final card in cards) card.id: card});
      await reviewBox.put(
        'c0',
        CardReviewState(
          cardId: 'c0',
          easeFactor: 1.3,
          intervalDays: 1,
          repetitions: 1,
          nextReviewDate: now.subtract(const Duration(days: 4)),
          lastReviewedAt: now.subtract(const Duration(days: 5)),
        ),
      );
      final controller = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
      );

      controller.loadAutopilotSession(minutes: 5, now: now);

      // 5 minutes of estimated review time fits 16 cards.
      expect(controller.dueCards.length, 16);
      expect(controller.dueCards.first.id, 'c0');
      expect(controller.dueCards.toSet().length, 16); // duplicate-free
      expect(controller.currentIndex.value, 0);
      expect(controller.answerVisible.value, isFalse);
      expect(controller.isSubmitting.value, isFalse);
      expect(controller.canUndo.value, isFalse);
    },
  );

  test(
    'autopilot session loads all due cards when the workload fits the budget',
    () async {
      final now = DateTime(2026, 8, 14, 10);
      final cards = [
        AppCard(
          id: 'only',
          deckId: 'deck',
          front: 'front',
          back: 'back',
          createdAt: now,
        ),
      ];
      await cardBox.putAll({for (final card in cards) card.id: card});
      final controller = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
      );

      controller.loadAutopilotSession(minutes: 5, now: now);

      expect(controller.dueCards.length, 1);
    },
  );

  test('today summary splits new vs review and tracks at-risk cards', () async {
    final now = DateTime(2026, 8, 14, 10);
    final cards = [
      AppCard(
        id: 'new',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      ),
      AppCard(
        id: 'review',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      ),
      AppCard(
        id: 'future',
        deckId: 'deck',
        front: 'front',
        back: 'back',
        createdAt: now,
      ),
    ];
    await cardBox.putAll({for (final card in cards) card.id: card});
    await reviewBox.putAll({
      'review': CardReviewState(
        cardId: 'review',
        easeFactor: 2.5,
        intervalDays: 10,
        repetitions: 5,
        nextReviewDate: now,
        lastReviewedAt: now.subtract(const Duration(days: 5)),
      ),
      'future': CardReviewState(
        cardId: 'future',
        nextReviewDate: now.add(const Duration(days: 1)),
      ),
    });
    final controller = ReviewController(
      cardBox,
      reviewBox,
      logBox,
      DueCountRevision(),
    );

    final summary = controller.todaySummary(now: now);

    expect(summary.total, 2);
    expect(summary.newCount, 1);
    expect(summary.reviewCount, 1);
    expect(summary.atRiskCount, 0);
    expect(summary.seriousBacklog, isFalse);
  });

  test('ReviewSessionArgs parses null, string and map arguments', () {
    expect(ReviewSessionArgs.from(null)?.deckId, isNull);
    expect(ReviewSessionArgs.from(null)?.quick, isFalse);

    expect(ReviewSessionArgs.from('deck1')?.deckId, 'deck1');
    expect(ReviewSessionArgs.from('deck1')?.quick, isFalse);
    expect(ReviewSessionArgs.from('  ')?.deckId, isNull);
    expect(ReviewSessionArgs.from(''), isNull);

    final quick = ReviewSessionArgs.from({
      'quick': true,
      'limit': 10,
      'deckId': 'd1',
    });
    expect(quick?.quick, isTrue);
    expect(quick?.limit, 10);
    expect(quick?.deckId, 'd1');

    final invalidLimit = ReviewSessionArgs.from({'quick': true, 'limit': -3});
    expect(invalidLimit?.quick, isTrue);
    expect(invalidLimit?.limit, isNull);

    final minutes = ReviewSessionArgs.from({
      'quick': true,
      'minutes': 10,
      'deckId': 'd1',
    });
    expect(minutes?.quick, isTrue);
    expect(minutes?.minutes, 10);
    expect(minutes?.deckId, 'd1');
    expect(minutes?.limit, isNull);

    final invalidMinutes = ReviewSessionArgs.from({
      'quick': true,
      'minutes': 0,
    });
    expect(invalidMinutes?.minutes, isNull);

    // minutes wins over limit when both are present.
    final both = ReviewSessionArgs.from({
      'quick': true,
      'minutes': 15,
      'limit': 5,
    });
    expect(both?.minutes, 15);
    expect(both?.limit, 5);

    expect(ReviewSessionArgs.from(42), isNull);
  });
}
