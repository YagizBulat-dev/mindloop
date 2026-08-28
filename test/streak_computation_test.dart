import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/stats/logic/streak_computation.dart';

void main() {
  group('computeCurrentStreak', () {
    test('returns 3 for a 3-day streak ending today', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-18': 15,
        '2026-08-17': 20,
        '2026-08-16': 5,
        // gap day before
        '2026-08-14': 10,
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 3);
    });

    test('returns 0 when today has 0 reviews', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-18': 0,
        '2026-08-17': 20,
        '2026-08-16': 5,
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 0);
    });

    test('returns 0 when today has no entry in the map', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-17': 20,
        '2026-08-16': 5,
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 0);
    });

    test('returns 0 when map is empty', () {
      final now = DateTime(2026, 8, 18, 10);
      final streak = computeCurrentStreak({}, reference: now);
      expect(streak, 0);
    });

    test('streak breaks at a gap day', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-18': 10,
        '2026-08-17': 10,
        // 2026-08-16 is missing
        '2026-08-15': 10,
        '2026-08-14': 10,
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 2);
    });

    test('single-day streak (only today)', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-18': 5,
        // yesterday is empty
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 1);
    });

    test('long streak of 30 days', () {
      final now = DateTime(2026, 8, 18, 10);
      final counts = <String, int>{};
      for (var i = 0; i < 30; i++) {
        final date = now.subtract(Duration(days: i));
        final key =
            '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';
        counts[key] = i + 1;
      }

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 30);
    });

    test('handles future days gracefully (no break)', () {
      // Simulate data that technically has entries in the future —
      // streak should only count today backwards.
      final now = DateTime(2026, 8, 18, 10);
      final counts = {
        '2026-08-18': 5,
        '2026-08-17': 5,
        '2026-08-16': 5,
        '2026-08-20': 99, // future — should be ignored
      };

      final streak = computeCurrentStreak(counts, reference: now);
      expect(streak, 3);
    });
  });
}
