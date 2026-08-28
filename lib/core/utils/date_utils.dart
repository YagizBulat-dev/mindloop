DateTime startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime startOfNextDay(DateTime value) =>
    DateTime(value.year, value.month, value.day + 1);

DateTime endOfDay(DateTime value) =>
    startOfNextDay(value).subtract(const Duration(microseconds: 1));

bool isSameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Whole days between two day boundaries (positive when [second] is later).
int daysBetween(DateTime first, DateTime second) =>
    startOfDay(second).difference(startOfDay(first)).inDays;
