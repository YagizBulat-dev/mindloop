import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/stats/logic/heatmap_computation.dart';

void main() {
  group('heatmap_computation', () {
    final now = DateTime(2026, 8, 18, 10);

    group('getActiveDaysLast30', () {
      test('returns only days with count > 0 in the last 30-day window', () {
        final counts = <String, int>{
          '2026-08-18': 5,
          '2026-08-15': 12,
          '2026-08-10': 1,
        };

        final activeDays = getActiveDaysLast30(counts, now: now);
        expect(activeDays.length, 3);
        expect(activeDays, contains(DateTime(2026, 8, 18)));
        expect(activeDays, contains(DateTime(2026, 8, 15)));
        expect(activeDays, contains(DateTime(2026, 8, 10)));
      });

      test('returns empty list when no days have reviews', () {
        final counts = <String, int>{};
        final activeDays = getActiveDaysLast30(counts, now: now);
        expect(activeDays, isEmpty);
      });

      test('ignores days outside the 30-day window', () {
        final counts = <String, int>{
          '2026-08-18': 5,
          '2026-07-17': 99, // 32 days ago → outside window
        };

        final activeDays = getActiveDaysLast30(counts, now: now);
        expect(activeDays.length, 1);
        expect(activeDays.first, DateTime(2026, 8, 18));
      });
    });

    group('getDailyCardCount', () {
      test('returns count for a day that has data', () {
        final counts = <String, int>{
          '2026-08-15': 15,
        };

        expect(getDailyCardCount(counts, DateTime(2026, 8, 15)), 15);
      });

      test('returns 0 for a day with no data (empty)', () {
        final counts = <String, int>{
          '2026-08-15': 15,
        };

        expect(getDailyCardCount(counts, DateTime(2026, 8, 16)), 0);
        expect(getDailyCardCount(counts, DateTime(2026, 8, 14)), 0);
      });
    });

    group('heatmapDayCounts', () {
      test('returns 30-element list with correct counts', () {
        final counts = <String, int>{
          '2026-08-18': 10,
          '2026-08-17': 5,
          '2026-08-10': 3,
        };

        final result = heatmapDayCounts(counts, now: now);
        expect(result.length, 30);
        expect(result[29], 10); // today
        expect(result[28], 5);  // yesterday
        expect(result[21], 3);  // Aug 10 = 8 days ago = index 21
      });

      test('fills with zeros when map is empty', () {
        final result = heatmapDayCounts(<String, int>{}, now: now);
        expect(result.length, 30);
        expect(result.every((c) => c == 0), isTrue);
      });

      test('boundary — earliest day in window (29 days ago)', () {
        final earliest = now.subtract(const Duration(days: 29));
        final key =
            '${earliest.year}-${earliest.month.toString().padLeft(2, '0')}-${earliest.day.toString().padLeft(2, '0')}';
        final counts = <String, int>{key: 7};

        final result = heatmapDayCounts(counts, now: now);
        expect(result[0], 7);
      });
    });
  });
}
