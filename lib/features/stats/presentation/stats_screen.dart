import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../home/presentation/widgets/heatmap_widget.dart';
import '../../home/presentation/widgets/streak_counter.dart';
import '../controllers/stats_controller.dart';
import '../logic/stats_computation.dart';

class StatsScreen extends GetView<StatsController> {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İstatistikler')),
    body: SafeArea(
      child: GetBuilder<StatsController>(
        initState: (_) => controller.refreshStats(),
        builder: (controller) {
          final history = controller.last30Days();
          final maxCount = math.max(
            1,
            history.fold<int>(0, (max, item) => math.max(max, item.count)),
          );
          final successPercent = (controller.successRate() * 100).round();
          final retention = controller.retentionLast30Days();
          final maxRetention = math.max(
            1,
            retention.fold<int>(0, (max, item) => math.max(max, item.total)),
          );
          final distributions = controller.distributions();
          final durations = controller.sessionDurations();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth >= 700
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _StatCard(
                        width,
                        'Bu hafta tekrar',
                        controller.reviewsInLastDays(),
                        Icons.replay_rounded,
                      ),
                      _StatCard(
                        width,
                        'Bugün',
                        controller.todayCompleted(),
                        Icons.today_outlined,
                      ),
                      _StatCard(
                        width,
                        'Son 30 gün başarı',
                        successPercent,
                        Icons.trending_up_rounded,
                        suffix: '%',
                      ),
                      _StatCard(
                        width,
                        'Ortalama güç',
                        distributions.averageMemoryStrength.round(),
                        Icons.bolt_outlined,
                        suffix: '/100',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              const StreakCounter(),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Obx(() {
                    final days = controller.heatmapDays;
                    final startDate = controller.heatmapStartDate.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Aktiflik Takvimi',
                                style:
                                    Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        HeatmapWidget(
                          days: days,
                          startDate: startDate,
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.flag_outlined,
                            color: AppTheme.terracotta,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Bugünkü hedef',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${controller.todayCompleted()} / ${controller.dailyGoal}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LinearProgressIndicator(
                        value: controller.todayGoalProgress(),
                        minHeight: 9,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        controller.todayCompleted() >= controller.dailyGoal
                            ? 'Hedef tamamlandı. İstersen burada bırakabilirsin.'
                            : 'Kısa ve düzenli çalışmalar birikerek ilerler.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _DistributionCard(
                title: 'Bellek dağılımı',
                rows: [
                  (
                    label: 'Yeni',
                    count: distributions.memory.newCount,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  (
                    label: 'Öğreniliyor',
                    count: distributions.memory.learningCount,
                    color: const Color(0xFFB28B46),
                  ),
                  (
                    label: 'Güçlü',
                    count: distributions.memory.strongCount,
                    color: AppTheme.sage,
                  ),
                ],
                maxCount: math.max(
                  1,
                  math.max(
                    distributions.memory.newCount,
                    math.max(
                      distributions.memory.learningCount,
                      distributions.memory.strongCount,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _DistributionCard(
                title: 'Risk dağılımı (tekrar edilen)',
                rows: [
                  (
                    label: 'Düşük',
                    count: distributions.risk.lowCount,
                    color: AppTheme.sage,
                  ),
                  (
                    label: 'Orta',
                    count: distributions.risk.mediumCount,
                    color: const Color(0xFFB28B46),
                  ),
                  (
                    label: 'Yüksek',
                    count: distributions.risk.highCount,
                    color: AppTheme.terracotta,
                  ),
                ],
                maxCount: math.max(
                  1,
                  math.max(
                    distributions.risk.lowCount,
                    math.max(
                      distributions.risk.mediumCount,
                      distributions.risk.highCount,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gerçek çalışma süresi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      _DurationRow(
                        label: 'Bugün',
                        seconds: durations.todaySeconds,
                        sessions: durations.sessionCountToday,
                      ),
                      _DurationRow(
                        label: 'Bu hafta',
                        seconds: durations.thisWeekSeconds,
                        sessions: durations.sessionCountThisWeek,
                      ),
                      if (durations.sessionCountToday == 0)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'Bugün henüz tamamlanmış oturum yok; '
                            'kayıtlar oturum bitince işlenir.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text('Son 30 gün', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: SizedBox(
                    height: 190,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: history.map((day) {
                        final height = day.count == 0
                            ? 3.0
                            : 145 * day.count / maxCount;
                        return Expanded(
                          child: Tooltip(
                            message:
                                '${DateFormat('d MMM').format(day.date)}: '
                                '${day.count} tekrar',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    day.count == 0 ? '' : '${day.count}',
                                    style: const TextStyle(fontSize: 9),
                                  ),
                                  const SizedBox(height: 3),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    height: height,
                                    decoration: BoxDecoration(
                                      color: AppTheme.terracotta,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(3),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Günlük hatırlama oranı',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 120,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: retention.map((day) {
                            final height = day.total == 0
                                ? 3.0
                                : 90 * (day.total / maxRetention);
                            final percent = (day.rate * 100).round();
                            return Expanded(
                              child: Tooltip(
                                message:
                                    '${DateFormat('d MMM').format(day.date)}: '
                                    '${day.success}/${day.total} '
                                    '(%$percent)',
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        day.total == 0 ? '' : '%$percent',
                                        style: const TextStyle(fontSize: 8),
                                      ),
                                      const SizedBox(height: 3),
                                      AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        height: height,
                                        decoration: BoxDecoration(
                                          color: AppTheme.sage,
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(3),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({
    required this.title,
    required this.rows,
    required this.maxCount,
  });

  final String title;
  final List<({String label, int count, Color color})> rows;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: row.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(row.label)),
                    Text('${row.count}', style: theme.textTheme.titleMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DurationRow extends StatelessWidget {
  const _DurationRow({
    required this.label,
    required this.seconds,
    required this.sessions,
  });

  final String label;
  final int seconds;
  final int sessions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          '${formatDurationSeconds(seconds)} · $sessions oturum',
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard(
    this.width,
    this.label,
    this.value,
    this.icon, {
    this.suffix = '',
  });
  final double width;
  final String label;
  final int value;
  final IconData icon;
  final String suffix;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.terracotta),
            const SizedBox(height: 14),
            Text(
              '$value$suffix',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    ),
  );
}
