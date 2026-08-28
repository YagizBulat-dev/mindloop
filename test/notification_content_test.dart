import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/notifications/logic/notification_content.dart';

void main() {
  group('buildDailyReminderContent', () {
    test('uses the due count and estimated minutes calmly', () {
      final content = buildDailyReminderContent(
        dueCount: 12,
        estimatedMinutes: 4,
      );
      expect(content.title, contains('Mindloop'));
      expect(content.body, contains('12 kart'));
      expect(content.body, contains('~4 dk'));
    });

    test('singular wording for a single card', () {
      final content = buildDailyReminderContent(
        dueCount: 1,
        estimatedMinutes: 1,
      );
      expect(content.body, contains('1 kart'));
    });

    test('zero due count never shows a zero-work message', () {
      final content = buildDailyReminderContent(
        dueCount: 0,
        estimatedMinutes: 0,
      );
      expect(content.body, isNot(contains('0 kart')));
    });

    test('missing duration falls back to a calm phrase', () {
      final content = buildDailyReminderContent(
        dueCount: 3,
        estimatedMinutes: 0,
      );
      expect(content.body, contains('birkaç dakika'));
    });
  });

  group('nextOccurrence', () {
    final now = DateTime(2026, 8, 14, 10, 30);

    test('returns today when the time has not passed', () {
      final next = nextOccurrence(now, 20, 0);
      expect(next, DateTime(2026, 8, 14, 20, 0));
      expect(next.isAfter(now), isTrue);
    });

    test('rolls to tomorrow when the time has passed', () {
      final next = nextOccurrence(now, 9, 0);
      expect(next, DateTime(2026, 8, 15, 9, 0));
    });

    test('handles the exact boundary (now equals the time)', () {
      final next = nextOccurrence(now, 10, 30);
      expect(next, DateTime(2026, 8, 15, 10, 30));
    });

    test('midnight and minute-zero edges', () {
      expect(nextOccurrence(now, 0, 0), DateTime(2026, 8, 15));
      expect(
        nextOccurrence(DateTime(2026, 8, 14, 23, 59), 0, 0),
        DateTime(2026, 8, 15),
      );
    });
  });

  group('estimateReminderMinutes', () {
    test('uses the shared 18-second per-card estimate', () {
      expect(estimateReminderMinutes(0), 0);
      expect(estimateReminderMinutes(10), 3);
      expect(estimateReminderMinutes(20), 6);
    });
  });
}
