import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/card_quality/logic/card_quality.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';

void main() {
  final now = DateTime(2026, 8, 14);

  AppCard card(String id, String front) => AppCard(
    id: id,
    deckId: 'deckA',
    front: front,
    back: 'cevap',
    createdAt: now,
  );

  CardQualityResult analyze({
    String front = 'soru',
    String back = 'cevap',
    Iterable<AppCard>? siblings,
    AppCard? exclude,
  }) => analyzeCardQuality(
    front: front,
    back: back,
    siblings: siblings,
    exclude: exclude,
  );

  group('blocking (required empty) checks', () {
    test('empty front blocks', () {
      final result = analyze(front: '  ');
      expect(result.hasBlocking, isTrue);
      expect(result.hasWarnings, isFalse);
      expect(result.issues.any((i) => i.code == 'front_empty'), isTrue);
    });

    test('empty back blocks', () {
      final result = analyze(back: '');
      expect(result.hasBlocking, isTrue);
      expect(result.issues.any((i) => i.code == 'back_empty'), isTrue);
    });

    test('both empty produce two blocking issues', () {
      final result = analyze(front: ' ', back: '  ');
      expect(
        result.issues.where((i) => i.severity == CardQualitySeverity.block),
        hasLength(2),
      );
    });
  });

  group('soft length warnings', () {
    test('very short front is only a warning', () {
      final result = analyze(front: 'ab');
      expect(result.hasBlocking, isFalse);
      expect(result.hasWarnings, isTrue);
      expect(result.issues.any((i) => i.code == 'front_too_short'), isTrue);
    });

    test('very long front is only a warning', () {
      final result = analyze(front: 'x' * 201);
      expect(result.hasBlocking, isFalse);
      expect(result.issues.any((i) => i.code == 'front_too_long'), isTrue);
    });

    test('very long back is only a warning', () {
      final result = analyze(back: 'y' * 501);
      expect(result.hasBlocking, isFalse);
      expect(result.issues.any((i) => i.code == 'back_too_long'), isTrue);
    });

    test('custom thresholds are honored', () {
      final result = analyzeCardQuality(
        front: 'abcde',
        back: 'c' * 5,
        thresholds: const CardQualityThresholds(
          minFrontChars: 10,
          maxBackChars: 4,
        ),
      );
      expect(result.issues.any((i) => i.code == 'front_too_short'), isTrue);
      expect(result.issues.any((i) => i.code == 'back_too_long'), isTrue);
    });
  });

  group('duplicate front detection', () {
    test('detects a case/trim/diacritic normalized duplicate', () {
      final siblings = [card('a', '  Türkiye nin BAŞkenti  ')];
      final result = analyze(front: 'türkiye nin başkenti', siblings: siblings);
      expect(result.issues.any((i) => i.code == 'duplicate_front'), isTrue);
      expect(result.hasBlocking, isFalse);
    });

    test('ignores the card itself when it is among siblings', () {
      final self = card('s', 'tek soru');
      final result = analyze(
        front: 'tek soru',
        siblings: [self],
        exclude: self,
      );
      expect(result.issues.any((i) => i.code == 'duplicate_front'), isFalse);
    });

    test('no duplicate when fronts differ', () {
      final result = analyze(
        front: 'benzersiz soru',
        siblings: [card('a', 'başka soru')],
      );
      expect(result.issues, isEmpty);
    });
  });

  test('clean card yields no issues', () {
    final result = analyze();
    expect(result.isClean, isTrue);
    expect(result.overallSeverity, CardQualitySeverity.ok);
  });

  test('warnings never block saving', () {
    final result = analyze(
      front: 'ab',
      back: 'y' * 600,
      siblings: [card('a', 'ab')],
    );
    expect(result.hasWarnings, isTrue);
    expect(result.hasBlocking, isFalse);
  });
}
