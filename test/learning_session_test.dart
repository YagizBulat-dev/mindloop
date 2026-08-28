import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/reactive/due_count_revision.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/logic/spaced_repetition.dart';
import 'package:mindloop/features/review/controllers/learning_session_controller.dart';
import 'package:mindloop/features/review/controllers/review_controller.dart';
import 'package:mindloop/features/review/data/models/learning_session.dart';
import 'package:mindloop/features/review/data/models/session_mode_adapter.dart';
import 'package:mindloop/features/review/logic/session_tracker.dart';

void main() {
  late Directory directory;
  late Box<LearningSession> sessionBox;
  late Box<AppCard> cardBox;
  late Box<CardReviewState> reviewBox;
  late Box<int> logBox;
  late Box<int> qualityLogBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_session_test_');
    Hive.init(directory.path);
    Hive.registerAdapter(AppCardAdapter());
    Hive.registerAdapter(CardReviewStateAdapter());
    Hive.registerAdapter(SessionModeAdapter());
    Hive.registerAdapter(LearningSessionAdapter());
    sessionBox = await Hive.openBox<LearningSession>('sessions');
    cardBox = await Hive.openBox<AppCard>('cards');
    reviewBox = await Hive.openBox<CardReviewState>('reviews');
    logBox = await Hive.openBox<int>('logs');
    qualityLogBox = await Hive.openBox<int>('quality-logs');
  });

  setUp(() async {
    await sessionBox.clear();
    await cardBox.clear();
    await reviewBox.clear();
    await logBox.clear();
    await qualityLogBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  final now = DateTime(2026, 8, 14, 10);

  group('session tracker (pure)', () {
    test('records qualities and undo keeps counters consistent', () {
      var tracker = startSessionTracker(
        id: 's1',
        mode: SessionMode.normal,
        plannedCount: 3,
        now: now,
      );

      tracker = recordSessionQuality(tracker, ReviewQuality.good);
      tracker = recordSessionQuality(tracker, ReviewQuality.good);
      tracker = recordSessionQuality(tracker, ReviewQuality.again);

      expect(tracker.completedCount, 3);
      expect(tracker.qualityCounts[ReviewQuality.good.index], 2);
      expect(tracker.qualityCounts[ReviewQuality.again.index], 1);

      tracker = undoSessionQuality(tracker, ReviewQuality.good);
      expect(tracker.completedCount, 2);
      expect(tracker.qualityCounts[ReviewQuality.good.index], 1);

      // Undo below zero never goes negative.
      tracker = undoSessionQuality(tracker, ReviewQuality.easy);
      expect(tracker.completedCount, 1);
    });

    test('builds a persisted session with real duration', () {
      final tracker = startSessionTracker(
        id: 's2',
        mode: SessionMode.autopilot,
        plannedCount: 16,
        now: now,
      );
      final session = buildLearningSession(
        tracker,
        endedAt: now.add(const Duration(minutes: 7, seconds: 25)),
        earlyExit: false,
      );

      expect(session.id, 's2');
      expect(session.mode, SessionMode.autopilot);
      expect(session.completed, isTrue);
      expect(session.earlyExit, isFalse);
      expect(session.durationSeconds, 445);
    });
  });

  group('LearningSessionController', () {
    test('start/submit/complete persists a completed session', () async {
      final sessionController = LearningSessionController(sessionBox);
      final review = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
        qualityLogBox,
        sessionController,
      );

      final cards = List.generate(
        2,
        (index) => AppCard(
          id: 'c$index',
          deckId: 'deck',
          front: 'f$index',
          back: 'b$index',
          createdAt: now,
        ),
      );
      await cardBox.putAll({for (final card in cards) card.id: card});
      review.loadDueCards(now: now);
      sessionController.startSession(
        mode: SessionMode.quick,
        plannedCount: review.dueCards.length,
        now: now,
      );

      review.revealAnswer();
      await review.submitReview(ReviewQuality.good, now: now);
      review.revealAnswer();
      await review.submitReview(ReviewQuality.easy, now: now);

      expect(sessionController.current?.completedCount, 2);

      final persisted = await sessionController.finishSession(
        now: now.add(const Duration(minutes: 3)),
      );

      expect(sessionController.current, isNull);
      expect(sessionBox.length, 1);
      expect(persisted.completed, isTrue);
      expect(persisted.earlyExit, isFalse);
      expect(persisted.plannedCount, 2);
      expect(persisted.completedCount, 2);
      expect(persisted.qualityCounts[ReviewQuality.good.index], 1);
      expect(persisted.qualityCounts[ReviewQuality.easy.index], 1);
      expect(persisted.durationSeconds, 180);
      expect(persisted.mode, SessionMode.quick);
    });

    test('undo after submit keeps the session tracker consistent', () async {
      final sessionController = LearningSessionController(sessionBox);
      final review = ReviewController(
        cardBox,
        reviewBox,
        logBox,
        DueCountRevision(),
        qualityLogBox,
        sessionController,
      );

      final card = AppCard(
        id: 'undo-card',
        deckId: 'deck',
        front: 'f',
        back: 'b',
        createdAt: now,
      );
      await cardBox.put(card.id, card);
      review.loadDueCards(now: now);
      sessionController.startSession(
        mode: SessionMode.normal,
        plannedCount: 1,
        now: now,
      );

      review.revealAnswer();
      await review.submitReview(ReviewQuality.good, now: now);
      expect(sessionController.current?.completedCount, 1);

      expect(await review.undoLastReview(), isTrue);
      expect(sessionController.current?.completedCount, 0);
      expect(
        sessionController.current?.qualityCounts[ReviewQuality.good.index],
        0,
      );

      final persisted = await sessionController.finishSession(
        now: now.add(const Duration(minutes: 1)),
      );
      expect(persisted.completedCount, 0);
      expect(persisted.completed, isTrue);
    });

    test('early exit is recorded, never mistaken for completed', () async {
      final sessionController = LearningSessionController(sessionBox);
      sessionController.startSession(
        mode: SessionMode.rescue,
        plannedCount: 10,
        now: now,
      );

      final persisted = await sessionController.finishSession(
        earlyExit: true,
        now: now.add(const Duration(minutes: 2)),
      );

      expect(persisted.earlyExit, isTrue);
      expect(persisted.completed, isFalse);
      expect(sessionBox.length, 1);
      expect(persisted.durationSeconds, 120);
    });

    test(
      'a session with zero cards never gets recorded as completed',
      () async {
        final sessionController = LearningSessionController(sessionBox);
        // No cards, so no session is ever started.
        expect(sessionController.current, isNull);
        expect(() => sessionController.finishSession(), throwsStateError);
        expect(sessionBox.length, 0);
      },
    );

    test('finishSession without an active session throws', () async {
      final sessionController = LearningSessionController(sessionBox);
      expect(() => sessionController.finishSession(), throwsStateError);
    });
  });
}
