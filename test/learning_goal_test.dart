import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/goals/controllers/learning_goal_controller.dart';
import 'package:mindloop/features/goals/data/models/learning_goal.dart';
import 'package:mindloop/features/goals/logic/learning_goal_planner.dart';

void main() {
  late Directory directory;
  late Box<LearningGoal> goalBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp(
      'mindloop_learning_goal_test_',
    );
    Hive.init(directory.path);
    Hive.registerAdapter(LearningGoalAdapter());
    goalBox = await Hive.openBox<LearningGoal>('learning-goals');
  });

  setUp(() async {
    await goalBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  final now = DateTime(2026, 8, 14, 10);

  AppCard card(String id, {String deckId = 'deckA'}) =>
      AppCard(id: id, deckId: deckId, front: id, back: 'back', createdAt: now);

  CardReviewState state(
    String cardId, {
    int repetitions = 3,
    double ease = 2.5,
    int interval = 10,
    DateTime? due,
    DateTime? last,
  }) => CardReviewState(
    cardId: cardId,
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    nextReviewDate: due ?? now,
    lastReviewedAt: last ?? now.subtract(const Duration(days: 5)),
  );

  group('LearningGoalController', () {
    test('creates, persists and reloads a goal with multiple decks', () async {
      final controller = LearningGoalController(goalBox)..onInit();

      final goal = await controller.createGoal(
        title: 'İspanyolca finali',
        examDate: DateTime(2026, 9, 1, 14),
        deckIds: ['a', 'b'],
        tags: ['ispanyolca'],
      );

      expect(controller.activeGoals, hasLength(1));
      expect(goal.deckIds, ['a', 'b']);
      expect(goal.tags, ['ispanyolca']);
      // Exam dates are stored at day granularity.
      expect(goal.examDate, DateTime(2026, 9, 1));

      final reloaded = LearningGoalController(goalBox)..onInit();
      expect(reloaded.goals, hasLength(1));
      expect(reloaded.activeGoals.first.title, 'İspanyolca finali');
    });

    test('update and archive move the goal between lists', () async {
      final controller = LearningGoalController(goalBox)..onInit();
      final goal = await controller.createGoal(
        title: 'Biyoloji',
        examDate: DateTime(2026, 9, 10),
        deckIds: ['deckA'],
      );

      await controller.updateGoal(
        goal,
        title: 'Biyoloji vize',
        deckIds: ['deckA', 'deckB'],
      );
      expect(controller.activeGoals.first.title, 'Biyoloji vize');
      expect(controller.activeGoals.first.deckIds, ['deckA', 'deckB']);

      await controller.archiveGoal(goal.id);
      expect(controller.activeGoals, isEmpty);
      expect(controller.archivedGoals, hasLength(1));

      await controller.restoreGoal(goal.id);
      expect(controller.activeGoals, hasLength(1));
      expect(controller.archivedGoals, isEmpty);

      await controller.deleteGoal(goal.id);
      expect(controller.goals, isEmpty);
    });
  });

  group('planLearningGoal', () {
    LearningGoal goal({
      DateTime? examDate,
      List<String> deckIds = const ['deckA'],
    }) => LearningGoal(
      id: 'g1',
      title: 'Hedef',
      examDate: examDate ?? DateTime(2026, 8, 20),
      deckIds: deckIds,
      createdAt: now,
    );

    test('reports days remaining and relevant card stats', () {
      final cards = [
        card('new'),
        card('healthy'),
        card('risky'),
        card('future'),
      ];
      final states = {
        'healthy': state('healthy', repetitions: 6, ease: 2.6, interval: 20),
        'risky': state(
          'risky',
          repetitions: 1,
          ease: 1.3,
          interval: 1,
          due: now.subtract(const Duration(days: 3)),
          last: now.subtract(const Duration(days: 4)),
        ),
        'future': state('future', due: now.add(const Duration(days: 1))),
      };
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 20)),
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
      );

      // Aug 14 -> Aug 20 = 6 days.
      expect(plan.daysRemaining, 6);
      expect(plan.isPastExam, isFalse);
      expect(plan.isExamToday, isFalse);
      expect(plan.totalCards, 4);
      expect(plan.newCount, 1);
      expect(plan.reviewedCount, 3);
      expect(plan.dueCount, 3); // new + healthy + risky
      expect(plan.atRiskCount, 1);
      expect(plan.highRiskCount, 1);
      expect(plan.averageMemoryStrength, greaterThan(0));
      expect(plan.recommendedCardsToday, (4 / 6).ceil());
      expect(plan.recommendedMinutesToday, greaterThan(0));
      expect(plan.progress, closeTo(3 / 4, .0001));
    });

    test('recommended plan is capped by the daily capacity', () {
      final cards = List.generate(120, (index) => card('c$index'));
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 16)), // 2 days
        cards: cards,
        stateOf: (_) => null,
        now: now,
      );

      expect(plan.daysRemaining, 2);
      // ceil(120/2) = 60, capped at 50.
      expect(plan.recommendedCardsToday, 50);
    });

    test('past exam date is handled calmly with a zero recommendation', () {
      final cards = [card('a'), card('b'), card('c')];
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 10)), // 4 days ago
        cards: cards,
        stateOf: (_) => null,
        now: now,
      );

      expect(plan.isPastExam, isTrue);
      expect(plan.daysRemaining, -4);
      expect(plan.recommendedCardsToday, 0);
      expect(plan.countdownLabel, 'Sınav tarihi geçti');
      expect(plan.progress, 0);
    });

    test('exam today recommends the remaining cards, not a panic plan', () {
      final cards = [card('new1'), card('new2'), card('new3'), card('healthy')];
      final states = {
        'healthy': state('healthy', repetitions: 6, ease: 2.6, interval: 20),
      };
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 14)),
        cards: cards,
        stateOf: (id) => states[id],
        now: now,
      );

      expect(plan.isExamToday, isTrue);
      expect(plan.daysRemaining, 0);
      expect(plan.countdownLabel, 'Sınav bugün');
      expect(plan.recommendedCardsToday, 4);
    });

    test('goal decks are scoped: cards outside the deck set are ignored', () {
      final cards = [card('in'), card('out', deckId: 'other')];
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 20)),
        cards: cards,
        stateOf: (_) => null,
        now: now,
      );

      expect(plan.totalCards, 1);
      expect(plan.recommendedCardsToday, 1);
    });

    test('empty deck scope yields a zero plan without errors', () {
      final plan = planLearningGoal(
        goal: goal(examDate: DateTime(2026, 8, 20), deckIds: const []),
        cards: [card('a')],
        stateOf: (_) => null,
        now: now,
      );

      expect(plan.totalCards, 0);
      expect(plan.recommendedCardsToday, 0);
      expect(plan.progress, 0);
    });
  });
}
