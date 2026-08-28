import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/core/utils/date_utils.dart';

void main() {
  test('startOfNextDay uses an exclusive next-day boundary', () {
    final value = DateTime(2026, 8, 14, 23, 59, 59, 999, 999);

    expect(startOfNextDay(value), DateTime(2026, 8, 15));
    expect(value.isBefore(startOfNextDay(value)), isTrue);
    expect(DateTime(2026, 8, 15).isBefore(startOfNextDay(value)), isFalse);
  });

  test('endOfDay includes the final microsecond of the day', () {
    expect(
      endOfDay(DateTime(2026, 8, 14)),
      DateTime(2026, 8, 14, 23, 59, 59, 999, 999),
    );
  });

  test('next-day calculation safely crosses month and year boundaries', () {
    expect(startOfNextDay(DateTime(2026, 12, 31)), DateTime(2027, 1, 1));
  });

  test('daysBetween counts whole days between day boundaries', () {
    expect(daysBetween(DateTime(2026, 8, 10), DateTime(2026, 8, 14)), 4);
    expect(daysBetween(DateTime(2026, 8, 14), DateTime(2026, 8, 10)), -4);
    expect(
      daysBetween(DateTime(2026, 8, 14, 10, 30), DateTime(2026, 8, 14, 22)),
      0,
    );
    expect(daysBetween(DateTime(2026, 12, 31), DateTime(2027, 1, 1)), 1);
  });
}
