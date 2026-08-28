import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../features/review/logic/learning_autopilot.dart';
import '../../../../features/review/logic/quick_review.dart';

/// Home screen "Bugün çalış" card: today's due summary (new vs review),
/// completed/goal progress, a calm at-risk note and Quick Review options.
class TodaySummaryCard extends StatelessWidget {
  const TodaySummaryCard({
    super.key,
    required this.summary,
    required this.completed,
    required this.goal,
    required this.onStartReview,
    required this.onQuickReview,
    this.goalLabel,
  });

  final TodaySummary summary;
  final int completed;
  final int goal;
  final VoidCallback onStartReview;
  final ValueChanged<int> onQuickReview;

  /// Optional override for the progress line, e.g. minute-based goals
  /// ("Günlük hedef: 6 / 10 dk"). Falls back to card wording when null.
  final String? goalLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bugün çalış', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(_summaryLine),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (completed / goal).clamp(0, 1).toDouble(),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              completed >= goal
                  ? 'Günlük hedef tamamlandı. Bugünkü emeğin yeterli.'
                  : goalLabel ?? 'Günlük hedef: $completed / $goal kart',
            ),
            if (summary.atRiskCount > 0) ...[
              const SizedBox(height: 14),
              Semantics(
                container: true,
                label: _atRiskMessage,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_atRiskMessage)),
                  ],
                ),
              ),
            ],
            if (summary.total > 0) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in quickSessionMinutes)
                    _timeChip(context, minutes),
                  _allChip(context),
                ],
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStartReview,
                icon: const Icon(Icons.school_outlined),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Text(
                    summary.total == 0 ? 'Kontrol et' : 'Tekrarı başlat',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _summaryLine {
    if (summary.total == 0) {
      return 'Tekrar bekleyen kart yok. Ritmini koruyorsun.';
    }
    final duration = formatEstimatedDuration(summary.estimatedSeconds);
    return '${summary.total} kart bekliyor · ${summary.newCount} yeni · '
        '${summary.reviewCount} tekrar · yaklaşık $duration';
  }

  String get _atRiskMessage => summary.atRiskCount == 1
      ? '1 kart için unutma riski yükselmiş; istersen onunla başlayabiliriz.'
      : '${summary.atRiskCount} kart için unutma riski yükselmiş; '
            'istersen onlarla başlayabiliriz.';

  /// Time-based smart session chip: shows the time budget and how many cards
  /// the Learning Autopilot would fit into it for today's workload.
  Widget _timeChip(BuildContext context, int minutes) {
    final count = math.min(cardsForTimeBudget(minutes), summary.total);
    return ActionChip(
      avatar: const Icon(Icons.timer_outlined, size: 16),
      label: Text('$minutes dk · $count kart'),
      onPressed: () => onQuickReview(minutes),
    );
  }

  Widget _allChip(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.done_all_rounded, size: 16),
      label: Text(
        'Tümü (${summary.total}) · '
        '${formatEstimatedDuration(summary.estimatedSeconds)}',
      ),
      onPressed: onStartReview,
    );
  }
}
