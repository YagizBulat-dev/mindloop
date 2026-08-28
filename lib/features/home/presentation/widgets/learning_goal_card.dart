import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../goals/data/models/learning_goal.dart';
import '../../../goals/logic/learning_goal_planner.dart';

/// Active learning-goal card on the dashboard: title, calm countdown and the
/// Autopilot's recommended amount for today.
class LearningGoalCard extends StatelessWidget {
  const LearningGoalCard({super.key, required this.goal, required this.plan});

  final LearningGoal goal;
  final LearningGoalPlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_outlined, color: AppTheme.terracotta),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Öğrenme hedefi',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(goal.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(plan.countdownLabel),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: plan.progress.clamp(0, 1).toDouble(),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            Text(
              plan.totalCards == 0
                  ? 'Bu hedefin destelerinde kart yok.'
                  : plan.isPastExam
                  ? 'Sınav tarihi geçti; hedefi arşivleyebilir veya güncelleyebilirsin.'
                  : 'Bugün önerilen: ${plan.recommendedCardsToday} kart '
                        '(~${plan.recommendedMinutesToday} dk)',
            ),
          ],
        ),
      ),
    );
  }
}
