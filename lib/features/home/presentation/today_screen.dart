import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../decks/controllers/deck_controller.dart';
import '../../decks/data/models/deck.dart';
import '../../decks/presentation/widgets/today_summary_card.dart';
import '../../goals/controllers/daily_goal_controller.dart';
import '../../goals/controllers/learning_goal_controller.dart';
import '../../goals/data/models/daily_goal.dart';
import '../../goals/data/models/learning_goal.dart';
import '../../goals/logic/daily_goal_logic.dart';
import '../../goals/logic/learning_goal_planner.dart';
import '../../review/controllers/review_controller.dart';
import '../../review/logic/forgetting_radar.dart';
import '../../review/logic/quick_review.dart';
import 'widgets/forgetting_radar_card.dart';
import 'widgets/learning_goal_card.dart';

/// Bugün tab: the dashboard. Information hierarchy is:
/// Autopilot plan + main Start CTA → Forgetting Radar → active Learning Goal
/// → 5/10/15 quick sessions → today's progress → separate deck access.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  ReviewController get _reviewController => Get.find<ReviewController>();
  DailyGoalController get _goalController => Get.find<DailyGoalController>();
  LearningGoalController get _goalListController =>
      Get.find<LearningGoalController>();
  DeckController get _deckController => Get.find<DeckController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Her yerde ara',
            onPressed: () =>
                Get.toNamed(AppConstants.searchRoute, preventDuplicates: true),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: 'Öğrenme hedefleri',
            onPressed: () => Get.toNamed(
              AppConstants.learningGoalsRoute,
              preventDuplicates: true,
            ),
            icon: const Icon(Icons.flag_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final summary = _reviewController.todaySummary();
          final goalProgress = _goalController.progress();
          final radar = computeForgettingRadar(
            cards: _deckController.cards,
            stateOf: (cardId) => _reviewController.reviewStateFor(cardId),
          );
          final activeGoals = _goalListController.activeGoals;
          final firstGoal = activeGoals.isEmpty ? null : activeGoals.first;
          final goalPlan = firstGoal == null
              ? null
              : _goalListController.planFor(
                  firstGoal,
                  cards: _deckController.cards,
                  stateOf: (cardId) => _reviewController.reviewStateFor(cardId),
                );
          return DashboardContent(
            summary: summary,
            goalProgress: goalProgress,
            radar: radar,
            goal: firstGoal,
            goalPlan: goalPlan,
            decks: _deckController.decks,
            onStartReview: () => _startToday(context, summary.total),
            onQuickReview: (minutes) => _startTimeSession(context, minutes),
            onStartRescue: () => _startRescue(context),
            onOpenGoal: () => Get.toNamed(
              AppConstants.learningGoalsRoute,
              preventDuplicates: true,
            ),
            onOpenDeck: (deckId) => Get.toNamed(
              AppConstants.deckDetailRoute,
              arguments: deckId,
              preventDuplicates: true,
            ),
          );
        }),
      ),
    );
  }

  void _startToday(BuildContext context, int dueCount) {
    if (dueCount > 0) {
      Get.toNamed(AppConstants.reviewRoute, preventDuplicates: true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bugün tekrar bekleyen kart yok.')),
    );
  }

  void _startRescue(BuildContext context) {
    Get.toNamed(
      AppConstants.reviewRoute,
      arguments: {'quick': true, 'limit': rescueSessionSize, 'rescue': true},
      preventDuplicates: true,
    );
  }

  void _startTimeSession(BuildContext context, int minutes) {
    if (minutes <= 0) return;
    Get.toNamed(
      AppConstants.reviewRoute,
      arguments: {'quick': true, 'minutes': minutes},
      preventDuplicates: true,
    );
  }
}

/// Pure dashboard layout fed with plain data. Kept separate from the
/// controllers so widget tests can exercise the whole hierarchy (main CTA,
/// radar, goal, quick sessions) without a live Get/Hive setup.
class DashboardContent extends StatelessWidget {
  const DashboardContent({
    super.key,
    required this.summary,
    required this.goalProgress,
    required this.radar,
    required this.goal,
    required this.goalPlan,
    required this.decks,
    required this.onStartReview,
    required this.onQuickReview,
    required this.onStartRescue,
    required this.onOpenGoal,
    required this.onOpenDeck,
  });

  final TodaySummary summary;
  final DailyGoalProgress goalProgress;
  final ForgettingRadar radar;
  final LearningGoal? goal;
  final LearningGoalPlan? goalPlan;
  final List<Deck> decks;
  final VoidCallback onStartReview;
  final ValueChanged<int> onQuickReview;
  final VoidCallback onStartRescue;
  final VoidCallback onOpenGoal;
  final ValueChanged<String> onOpenDeck;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TodaySummaryCard(
                summary: summary,
                completed: goalProgress.completedUnits,
                goal: goalProgress.goalUnits,
                goalLabel: goalProgress.mode == DailyGoalMode.minutes
                    ? 'Günlük hedef: ${goalProgress.completedUnits} / ${goalProgress.goalUnits} dk'
                    : null,
                onStartReview: onStartReview,
                onQuickReview: onQuickReview,
              ),
              if (summary.seriousBacklog) ...[
                const SizedBox(height: 12),
                _rescueCard(context),
              ],
              const SizedBox(height: 12),
              ForgettingRadarCard(radar: radar),
              if (goal != null && goalPlan != null) ...[
                const SizedBox(height: 12),
                LearningGoalCard(goal: goal!, plan: goalPlan!),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onOpenGoal,
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Tüm hedefler'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _deckAccessSection(context, decks),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _rescueCard(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Kurtarma seansı',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'Biraz kart birikmiş; sorun değil. En öncelikli 10 kartla küçük bir adım atalım.',
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onStartRescue,
              icon: const Icon(Icons.healing_rounded),
              label: const Text('10 kartla başla'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _deckAccessSection(BuildContext context, List<Deck> decks) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Desteler', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        if (decks.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.auto_stories_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Henüz deste yok. Desteler sekmesinden ilk desteni oluşturabilirsin.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final deck in decks)
                ActionChip(
                  avatar: Icon(
                    Icons.menu_book_rounded,
                    size: 16,
                    color: Color(deck.color),
                  ),
                  label: Text(deck.name),
                  onPressed: () => onOpenDeck(deck.id),
                ),
            ],
          ),
      ],
    );
  }
}
