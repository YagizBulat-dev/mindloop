import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/decks/service/export_service.dart';
import 'package:mindloop/features/goals/data/models/daily_goal.dart';
import 'package:mindloop/features/goals/data/models/daily_goal_mode_adapter.dart';
import 'package:mindloop/features/goals/data/models/learning_goal.dart';
import 'package:mindloop/features/review/data/models/learning_session.dart';
import 'package:mindloop/features/review/data/models/session_mode_adapter.dart';

void main() {
  late Directory directory;
  late Box<Deck> deckBox;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;
  late Box<int> reviewLogBox;
  late Box<int> dailyGoalBox;
  late Box<DailyGoal> dailyGoalSettingsBox;
  late Box<LearningGoal> learningGoalBox;
  late Box<LearningSession> learningSessionBox;
  late Box<int> reviewQualityLogBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('export_service_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(DeckAdapter());
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    Hive.registerAdapter(DailyGoalModeAdapter());
    Hive.registerAdapter(DailyGoalAdapter());
    Hive.registerAdapter(LearningGoalAdapter());
    Hive.registerAdapter(SessionModeAdapter());
    Hive.registerAdapter(LearningSessionAdapter());

    deckBox = await Hive.openBox<Deck>('export-decks');
    cardBox = await Hive.openBox<AppCard>('export-cards');
    reviewBox = await Hive.openBox<CardReviewState>('export-reviews');
    reviewLogBox = await Hive.openBox<int>('export-review-log');
    dailyGoalBox = await Hive.openBox<int>('export-daily-goal');
    dailyGoalSettingsBox =
        await Hive.openBox<DailyGoal>('export-daily-goal-settings');
    learningGoalBox = await Hive.openBox<LearningGoal>('export-learning-goals');
    learningSessionBox =
        await Hive.openBox<LearningSession>('export-learning-sessions');
    reviewQualityLogBox =
        await Hive.openBox<int>('export-review-quality-log');
  });

  setUp(() async {
    await Future.wait([
      deckBox.clear(),
      cardBox.clear(),
      reviewBox.clear(),
      reviewLogBox.clear(),
      dailyGoalBox.clear(),
      dailyGoalSettingsBox.clear(),
      learningGoalBox.clear(),
      learningSessionBox.clear(),
      reviewQualityLogBox.clear(),
    ]);
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  ExportService createService() => ExportService(
        deckBox: deckBox,
        cardBox: cardBox,
        reviewBox: reviewBox,
        reviewLogBox: reviewLogBox,
        dailyGoalBox: dailyGoalBox,
        dailyGoalSettingsBox: dailyGoalSettingsBox,
        learningGoalBox: learningGoalBox,
        learningSessionBox: learningSessionBox,
        reviewQualityLogBox: reviewQualityLogBox,
      );

  group('ExportService round-trip', () {
    test('Deck + Card + ReviewState round-trip preserves data', () async {
      final now = DateTime(2026, 8, 18, 10);
      final deck = Deck(
        id: 'deck-1',
        name: 'İspanyolca',
        icon: 0,
        color: 0xFFB85C3B,
        createdAt: now,
        description: 'Açıklama',
      );
      await deckBox.put(deck.id, deck);

      final card = AppCard(
        id: 'card-1',
        deckId: 'deck-1',
        front: 'Merhaba',
        back: 'Hello',
        createdAt: now,
        tags: ['selamlaşma'],
        cardType: 0,
      );
      await cardBox.put(card.id, card);

      final state = CardReviewState(
        cardId: 'card-1',
        easeFactor: 2.6,
        intervalDays: 5,
        repetitions: 3,
        nextReviewDate: now.add(const Duration(days: 2)),
        lastReviewedAt: now,
      );
      await reviewBox.put(card.id, state);

      // Export
      final service = createService();
      final json = await service.exportAllToJson();

      // Clear everything
      await Future.wait([
        deckBox.clear(),
        cardBox.clear(),
        reviewBox.clear(),
      ]);

      expect(deckBox.length, 0);

      // Import
      await service.importFromJson(json);

      // Verify
      expect(deckBox.length, 1);
      expect(cardBox.length, 1);
      expect(reviewBox.length, 1);

      final importedDeck = deckBox.get('deck-1');
      expect(importedDeck, isNotNull);
      expect(importedDeck!.name, 'İspanyolca');
      expect(importedDeck.description, 'Açıklama');

      final importedCard = cardBox.get('card-1');
      expect(importedCard, isNotNull);
      expect(importedCard!.front, 'Merhaba');
      expect(importedCard.back, 'Hello');
      expect(importedCard.tags, ['selamlaşma']);

      final importedState = reviewBox.get('card-1');
      expect(importedState, isNotNull);
      expect(importedState!.easeFactor, 2.6);
      expect(importedState.intervalDays, 5);
    });

    test('reviewLog and qualityLog round-trip', () async {
      await reviewLogBox.put('2026-08-18', 15);
      await reviewLogBox.put('2026-08-17', 20);
      await reviewQualityLogBox.put('2026-08-18:good', 10);
      await reviewQualityLogBox.put('2026-08-18:easy', 5);

      final service = createService();
      final json = await service.exportAllToJson();

      await Future.wait([
        reviewLogBox.clear(),
        reviewQualityLogBox.clear(),
      ]);

      await service.importFromJson(json);

      expect(reviewLogBox.get('2026-08-18'), 15);
      expect(reviewLogBox.get('2026-08-17'), 20);
      expect(reviewQualityLogBox.get('2026-08-18:good'), 10);
      expect(reviewQualityLogBox.get('2026-08-18:easy'), 5);
    });

    test('DailyGoal and LearningGoal round-trip', () async {
      await dailyGoalBox.put('daily_goal_cards', 20);

      final dailyGoal = DailyGoal(mode: DailyGoalMode.minutes, value: 15);
      await dailyGoalSettingsBox.put('daily_goal_model', dailyGoal);

      final learningGoal = LearningGoal(
        id: 'goal-1',
        title: 'YDS Sınavı',
        examDate: DateTime(2026, 12, 1),
        deckIds: ['deck-1'],
        tags: ['exam'],
        createdAt: DateTime(2026, 1, 1),
        archived: false,
      );
      await learningGoalBox.put('goal-1', learningGoal);

      final service = createService();
      final json = await service.exportAllToJson();

      await Future.wait([
        dailyGoalBox.clear(),
        dailyGoalSettingsBox.clear(),
        learningGoalBox.clear(),
      ]);

      await service.importFromJson(json);

      expect(dailyGoalBox.get('daily_goal_cards'), 20);
      final importedGoal = dailyGoalSettingsBox.get('daily_goal_model');
      expect(importedGoal, isNotNull);
      expect(importedGoal!.mode, DailyGoalMode.minutes);
      expect(importedGoal.value, 15);

      final importedLearningGoal = learningGoalBox.get('goal-1');
      expect(importedLearningGoal, isNotNull);
      expect(importedLearningGoal!.title, 'YDS Sınavı');
      expect(importedLearningGoal.deckIds, ['deck-1']);
    });

    test('LearningSession round-trip', () async {
      final session = LearningSession(
        id: 'session-1',
        mode: SessionMode.quick,
        startedAt: DateTime(2026, 8, 18, 9),
        endedAt: DateTime(2026, 8, 18, 9, 5),
        plannedCount: 10,
        completedCount: 8,
        qualityCounts: [1, 1, 4, 2],
        durationSeconds: 300,
        earlyExit: false,
        completed: true,
      );
      await learningSessionBox.put('session-1', session);

      final service = createService();
      final json = await service.exportAllToJson();

      await learningSessionBox.clear();
      await service.importFromJson(json);

      final imported = learningSessionBox.get('session-1');
      expect(imported, isNotNull);
      expect(imported!.id, 'session-1');
      expect(imported.mode, SessionMode.quick);
      expect(imported.completedCount, 8);
      expect(imported.qualityCounts, [1, 1, 4, 2]);
      expect(imported.durationSeconds, 300);
    });

    test('empty data set is handled safely', () async {
      final service = createService();
      final json = await service.exportAllToJson();

      expect(deckBox.length, 0);
      expect(cardBox.length, 0);

      // Importing an empty export should clear boxes without error.
      await service.importFromJson(json);

      expect(deckBox.length, 0);
      expect(cardBox.length, 0);
      expect(reviewBox.length, 0);
      expect(reviewLogBox.length, 0);
    });

    test('overwrite mode replaces existing data', () async {
      final service = createService();

      // First, export an empty dataset
      final json = await service.exportAllToJson();

      // Now pre-populate with old data
      final oldDeck = Deck(
        id: 'old-deck',
        name: 'Eski Deste',
        icon: 0,
        color: 0,
        createdAt: DateTime(2026, 1, 1),
      );
      await deckBox.put(oldDeck.id, oldDeck);
      expect(deckBox.length, 1);

      // Import the empty dataset — old data should be wiped
      await service.importFromJson(json);
      expect(deckBox.length, 0);
    });
  });
}
