import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/constants/app_constants.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/decks/logic/spaced_repetition.dart';
import 'package:mindloop/features/goals/controllers/daily_goal_controller.dart';
import 'package:mindloop/features/review/controllers/review_controller.dart';
import 'package:mindloop/features/stats/controllers/stats_controller.dart';

void main() {
  late Directory directory;
  late Box<Deck> deckBox;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;
  late Box<int> logBox;
  late Box<int> goalBox;
  late Box<int> qualityBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_stats_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(DeckAdapter());
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    deckBox = await Hive.openBox<Deck>('stats-decks');
    cardBox = await Hive.openBox<AppCard>('stats-cards');
    reviewBox = await Hive.openBox<CardReviewState>('stats-reviews');
    logBox = await Hive.openBox<int>('stats-logs');
    goalBox = await Hive.openBox<int>('stats-goal');
    qualityBox = await Hive.openBox<int>('stats-quality');
  });

  setUp(() async {
    await Future.wait([
      deckBox.clear(),
      cardBox.clear(),
      reviewBox.clear(),
      logBox.clear(),
      goalBox.clear(),
      qualityBox.clear(),
    ]);
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('computes daily goal and 30-day quality summaries', () async {
    final now = DateTime(2026, 8, 14, 12);
    await goalBox.put(AppConstants.dailyGoalKey, 5);
    await logBox.put('2026-08-14', 3);
    await qualityBox.put('2026-08-14:good', 4);
    await qualityBox.put('2026-08-14:easy', 2);
    await qualityBox.put('2026-08-14:hard', 1);
    await qualityBox.put('2026-08-14:again', 1);
    await qualityBox.put('2026-07-01:good', 100);
    final controller = StatsController(
      deckBox,
      cardBox,
      reviewBox,
      logBox,
      goalBox,
      qualityBox,
      DueCountRevision(),
    );

    expect(controller.todayCompleted(now: now), 3);
    expect(controller.todayGoalProgress(now: now), .6);
    expect(controller.qualityTotal(now: now), 8);
    expect(controller.qualityCount(ReviewQuality.good, now: now), 4);
    expect(controller.successRate(now: now), .75);
  });

  test('refreshes stats after review submit and undo', () async {
    final now = DateTime(2026, 8, 14, 12);
    final revision = DueCountRevision();
    final card = AppCard(
      id: 'reviewed-card',
      deckId: 'deck',
      front: 'front',
      back: 'back',
      createdAt: now,
    );
    await cardBox.put(card.id, card);
    final stats = StatsController(
      deckBox,
      cardBox,
      reviewBox,
      logBox,
      goalBox,
      qualityBox,
      revision,
    )..onInit();
    final review =
        ReviewController(cardBox, reviewBox, logBox, revision, qualityBox)
          ..loadDueCards(now: now)
          ..revealAnswer();
    var refreshes = 0;
    stats.addListener(() => refreshes++);

    await review.submitReview(ReviewQuality.good, now: now);

    expect(refreshes, 1);
    expect(stats.reviewedCards, 1);
    expect(stats.todayCompleted(now: now), 1);
    expect(stats.qualityCount(ReviewQuality.good, now: now), 1);

    expect(await review.undoLastReview(), isTrue);
    expect(refreshes, 2);
    expect(stats.reviewedCards, 0);
    expect(stats.todayCompleted(now: now), 0);
    expect(stats.qualityCount(ReviewQuality.good, now: now), 0);

    stats.onClose();
  });

  test('refreshes stats after daily goal changes', () async {
    final revision = DueCountRevision();
    final stats = StatsController(
      deckBox,
      cardBox,
      reviewBox,
      logBox,
      goalBox,
      qualityBox,
      revision,
    )..onInit();
    final goals = DailyGoalController(goalBox, logBox, revision);
    var refreshes = 0;
    stats.addListener(() => refreshes++);

    await goals.setCardGoal(20);

    expect(refreshes, 1);
    expect(stats.dailyGoal, 20);

    stats.onClose();
  });
}
