import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../decks/presentation/widgets/export_import_panel.dart';
import '../../goals/controllers/daily_goal_controller.dart';
import '../../goals/data/models/daily_goal.dart';
import '../../notifications/controllers/notification_settings_controller.dart';
import '../../notifications/logic/notification_content.dart';
import '../../review/controllers/review_controller.dart';
import '../controllers/theme_controller.dart';

class SettingsScreen extends GetView<ThemeController> {
  const SettingsScreen({super.key});

  DailyGoalController get _goalController => Get.find<DailyGoalController>();
  NotificationSettingsController get _notificationController =>
      Get.find<NotificationSettingsController>();
  ReviewController get _reviewController => Get.find<ReviewController>();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ayarlar')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Görünüm', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Card(
                  child: Obx(
                    () => Column(
                      children: AppThemePreference.values
                          .map(
                            (preference) => Semantics(
                              button: true,
                              selected:
                                  controller.preference.value == preference,
                              child: ListTile(
                                leading: Icon(_iconFor(preference)),
                                title: Text(preference.label),
                                trailing:
                                    controller.preference.value == preference
                                    ? const Icon(Icons.check_circle)
                                    : const Icon(Icons.circle_outlined),
                                onTap: () =>
                                    _setPreference(context, preference),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Günlük çalışma hedefi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kart sayısı veya süre bazlı, sana uygun sürdürülebilir '
                  'bir hedef seç. Süre hedefi kart başına tahmini süreyle '
                  'ölçülür.',
                ),
                const SizedBox(height: 12),
                Card(
                  child: Obx(
                    () => Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: SegmentedButton<DailyGoalMode>(
                            segments: const [
                              ButtonSegment(
                                value: DailyGoalMode.cards,
                                label: Text('Kart'),
                                icon: Icon(Icons.style_outlined),
                              ),
                              ButtonSegment(
                                value: DailyGoalMode.minutes,
                                label: Text('Dakika'),
                                icon: Icon(Icons.timer_outlined),
                              ),
                            ],
                            selected: {_goalController.goalMode},
                            onSelectionChanged: (selection) =>
                                _setGoalMode(context, selection.first),
                          ),
                        ),
                        ..._goalOptionsFor(
                          _goalController.goalMode,
                          _goalController.goalValue,
                        ).map(
                          (entry) => Semantics(
                            button: true,
                            selected: entry.selected,
                            child: ListTile(
                              leading: Icon(
                                _goalController.goalMode == DailyGoalMode.cards
                                    ? Icons.style_outlined
                                    : Icons.timer_outlined,
                              ),
                              title: Text(entry.label),
                              trailing: entry.selected
                                  ? const Icon(Icons.check_circle)
                                  : const Icon(Icons.circle_outlined),
                              onTap: () => _setGoal(
                                context,
                                entry.value,
                                _goalController.goalMode,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Günlük hatırlatma',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'İsteğe bağlı: seçtiğin saatte, bugünkü tekrar sayısını ve '
                  'yaklaşık süreyi gösteren sakin, tek bir bildirim. '
                  'Varsayılan olarak kapalıdır.',
                ),
                const SizedBox(height: 12),
                Card(
                  child: Obx(
                    () => Column(
                      children: [
                        SwitchListTile(
                          key: const ValueKey('notification-toggle'),
                          title: const Text('Bildirimleri aç'),
                          subtitle: const Text(
                            'Günde bir kez, tekrarları hatırlatır',
                          ),
                          value: _notificationController.enabled.value,
                          onChanged: (value) =>
                              _setNotifications(context, value),
                        ),
                        if (_notificationController.enabled.value)
                          ListTile(
                            key: const ValueKey('notification-time'),
                            leading: const Icon(Icons.schedule_outlined),
                            title: const Text('Hatırlatma saati'),
                            subtitle: Text(_notificationController.timeLabel),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => _pickNotificationTime(context),
                          ),
                        if (_notificationController.notice.value.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: AppTheme.terracotta,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _notificationController.notice.value,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppTheme.mutedInk),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const ExportImportPanel(),
                const SizedBox(height: 28),
                Text('Hakkında', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.loop_rounded),
                    title: Text(AppConstants.appName),
                    subtitle: Text(
                      'Çevrimdışı çalışan, sade ve aralıklı tekrar odaklı öğrenme uygulaması.\nSürüm 1.0.0',
                    ),
                    isThreeLine: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  IconData _iconFor(AppThemePreference preference) => switch (preference) {
    AppThemePreference.system => Icons.brightness_auto_outlined,
    AppThemePreference.light => Icons.light_mode_outlined,
    AppThemePreference.dark => Icons.dark_mode_outlined,
  };

  List<({int value, String label, bool selected})> _goalOptionsFor(
    DailyGoalMode mode,
    int currentValue,
  ) {
    final values = mode == DailyGoalMode.cards
        ? DailyGoalController.availableGoals
        : DailyGoalController.availableMinuteGoals;
    return [
      for (final value in values)
        (
          value: value,
          label: mode == DailyGoalMode.cards ? '$value kart' : '$value dk',
          selected: currentValue == value,
        ),
    ];
  }

  Future<void> _setGoalMode(BuildContext context, DailyGoalMode mode) async {
    if (_goalController.goalMode == mode) return;
    try {
      if (mode == DailyGoalMode.minutes) {
        await _goalController.setMinuteGoal(
          DailyGoalController.availableMinuteGoals.first,
        );
      } else {
        await _goalController.setCardGoal(
          DailyGoalController.availableGoals.first,
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Günlük hedef kaydedilemedi.')),
        );
      }
    }
  }

  Future<void> _setPreference(
    BuildContext context,
    AppThemePreference preference,
  ) async {
    try {
      await controller.setPreference(preference);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tema tercihi kaydedilemedi.')),
        );
      }
    }
  }

  Future<void> _setGoal(
    BuildContext context,
    int value,
    DailyGoalMode mode,
  ) async {
    try {
      if (mode == DailyGoalMode.minutes) {
        await _goalController.setMinuteGoal(value);
      } else {
        await _goalController.setCardGoal(value);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Günlük hedef kaydedilemedi.')),
        );
      }
    }
  }

  ({int dueCount, int estimatedMinutes}) get _todayWorkload {
    final summary = _reviewController.todaySummary();
    return (
      dueCount: summary.total,
      estimatedMinutes: estimateReminderMinutes(summary.total),
    );
  }

  Future<void> _setNotifications(BuildContext context, bool value) async {
    final workload = _todayWorkload;
    final ok = await _notificationController.setEnabled(
      value,
      dueCount: workload.dueCount,
      estimatedMinutes: workload.estimatedMinutes,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_notificationController.notice.value)),
      );
    }
  }

  Future<void> _pickNotificationTime(BuildContext context) async {
    final controller = _notificationController;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: controller.hour.value,
        minute: controller.minute.value,
      ),
      helpText: 'Hatırlatma saatini seç',
    );
    if (picked == null || !context.mounted) return;
    final workload = _todayWorkload;
    await controller.setTime(
      hourOfDay: picked.hour,
      minuteOfDay: picked.minute,
      dueCount: workload.dueCount,
      estimatedMinutes: workload.estimatedMinutes,
    );
  }
}
