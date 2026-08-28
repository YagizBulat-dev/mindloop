import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/goals/data/models/daily_goal.dart';
import 'package:mindloop/features/goals/data/models/learning_goal.dart';
import 'package:mindloop/features/goals/logic/daily_goal_logic.dart';
import 'package:mindloop/features/goals/logic/learning_goal_planner.dart';
import 'package:mindloop/features/home/presentation/today_screen.dart';
import 'package:mindloop/features/review/logic/forgetting_radar.dart';
import 'package:mindloop/features/review/logic/quick_review.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  final summary = TodaySummary(
    total: 25,
    newCount: 5,
    reviewCount: 20,
    atRiskCount: 2,
    seriousBacklog: false,
  );

  DailyGoalProgress cardProgress = const DailyGoalProgress(
    mode: DailyGoalMode.cards,
    completedCards: 3,
    completedUnits: 3,
    goalUnits: 10,
    progress: .3,
    isCompleted: false,
  );

  final radar = ForgettingRadar(
    newCount: 5,
    lowCount: 12,
    mediumCount: 6,
    highCount: 2,
  );

  final goal = LearningGoal(
    id: 'g1',
    title: 'İspanyolca sınavı',
    examDate: DateTime(2026, 9, 1),
    deckIds: const ['d1'],
    createdAt: DateTime(2026, 8, 1),
  );

  final goalPlan = LearningGoalPlan(
    daysRemaining: 18,
    isPastExam: false,
    isExamToday: false,
    totalCards: 40,
    newCount: 10,
    reviewedCount: 30,
    dueCount: 12,
    atRiskCount: 2,
    averageMemoryStrength: 55,
    lowRiskCount: 20,
    mediumRiskCount: 8,
    highRiskCount: 2,
    recommendedCardsToday: 20,
    recommendedMinutesToday: 6,
    progress: .75,
  );

  Widget dashboard({
    LearningGoal? goal,
    LearningGoalPlan? goalPlan,
    List<Deck> decks = const [],
  }) => _wrap(
    DashboardContent(
      summary: summary,
      goalProgress: cardProgress,
      radar: radar,
      goal: goal,
      goalPlan: goalPlan,
      decks: decks,
      onStartReview: () {},
      onQuickReview: (_) {},
      onStartRescue: () {},
      onOpenGoal: () {},
      onOpenDeck: (_) {},
    ),
  );

  testWidgets('dashboard renders main CTA, radar, goal and quick sessions', (
    tester,
  ) async {
    await tester.pumpWidget(
      dashboard(
        goal: goal,
        goalPlan: goalPlan,
        decks: [
          Deck(
            id: 'd1',
            name: 'İspanyolca',
            icon: 1,
            color: 1,
            createdAt: DateTime(2026),
          ),
        ],
      ),
    );

    // Main Start CTA.
    expect(find.text('Tekrarı başlat'), findsOneWidget);
    // Quick sessions (5/10/15).
    expect(find.text('5 dk · 16 kart'), findsOneWidget);
    expect(find.text('10 dk · 25 kart'), findsOneWidget);
    expect(find.text('15 dk · 25 kart'), findsOneWidget);
    // Forgetting Radar with calm at-risk message (also echoed by the
    // summary card, so it may appear more than once).
    expect(find.text('Unutma radarı'), findsOneWidget);
    expect(find.textContaining('2 kart için unutma riski'), findsWidgets);
    // Active learning goal with the recommended amount.
    expect(find.text('Öğrenme hedefi'), findsOneWidget);
    expect(find.text('İspanyolca sınavı'), findsOneWidget);
    expect(find.textContaining('Bugün önerilen: 20 kart'), findsOneWidget);
    // Separate deck access.
    expect(find.text('Desteler'), findsOneWidget);
    expect(find.text('İspanyolca'), findsOneWidget);
  });

  testWidgets('dashboard stays calm when nothing is due', (tester) async {
    final empty = TodaySummary(
      total: 0,
      newCount: 0,
      reviewCount: 0,
      atRiskCount: 0,
      seriousBacklog: false,
    );
    await tester.pumpWidget(
      _wrap(
        DashboardContent(
          summary: empty,
          goalProgress: cardProgress,
          radar: const ForgettingRadar(
            newCount: 0,
            lowCount: 0,
            mediumCount: 0,
            highCount: 0,
          ),
          goal: null,
          goalPlan: null,
          decks: const [],
          onStartReview: () {},
          onQuickReview: (_) {},
          onStartRescue: () {},
          onOpenGoal: () {},
          onOpenDeck: (_) {},
        ),
      ),
    );

    expect(find.textContaining('Ritmini koruyorsun'), findsOneWidget);
    expect(find.text('Kontrol et'), findsOneWidget);
    expect(find.text('Öğrenme hedefi'), findsNothing);
    expect(find.textContaining('Henüz deste yok'), findsOneWidget);
  });

  testWidgets('minute-based goal label uses minutes on the dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        DashboardContent(
          summary: summary,
          goalProgress: const DailyGoalProgress(
            mode: DailyGoalMode.minutes,
            completedCards: 33,
            completedUnits: 9,
            goalUnits: 10,
            progress: .9,
            isCompleted: false,
          ),
          radar: radar,
          goal: null,
          goalPlan: null,
          decks: const [],
          onStartReview: () {},
          onQuickReview: (_) {},
          onStartRescue: () {},
          onOpenGoal: () {},
          onOpenDeck: (_) {},
        ),
      ),
    );

    expect(find.text('Günlük hedef: 9 / 10 dk'), findsOneWidget);
  });

  testWidgets('serious backlog shows the rescue offer', (tester) async {
    final backlog = TodaySummary(
      total: 40,
      newCount: 10,
      reviewCount: 30,
      atRiskCount: 5,
      seriousBacklog: true,
    );
    await tester.pumpWidget(
      _wrap(
        DashboardContent(
          summary: backlog,
          goalProgress: cardProgress,
          radar: radar,
          goal: null,
          goalPlan: null,
          decks: const [],
          onStartReview: () {},
          onQuickReview: (_) {},
          onStartRescue: () {},
          onOpenGoal: () {},
          onOpenDeck: (_) {},
        ),
      ),
    );

    expect(find.text('Kurtarma seansı'), findsOneWidget);
    expect(find.text('10 kartla başla'), findsOneWidget);
  });
}
