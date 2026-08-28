import '../../../core/utils/date_utils.dart';
import 'package:hive/hive.dart';

/// Computes the current daily review streak from a map of
/// `"YYYY-MM-DD" → reviewCount`.
///
/// Walks backward from [reference] (default: today). A day with ≥1 review
/// extends the streak; a day with 0 reviews (or a future gap) breaks it.
/// Today counts only if it has reviews already; a future day with 0 is not
/// counted as a break (streaks are only measured up to today).
int computeCurrentStreak(
  Map<String, int> dailyReviewCounts, {
  DateTime? reference,
}) {
  final today = startOfDay(reference ?? DateTime.now());
  var streak = 0;
  var date = today;

  while (true) {
    final key = dayKey(date);
    final count = dailyReviewCounts[key];

    // If the day is in the future (after today), skip backward without
    // breaking the streak — streaks only count up to today.
    if (date.isAfter(today)) {
      date = date.subtract(const Duration(days: 1));
      continue;
    }

    // If the key is missing or count is 0, streak is broken.
    if (count == null || count <= 0) break;

    streak += 1;
    date = date.subtract(const Duration(days: 1));
  }

  return streak;
}

/// Builds a `Map<"YYYY-MM-DD", uniqueCardCount>` from the Hive `review_log`
/// box.
///
/// Each key in the box is a date string (`"YYYY-MM-DD"`); the value is the
/// total number of reviews submitted on that day. Because this is a simple
/// counter, the "unique card" distinction is approximated by the raw count
/// (a card reviewed twice on the same day adds 2).
///
/// Returns an empty map when the box is empty or unavailable.
Map<String, int> getDailyReviewCountsFromBox(Box<int> reviewLogBox) {
  return Map<String, int>.from(reviewLogBox.toMap());
}
