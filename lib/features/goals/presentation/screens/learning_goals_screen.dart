import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../decks/controllers/deck_controller.dart';
import '../../../review/controllers/review_controller.dart';
import '../../controllers/learning_goal_controller.dart';
import '../../data/models/learning_goal.dart';

class LearningGoalsScreen extends GetView<LearningGoalController> {
  const LearningGoalsScreen({super.key});

  ReviewController get _reviewController => Get.find<ReviewController>();
  DeckController get _deckController => Get.find<DeckController>();

  @override
  Widget build(BuildContext context) {
    final active = controller.activeGoals;
    final archived = controller.archivedGoals;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Öğrenme hedefleri'),
        actions: [
          IconButton(
            tooltip: 'Hedef oluştur',
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.goals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flag_outlined, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      'Öğrenme hedefi oluştur',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bir sınav veya konu için başlık, tarih ve en az bir '
                      'deste seç. Mindloop her gün sana kalan günlere göre '
                      'öneri hazırlar.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => _openForm(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Hedef oluştur'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            children: [
              if (active.isEmpty) ...[
                const Text('Aktif hedef yok.'),
                const SizedBox(height: 12),
              ],
              for (final goal in active) ...[
                _buildGoalCard(context, goal: goal),
                const SizedBox(height: 12),
              ],
              if (archived.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Arşivlenen',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final goal in archived) ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: const Icon(Icons.archive_outlined),
                    title: Text(goal.title),
                    subtitle: Text('Sınav: ${_formatDate(goal.examDate)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Geri yükle',
                          icon: const Icon(Icons.unarchive_outlined),
                          onPressed: () => _restore(context, goal),
                        ),
                        IconButton(
                          tooltip: 'Sil',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(context, goal),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
              ],
            ],
          );
        }),
      ),
    );
  }

  Widget _buildGoalCard(BuildContext context, {required LearningGoal goal}) {
    final plan = controller.planFor(
      goal,
      cards: _deckController.cards,
      stateOf: (cardId) => _reviewController.reviewStateFor(cardId),
    );
    final deckNames = goal.deckIds
        .map((id) => _deckController.deckById(id)?.name ?? '?')
        .join(', ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Hedef seçenekleri',
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(context, goal: goal);
                    } else if (value == 'archive') {
                      _archive(context, goal);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                    PopupMenuItem(value: 'archive', child: Text('Arşivle')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(plan.countdownLabel),
            const SizedBox(height: 2),
            Text(
              '${goal.deckIds.length} deste · $deckNames',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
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
                  ? 'Sınav tarihi geçti; hedefi güncelleyebilir veya arşivleyebilirsin.'
                  : 'Bugün önerilen: ${plan.recommendedCardsToday} kart '
                        '(~${plan.recommendedMinutesToday} dk)',
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: plan.totalCards == 0
                    ? null
                    : () => _startExamSession(goal),
                icon: const Icon(Icons.school_outlined),
                label: const Text('Bu hedefe çalış'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startExamSession(LearningGoal goal) {
    Get.toNamed(
      AppConstants.reviewRoute,
      arguments: {'examGoalId': goal.id},
      preventDuplicates: true,
    );
  }

  void _openForm(BuildContext context, {LearningGoal? goal}) => Get.toNamed(
    AppConstants.learningGoalFormRoute,
    arguments: goal?.id,
    preventDuplicates: true,
  );

  Future<void> _archive(BuildContext context, LearningGoal goal) async {
    try {
      await controller.archiveGoal(goal.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('“${goal.title}” arşivlendi.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Hedef arşivlenemedi.')));
      }
    }
  }

  Future<void> _restore(BuildContext context, LearningGoal goal) async {
    try {
      await controller.restoreGoal(goal.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hedef geri yüklenemedi.')),
        );
      }
    }
  }

  Future<void> _delete(BuildContext context, LearningGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hedef silinsin mi?'),
        content: Text('“${goal.title}” ve planı kalıcı olarak silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.deleteGoal(goal.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Hedef silindi.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Hedef silinemedi.')));
      }
    }
  }

  String _formatDate(DateTime date) => '${date.day}.${date.month}.${date.year}';
}
