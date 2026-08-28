import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../features/stats/controllers/stats_controller.dart';

/// Displays the current review streak: 🔥 + day count + label.
///
/// Listens reactively to [StatsController.streakCount] so the UI updates
/// automatically whenever the streak changes.
class StreakCounter extends GetView<StatsController> {
  const StreakCounter({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final count = controller.streakCount.value;
    if (count == 0) {
      return const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count gün',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.terracotta,
                  ),
                ),
                Text(
                  'günlük zincir',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.mutedInk,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  });
}
