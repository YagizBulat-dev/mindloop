import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../logic/session_summary.dart';

/// Review completion screen: calm summary of what happened in the session —
/// completed cards, quality distribution, a defensible "strengthened" metric
/// and the estimated next study — with home and stats CTAs.
class CompletionView extends StatelessWidget {
  const CompletionView({
    super.key,
    required this.summary,
    required this.onFinish,
    required this.onStats,
    this.onUndo,
  });

  final CompletionSummary summary;
  final VoidCallback onFinish;
  final VoidCallback onStats;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextStudy = summary.nextStudyEstimate;
    final nextStudyText = nextStudy == null
        ? 'Bir sonraki tekrar takvimine göre planlanacak.'
        : summary.nextStudyInHours == null
        ? 'Bir sonraki tekrarına bugün tekrar dönmeye gerek yok.'
        : summary.nextStudyInHours! < 24
        ? 'Yaklaşık ${summary.nextStudyInHours} saat sonra kısa bir bakış iyi olur.'
        : 'Bir sonraki çalışma yaklaşık ${(summary.nextStudyInHours! / 24).ceil()} gün sonra.';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        const Icon(Icons.task_alt_rounded, size: 56, color: AppTheme.sage),
        const SizedBox(height: 16),
        Text(
          'Bu oturum tamamlandı',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          '${summary.completedCount} kart tekrar edildi. '
          'Yaptığın her tekrar birikir.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _Metric(
                label: 'Tamamlanan',
                value: '${summary.completedCount}',
                icon: Icons.check_circle_outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Metric(
                label: 'Güçlendirilen',
                value: '${summary.strengthenedCount}',
                icon: Icons.trending_up_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kalite dağılımı', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                _QualityRow('Tekrar', summary.againCount, Colors.red.shade700),
                _QualityRow('Zor', summary.hardCount, Colors.orange.shade800),
                _QualityRow('İyi', summary.goodCount, AppTheme.sage),
                _QualityRow('Kolay', summary.easyCount, Colors.blue.shade700),
                if (summary.relearnedCount > 0) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${summary.relearnedCount} kart için tekrar bakmak faydalı olabilir; '
                    'aralıklı tekrar onları da daha sağlam hale getirir.',
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.schedule_outlined, color: AppTheme.terracotta),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sıradaki çalışma',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(nextStudyText),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onUndo != null) ...[
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: onUndo,
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Son kararı geri al'),
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onFinish,
            icon: const Icon(Icons.home_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 13),
              child: Text('Ana sayfaya dön'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onStats,
            icon: const Icon(Icons.bar_chart_rounded),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('İstatistikleri gör'),
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );
}

class _QualityRow extends StatelessWidget {
  const _QualityRow(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        Text('$count', style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
