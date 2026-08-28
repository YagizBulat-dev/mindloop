/// Pure, dependency-free helpers for the single daily reminder notification.
/// Kept out of the service so the message text and scheduling math are unit
/// testable without any platform channel.
library;

/// Notification id reused for the single daily reminder (schedule/replace).
const int dailyReminderNotificationId = 1;

/// Android notification channel used by the reminder.
const String dailyReminderChannelId = 'daily_reminder';

const String dailyReminderChannelName = 'Günlük hatırlatma';

/// Text payload for the reminder notification.
class DailyReminderContent {
  const DailyReminderContent({required this.title, required this.body});

  final String title;
  final String body;
}

/// Builds the calm, single daily message from today's due workload. A
/// `dueCount` of zero is never scheduled by the service (the caller cancels
/// instead); this function still handles it defensively.
DailyReminderContent buildDailyReminderContent({
  required int dueCount,
  required int estimatedMinutes,
}) {
  final countText = dueCount <= 1 ? '1 kart' : '$dueCount kart';
  final durationText = estimatedMinutes <= 0
      ? 'birkaç dakika'
      : '~$estimatedMinutes dk';
  return DailyReminderContent(
    title: 'Mindloop · Günlük tekrar',
    body:
        'Bugün $countText bekliyor ($durationText). Kısa bir tur, güçlü bir alışkanlıktır.',
  );
}

/// Next occurrence of `hour:minute` (local wall-clock), today if not yet
/// passed, otherwise tomorrow. Pure and deterministic.
DateTime nextOccurrence(DateTime now, int hour, int minute) {
  var candidate = DateTime(now.year, now.month, now.day, hour, minute);
  if (!candidate.isAfter(now)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  return candidate;
}

/// Whole-minute estimate from the shared per-card seconds constant, so the
/// notification and the dashboard always agree.
int estimateReminderMinutes(int cardCount) => (cardCount * 18 / 60).ceil();
