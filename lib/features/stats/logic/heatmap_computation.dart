import '../../../core/utils/date_utils.dart';

/// Returns the list of active days in the last 30 days (inclusive of today)
/// where at least one card was reviewed.
///
/// [dailyCounts] is a `"YYYY-MM-DD" → reviewCount` map.
/// The result contains [DateTime] values for each day with count > 0.
List<DateTime> getActiveDaysLast30(
  Map<String, int> dailyCounts, {
  DateTime? now,
}) {
  final today = startOfDay(now ?? DateTime.now());
  final activeDays = <DateTime>[];

  for (var i = 0; i < 30; i++) {
    final date = today.subtract(Duration(days: 29 - i));
    final count = dailyCounts[dayKey(date)];
    if (count != null && count > 0) {
      activeDays.add(date);
    }
  }

  return activeDays;
}

/// Returns the card review count for a specific [day].
///
/// Looks up the `"YYYY-MM-DD"` key in [dailyCounts].
/// Returns `0` when the day has no entry (i.e. blank/inactive day).
int getDailyCardCount(Map<String, int> dailyCounts, DateTime day) {
  return dailyCounts[dayKey(day)] ?? 0;
}

/// Builds a `List<int>` of length 30 representing daily card counts
/// for the last 30 days ending on [now].
///
/// Index 0 = 29 days ago, index 29 = today.
List<int> heatmapDayCounts(
  Map<String, int> dailyCounts, {
  DateTime? now,
}) {
  final today = startOfDay(now ?? DateTime.now());
  return List.generate(30, (index) {
    final date = today.subtract(Duration(days: 29 - index));
    return dailyCounts[dayKey(date)] ?? 0;
  });
}
